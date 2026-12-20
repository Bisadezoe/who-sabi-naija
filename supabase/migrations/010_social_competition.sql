-- Build 048: player connections, rivalries and friend rematch rooms.
-- Run after migrations 001-009 in the Supabase SQL Editor.

create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','rejected')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint friend_requests_distinct_players check (sender_id <> recipient_id),
  constraint friend_requests_sender_recipient_unique unique (sender_id, recipient_id)
);

create table if not exists public.player_friendships (
  player_low uuid not null references public.profiles(id) on delete cascade,
  player_high uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (player_low, player_high),
  constraint player_friendships_ordered check (player_low < player_high)
);

create table if not exists public.friend_match_invites (
  id uuid primary key default gen_random_uuid(),
  inviter_id uuid not null references public.profiles(id) on delete cascade,
  invited_id uuid not null references public.profiles(id) on delete cascade,
  room_code text not null references public.game_rooms(code) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint friend_match_invites_distinct_players check (inviter_id <> invited_id)
);

create index if not exists friend_match_invites_incoming_idx
  on public.friend_match_invites(invited_id,status,created_at desc);

create index if not exists friend_requests_recipient_status_idx
  on public.friend_requests(recipient_id, status, created_at desc);
create index if not exists player_friendships_high_idx on public.player_friendships(player_high);

alter table public.friend_requests enable row level security;
alter table public.player_friendships enable row level security;
alter table public.friend_match_invites enable row level security;
revoke all on public.friend_requests, public.player_friendships, public.friend_match_invites from anon, authenticated;
grant select on public.friend_requests, public.player_friendships, public.friend_match_invites to authenticated;

drop policy if exists "Players can view their own friend requests" on public.friend_requests;
create policy "Players can view their own friend requests" on public.friend_requests
  for select to authenticated using (sender_id = auth.uid() or recipient_id = auth.uid());
drop policy if exists "Players can view their own friendships" on public.player_friendships;
create policy "Players can view their own friendships" on public.player_friendships
  for select to authenticated using (player_low = auth.uid() or player_high = auth.uid());
drop policy if exists "Players can view their own match invites" on public.friend_match_invites;
create policy "Players can view their own match invites" on public.friend_match_invites
  for select to authenticated using (inviter_id = auth.uid() or invited_id = auth.uid());

create or replace function public.search_naija_players(p_query text)
returns table(player_id uuid, display_name text, total_xp integer, games_played integer, wins integer)
language plpgsql stable security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_query text := trim(coalesce(p_query,''));
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if char_length(v_query) < 2 then return; end if;
  return query
    select p.id,p.display_name,p.total_xp,p.games_played,p.wins
    from public.profiles p
    where p.id <> v_user and position(lower(v_query) in lower(p.display_name)) > 0
    order by p.total_xp desc,p.display_name asc limit 20;
end; $$;

create or replace function public.send_naija_friend_request(p_player_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if p_player_id is null or p_player_id = v_user then raise exception 'Choose another player'; end if;
  if not exists(select 1 from public.profiles where id=p_player_id) then raise exception 'Player not found'; end if;
  if exists(select 1 from public.player_friendships f where f.player_low=least(v_user,p_player_id) and f.player_high=greatest(v_user,p_player_id)) then raise exception 'You are already connected'; end if;
  if exists(select 1 from public.friend_requests r where r.sender_id=p_player_id and r.recipient_id=v_user and r.status='pending') then raise exception 'This player has already sent you a request'; end if;
  insert into public.friend_requests(sender_id,recipient_id,status,created_at,responded_at)
  values(v_user,p_player_id,'pending',now(),null)
  on conflict(sender_id,recipient_id) do update set status='pending',created_at=now(),responded_at=null
  returning id into v_id;
  return v_id;
end; $$;

create or replace function public.respond_naija_friend_request(p_request_id uuid,p_accept boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_request public.friend_requests%rowtype;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select * into v_request from public.friend_requests where id=p_request_id for update;
  if not found or v_request.recipient_id<>v_user or v_request.status<>'pending' then raise exception 'Friend request is unavailable'; end if;
  update public.friend_requests set status=case when p_accept then 'accepted' else 'rejected' end,responded_at=now() where id=p_request_id;
  if p_accept then
    insert into public.player_friendships(player_low,player_high)
    values(least(v_request.sender_id,v_request.recipient_id),greatest(v_request.sender_id,v_request.recipient_id))
    on conflict do nothing;
  end if;
end; $$;

create or replace function public.get_my_naija_friends()
returns table(friend_id uuid,display_name text,total_xp integer,games_played integer,wins integer)
language sql stable security definer set search_path = '' as $$
  select p.id,p.display_name,p.total_xp,p.games_played,p.wins
  from public.player_friendships f
  join public.profiles p on p.id=case when f.player_low=auth.uid() then f.player_high else f.player_low end
  where auth.uid() is not null and (f.player_low=auth.uid() or f.player_high=auth.uid())
  order by p.display_name;
$$;

create or replace function public.get_my_naija_rivalries()
returns table(friend_id uuid,display_name text,matches_played bigint,my_wins bigint,their_wins bigint,draws bigint)
language sql stable security definer set search_path = '' as $$
  select friend.id,friend.display_name,count(*)::bigint,
    count(*) filter(where mine.score>theirs.score)::bigint,
    count(*) filter(where mine.score<theirs.score)::bigint,
    count(*) filter(where mine.score=theirs.score)::bigint
  from public.player_friendships f
  join public.profiles friend on friend.id=case when f.player_low=auth.uid() then f.player_high else f.player_low end
  join public.game_room_players mine_member on mine_member.player_id=auth.uid()
  join public.game_room_players friend_member on friend_member.player_id=friend.id and friend_member.room_id=mine_member.room_id
  join public.game_rooms room on room.id=mine_member.room_id and room.status='finished'
  join public.game_match_results mine on mine.room_id=room.id and mine.player_id=auth.uid()
  join public.game_match_results theirs on theirs.room_id=room.id and theirs.player_id=friend.id
  where auth.uid() is not null and (f.player_low=auth.uid() or f.player_high=auth.uid())
  group by friend.id,friend.display_name order by count(*) desc,friend.display_name;
$$;

create or replace function public.create_naija_friend_rematch(p_friend_id uuid)
returns table(room_code text) language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_code text; v_room uuid;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if p_friend_id is null or p_friend_id=v_user then raise exception 'Choose a valid friend'; end if;
  if not exists(select 1 from public.player_friendships f where f.player_low=least(v_user,p_friend_id) and f.player_high=greatest(v_user,p_friend_id)) then raise exception 'You can only invite a connected friend'; end if;
  loop
    v_code:=upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
    exit when not exists(select 1 from public.game_rooms r where r.code=v_code);
  end loop;
  insert into public.game_rooms(code,host_id,game_slug,status,max_players) values(v_code,v_user,'who-sabi-naija','waiting',2) returning id into v_room;
  insert into public.game_room_players(room_id,player_id) values(v_room,v_user),(v_room,p_friend_id);
  insert into public.friend_match_invites(inviter_id,invited_id,room_code) values(v_user,p_friend_id,v_code);
  return query select v_code;
end; $$;

create or replace function public.get_my_naija_match_invites()
returns table(invite_id uuid,inviter_name text,room_code text,created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select i.id,p.display_name,i.room_code,i.created_at
  from public.friend_match_invites i join public.profiles p on p.id=i.inviter_id
  where auth.uid() is not null and i.invited_id=auth.uid() and i.status='pending'
  order by i.created_at desc;
$$;

create or replace function public.respond_naija_match_invite(p_invite_id uuid,p_accept boolean)
returns text language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_invite public.friend_match_invites%rowtype;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select * into v_invite from public.friend_match_invites where id=p_invite_id for update;
  if not found or v_invite.invited_id<>v_user or v_invite.status<>'pending' then raise exception 'Match invite is unavailable'; end if;
  update public.friend_match_invites set status=case when p_accept then 'accepted' else 'declined' end,responded_at=now() where id=p_invite_id;
  if p_accept then return v_invite.room_code; end if;
  delete from public.game_room_players rp using public.game_rooms r
    where rp.room_id=r.id and r.code=v_invite.room_code and rp.player_id=v_user and r.status='waiting';
  return null;
end; $$;

revoke all on function public.search_naija_players(text) from public;
revoke all on function public.send_naija_friend_request(uuid) from public;
revoke all on function public.respond_naija_friend_request(uuid,boolean) from public;
revoke all on function public.get_my_naija_friends() from public;
revoke all on function public.get_my_naija_rivalries() from public;
revoke all on function public.create_naija_friend_rematch(uuid) from public;
revoke all on function public.get_my_naija_match_invites() from public;
revoke all on function public.respond_naija_match_invite(uuid,boolean) from public;
grant execute on function public.search_naija_players(text) to authenticated;
grant execute on function public.send_naija_friend_request(uuid) to authenticated;
grant execute on function public.respond_naija_friend_request(uuid,boolean) to authenticated;
grant execute on function public.get_my_naija_friends() to authenticated;
grant execute on function public.get_my_naija_rivalries() to authenticated;
grant execute on function public.create_naija_friend_rematch(uuid) to authenticated;
grant execute on function public.get_my_naija_match_invites() to authenticated;
grant execute on function public.respond_naija_match_invite(uuid,boolean) to authenticated;

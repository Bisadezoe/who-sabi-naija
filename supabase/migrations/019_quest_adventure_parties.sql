-- Build 059: cooperative Naija Quest parties. Run after migrations 001-018.
create table if not exists public.naija_quest_parties (
  id uuid primary key default gen_random_uuid(),
  party_code text not null unique,
  leader_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'open' check (status in ('open','in_adventure','disbanded')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.naija_quest_party_members (
  party_id uuid not null references public.naija_quest_parties(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  role text not null default 'member' check (role in ('leader','member')),
  primary key (party_id,user_id),
  unique (user_id)
);
create index if not exists naija_quest_party_members_user_idx on public.naija_quest_party_members(user_id);
alter table public.naija_quest_parties enable row level security;
alter table public.naija_quest_party_members enable row level security;
drop policy if exists quest_party_member_read on public.naija_quest_party_members;
create policy quest_party_member_read on public.naija_quest_party_members for select to authenticated using (
  exists(select 1 from public.naija_quest_party_members mine where mine.party_id=party_id and mine.user_id=auth.uid())
);
drop policy if exists quest_party_party_read on public.naija_quest_parties;
create policy quest_party_party_read on public.naija_quest_parties for select to authenticated using (
  exists(select 1 from public.naija_quest_party_members mine where mine.party_id=id and mine.user_id=auth.uid())
);
revoke all on public.naija_quest_parties, public.naija_quest_party_members from anon, authenticated;
grant select on public.naija_quest_parties, public.naija_quest_party_members to authenticated;

create or replace function public.create_naija_quest_party() returns text
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_party uuid; v_code text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if exists(select 1 from public.naija_quest_party_members where user_id=v_user) then raise exception 'Leave your current party first'; end if;
 v_code:=upper(substr(encode(gen_random_bytes(5),'hex'),1,8));
 insert into public.naija_quest_parties(party_code,leader_id) values(v_code,v_user) returning id into v_party;
 insert into public.naija_quest_party_members(party_id,user_id,role) values(v_party,v_user,'leader');
 return v_code;
end; $$;

create or replace function public.join_naija_quest_party(p_party_code text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_party public.naija_quest_parties%rowtype; v_count integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if exists(select 1 from public.naija_quest_party_members where user_id=v_user) then raise exception 'You are already in a party'; end if;
 select * into v_party from public.naija_quest_parties where party_code=upper(trim(p_party_code)) and status='open' for update;
 if not found then raise exception 'Party not found or no longer accepting players'; end if;
 select count(*) into v_count from public.naija_quest_party_members where party_id=v_party.id;
 if v_count>=4 then raise exception 'This party is full'; end if;
 insert into public.naija_quest_party_members(party_id,user_id,role) values(v_party.id,v_user,'member');
 return jsonb_build_object('status','joined','party_code',v_party.party_code,'members',v_count+1);
end; $$;

create or replace function public.leave_naija_quest_party() returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_party public.naija_quest_parties%rowtype; v_next uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select p.* into v_party from public.naija_quest_parties p join public.naija_quest_party_members m on m.party_id=p.id where m.user_id=v_user for update of p;
 if not found then raise exception 'You are not in a party'; end if;
 delete from public.naija_quest_party_members where party_id=v_party.id and user_id=v_user;
 if v_party.leader_id=v_user then
   select user_id into v_next from public.naija_quest_party_members where party_id=v_party.id order by joined_at limit 1;
   if v_next is null then update public.naija_quest_parties set status='disbanded',updated_at=now() where id=v_party.id;
   else update public.naija_quest_parties set leader_id=v_next,updated_at=now() where id=v_party.id; update public.naija_quest_party_members set role=case when user_id=v_next then 'leader' else 'member' end where party_id=v_party.id; end if;
 end if;
 return jsonb_build_object('status','left');
end; $$;
revoke all on function public.create_naija_quest_party(),public.join_naija_quest_party(text),public.leave_naija_quest_party() from public,anon;
grant execute on function public.create_naija_quest_party(),public.join_naija_quest_party(text),public.leave_naija_quest_party() to authenticated;

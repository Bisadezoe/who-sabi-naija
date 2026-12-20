-- Build 066: weekly guild missions and time-boxed clan wars.
create table if not exists public.naija_quest_guild_weekly_progress (
 guild_id uuid not null references public.naija_quest_guilds(id) on delete cascade,
 week_start date not null,
 xp_earned bigint not null default 0 check (xp_earned >= 0),
 updated_at timestamptz not null default now(),
 primary key (guild_id,week_start)
);
create table if not exists public.naija_quest_guild_wars (
 id uuid primary key default gen_random_uuid(),
 challenger_guild_id uuid not null references public.naija_quest_guilds(id) on delete cascade,
 opponent_guild_id uuid not null references public.naija_quest_guilds(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','active','completed','declined','expired')),
 starts_at timestamptz,
 ends_at timestamptz,
 challenger_xp bigint not null default 0,
 opponent_xp bigint not null default 0,
 created_at timestamptz not null default now(),
 check(challenger_guild_id <> opponent_guild_id)
);
create index if not exists naija_quest_guild_wars_status_idx on public.naija_quest_guild_wars(status,created_at desc);
alter table public.naija_quest_guild_weekly_progress enable row level security;
alter table public.naija_quest_guild_wars enable row level security;
drop policy if exists quest_guild_weekly_read on public.naija_quest_guild_weekly_progress;
create policy quest_guild_weekly_read on public.naija_quest_guild_weekly_progress for select to authenticated using (true);
drop policy if exists quest_guild_wars_read on public.naija_quest_guild_wars;
create policy quest_guild_wars_read on public.naija_quest_guild_wars for select to authenticated using (true);
revoke all on public.naija_quest_guild_weekly_progress,public.naija_quest_guild_wars from anon,authenticated;
grant select on public.naija_quest_guild_weekly_progress,public.naija_quest_guild_wars to authenticated;

-- Credit only XP actually added to profiles.total_xp while the player belongs to a guild.
create or replace function public.track_naija_quest_guild_xp()
returns trigger language plpgsql security definer set search_path='' as $$
declare v_delta bigint; v_guild uuid; v_week date;
begin
 v_delta:=greatest(0,coalesce(new.total_xp,0)-coalesce(old.total_xp,0));
 if v_delta=0 then return new; end if;
 select guild_id into v_guild from public.naija_quest_guild_members where user_id=new.id;
 if v_guild is null then return new; end if;
 v_week:=date_trunc('week',now())::date;
 insert into public.naija_quest_guild_weekly_progress(guild_id,week_start,xp_earned,updated_at)
 values(v_guild,v_week,v_delta,now())
 on conflict(guild_id,week_start) do update set xp_earned=public.naija_quest_guild_weekly_progress.xp_earned+excluded.xp_earned,updated_at=now();
 update public.naija_quest_guild_wars set challenger_xp=challenger_xp+v_delta
 where status='active' and now() between starts_at and ends_at and challenger_guild_id=v_guild;
 update public.naija_quest_guild_wars set opponent_xp=opponent_xp+v_delta
 where status='active' and now() between starts_at and ends_at and opponent_guild_id=v_guild;
 return new;
end; $$;
drop trigger if exists naija_quest_guild_xp_tracker on public.profiles;
create trigger naija_quest_guild_xp_tracker after update of total_xp on public.profiles
for each row execute function public.track_naija_quest_guild_xp();

create or replace function public.create_naija_quest_guild_war(p_opponent_guild uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_mine uuid; v_id uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select guild_id into v_mine from public.naija_quest_guild_members where user_id=v_user and role in ('leader','officer');
 if v_mine is null then raise exception 'Only guild leaders and officers can issue clan challenges'; end if;
 if v_mine=p_opponent_guild then raise exception 'You cannot challenge your own guild'; end if;
 if not exists(select 1 from public.naija_quest_guilds where id=p_opponent_guild) then raise exception 'Opponent guild not found'; end if;
 if exists(select 1 from public.naija_quest_guild_wars where status in ('pending','active') and (challenger_guild_id in (v_mine,p_opponent_guild) or opponent_guild_id in (v_mine,p_opponent_guild))) then raise exception 'One of these guilds already has an open challenge'; end if;
 insert into public.naija_quest_guild_wars(challenger_guild_id,opponent_guild_id) values(v_mine,p_opponent_guild) returning id into v_id;
 return v_id;
end; $$;
create or replace function public.respond_naija_quest_guild_war(p_war_id uuid,p_accept boolean)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_guild uuid; v_war public.naija_quest_guild_wars%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select guild_id into v_guild from public.naija_quest_guild_members where user_id=v_user and role in ('leader','officer');
 if v_guild is null then raise exception 'Only guild leaders and officers can respond'; end if;
 select * into v_war from public.naija_quest_guild_wars where id=p_war_id for update;
 if not found or v_war.opponent_guild_id<>v_guild or v_war.status<>'pending' then raise exception 'Challenge is unavailable'; end if;
 if p_accept then update public.naija_quest_guild_wars set status='active',starts_at=now(),ends_at=now()+interval '7 days' where id=p_war_id;
 else update public.naija_quest_guild_wars set status='declined' where id=p_war_id; end if;
end; $$;
create or replace function public.finalize_naija_quest_guild_wars()
returns integer language plpgsql security definer set search_path='' as $$
declare v_count integer;
begin
 update public.naija_quest_guild_wars set status='completed' where status='active' and ends_at<=now();
 get diagnostics v_count=row_count;
 update public.naija_quest_guild_wars set status='expired' where status='pending' and created_at<now()-interval '7 days';
 return v_count;
end; $$;
revoke all on function public.track_naija_quest_guild_xp(),public.create_naija_quest_guild_war(uuid),public.respond_naija_quest_guild_war(uuid,boolean),public.finalize_naija_quest_guild_wars() from public,anon,authenticated;
grant execute on function public.create_naija_quest_guild_war(uuid),public.respond_naija_quest_guild_war(uuid,boolean) to authenticated;

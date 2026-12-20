-- Build 065: player guilds, membership, invitations and XP-based clan rankings.
create table if not exists public.naija_quest_guilds (
 id uuid primary key default gen_random_uuid(),
 name text not null check (char_length(name) between 3 and 32),
 tag text not null unique check (tag ~ '^[A-Z0-9]{2,5}$'),
 invite_code text not null unique,
 leader_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
create table if not exists public.naija_quest_guild_members (
 guild_id uuid not null references public.naija_quest_guilds(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null default 'member' check (role in ('leader','officer','member')),
 joined_at timestamptz not null default now(),
 primary key (guild_id,user_id),
 unique(user_id)
);
create index if not exists naija_quest_guild_members_guild_idx on public.naija_quest_guild_members(guild_id,joined_at);
alter table public.naija_quest_guilds enable row level security;
alter table public.naija_quest_guild_members enable row level security;
drop policy if exists quest_guilds_authenticated_read on public.naija_quest_guilds;
create policy quest_guilds_authenticated_read on public.naija_quest_guilds for select to authenticated using (true);
drop policy if exists quest_guild_members_authenticated_read on public.naija_quest_guild_members;
create policy quest_guild_members_authenticated_read on public.naija_quest_guild_members for select to authenticated using (true);
revoke all on public.naija_quest_guilds, public.naija_quest_guild_members from anon, authenticated;
grant select on public.naija_quest_guilds, public.naija_quest_guild_members to authenticated;

create or replace function public.create_naija_quest_guild(p_name text,p_tag text)
returns text language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_name text:=btrim(p_name); v_tag text:=upper(btrim(p_tag)); v_code text; v_guild uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if exists(select 1 from public.naija_quest_guild_members where user_id=v_user) then raise exception 'Leave your current guild before creating another'; end if;
 if char_length(v_name) not between 3 and 32 then raise exception 'Guild name must be 3–32 characters'; end if;
 if v_tag !~ '^[A-Z0-9]{2,5}$' then raise exception 'Guild tag must contain 2–5 letters or numbers'; end if;
 v_code:=upper(substr(md5(gen_random_uuid()::text),1,8));
 insert into public.naija_quest_guilds(name,tag,invite_code,leader_id) values(v_name,v_tag,v_code,v_user) returning id into v_guild;
 insert into public.naija_quest_guild_members(guild_id,user_id,role) values(v_guild,v_user,'leader');
 return v_code;
end; $$;

create or replace function public.join_naija_quest_guild(p_invite_code text)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_guild public.naija_quest_guilds%rowtype; v_count integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if exists(select 1 from public.naija_quest_guild_members where user_id=v_user) then raise exception 'You already belong to a guild'; end if;
 select * into v_guild from public.naija_quest_guilds where invite_code=upper(btrim(p_invite_code));
 if not found then raise exception 'Guild invite code not found'; end if;
 select count(*) into v_count from public.naija_quest_guild_members where guild_id=v_guild.id;
 if v_count>=50 then raise exception 'This guild has reached its 50-player limit'; end if;
 insert into public.naija_quest_guild_members(guild_id,user_id,role) values(v_guild.id,v_user,'member');
 return v_guild.id;
end; $$;

create or replace function public.leave_naija_quest_guild()
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_role text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select role into v_role from public.naija_quest_guild_members where user_id=v_user for update;
 if not found then raise exception 'You are not in a guild'; end if;
 if v_role='leader' then raise exception 'Guild leaders must transfer leadership or disband the guild before leaving'; end if;
 delete from public.naija_quest_guild_members where user_id=v_user;
end; $$;

create or replace function public.disband_naija_quest_guild()
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_guild uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select guild_id into v_guild from public.naija_quest_guild_members where user_id=v_user and role='leader' for update;
 if not found then raise exception 'Only the guild leader can disband this guild'; end if;
 delete from public.naija_quest_guilds where id=v_guild and leader_id=v_user;
end; $$;
revoke all on function public.create_naija_quest_guild(text,text),public.join_naija_quest_guild(text),public.leave_naija_quest_guild(),public.disband_naija_quest_guild() from public,anon;
grant execute on function public.create_naija_quest_guild(text,text),public.join_naija_quest_guild(text),public.leave_naija_quest_guild(),public.disband_naija_quest_guild() to authenticated;

-- Build 060: party-wide cooperative boss battles. Run after migrations 001-019.
create table if not exists public.naija_quest_coop_battles (
 id uuid primary key default gen_random_uuid(), party_id uuid not null references public.naija_quest_parties(id) on delete cascade,
 boss_key text not null, boss_name text not null, boss_max_hp integer not null check(boss_max_hp>0), boss_hp integer not null,
 boss_attack integer not null, reward_xp integer not null, status text not null default 'active' check(status in ('active','won','lost')),
 round_no integer not null default 1, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create unique index if not exists naija_quest_one_active_coop_battle on public.naija_quest_coop_battles(party_id) where status='active';
create table if not exists public.naija_quest_coop_members (
 battle_id uuid not null references public.naija_quest_coop_battles(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null check(role in ('tank','striker','support')),
 hp integer not null default 100, max_hp integer not null default 100,
 reward_claimed boolean not null default false,
 primary key(battle_id,user_id)
);
create table if not exists public.naija_quest_coop_turns (
 battle_id uuid not null references public.naija_quest_coop_battles(id) on delete cascade,
 round_no integer not null, user_id uuid not null references auth.users(id) on delete cascade,
 action text not null check(action in ('strike','special','guard','support')),
 damage integer not null default 0, created_at timestamptz not null default now(),
 primary key(battle_id,round_no,user_id)
);
alter table public.naija_quest_coop_battles enable row level security;
alter table public.naija_quest_coop_members enable row level security;
alter table public.naija_quest_coop_turns enable row level security;

create or replace function public.is_naija_quest_party_member(p_party_id uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.naija_quest_party_members m where m.party_id=p_party_id and m.user_id=auth.uid());
$$;
revoke all on function public.is_naija_quest_party_member(uuid) from public,anon;
grant execute on function public.is_naija_quest_party_member(uuid) to authenticated;
drop policy if exists quest_coop_battle_read on public.naija_quest_coop_battles;
create policy quest_coop_battle_read on public.naija_quest_coop_battles for select to authenticated using(public.is_naija_quest_party_member(party_id));
drop policy if exists quest_coop_member_read on public.naija_quest_coop_members;
create policy quest_coop_member_read on public.naija_quest_coop_members for select to authenticated using(exists(select 1 from public.naija_quest_coop_battles b where b.id=battle_id and public.is_naija_quest_party_member(b.party_id)));
drop policy if exists quest_coop_turn_read on public.naija_quest_coop_turns;
create policy quest_coop_turn_read on public.naija_quest_coop_turns for select to authenticated using(exists(select 1 from public.naija_quest_coop_battles b where b.id=battle_id and public.is_naija_quest_party_member(b.party_id)));
revoke all on public.naija_quest_coop_battles,public.naija_quest_coop_members,public.naija_quest_coop_turns from anon,authenticated;
grant select on public.naija_quest_coop_battles,public.naija_quest_coop_members,public.naija_quest_coop_turns to authenticated;

create or replace function public.start_naija_quest_coop_battle(p_boss_key text) returns uuid
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_party public.naija_quest_parties%rowtype; v_id uuid; v_hp integer; v_attack integer; v_reward integer; v_name text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select p.* into v_party from public.naija_quest_parties p join public.naija_quest_party_members m on m.party_id=p.id where m.user_id=v_user for update of p;
 if not found then raise exception 'Join an adventure party first'; end if;
 if v_party.leader_id<>v_user then raise exception 'Only the party leader can start a boss battle'; end if;
 if v_party.status='disbanded' then raise exception 'This party is no longer active'; end if;
 if p_boss_key='ijebu_ancient' then v_name:='The Ijebu Ancient';v_hp:=420;v_attack:=12;v_reward:=240;
 elsif p_boss_key='aso_guardian' then v_name:='Aso Rock Guardian';v_hp:=600;v_attack:=16;v_reward:=360;
 elsif p_boss_key='river_titan' then v_name:='The River Titan';v_hp:=800;v_attack:=20;v_reward:=500;
 else raise exception 'Unknown boss encounter'; end if;
 if (select count(*) from public.naija_quest_party_members where party_id=v_party.id)<2 then raise exception 'At least two adventurers are required'; end if;
 insert into public.naija_quest_coop_battles(party_id,boss_key,boss_name,boss_max_hp,boss_hp,boss_attack,reward_xp)
 values(v_party.id,p_boss_key,v_name,v_hp,v_hp,v_attack,v_reward) returning id into v_id;
 insert into public.naija_quest_coop_members(battle_id,user_id,role)
 select v_id,user_id,case when role='leader' then 'tank' else 'striker' end from public.naija_quest_party_members where party_id=v_party.id;
 update public.naija_quest_parties set status='in_adventure',updated_at=now() where id=v_party.id;
 return v_id;
end; $$;

create or replace function public.play_naija_quest_coop_turn(p_action text,p_role text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_b public.naija_quest_coop_battles%rowtype; v_m public.naija_quest_coop_members%rowtype; v_damage integer:=0; v_hit integer:=0; v_alive integer; v_acted integer; v_xp integer:=0; v_status text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select b.* into v_b from public.naija_quest_coop_battles b join public.naija_quest_coop_members m on m.battle_id=b.id where m.user_id=v_user and b.status='active' order by b.created_at desc limit 1 for update of b;
 if not found then raise exception 'No active cooperative boss battle'; end if;
 select * into v_m from public.naija_quest_coop_members where battle_id=v_b.id and user_id=v_user for update;
 if v_m.hp<=0 then raise exception 'Your adventurer is down'; end if;
 if exists(select 1 from public.naija_quest_coop_turns where battle_id=v_b.id and round_no=v_b.round_no and user_id=v_user) then raise exception 'You have already taken your turn this round'; end if;
 if p_action='strike' then v_damage:=30;
 elsif p_action='special' then v_damage:=55;
 elsif p_action='guard' then v_damage:=8;
 elsif p_action='support' then v_damage:=0;
 else raise exception 'Unknown team action'; end if;
 if p_action='support' then
   update public.naija_quest_coop_members set hp=least(max_hp,hp+25) where battle_id=v_b.id and user_id=v_user;
   update public.naija_quest_coop_members set hp=least(max_hp,hp+12) where battle_id=v_b.id and user_id<>v_user and hp>0;
 end if;
 update public.naija_quest_coop_battles set boss_hp=greatest(0,boss_hp-v_damage),updated_at=now() where id=v_b.id;
 insert into public.naija_quest_coop_turns(battle_id,round_no,user_id,action,damage) values(v_b.id,v_b.round_no,v_user,p_action,v_damage);
 select boss_hp into v_b.boss_hp from public.naija_quest_coop_battles where id=v_b.id;
 if v_b.boss_hp=0 then
   update public.naija_quest_coop_battles set status='won',updated_at=now() where id=v_b.id;
   update public.profiles p set total_xp=coalesce(p.total_xp,0)+v_b.reward_xp from public.naija_quest_coop_members m where m.battle_id=v_b.id and m.user_id=p.id and m.hp>0;
   update public.naija_quest_coop_members set reward_claimed=true where battle_id=v_b.id and hp>0;
   v_status:='won'; v_xp:=v_b.reward_xp;
   update public.naija_quest_parties set status='open',updated_at=now() where id=v_b.party_id;
 else
   if p_action<>'guard' then v_hit:=v_b.boss_attack; end if;
   update public.naija_quest_coop_members set hp=greatest(0,hp-v_hit) where battle_id=v_b.id and user_id=v_user;
   select count(*) into v_alive from public.naija_quest_coop_members where battle_id=v_b.id and hp>0;
   select count(*) into v_acted from public.naija_quest_coop_turns where battle_id=v_b.id and round_no=v_b.round_no;
   if v_alive=0 then update public.naija_quest_coop_battles set status='lost',updated_at=now() where id=v_b.id; update public.naija_quest_parties set status='open',updated_at=now() where id=v_b.party_id; v_status:='lost';
   else
     if v_acted >= (select count(*) from public.naija_quest_coop_members where battle_id=v_b.id and hp>0) then update public.naija_quest_coop_battles set round_no=round_no+1,updated_at=now() where id=v_b.id; end if;
     v_status:='active';
   end if;
 end if;
 return jsonb_build_object('status',v_status,'damage_dealt',v_damage,'damage_received',v_hit,'xp_awarded',v_xp,'boss_hp',v_b.boss_hp);
end; $$;
revoke all on function public.start_naija_quest_coop_battle(text),public.play_naija_quest_coop_turn(text,text) from public,anon;
grant execute on function public.start_naija_quest_coop_battle(text),public.play_naija_quest_coop_turn(text,text) to authenticated;

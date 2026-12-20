-- Build 056: server-authoritative turn-based quest combat. Run after 001-015.
create table if not exists public.naija_quest_enemies (
 enemy_key text primary key, name text not null, title text not null, chapter_order integer not null,
 max_hp integer not null check(max_hp>0), attack_power integer not null check(attack_power>0), reward_xp integer not null check(reward_xp>=0), description text not null
);
insert into public.naija_quest_enemies values
 ('lagos_raider','Creekside Raider','Lagos Encounter',1,70,12,80,'A quick-footed raider blocks the old waterfront route.'),
 ('osun_guardian','Grove Guardian','Osogbo Encounter',2,100,15,120,'A guardian tests whether you can defend the sacred grove.'),
 ('kano_champion','Arena Champion','Kano Encounter',3,135,18,180,'A formidable champion challenges your skill and resolve.')
on conflict(enemy_key) do nothing;
create table if not exists public.player_quest_battles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 enemy_key text not null references public.naija_quest_enemies(enemy_key),
 player_hp integer not null, player_max_hp integer not null, energy integer not null,
 enemy_hp integer not null, status text not null check(status in ('active','won','lost','retreated')),
 xp_awarded integer not null default 0, updated_at timestamptz not null default now()
);
alter table public.naija_quest_enemies enable row level security;
alter table public.player_quest_battles enable row level security;
drop policy if exists quest_enemies_read on public.naija_quest_enemies;
create policy quest_enemies_read on public.naija_quest_enemies for select to authenticated using(true);
drop policy if exists quest_battle_own_read on public.player_quest_battles;
create policy quest_battle_own_read on public.player_quest_battles for select to authenticated using(user_id=auth.uid());
revoke all on public.naija_quest_enemies,public.player_quest_battles from anon,authenticated;
grant select on public.naija_quest_enemies,public.player_quest_battles to authenticated;
create or replace function public.start_naija_quest_battle(p_enemy_key text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_enemy public.naija_quest_enemies%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_enemy from public.naija_quest_enemies where enemy_key=p_enemy_key;
 if not found then raise exception 'Enemy not found'; end if;
 if not exists(select 1 from public.player_quest_character where user_id=v_user) then raise exception 'Choose an adventurer first'; end if;
 if not exists(select 1 from public.player_quest_progress p join public.naija_quest_missions m on m.mission_key=p.mission_key where p.user_id=v_user and m.chapter_order=v_enemy.chapter_order) then raise exception 'Clear the chapter challenge before entering this battle'; end if;
 insert into public.player_quest_battles(user_id,enemy_key,player_hp,player_max_hp,energy,enemy_hp,status,xp_awarded)
 values(v_user,p_enemy_key,100,100,3,v_enemy.max_hp,'active',0)
 on conflict(user_id) do update set enemy_key=excluded.enemy_key,player_hp=100,player_max_hp=100,energy=3,enemy_hp=excluded.enemy_hp,status='active',xp_awarded=0,updated_at=now();
 return jsonb_build_object('status','active','player_hp',100,'enemy_hp',v_enemy.max_hp,'energy',3);
end; $$;
create or replace function public.play_naija_quest_turn(p_action text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_b public.player_quest_battles%rowtype; v_e public.naija_quest_enemies%rowtype; v_damage integer; v_enemy_damage integer:=0; v_xp integer:=0; v_heal integer:=0;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_b from public.player_quest_battles where user_id=v_user for update;
 if not found or v_b.status<>'active' then raise exception 'No active battle'; end if;
 select * into v_e from public.naija_quest_enemies where enemy_key=v_b.enemy_key;
 if p_action='retreat' then update public.player_quest_battles set status='retreated',updated_at=now() where user_id=v_user; return jsonb_build_object('status','retreated','player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',0); end if;
 if p_action='strike' then v_damage:=18;
 elsif p_action='special' then if v_b.energy<2 then raise exception 'Not enough energy for a special ability'; end if; v_damage:=38; v_b.energy:=v_b.energy-2;
 elsif p_action='recover' then if v_b.energy<1 then raise exception 'Not enough energy to recover'; end if; v_b.energy:=v_b.energy-1; v_heal:=25;
 else raise exception 'Unknown combat action'; end if;
 if p_action in ('strike','special') then v_b.enemy_hp:=greatest(0,v_b.enemy_hp-v_damage); end if;
 if v_b.enemy_hp=0 then v_b.status:='won'; v_xp:=v_e.reward_xp;
 else
  v_enemy_damage:=v_e.attack_power; if p_action='recover' then v_enemy_damage:=greatest(1,v_enemy_damage-5); end if;
  v_b.player_hp:=least(v_b.player_max_hp,v_b.player_hp+v_heal)-v_enemy_damage;
  if v_b.player_hp<=0 then v_b.player_hp:=0; v_b.status:='lost'; end if;
 end if;
 update public.player_quest_battles set player_hp=v_b.player_hp,energy=v_b.energy,enemy_hp=v_b.enemy_hp,status=v_b.status,xp_awarded=v_xp,updated_at=now() where user_id=v_user;
 if v_xp>0 then update public.profiles set total_xp=coalesce(total_xp,0)+v_xp where id=v_user; end if;
 return jsonb_build_object('status',v_b.status,'player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',v_xp,'damage_dealt',case when p_action='strike' then 18 when p_action='special' then 38 else 0 end,'damage_received',v_enemy_damage);
end; $$;
revoke all on function public.start_naija_quest_battle(text),public.play_naija_quest_turn(text) from public,anon;
grant execute on function public.start_naija_quest_battle(text),public.play_naija_quest_turn(text) to authenticated;

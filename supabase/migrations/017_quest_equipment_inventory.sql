-- Build 057: secure RPG equipment, inventory and combat stat bonuses. Run after 001-016.
create table if not exists public.naija_quest_equipment (
 item_key text primary key, name text not null, slot text not null check(slot in ('weapon','armor','charm','consumable')),
 rarity text not null check(rarity in ('common','rare','epic','legendary')), description text not null,
 attack_bonus integer not null default 0 check(attack_bonus>=0), defense_bonus integer not null default 0 check(defense_bonus>=0), heal_amount integer not null default 0 check(heal_amount>=0)
);
insert into public.naija_quest_equipment(item_key,name,slot,rarity,description,attack_bonus,defense_bonus,heal_amount) values
('bronze_cutlass','Bronze Cutlass','weapon','common','A dependable blade forged for a new adventurer.',4,0,0),
('woven_guard','Woven Guard','armor','common','Layered protective weave inspired by traditional craft.',0,3,0),
('river_charm','River Charm','charm','rare','A keepsake said to steady the spirit.',2,2,0),
('herbal_tonic','Herbal Tonic','consumable','common','Restores 35 health during an encounter.',0,0,35),
('ivory_edge','Ivory Edge','weapon','epic','A finely balanced weapon earned by proven champions.',10,0,0),
('royal_mail','Royal Mail','armor','epic','Reinforced armour bearing an old royal motif.',0,7,0)
on conflict(item_key) do nothing;
create table if not exists public.player_quest_inventory(
 user_id uuid not null references auth.users(id) on delete cascade,
 item_key text not null references public.naija_quest_equipment(item_key), quantity integer not null default 1 check(quantity>=0), acquired_at timestamptz not null default now(),
 primary key(user_id,item_key)
);
create table if not exists public.player_quest_equipment_slots(
 user_id uuid not null references auth.users(id) on delete cascade,
 slot text not null check(slot in ('weapon','armor','charm')),
 item_key text not null references public.naija_quest_equipment(item_key), equipped_at timestamptz not null default now(),
 primary key(user_id,slot), unique(user_id,item_key)
);
alter table public.naija_quest_equipment enable row level security;
alter table public.player_quest_inventory enable row level security;
alter table public.player_quest_equipment_slots enable row level security;
drop policy if exists quest_equipment_catalog_read on public.naija_quest_equipment;
create policy quest_equipment_catalog_read on public.naija_quest_equipment for select to authenticated using(true);
drop policy if exists quest_inventory_own_read on public.player_quest_inventory;
create policy quest_inventory_own_read on public.player_quest_inventory for select to authenticated using(user_id=auth.uid());
drop policy if exists quest_equipped_own_read on public.player_quest_equipment_slots;
create policy quest_equipped_own_read on public.player_quest_equipment_slots for select to authenticated using(user_id=auth.uid());
revoke all on public.naija_quest_equipment,public.player_quest_inventory,public.player_quest_equipment_slots from anon,authenticated;
grant select on public.naija_quest_equipment,public.player_quest_inventory,public.player_quest_equipment_slots to authenticated;
create or replace function public.claim_naija_quest_starter_kit() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid();
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if exists(select 1 from public.player_quest_inventory where user_id=v_user) then return jsonb_build_object('status','already_claimed'); end if;
 insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_user,'bronze_cutlass',1),(v_user,'woven_guard',1),(v_user,'herbal_tonic',2);
 insert into public.player_quest_equipment_slots(user_id,slot,item_key) values(v_user,'weapon','bronze_cutlass'),(v_user,'armor','woven_guard');
 return jsonb_build_object('status','claimed');
end; $$;
create or replace function public.equip_naija_quest_item(p_item_key text) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_item public.naija_quest_equipment%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select e.* into v_item from public.naija_quest_equipment e join public.player_quest_inventory i on i.item_key=e.item_key and i.user_id=v_user and i.quantity>0 where e.item_key=p_item_key;
 if not found then raise exception 'You do not own this item'; end if;
 if v_item.slot='consumable' then raise exception 'Consumables are used in battle, not equipped'; end if;
 insert into public.player_quest_equipment_slots(user_id,slot,item_key) values(v_user,v_item.slot,p_item_key) on conflict(user_id,slot) do update set item_key=excluded.item_key,equipped_at=now();
 return jsonb_build_object('status','equipped','slot',v_item.slot,'item',v_item.name);
end; $$;
create or replace function public.use_naija_quest_potion() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_b public.player_quest_battles%rowtype; v_qty integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_b from public.player_quest_battles where user_id=v_user for update;
 if not found or v_b.status<>'active' then raise exception 'You need an active battle to use a healing item'; end if;
 select quantity into v_qty from public.player_quest_inventory where user_id=v_user and item_key='herbal_tonic' for update;
 if coalesce(v_qty,0)<1 then raise exception 'No Herbal Tonic available'; end if;
 update public.player_quest_inventory set quantity=quantity-1 where user_id=v_user and item_key='herbal_tonic';
 update public.player_quest_battles set player_hp=least(player_max_hp,player_hp+35),updated_at=now() where user_id=v_user;
 return jsonb_build_object('status','used','healed',least(35,v_b.player_max_hp-v_b.player_hp),'player_hp',least(v_b.player_max_hp,v_b.player_hp+35));
end; $$;
-- Combat damage now incorporates equipped attack and defence bonuses.
create or replace function public.play_naija_quest_turn(p_action text) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_b public.player_quest_battles%rowtype; v_e public.naija_quest_enemies%rowtype; v_damage integer; v_enemy_damage integer:=0; v_xp integer:=0; v_heal integer:=0; v_attack integer:=0; v_defense integer:=0;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_b from public.player_quest_battles where user_id=v_user for update;
 if not found or v_b.status<>'active' then raise exception 'No active battle'; end if;
 select * into v_e from public.naija_quest_enemies where enemy_key=v_b.enemy_key;
 select coalesce(sum(e.attack_bonus),0),coalesce(sum(e.defense_bonus),0) into v_attack,v_defense from public.player_quest_equipment_slots s join public.naija_quest_equipment e on e.item_key=s.item_key where s.user_id=v_user;
 if p_action='retreat' then update public.player_quest_battles set status='retreated',updated_at=now() where user_id=v_user; return jsonb_build_object('status','retreated','player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',0); end if;
 if p_action='strike' then v_damage:=18+v_attack;
 elsif p_action='special' then if v_b.energy<2 then raise exception 'Not enough energy for a special ability'; end if; v_damage:=38+v_attack; v_b.energy:=v_b.energy-2;
 elsif p_action='recover' then if v_b.energy<1 then raise exception 'Not enough energy to recover'; end if; v_b.energy:=v_b.energy-1; v_heal:=25;
 else raise exception 'Unknown combat action'; end if;
 if p_action in ('strike','special') then v_b.enemy_hp:=greatest(0,v_b.enemy_hp-v_damage); end if;
 if v_b.enemy_hp=0 then v_b.status:='won'; v_xp:=v_e.reward_xp;
 else
  v_enemy_damage:=greatest(1,v_e.attack_power-v_defense); if p_action='recover' then v_enemy_damage:=greatest(1,v_enemy_damage-5); end if;
  v_b.player_hp:=least(v_b.player_max_hp,v_b.player_hp+v_heal)-v_enemy_damage;
  if v_b.player_hp<=0 then v_b.player_hp:=0; v_b.status:='lost'; end if;
 end if;
 update public.player_quest_battles set player_hp=v_b.player_hp,energy=v_b.energy,enemy_hp=v_b.enemy_hp,status=v_b.status,xp_awarded=v_xp,updated_at=now() where user_id=v_user;
 if v_xp>0 then update public.profiles set total_xp=coalesce(total_xp,0)+v_xp where id=v_user; end if;
 return jsonb_build_object('status',v_b.status,'player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',v_xp,'damage_dealt',case when p_action='strike' then 18+v_attack when p_action='special' then 38+v_attack else 0 end,'damage_received',v_enemy_damage,'attack_bonus',v_attack,'defense_bonus',v_defense);
end; $$;
revoke all on function public.claim_naija_quest_starter_kit(),public.equip_naija_quest_item(text),public.use_naija_quest_potion(),public.play_naija_quest_turn(text) from public,anon;
grant execute on function public.claim_naija_quest_starter_kit(),public.equip_naija_quest_item(text),public.use_naija_quest_potion(),public.play_naija_quest_turn(text) to authenticated;

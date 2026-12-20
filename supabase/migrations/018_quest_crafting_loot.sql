-- Build 058: resource gathering, secure crafting and battle loot. Run after 001-017.
create table if not exists public.naija_quest_materials(material_key text primary key,name text not null,description text not null);
insert into public.naija_quest_materials values
 ('iron_shard','Iron Shard','A useful fragment recovered from old tools.'),('hardwood','Hardwood','Dense timber gathered from fallen branches.'),('spirit_leaf','Spirit Leaf','A rare leaf used in restorative craft.'),('river_stone','River Stone','A smooth stone carrying the memory of the river.') on conflict do nothing;
create table if not exists public.player_quest_materials(user_id uuid not null references auth.users(id) on delete cascade,material_key text not null references public.naija_quest_materials(material_key),quantity integer not null default 0 check(quantity>=0),primary key(user_id,material_key));
create table if not exists public.naija_quest_recipes(recipe_key text primary key,name text not null,description text not null,result_item text not null references public.naija_quest_equipment(item_key),iron_shard integer not null default 0,hardwood integer not null default 0,spirit_leaf integer not null default 0,river_stone integer not null default 0);
insert into public.naija_quest_recipes values
 ('river_charm_recipe','River Charm','Craft a balanced charm for attack and defence.','river_charm',2,0,0,2),
 ('ivory_edge_recipe','Ivory Edge','Forge a powerful champion weapon.','ivory_edge',5,3,1,0),
 ('royal_mail_recipe','Royal Mail','Craft reinforced protective armour.','royal_mail',3,5,0,2),
 ('herbal_tonic_recipe','Herbal Tonic','Brew a restorative battle tonic.','herbal_tonic',0,0,2,1) on conflict do nothing;
alter table public.naija_quest_materials enable row level security; alter table public.player_quest_materials enable row level security; alter table public.naija_quest_recipes enable row level security;
drop policy if exists quest_material_catalog_read on public.naija_quest_materials; create policy quest_material_catalog_read on public.naija_quest_materials for select to authenticated using(true);
drop policy if exists quest_recipe_catalog_read on public.naija_quest_recipes; create policy quest_recipe_catalog_read on public.naija_quest_recipes for select to authenticated using(true);
drop policy if exists quest_player_materials_read on public.player_quest_materials; create policy quest_player_materials_read on public.player_quest_materials for select to authenticated using(user_id=auth.uid());
revoke all on public.naija_quest_materials,public.player_quest_materials,public.naija_quest_recipes from anon,authenticated; grant select on public.naija_quest_materials,public.player_quest_materials,public.naija_quest_recipes to authenticated;
create or replace function public.craft_naija_quest_item(p_recipe_key text) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); r public.naija_quest_recipes%rowtype; q integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into r from public.naija_quest_recipes where recipe_key=p_recipe_key; if not found then raise exception 'Recipe not found'; end if;
 insert into public.player_quest_materials(user_id,material_key,quantity) values(v_user,'iron_shard',0),(v_user,'hardwood',0),(v_user,'spirit_leaf',0),(v_user,'river_stone',0) on conflict do nothing;
 if (select quantity from public.player_quest_materials where user_id=v_user and material_key='iron_shard' for update)<r.iron_shard or
    (select quantity from public.player_quest_materials where user_id=v_user and material_key='hardwood' for update)<r.hardwood or
    (select quantity from public.player_quest_materials where user_id=v_user and material_key='spirit_leaf' for update)<r.spirit_leaf or
    (select quantity from public.player_quest_materials where user_id=v_user and material_key='river_stone' for update)<r.river_stone then raise exception 'Not enough materials'; end if;
 update public.player_quest_materials set quantity=quantity-r.iron_shard where user_id=v_user and material_key='iron_shard';
 update public.player_quest_materials set quantity=quantity-r.hardwood where user_id=v_user and material_key='hardwood';
 update public.player_quest_materials set quantity=quantity-r.spirit_leaf where user_id=v_user and material_key='spirit_leaf';
 update public.player_quest_materials set quantity=quantity-r.river_stone where user_id=v_user and material_key='river_stone';
 insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_user,r.result_item,1) on conflict(user_id,item_key) do update set quantity=public.player_quest_inventory.quantity+1;
 return jsonb_build_object('status','crafted','item_key',r.result_item,'item_name',r.name);
end; $$;
-- One-time starter resource bundle; materials are earned again from victorious battles.
create table if not exists public.player_quest_resource_starter(user_id uuid primary key references auth.users(id) on delete cascade,claimed_at timestamptz not null default now());
create or replace function public.claim_naija_quest_material_bundle() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); begin
 if v_user is null then raise exception 'Sign in required'; end if;
 insert into public.player_quest_resource_starter(user_id) values(v_user) on conflict do nothing;
 if not found then return jsonb_build_object('status','already_claimed'); end if;
 insert into public.player_quest_materials(user_id,material_key,quantity) values(v_user,'iron_shard',2),(v_user,'hardwood',2),(v_user,'spirit_leaf',1),(v_user,'river_stone',2) on conflict(user_id,material_key) do update set quantity=public.player_quest_materials.quantity+excluded.quantity;
 return jsonb_build_object('status','claimed');
end; $$;
-- Replace turn handler to award resource drops only on a newly completed victory.
create or replace function public.play_naija_quest_turn(p_action text) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_b public.player_quest_battles%rowtype; v_e public.naija_quest_enemies%rowtype; v_damage integer; v_enemy_damage integer:=0; v_xp integer:=0; v_heal integer:=0; v_attack integer:=0; v_defense integer:=0; v_drop text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_b from public.player_quest_battles where user_id=v_user for update; if not found or v_b.status<>'active' then raise exception 'No active battle'; end if;
 select * into v_e from public.naija_quest_enemies where enemy_key=v_b.enemy_key;
 select coalesce(sum(e.attack_bonus),0),coalesce(sum(e.defense_bonus),0) into v_attack,v_defense from public.player_quest_equipment_slots s join public.naija_quest_equipment e on e.item_key=s.item_key where s.user_id=v_user;
 if p_action='retreat' then update public.player_quest_battles set status='retreated',updated_at=now() where user_id=v_user; return jsonb_build_object('status','retreated','player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',0); end if;
 if p_action='strike' then v_damage:=18+v_attack; elsif p_action='special' then if v_b.energy<2 then raise exception 'Not enough energy'; end if; v_damage:=38+v_attack; v_b.energy:=v_b.energy-2; elsif p_action='recover' then if v_b.energy<1 then raise exception 'Not enough energy'; end if; v_b.energy:=v_b.energy-1; v_heal:=25; else raise exception 'Unknown combat action'; end if;
 if p_action in ('strike','special') then v_b.enemy_hp:=greatest(0,v_b.enemy_hp-v_damage); end if;
 if v_b.enemy_hp=0 then v_b.status:='won'; v_xp:=v_e.reward_xp; else v_enemy_damage:=greatest(1,v_e.attack_power-v_defense); if p_action='recover' then v_enemy_damage:=greatest(1,v_enemy_damage-5); end if; v_b.player_hp:=least(v_b.player_max_hp,v_b.player_hp+v_heal)-v_enemy_damage; if v_b.player_hp<=0 then v_b.player_hp:=0; v_b.status:='lost'; end if; end if;
 update public.player_quest_battles set player_hp=v_b.player_hp,energy=v_b.energy,enemy_hp=v_b.enemy_hp,status=v_b.status,xp_awarded=v_xp,updated_at=now() where user_id=v_user;
 if v_xp>0 then update public.profiles set total_xp=coalesce(total_xp,0)+v_xp where id=v_user;
  v_drop:=case v_e.chapter_order when 1 then 'iron_shard' when 2 then 'spirit_leaf' else 'river_stone' end;
  insert into public.player_quest_materials(user_id,material_key,quantity) values(v_user,v_drop,1), (v_user,'hardwood',1) on conflict(user_id,material_key) do update set quantity=public.player_quest_materials.quantity+1;
 end if;
 return jsonb_build_object('status',v_b.status,'player_hp',v_b.player_hp,'enemy_hp',v_b.enemy_hp,'energy',v_b.energy,'xp_awarded',v_xp,'damage_dealt',case when p_action='strike' then 18+v_attack when p_action='special' then 38+v_attack else 0 end,'damage_received',v_enemy_damage,'loot_material',case when v_xp>0 then v_drop else null end);
end; $$;
revoke all on function public.craft_naija_quest_item(text),public.claim_naija_quest_material_bundle(),public.play_naija_quest_turn(text) from public,anon; grant execute on function public.craft_naija_quest_item(text),public.claim_naija_quest_material_bundle(),public.play_naija_quest_turn(text) to authenticated;

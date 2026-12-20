-- NAIJA PLAY Build 053: server-validated Naija Quest adventure chapters.
-- Run after migrations 001-012.

create table if not exists public.naija_quest_missions (
  mission_key text primary key,
  chapter_order integer not null unique check (chapter_order between 1 and 20),
  region_name text not null,
  location_name text not null,
  title text not null,
  story text not null,
  challenge text not null,
  options jsonb not null check (jsonb_typeof(options)='array' and jsonb_array_length(options)=4),
  reward_xp integer not null check (reward_xp between 10 and 1000),
  collectible_key text not null unique,
  collectible_name text not null,
  collectible_rarity text not null check (collectible_rarity in ('COMMON','RARE','EPIC','LEGENDARY')),
  created_at timestamptz not null default now()
);

create table if not exists public.naija_quest_answers (
  mission_key text primary key references public.naija_quest_missions(mission_key) on delete cascade,
  correct_answer text not null
);

create table if not exists public.player_quest_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  mission_key text not null references public.naija_quest_missions(mission_key) on delete cascade,
  completed_at timestamptz not null default now(),
  xp_awarded integer not null,
  primary key(user_id,mission_key)
);

create table if not exists public.player_quest_collectibles (
  user_id uuid not null references auth.users(id) on delete cascade,
  collectible_key text not null references public.naija_quest_missions(collectible_key) on delete cascade,
  acquired_at timestamptz not null default now(),
  primary key(user_id,collectible_key)
);

insert into public.naija_quest_missions(mission_key,chapter_order,region_name,location_name,title,story,challenge,options,reward_xp,collectible_key,collectible_name,collectible_rarity) values
('lagos_gateway',1,'SOUTH WEST','Lagos Island','The Gateway of Commerce','The journey begins where the lagoon meets a city of trade. A market guide has left you a clue about Lagos history. Solve it to earn your first travel relic.','Which historic Lagos island district is strongly associated with the city’s early colonial-era commercial centre?','["Lagos Island","Victoria Island","Ikoyi","Epe"]'::jsonb,100,'lagos_brass_compass','Brass Lagoon Compass','COMMON'),
('osun_grove',2,'SOUTH WEST','Osogbo Sacred Grove','Whispers of the Grove','Ancient paths lead you into a sacred forest in Osun. The keepers ask you to identify the river honoured by the grove.','Which river is closely associated with the Osun-Osogbo Sacred Grove?','["Osun River","Ogun River","Niger River","Benue River"]'::jsonb,150,'osun_heritage_mask','Osun Heritage Mask','RARE'),
('kano_city',3,'NORTH WEST','Kano Ancient City','The Northern Trade Route','A caravan has reached the old city walls. Its captain asks about the historic market that helped make Kano a major trading centre.','Which famous market is a historic commercial landmark in Kano?','["Kurmi Market","Onitsha Main Market","Balogun Market","Ariaria Market"]'::jsonb,200,'kano_dyed_cloth','Kano Indigo Cloth','RARE'),
('abuja_hills',4,'NORTH CENTRAL','Abuja','The Heart of the Federation','Your route reaches the Federal Capital Territory. A ranger points to the monumental rock that overlooks the city.','What is the name of the prominent rock formation that is a major landmark in Abuja?','["Aso Rock","Zuma Rock","Olumo Rock","Shere Hills"]'::jsonb,250,'aso_rock_crest','Aso Rock Crest','EPIC'),
('cross_river_forest',5,'SOUTH SOUTH','Cross River National Park','Guardians of the Rainforest','The final trail enters a biodiversity-rich rainforest. To earn the final relic, identify the conservation area associated with the Cross River region.','Which national park is known for protecting rainforest in Cross River State?','["Cross River National Park","Kainji Lake National Park","Yankari Game Reserve","Gashaka-Gumti National Park"]'::jsonb,350,'rainforest_guardian','Rainforest Guardian Relic','LEGENDARY')
on conflict(mission_key) do nothing;

insert into public.naija_quest_answers(mission_key,correct_answer) values
('lagos_gateway','Lagos Island'),('osun_grove','Osun River'),('kano_city','Kurmi Market'),('abuja_hills','Aso Rock'),('cross_river_forest','Cross River National Park')
on conflict(mission_key) do nothing;

alter table public.naija_quest_missions enable row level security;
alter table public.naija_quest_answers enable row level security;
alter table public.player_quest_progress enable row level security;
alter table public.player_quest_collectibles enable row level security;

drop policy if exists "Authenticated users read quest missions" on public.naija_quest_missions;
create policy "Authenticated users read quest missions" on public.naija_quest_missions for select to authenticated using (true);
drop policy if exists "Players read own quest progress" on public.player_quest_progress;
create policy "Players read own quest progress" on public.player_quest_progress for select to authenticated using (user_id=auth.uid());
drop policy if exists "Players read own quest collectibles" on public.player_quest_collectibles;
create policy "Players read own quest collectibles" on public.player_quest_collectibles for select to authenticated using (user_id=auth.uid());
revoke all on public.naija_quest_missions,public.naija_quest_answers,public.player_quest_progress,public.player_quest_collectibles from anon,authenticated;
grant select on public.naija_quest_missions,public.player_quest_progress,public.player_quest_collectibles to authenticated;

create or replace function public.submit_naija_quest_answer(p_mission_key text,p_answer text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  v_user uuid:=auth.uid(); v_mission public.naija_quest_missions%rowtype; v_answer text; v_previous text; v_inserted integer;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select * into v_mission from public.naija_quest_missions where mission_key=p_mission_key;
  if not found then raise exception 'Quest mission not found'; end if;
  if exists(select 1 from public.player_quest_progress where user_id=v_user and mission_key=p_mission_key) then
    raise exception 'This chapter is already complete';
  end if;
  if v_mission.chapter_order>1 then
    select mission_key into v_previous from public.naija_quest_missions where chapter_order=v_mission.chapter_order-1;
    if not exists(select 1 from public.player_quest_progress where user_id=v_user and mission_key=v_previous) then
      raise exception 'Complete the previous chapter to unlock this one';
    end if;
  end if;
  select lower(trim(correct_answer)) into v_answer from public.naija_quest_answers where mission_key=p_mission_key;
  if lower(trim(coalesce(p_answer,''))) <> v_answer then
    return jsonb_build_object('correct',false,'message','Not quite. Study the clue and try again.');
  end if;
  insert into public.player_quest_progress(user_id,mission_key,xp_awarded) values(v_user,p_mission_key,v_mission.reward_xp) on conflict do nothing;
  get diagnostics v_inserted=row_count;
  if v_inserted=0 then raise exception 'This chapter is already complete'; end if;
  insert into public.player_quest_collectibles(user_id,collectible_key) values(v_user,v_mission.collectible_key) on conflict do nothing;
  update public.profiles set total_xp=total_xp+v_mission.reward_xp,updated_at=now() where id=v_user;
  return jsonb_build_object('correct',true,'message','Chapter complete! Your XP and collectible have been added.','xp_awarded',v_mission.reward_xp,'collectible',v_mission.collectible_name);
end; $$;
revoke all on function public.submit_naija_quest_answer(text,text) from public,anon;
grant execute on function public.submit_naija_quest_answer(text,text) to authenticated;

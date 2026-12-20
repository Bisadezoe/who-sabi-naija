-- Build 055: player characters, NPC encounters, branching choices and inventory.
-- Run after migrations 001-014.
create table if not exists public.naija_quest_characters (
 character_key text primary key, name text not null, title text not null, description text not null,
 ability_name text not null, ability_description text not null, accent text not null
);
insert into public.naija_quest_characters values
('ade','Ade','The Pathfinder','A curious Lagos-born explorer who reads routes and hidden clues.','Streetwise','A field skill for noticing details in busy places.','#55d6a5'),
('zainab','Zainab','The Lorekeeper','A travelling researcher devoted to preserving stories and heritage.','Living Archive','A field skill for connecting people, places and history.','#e8bd70'),
('tunde','Tunde','The Trailblazer','A resourceful adventurer who thrives on difficult journeys.','Endurance','A field skill for navigating demanding terrain.','#78a9ee')
on conflict(character_key) do nothing;
create table if not exists public.player_quest_character (
 user_id uuid primary key references auth.users(id) on delete cascade,
 character_key text not null references public.naija_quest_characters(character_key), selected_at timestamptz not null default now()
);
create table if not exists public.naija_quest_encounters (
 encounter_key text primary key, chapter_order integer not null, npc_name text not null,
 location_name text not null, dialogue text not null, choices jsonb not null check(jsonb_typeof(choices)='array' and jsonb_array_length(choices)=2),
 reward_item text not null
);
insert into public.naija_quest_encounters values
('lagos_guide',1,'Aunty Sade','Lagos Island','A market guide pauses beneath the old trading quarter. “A good traveller does not only collect things. What will you do when you find a story that belongs to everyone?”','[{"id":"listen","label":"Listen carefully and record her story","outcome":"Aunty Sade shares a family trading story and trusts you with a Market Story Token."},{"id":"help","label":"Help her carry supplies before asking questions","outcome":"Your kindness earns a Market Story Token and a new ally."}]'::jsonb,'Market Story Token'),
('osun_keeper',2,'Iya Aro','Osogbo Sacred Grove','A grove keeper welcomes you. “This place asks for respect. How will you approach a living heritage site?”','[{"id":"respect","label":"Follow the keeper’s guidance and protect the site","outcome":"Iya Aro recognises your respect and gives you a Grove Guardian Charm."},{"id":"learn","label":"Ask permission to learn the history first","outcome":"A thoughtful conversation earns you a Grove Guardian Charm."}]'::jsonb,'Grove Guardian Charm'),
('kano_craftsman',3,'Mallam Musa','Kano Ancient City','A textile maker shows you indigo cloth. “Knowledge grows when it is shared. What would you do with a new skill?”','[{"id":"share","label":"Share the technique with young apprentices","outcome":"The apprentices welcome you and present an Indigo Thread Bracelet."},{"id":"practice","label":"Practise patiently before teaching others","outcome":"Your dedication earns an Indigo Thread Bracelet."}]'::jsonb,'Indigo Thread Bracelet')
on conflict(encounter_key) do nothing;
create table if not exists public.player_quest_encounter_choices (
 user_id uuid not null references auth.users(id) on delete cascade,
 encounter_key text not null references public.naija_quest_encounters(encounter_key), choice_id text not null,
 outcome text not null, reward_item text not null, resolved_at timestamptz not null default now(),
 primary key(user_id,encounter_key)
);
alter table public.naija_quest_characters enable row level security;
alter table public.player_quest_character enable row level security;
alter table public.naija_quest_encounters enable row level security;
alter table public.player_quest_encounter_choices enable row level security;
drop policy if exists quest_characters_read on public.naija_quest_characters;
create policy quest_characters_read on public.naija_quest_characters for select to authenticated using(true);
drop policy if exists quest_encounters_read on public.naija_quest_encounters;
create policy quest_encounters_read on public.naija_quest_encounters for select to authenticated using(true);
drop policy if exists quest_own_character_read on public.player_quest_character;
create policy quest_own_character_read on public.player_quest_character for select to authenticated using(user_id=auth.uid());
drop policy if exists quest_own_choices_read on public.player_quest_encounter_choices;
create policy quest_own_choices_read on public.player_quest_encounter_choices for select to authenticated using(user_id=auth.uid());
revoke all on public.naija_quest_characters,public.player_quest_character,public.naija_quest_encounters,public.player_quest_encounter_choices from anon,authenticated;
grant select on public.naija_quest_characters,public.naija_quest_encounters to authenticated;
grant select on public.player_quest_character,public.player_quest_encounter_choices to authenticated;
create or replace function public.select_naija_quest_character(p_character_key text) returns void
language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'Sign in required'; end if;
 if not exists(select 1 from public.naija_quest_characters where character_key=p_character_key) then raise exception 'Character not found'; end if;
 insert into public.player_quest_character(user_id,character_key) values(auth.uid(),p_character_key)
 on conflict(user_id) do update set character_key=excluded.character_key,selected_at=now();
end; $$;
create or replace function public.resolve_naija_quest_encounter(p_encounter_key text,p_choice_id text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_enc public.naija_quest_encounters%rowtype; v_choice jsonb; v_user uuid:=auth.uid();
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_enc from public.naija_quest_encounters where encounter_key=p_encounter_key;
 if not found then raise exception 'Encounter not found'; end if;
 if not exists(select 1 from public.player_quest_progress p join public.naija_quest_missions m on m.mission_key=p.mission_key where p.user_id=v_user and m.chapter_order=v_enc.chapter_order) then raise exception 'Complete this chapter challenge before meeting the character'; end if;
 select c into v_choice from jsonb_array_elements(v_enc.choices) c where c->>'id'=p_choice_id;
 if v_choice is null then raise exception 'Choice not available'; end if;
 insert into public.player_quest_encounter_choices(user_id,encounter_key,choice_id,outcome,reward_item)
 values(v_user,p_encounter_key,p_choice_id,v_choice->>'outcome',v_enc.reward_item) on conflict do nothing;
 if not found then raise exception 'This encounter has already been completed'; end if;
 return jsonb_build_object('outcome',v_choice->>'outcome','reward_item',v_enc.reward_item);
end; $$;
revoke all on function public.select_naija_quest_character(text),public.resolve_naija_quest_encounter(text,text) from public,anon;
grant execute on function public.select_naija_quest_character(text),public.resolve_naija_quest_encounter(text,text) to authenticated;

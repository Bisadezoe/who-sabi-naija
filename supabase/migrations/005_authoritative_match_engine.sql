-- Build 009: server-authoritative WHO SABI NAIJA multiplayer match engine.
-- Run after migrations 001–004. Scores and correct answers are never trusted from clients.

create table if not exists public.naija_questions (
  id integer primary key,
  category text not null,
  prompt text not null,
  options jsonb not null check (jsonb_typeof(options)='array' and jsonb_array_length(options)=4),
  correct_index integer not null check (correct_index between 0 and 3),
  explanation text not null
);

insert into public.naija_questions(id,category,prompt,options,correct_index,explanation) values
(1,'LANGUAGE','What does the Nigerian expression “How far?” usually mean?', '["How distant?","What’s up? / How are you?","Move faster","Where is the road?"]',1,'“How far?” is a familiar Nigerian greeting.'),
(2,'MUSIC','Which Nigerian artist released the hit song “Ye”?','["Burna Boy","Wizkid","Davido","Flavour"]',0,'“Ye” is one of Burna Boy’s best-known songs.'),
(3,'FOOD','Which ingredient gives classic jollof rice much of its red colour?','["Coconut milk","Tomato and pepper blend","Groundnut paste","Palm kernel"]',1,'Tomatoes and peppers form the familiar base of many Nigerian jollof recipes.'),
(4,'GEOGRAPHY','What is the capital of Oyo State?','["Ogbomoso","Ibadan","Oyo","Iseyin"]',1,'Ibadan is the capital of Oyo State.'),
(5,'CULTURE','The Durbar festival is especially associated with which part of Nigeria?','["The northern region","The Niger Delta","The southeast","The southwest coast"]',0,'Durbar celebrations are prominent in several northern Nigerian emirates.'),
(6,'FOOTBALL','What is the nickname of Nigeria’s men’s national football team?','["The Lions","The Eagles","The Super Eagles","The Warriors"]',2,'Nigeria’s senior men’s national team is known as the Super Eagles.'),
(7,'LANGUAGE','“No wahala” most closely means…','["No problem","I’m confused","Come tomorrow","That’s expensive"]',0,'“No wahala” means no problem or no trouble.'),
(8,'HISTORY','In which year did Nigeria gain independence?','["1957","1960","1963","1970"]',1,'Nigeria became independent on 1 October 1960.'),
(9,'CULTURE','Which textile is strongly associated with Yoruba aso-oke weaving?','["A handwoven cloth","A leather fabric","A raffia mat","A printed paper textile"]',0,'Aso-oke is a traditional handwoven textile associated with Yoruba culture.'),
(10,'FOOD','Which soup is commonly made with ogbono seeds?','["Edikang ikong","Ogbono soup","Oha soup","Banga soup"]',1,'Ogbono seeds are ground to make the distinctive thick soup.')
on conflict(id) do update set category=excluded.category,prompt=excluded.prompt,options=excluded.options,correct_index=excluded.correct_index,explanation=excluded.explanation;

alter table public.game_rooms add column if not exists current_question integer not null default 0;
alter table public.game_rooms add column if not exists question_started_at timestamptz;
alter table public.game_rooms add column if not exists finished_at timestamptz;

create table if not exists public.game_match_answers (
  room_id uuid not null references public.game_rooms(id) on delete cascade,
  player_id uuid not null references auth.users(id) on delete cascade,
  question_number integer not null,
  selected_index integer not null check (selected_index between 0 and 3),
  is_correct boolean not null,
  answered_at timestamptz not null default now(),
  primary key(room_id,player_id,question_number)
);
create table if not exists public.game_match_results (
  room_id uuid not null references public.game_rooms(id) on delete cascade,
  player_id uuid not null references auth.users(id) on delete cascade,
  score integer not null default 0,
  correct_answers integer not null default 0,
  completed_at timestamptz not null default now(),
  primary key(room_id,player_id)
);

alter table public.naija_questions enable row level security;
alter table public.game_match_answers enable row level security;
alter table public.game_match_results enable row level security;
revoke all on public.naija_questions,public.game_match_answers,public.game_match_results from anon,authenticated;
grant select on public.game_match_results to authenticated;

create or replace function public.start_game_room(p_code text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype; v_count integer; v_unready integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
 if not found or v_room.status<>'waiting' then raise exception 'Room is not waiting'; end if;
 if v_room.host_id<>v_user then raise exception 'Only the host can start this match'; end if;
 select count(*),count(*) filter(where player_id<>v_room.host_id and not is_ready)
 into v_count,v_unready from public.game_room_players where room_id=v_room.id;
 if v_count<2 then raise exception 'At least two players are required'; end if;
 if v_unready>0 then raise exception 'All players must be ready'; end if;
 if (select count(*) from public.naija_questions)<10 then raise exception 'Game questions are not configured'; end if;
 delete from public.game_match_answers where room_id=v_room.id;
 delete from public.game_match_results where room_id=v_room.id;
 update public.game_rooms set status='playing',current_question=1,question_started_at=now(),finished_at=null,updated_at=now() where id=v_room.id;
end; $$;

create or replace function public.get_match_state(p_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype; v_question public.naija_questions%rowtype; v_answer integer; v_scores jsonb;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code));
 if not found or not exists(select 1 from public.game_room_players where room_id=v_room.id and player_id=v_user) then raise exception 'Room membership required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',r.player_id,'score',r.score,'correct_answers',r.correct_answers) order by r.score desc),'[]'::jsonb)
 into v_scores from public.game_match_results r where r.room_id=v_room.id;
 if v_room.status<>'playing' then
   return jsonb_build_object('status',v_room.status,'question_number',v_room.current_question,'total_questions',10,'question',null,'selected_index',null,'scores',v_scores,'deadline',null);
 end if;
 select * into v_question from public.naija_questions where id=v_room.current_question;
 select selected_index into v_answer from public.game_match_answers where room_id=v_room.id and player_id=v_user and question_number=v_room.current_question;
 return jsonb_build_object('status',v_room.status,'question_number',v_room.current_question,'total_questions',10,
 'question',jsonb_build_object('category',v_question.category,'prompt',v_question.prompt,'options',v_question.options,'explanation',v_question.explanation),
 'selected_index',v_answer,'scores',v_scores,'deadline',v_room.question_started_at+interval '15 seconds');
end; $$;

create or replace function public.submit_match_answer(p_code text,p_selected_index integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype; v_question public.naija_questions%rowtype; v_correct boolean; v_inserted integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if p_selected_index not between 0 and 3 then raise exception 'Invalid answer'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
 if not found or v_room.status<>'playing' then raise exception 'Match is not active'; end if;
 if not exists(select 1 from public.game_room_players where room_id=v_room.id and player_id=v_user) then raise exception 'Room membership required'; end if;
 if now()>v_room.question_started_at+interval '15 seconds' then raise exception 'Time is up'; end if;
 select * into v_question from public.naija_questions where id=v_room.current_question;
 v_correct:=p_selected_index=v_question.correct_index;
 insert into public.game_match_answers(room_id,player_id,question_number,selected_index,is_correct)
 values(v_room.id,v_user,v_room.current_question,p_selected_index,v_correct)
 on conflict do nothing;
 get diagnostics v_inserted=row_count;
 if v_inserted=0 then raise exception 'You already answered this question'; end if;
 return jsonb_build_object('accepted',true,'correct',v_correct,'explanation',v_question.explanation);
end; $$;

create or replace function public.advance_match_question(p_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype; v_players integer; v_answered integer; v_scores jsonb;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
 if not found or v_room.status<>'playing' then raise exception 'Match is not active'; end if;
 if v_room.host_id<>v_user then raise exception 'Only the host can advance the match'; end if;
 select count(*) into v_players from public.game_room_players where room_id=v_room.id;
 select count(*) into v_answered from public.game_match_answers where room_id=v_room.id and question_number=v_room.current_question;
 if now()<v_room.question_started_at+interval '15 seconds' and v_answered<v_players then raise exception 'Wait for all answers or the timer to expire'; end if;
 if v_room.current_question>=10 then
   insert into public.game_match_results(room_id,player_id,score,correct_answers)
   select v_room.id,rp.player_id,coalesce(sum(case when a.is_correct then 100 else 0 end),0)::integer,
   coalesce(sum(case when a.is_correct then 1 else 0 end),0)::integer
   from public.game_room_players rp left join public.game_match_answers a on a.room_id=rp.room_id and a.player_id=rp.player_id
   where rp.room_id=v_room.id group by rp.player_id
   on conflict(room_id,player_id) do update set score=excluded.score,correct_answers=excluded.correct_answers,completed_at=now();
   update public.profiles p
   set total_xp=p.total_xp+r.score,
       games_played=p.games_played+1,
       wins=p.wins+case when r.score=(select max(score) from public.game_match_results where room_id=v_room.id) then 1 else 0 end,
       updated_at=now()
   from public.game_match_results r
   where r.room_id=v_room.id and r.player_id=p.id;
   update public.game_rooms set status='finished',finished_at=now(),updated_at=now() where id=v_room.id;
 else
   update public.game_rooms set current_question=current_question+1,question_started_at=now(),updated_at=now() where id=v_room.id;
 end if;
 select coalesce(jsonb_agg(jsonb_build_object('player_id',r.player_id,'score',r.score,'correct_answers',r.correct_answers) order by r.score desc),'[]'::jsonb)
 into v_scores from public.game_match_results r where r.room_id=v_room.id;
 return jsonb_build_object('status',case when v_room.current_question>=10 then 'finished' else 'playing' end,'scores',v_scores);
end; $$;

revoke all on function public.get_match_state(text) from public;
revoke all on function public.submit_match_answer(text,integer) from public;
revoke all on function public.advance_match_question(text) from public;
grant execute on function public.get_match_state(text) to authenticated;
grant execute on function public.submit_match_answer(text,integer) to authenticated;
grant execute on function public.advance_match_question(text) to authenticated;

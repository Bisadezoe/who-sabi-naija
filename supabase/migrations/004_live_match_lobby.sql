-- Build 008: live lobby, ready state and host-controlled match start. Run after 001-003.
alter table public.game_room_players add column if not exists is_ready boolean not null default false;
create or replace function public.set_room_ready(p_code text,p_ready boolean) returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
 if not found or v_room.status<>'waiting' then raise exception 'Room is not waiting'; end if;
 if not exists(select 1 from public.game_room_players where room_id=v_room.id and player_id=v_user) then raise exception 'You are not a member of this room'; end if;
 if v_room.host_id=v_user then raise exception 'The host does not need to ready up'; end if;
 update public.game_room_players set is_ready=p_ready where room_id=v_room.id and player_id=v_user;
end; $$;
create or replace function public.start_game_room(p_code text) returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_room public.game_rooms%rowtype; v_count integer; v_unready integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
 if not found or v_room.status<>'waiting' then raise exception 'Room is not waiting'; end if;
 if v_room.host_id<>v_user then raise exception 'Only the host can start this match'; end if;
 select count(*),count(*) filter(where player_id<>v_room.host_id and not is_ready) into v_count,v_unready from public.game_room_players where room_id=v_room.id;
 if v_count<2 then raise exception 'At least two players are required'; end if;
 if v_unready>0 then raise exception 'All players must be ready'; end if;
 update public.game_rooms set status='playing',updated_at=now() where id=v_room.id;
end; $$;
revoke all on function public.set_room_ready(text,boolean) from public;
revoke all on function public.start_game_room(text) from public;
grant execute on function public.set_room_ready(text,boolean) to authenticated;
grant execute on function public.start_game_room(text) to authenticated;
do $$ begin alter publication supabase_realtime add table public.game_room_players; exception when duplicate_object then null; when undefined_object then null; end $$;

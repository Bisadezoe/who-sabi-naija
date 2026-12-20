-- Build 061: realtime raid updates and secure party chat. Run after migrations 001-020.
create table if not exists public.naija_quest_party_chat (
  id bigint generated always as identity primary key,
  party_id uuid not null references public.naija_quest_parties(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  message text not null check (char_length(message) between 1 and 500),
  created_at timestamptz not null default now()
);
create index if not exists naija_quest_party_chat_recent on public.naija_quest_party_chat(party_id, created_at desc);
alter table public.naija_quest_party_chat enable row level security;
revoke all on public.naija_quest_party_chat from anon, authenticated;
grant select on public.naija_quest_party_chat to authenticated;
drop policy if exists quest_party_chat_read on public.naija_quest_party_chat;
create policy quest_party_chat_read on public.naija_quest_party_chat for select to authenticated
using (public.is_naija_quest_party_member(party_id));

create or replace function public.send_naija_quest_party_message(p_message text)
returns bigint language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_party uuid; v_message text; v_id bigint;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  v_message:=btrim(coalesce(p_message,''));
  if char_length(v_message)<1 or char_length(v_message)>500 then raise exception 'Message must contain 1–500 characters'; end if;
  select party_id into v_party from public.naija_quest_party_members where user_id=v_user limit 1;
  if v_party is null then raise exception 'Join an adventure party before chatting'; end if;
  if exists(select 1 from public.naija_quest_party_chat where party_id=v_party and user_id=v_user and created_at>now()-interval '2 seconds') then
    raise exception 'Please wait a moment before sending another message';
  end if;
  insert into public.naija_quest_party_chat(party_id,user_id,message) values(v_party,v_user,v_message) returning id into v_id;
  return v_id;
end; $$;
revoke all on function public.send_naija_quest_party_message(text) from public,anon;
grant execute on function public.send_naija_quest_party_message(text) to authenticated;

-- Supabase Realtime publication. Duplicate membership is harmless on reruns.
do $$ declare t text; begin
  if exists(select 1 from pg_publication where pubname='supabase_realtime') then
    foreach t in array array['naija_quest_coop_battles','naija_quest_coop_members','naija_quest_coop_turns','naija_quest_party_chat'] loop
      if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename=t) then
        execute format('alter publication supabase_realtime add table public.%I',t);
      end if;
    end loop;
  end if;
end $$;

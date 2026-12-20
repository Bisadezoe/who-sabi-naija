-- Build 062: repair recursive party membership read policies and publish party changes.
-- Run after migrations 001-021.
create or replace function public.is_naija_quest_party_member(p_party_id uuid)
returns boolean language sql stable security definer set search_path='' as $$
  select exists (
    select 1 from public.naija_quest_party_members m
    where m.party_id = p_party_id and m.user_id = auth.uid()
  );
$$;
revoke all on function public.is_naija_quest_party_member(uuid) from public, anon;
grant execute on function public.is_naija_quest_party_member(uuid) to authenticated;

drop policy if exists quest_party_member_read on public.naija_quest_party_members;
create policy quest_party_member_read on public.naija_quest_party_members
  for select to authenticated using (public.is_naija_quest_party_member(party_id));

drop policy if exists quest_party_party_read on public.naija_quest_parties;
create policy quest_party_party_read on public.naija_quest_parties
  for select to authenticated using (public.is_naija_quest_party_member(id));

do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='naija_quest_parties') then
      alter publication supabase_realtime add table public.naija_quest_parties;
    end if;
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='naija_quest_party_members') then
      alter publication supabase_realtime add table public.naija_quest_party_members;
    end if;
  end if;
end $$;

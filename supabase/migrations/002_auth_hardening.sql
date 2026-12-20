-- Build 005: auth hardening. Run AFTER 001_profiles.sql. Safe to re-run.

-- 1) SECURITY FIX: 001 let any signed-in player UPDATE their own row, including
--    total_xp / wins / games_played. Restrict updates to harmless columns only.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant update (display_name, avatar_url, bio) on public.profiles to authenticated;

-- 2) Player names: letters, numbers, underscore only (2-24). Case-insensitive uniqueness
--    already exists from 001 (profiles_display_name_lower_idx).
alter table public.profiles drop constraint if exists profiles_display_name_format;
alter table public.profiles
  add constraint profiles_display_name_format check (display_name ~ '^[A-Za-z0-9_]{2,24}$') not valid;

-- 3) Signup trigger that can never block signup: cleans the name, and if it is
--    invalid or already taken, falls back to a unique generated name.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  cleaned text;
  fallback text := 'Player' || substr(replace(new.id::text, '-', ''), 1, 8);
begin
  cleaned := left(regexp_replace(coalesce(new.raw_user_meta_data ->> 'display_name', ''), '[^A-Za-z0-9_]', '', 'g'), 24);
  if char_length(cleaned) < 2 then
    cleaned := fallback;
  end if;

  begin
    insert into public.profiles (id, display_name) values (new.id, cleaned)
    on conflict (id) do nothing;
  exception when unique_violation then
    insert into public.profiles (id, display_name) values (new.id, fallback)
    on conflict (id) do nothing;
  end;
  return new;
end;
$$;

-- 4) Friendly "is this name free?" check for the sign-up form (returns only true/false).
create or replace function public.is_display_name_available(name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.profiles where lower(display_name) = lower(trim(name))
  );
$$;
revoke all on function public.is_display_name_available(text) from public;
grant execute on function public.is_display_name_available(text) to anon, authenticated;

-- 5) Keep updated_at honest.
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute procedure public.touch_updated_at();

-- 6) Backfill: create profiles for any auth users that signed up before the trigger existed.
insert into public.profiles (id, display_name)
select u.id, 'Player' || substr(replace(u.id::text, '-', ''), 1, 8)
from auth.users u
left join public.profiles p on p.id = u.id
where p.id is null
on conflict do nothing;

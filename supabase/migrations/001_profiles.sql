-- Run this migration in Supabase SQL Editor.
-- The auth trigger creates a profile. Never allow clients to set XP, wins or scores.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 24),
  avatar_url text,
  bio text not null default '',
  total_xp integer not null default 0 check (total_xp >= 0),
  games_played integer not null default 0 check (games_played >= 0),
  wins integer not null default 0 check (wins >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists profiles_display_name_lower_idx
  on public.profiles (lower(display_name));

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  chosen_name text;
begin
  chosen_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    'Player' || substr(new.id::text, 1, 8)
  );
  insert into public.profiles (id, display_name)
  values (new.id, left(chosen_name, 24))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;

drop policy if exists "Profiles are viewable by everyone" on public.profiles;
create policy "Profiles are viewable by everyone"
  on public.profiles for select using (true);

drop policy if exists "Players can update their own basic profile" on public.profiles;
create policy "Players can update their own basic profile"
  on public.profiles for update to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- IMPORTANT: For production, move XP, wins and games_played updates into
-- trusted server-side functions/service logic. Do not expose service-role keys
-- in browser code. Add column-level restrictions or a separate public profile
-- table before allowing users to edit profiles in production.

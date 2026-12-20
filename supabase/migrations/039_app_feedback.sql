-- Build 079: in-app player reviews and feedback queue for Who Sabi Naija.
create table if not exists public.naija_app_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  category text not null check (category in ('general', 'gameplay', 'bug', 'feature_request', 'ui_ux', 'performance')),
  platform text not null default 'web' check (platform in ('web', 'pwa', 'apk')),
  title text not null check (char_length(trim(title)) between 3 and 120),
  message text not null check (char_length(trim(message)) between 10 and 2000),
  page_path text check (page_path is null or char_length(page_path) <= 200),
  status text not null default 'open' check (status in ('open', 'reviewed', 'dismissed')),
  admin_note text,
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists naija_app_feedback_status_created_idx
  on public.naija_app_feedback(status, created_at desc);
create index if not exists naija_app_feedback_user_created_idx
  on public.naija_app_feedback(user_id, created_at desc);

alter table public.naija_app_feedback enable row level security;
revoke all on public.naija_app_feedback from anon, authenticated;
grant select on public.naija_app_feedback to authenticated;

create policy naija_app_feedback_owner_or_admin_read
  on public.naija_app_feedback
  for select to authenticated
  using (
    user_id = auth.uid()
    or coalesce(auth.jwt()->'app_metadata'->>'role', '') = 'admin'
  );

create or replace function public.submit_naija_app_feedback(
  p_rating integer,
  p_category text,
  p_platform text,
  p_title text,
  p_message text,
  p_page_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_id uuid;
  v_title text := trim(coalesce(p_title, ''));
  v_message text := trim(coalesce(p_message, ''));
  v_platform text := lower(trim(coalesce(p_platform, 'web')));
  v_page text := nullif(left(trim(coalesce(p_page_path, '')), 200), '');
begin
  if v_user is null then
    raise exception 'Sign in required';
  end if;
  if p_rating is null or p_rating not between 1 and 5 then
    raise exception 'Choose a star rating from 1 to 5';
  end if;
  if p_category not in ('general', 'gameplay', 'bug', 'feature_request', 'ui_ux', 'performance') then
    raise exception 'Invalid feedback category';
  end if;
  if v_platform not in ('web', 'pwa', 'apk') then
    v_platform := 'web';
  end if;
  if char_length(v_title) not between 3 and 120 then
    raise exception 'Headline must be 3–120 characters';
  end if;
  if char_length(v_message) not between 10 and 2000 then
    raise exception 'Review message must be 10–2,000 characters';
  end if;
  if (
    select count(*) from public.naija_app_feedback
    where user_id = v_user and created_at > now() - interval '24 hours'
  ) >= 5 then
    raise exception 'Daily feedback limit reached (5 per 24 hours)';
  end if;

  insert into public.naija_app_feedback (user_id, rating, category, platform, title, message, page_path)
  values (v_user, p_rating::smallint, p_category, v_platform, v_title, v_message, v_page)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.get_naija_feedback_admin_queue()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role', '') <> 'admin' then
    raise exception 'Platform administrator access required';
  end if;

  select jsonb_build_object(
    'open_count', (select count(*) from public.naija_app_feedback where status = 'open'),
    'total_count', (select count(*) from public.naija_app_feedback),
    'avg_rating', coalesce((select round(avg(rating)::numeric, 1) from public.naija_app_feedback), 0),
    'items', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', f.id,
          'player', coalesce(p.display_name, 'Player'),
          'rating', f.rating,
          'category', f.category,
          'platform', f.platform,
          'title', f.title,
          'message', f.message,
          'page_path', f.page_path,
          'created_at', f.created_at
        )
        order by f.created_at desc
      )
      from public.naija_app_feedback f
      left join public.profiles p on p.id = f.user_id
      where f.status = 'open'
    ), '[]'::jsonb)
  ) into v_result;

  return v_result;
end;
$$;

create or replace function public.admin_resolve_naija_feedback(
  p_feedback_id uuid,
  p_outcome text,
  p_admin_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_item public.naija_app_feedback%rowtype;
begin
  if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role', '') <> 'admin' then
    raise exception 'Platform administrator access required';
  end if;
  if p_outcome not in ('reviewed', 'dismissed') then
    raise exception 'Choose reviewed or dismissed';
  end if;
  if char_length(coalesce(p_admin_note, '')) > 1000 then
    raise exception 'Admin note is too long';
  end if;

  select * into v_item from public.naija_app_feedback where id = p_feedback_id for update;
  if not found or v_item.status <> 'open' then
    raise exception 'Open feedback item not found';
  end if;

  update public.naija_app_feedback
  set status = p_outcome,
      admin_note = nullif(trim(p_admin_note), ''),
      reviewed_by = v_admin,
      reviewed_at = now()
  where id = p_feedback_id;

  insert into public.naija_admin_audit_log (admin_id, action, target_id, details)
  values (
    v_admin,
    case when p_outcome = 'reviewed' then 'feedback_reviewed' else 'feedback_dismissed' end,
    p_feedback_id,
    jsonb_build_object('rating', v_item.rating, 'category', v_item.category, 'note', left(coalesce(p_admin_note, ''), 1000))
  );
end;
$$;

revoke all on function public.submit_naija_app_feedback(integer, text, text, text, text, text) from public, anon;
revoke all on function public.get_naija_feedback_admin_queue() from public, anon;
revoke all on function public.admin_resolve_naija_feedback(uuid, text, text) from public, anon;

grant execute on function public.submit_naija_app_feedback(integer, text, text, text, text, text) to authenticated;
grant execute on function public.get_naija_feedback_admin_queue() to authenticated;
grant execute on function public.admin_resolve_naija_feedback(uuid, text, text) to authenticated;

-- Extend audit log allow-list while preserving every action from migrations 032–038.
alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check (
  action in (
    'dispute_upheld',
    'dispute_voided',
    'player_report_reviewed',
    'player_report_dismissed',
    'player_enforcement_issued',
    'player_appeal_accepted',
    'player_appeal_rejected',
    'payment_verified',
    'payment_failed',
    'tournament_prize_awarded',
    'prize_payout_approved',
    'prize_payout_rejected',
    'prize_payout_paid',
    'championship_dispute_upheld',
    'championship_dispute_voided',
    'feedback_reviewed',
    'feedback_dismissed'
  )
);

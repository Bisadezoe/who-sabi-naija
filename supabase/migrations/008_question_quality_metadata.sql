-- Build 012: question quality, difficulty and bulk-import metadata.
alter table public.naija_question_bank
  add column if not exists difficulty text not null default 'intermediate'
    check (difficulty in ('beginner','intermediate','advanced','expert')),
  add column if not exists tags text[] not null default '{}',
  add column if not exists import_batch text,
  add column if not exists verified_at timestamptz;

create index if not exists naija_question_bank_category_difficulty_idx
  on public.naija_question_bank (category, difficulty, review_status);
create index if not exists naija_question_bank_import_batch_idx
  on public.naija_question_bank (import_batch);

-- The importer uses the service-role key from a local terminal; no public INSERT policy is added.
-- Public clients can continue reading only published questions.

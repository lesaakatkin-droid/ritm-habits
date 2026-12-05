-- ритм. — migration for archive, skipped days and completion notes
-- Run once in Supabase SQL Editor. Existing habits and completions are preserved.

alter table public.habits
  add column if not exists archived boolean not null default false;

alter table public.completions
  add column if not exists note text;

create table if not exists public.skipped_days (
  id uuid primary key default gen_random_uuid(),
  habit_id uuid not null references public.habits(id) on delete cascade,
  skipped_on date not null,
  created_at timestamptz not null default now(),
  constraint skipped_days_habit_day_unique unique (habit_id, skipped_on)
);

alter table public.skipped_days enable row level security;

drop policy if exists "Users can view own skipped days" on public.skipped_days;
create policy "Users can view own skipped days"
on public.skipped_days for select
to authenticated
using (
  exists (
    select 1 from public.habits h
    where h.id = skipped_days.habit_id
      and h.user_id = auth.uid()
  )
);

drop policy if exists "Users can add own skipped days" on public.skipped_days;
create policy "Users can add own skipped days"
on public.skipped_days for insert
to authenticated
with check (
  exists (
    select 1 from public.habits h
    where h.id = skipped_days.habit_id
      and h.user_id = auth.uid()
  )
);

drop policy if exists "Users can delete own skipped days" on public.skipped_days;
create policy "Users can delete own skipped days"
on public.skipped_days for delete
to authenticated
using (
  exists (
    select 1 from public.habits h
    where h.id = skipped_days.habit_id
      and h.user_id = auth.uid()
  )
);

-- Allow users to edit notes on their own completion rows.
drop policy if exists "Users can update own completion notes" on public.completions;
create policy "Users can update own completion notes"
on public.completions for update
to authenticated
using (
  exists (
    select 1 from public.habits h
    where h.id = completions.habit_id
      and h.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.habits h
    where h.id = completions.habit_id
      and h.user_id = auth.uid()
  )
);

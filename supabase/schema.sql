-- Run once in Supabase: Dashboard → SQL Editor → New query → paste → Run.
-- One row per user per day. Row Level Security means each user can only see and change their own rows.

create table if not exists public.trades (
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  day        date not null,
  result     text check (result in ('profit', 'loss', 'neutral')),
  amount     numeric,
  note       text not null default '' check (char_length(note) <= 500),
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

-- Day's starting and ending account balance; when both are set the page derives amount = end - start.
alter table public.trades add column if not exists start_balance numeric;
alter table public.trades add column if not exists end_balance numeric;

alter table public.trades enable row level security;

drop policy if exists "own trades" on public.trades;
create policy "own trades" on public.trades
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

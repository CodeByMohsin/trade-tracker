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

-- Money that left the balance without being a trading result; the page adds it back when working out profit or loss.
alter table public.trades add column if not exists adjustment numeric check (adjustment >= 0);
alter table public.trades add column if not exists adjustment_reason text;
alter table public.trades drop constraint if exists trades_adjustment_reason_check;
alter table public.trades add constraint trades_adjustment_reason_check
  check (adjustment_reason in ('open positions', 'options', 'withdrawal', 'moved elsewhere', 'other'));
alter table public.trades add column if not exists adjustment_note text not null default '' check (char_length(adjustment_note) <= 120);
alter table public.trades add column if not exists sticker text;
-- Stickers are your own emoji, so only their length is checked (replaces the earlier fixed list).
-- A day can carry several, space-separated in one string; 200 matches the page, so a day with many stickers still syncs.
alter table public.trades drop constraint if exists trades_sticker_check;
alter table public.trades add constraint trades_sticker_check check (char_length(sticker) <= 200);
-- Trades within a day: [{s: symbol, b: buy orders, n: sell orders, pl: profit or loss before commissions}].
alter table public.trades add column if not exists trades jsonb not null default '[]'::jsonb;
alter table public.trades add column if not exists commission_per_order numeric check (commission_per_order >= 0);
alter table public.trades add column if not exists commissions numeric check (commissions >= 0);
-- Did you follow your trading plan that day? null = not marked.
alter table public.trades add column if not exists followed_plan boolean;

-- Longer notes (the day notepad allows 2,000 characters).
alter table public.trades drop constraint if exists trades_note_check;
alter table public.trades add constraint trades_note_check check (char_length(note) <= 2000);

-- The day's voice notes and screenshots: a list of {id, kind: 'a' audio | 'i' image, at, up}.
-- The files themselves are in the private "media" storage bucket below, at <user id>/<id>.
alter table public.trades add column if not exists media jsonb not null default '[]';

alter table public.trades enable row level security;

-- Signed-in users can reach the table through the Data API (newer projects don't grant this
-- automatically); the policy below still limits each user to their own rows.
grant select, insert, update, delete on public.trades to authenticated;

drop policy if exists "own trades" on public.trades;
create policy "own trades" on public.trades
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Private bucket for voice notes, screenshots and screen recordings, 10 MB per file (bigger ones stay on the device).
insert into storage.buckets (id, name, public, file_size_limit)
values ('media', 'media', false, 10485760)
on conflict (id) do nothing;
-- Allowed types, also applied to a bucket made by an older version. Photo types are listed one by one: no SVG,
-- which can carry script. Keep the photo list the same as safeT in docs/index.html.
update storage.buckets set allowed_mime_types = array['image/png', 'image/jpeg', 'image/gif', 'image/webp', 'image/heic', 'image/heif', 'image/avif', 'image/tiff', 'image/bmp', 'audio/*', 'video/*']
where id = 'media';

-- Each user can only read, add and delete files in their own folder (named after their user id).
drop policy if exists "own media read" on storage.objects;
create policy "own media read" on storage.objects for select to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "own media add" on storage.objects;
create policy "own media add" on storage.objects for insert to authenticated
  with check (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "own media replace" on storage.objects;
create policy "own media replace" on storage.objects for update to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "own media delete" on storage.objects;
create policy "own media delete" on storage.objects for delete to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);

-- Market mood that day, 1 (awful) to 10 (great). null = not rated.
alter table public.trades add column if not exists mood smallint check (mood between 1 and 10);

-- The server stamps every save, so the account's copy of a day is timed by one clock, not by whichever device saved it.
-- (The page still times an edit made offline by the device's own clock, so a device with a clock far ahead can win with an offline edit.)
-- Run this BEFORE you deploy a page version that stops sending updated_at: without the trigger, editing an existing day leaves its time unchanged.
create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists trades_touch_updated_at on public.trades;
create trigger trades_touch_updated_at before insert or update on public.trades
  for each row execute function public.touch_updated_at();


-- Scratchbook sync (optional): a home in the cloud for Scratchbook notes, so they follow you to every device. The page uses it when it exists.
-- The Scratchbook works without it (notes live in this browser and in the export .zip as diary.json).
-- Run this to sync the Scratchbook across your devices; each user can only see and change their own notes.
create table if not exists public.diary_notes (
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  id         text not null check (char_length(id) <= 40),
  kind       text not null default 'note' check (kind in ('note', 'lesson', 'quote', 'idea')),
  body       text not null default '' check (char_length(body) <= 60000),   -- simple HTML: bold, italic, strikethrough, highlight, lists
  plain      text not null default '' check (char_length(plain) <= 20000),  -- the same note as plain text, for searching
  pin        integer,                                                       -- pinned notes stay on top, in this order (1 = first); null = not pinned
  stickies   jsonb not null default '[]'::jsonb,                            -- stickies: [{id, t, k, x, y, kind, mt}]; pictures and voice notes live in the media bucket as dn_<id>
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);
alter table public.diary_notes add column if not exists pin integer;  -- for tables created before pinning existed
alter table public.diary_notes enable row level security;
grant select, insert, update, delete on public.diary_notes to authenticated;
drop policy if exists "own diary notes" on public.diary_notes;
create policy "own diary notes" on public.diary_notes
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

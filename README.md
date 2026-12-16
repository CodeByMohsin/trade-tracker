# Trade Tracker

A one-year trading journal. Each day is a square you mark **Profit**, **Loss** or **Neutral**, with an optional amount and note. Or enter the day's **start and end balance** and the profit or loss is worked out for you. The page adds up net result, win rate and day counts, and shows a bar for each month's net result.

**Live:** https://codebymohsin.github.io/trade-tracker/

| | Where it runs | Where data is saved |
|---|---|---|
| `docs/` (web) | Any browser, hosted on GitHub Pages | Supabase, after you sign in by email; otherwise this browser only |
| `TradeTracker/` (iOS) | iPhone and iPad, iOS 17+ (SwiftUI) | On the device only, for now |

The same `docs/index.html` also runs as a claude.ai artifact, where it saves to your claude.ai account instead.

## Supabase setup (once)

1. Create a free project at [supabase.com](https://supabase.com).
2. **SQL Editor** → paste [`supabase/schema.sql`](supabase/schema.sql) → **Run**. Safe to run again after updates; it only adds what's missing. This creates the `trades` table, a private `media` storage bucket for voice notes and screenshots, and the rules that each user only sees their own rows and files.
3. **Authentication → URL Configuration**: set **Site URL** to `https://codebymohsin.github.io/trade-tracker/`.
4. **Project Settings → API**: copy the project URL and the `anon` public key into `SUPABASE_URL` and `SUPABASE_ANON_KEY` at the top of the script in `docs/index.html`.

The anon key is meant to be public. Row Level Security is what keeps each user's data private.

## iOS

Requires Xcode 16 or later.

1. Open `TradeTracker.xcodeproj`.
2. Set your signing team and change the bundle ID from `com.example.TradeTracker`.
3. Pick a simulator or your iPhone and press **Run**.

Files in `TradeTracker/` are added to the build automatically.

## Roadmap

- [x] CSV export (web)
- [x] Sign-in and cloud sync (web)
- [ ] iOS app on Supabase, so web and iOS share data
- [ ] Mac app
- [ ] More than one trade per day

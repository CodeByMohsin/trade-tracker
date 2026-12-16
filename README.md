# Trading Journal

A one-year trading journal. Each day is a square you mark **Profit**, **Loss** or **No trading**, with an optional amount and note. Or enter the day's **start and end balance** and the profit or loss is worked out for you. The page adds up net result, win rate and day counts, and shows a bar for each month's net result.

**Live:** https://codebymohsin.github.io/trade-tracker/

It runs in any browser (Mac, iPhone, anything) from `docs/`, hosted on GitHub Pages. Data is saved to Supabase after you sign in by email; otherwise in this browser only. Each day also has a notepad with voice notes and screenshots.

The same `docs/index.html` also runs as a claude.ai artifact, where it saves to your claude.ai account instead.

## Features

![Year overview: stats, a heatmap of every month, the month calendar and the day editor](screenshots/overview.png)

**Year at a glance.** Net result, balance, win rate and days logged at the top. Below, each month is a small calendar of squares, green for profit, red for loss and gray for days without trading; the brighter the square, the bigger the day. Tap any square to open that day.

<img src="screenshots/day-editor.png" alt="Day editor with balances, money not traded, notes, a screenshot and a voice note" width="320" align="right">

**Log a day.** Click a day and a panel slides in from the right (from the bottom on a phone). A day you have already filled in opens as a summary with an *Edit day* button; an empty day opens straight into the form. Enter the start and end balance and the result is worked out for you, or pick Profit, Loss or No trading and type the amount. Profit is always positive and loss always negative.

**Not every drop is a loss.** Under *Money not traded*, pick why the balance is lower, *Open positions*, *Moved money* or *Other*, then enter the amount and any details. That amount is added back, so a $2,500 → $2,000 day with $600 moved out counts as +$100.

**Day notepad.** Write notes, record a voice note, add a screenshot, or paste one straight into the note with Cmd+V. With Supabase, voice notes and screenshots sync to your other devices too.

<br clear="right">

**The page follows your month.** The background turns green when the month on screen is up, red when it is down, and black when it is flat.

![Background changing from green to red to black as you move between months](screenshots/month-color.gif)

<img src="screenshots/phone.png" alt="The tracker on a phone" width="260" align="right">

**On your phone.** The same page works on iPhone and Android. Open the live link in Safari and use Share → Add to Home Screen to open it like an app. Tapping a day opens the editor as a sheet from the bottom.

**Your data as CSV.** *Save the CSV* picks a file and, in Chrome or Edge, keeps it updated: after every change, and checked again every 10 seconds. *Import* takes pasted CSV text or a file, and can be undone.

<br clear="right">

![CSV section with Save the CSV and Import](screenshots/csv.png)

## Supabase setup (once)

1. Create a free project at [supabase.com](https://supabase.com).
2. **SQL Editor** → paste [`supabase/schema.sql`](supabase/schema.sql) → **Run**. Safe to run again after updates; it only adds what's missing. This creates the `trades` table, a private `media` storage bucket for voice notes and screenshots, and the rules that each user only sees their own rows and files.
3. **Authentication → URL Configuration**: set **Site URL** to `https://codebymohsin.github.io/trade-tracker/`.
4. **Project Settings → API**: copy the project URL and the `anon` public key into `SUPABASE_URL` and `SUPABASE_ANON_KEY` at the top of the script in `docs/index.html`.

The anon key is meant to be public. Row Level Security is what keeps each user's data private.

## Roadmap

- [x] CSV export (web)
- [x] Sign-in and cloud sync (web)
- [ ] More than one trade per day

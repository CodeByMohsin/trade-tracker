# Trading Journal

**A one-year trading journal that you can take in at a glance.** Each trading day is a square on the calendar: green for a profit, red for a loss, striped grey for a day you sat out. Open any day to log balances, each trade, a market mood, whether you followed your plan, notes, voice notes and screenshots. Charts and tables then show what actually makes you money.

**Live:** https://codebymohsin.github.io/trade-tracker/

One HTML page and no build step, no account needed (the little candle buddy's song sits beside it in [`docs/voice/`](docs/voice)). It runs in any browser (Mac, iPhone, Android) from [`docs/`](docs/index.html) on GitHub Pages.

![The whole year: summary tiles, a heatmap of every month and the month calendar with mood stickers](screenshots/overview.png)

<sub>All screenshots use made-up demo trades.</sub>

## What it does

### The year at a glance
- **Summary tiles:** net result, balance, win rate (wins and losses in the corner) and days logged.
- **Year heatmap:** every month is a small grid of squares. The brighter the square, the bigger the day. Click a colour in the legend to show only those days.
- **Month calendar:** each cell shows the day's result and how many trades you made. No-trade days are striped grey and say "No trade".
- **The page follows your month:** the background glows green when the month on screen is up and red when it's down. You can pick from 14 background patterns and choose how the glows move.

![Stepping back through the months: the glow turns green or red with each month's result](screenshots/months.gif)

### Market mood stickers that look back at you
Rate each day's market mood from 1 to 10. The number becomes a cartoon sticker on the corner of the calendar cell. Hover over it and the sticker wiggles, its eyes glance around, and it blinks with real eyelids.

<p align="center"><img src="screenshots/eyes.gif" alt="A mood sticker on a calendar cell glancing around and blinking" width="300"></p>

### Log a day properly
<img src="screenshots/editor.png" alt="Day editor with balances, money not traded, trades, result, stickers, plan check, market mood and notes" width="330" align="right">

- **Balances:** enter the start and end balance and the result is worked out for you, or just pick Profit, Loss or No trading and type the amount.
- **Money not traded:** if the balance is lower because of open positions or money you moved out, add it here. It's added back rather than counted as a loss.
- **Trades:** add each trade with its symbol and profit or loss. Commissions are typed in, or worked out from your balances.
- **Stickers:** tag a day ⭐ Star, 📌 Pin, 💡 Idea or ⚠️ Warning. Make your own, then filter the calendar by them.
- **Followed my plan?** is a one-tap yes or no, which feeds the plan table.
- **Market mood** is the 1–10 rating with the sticker numbers.
- **Notes:** paste a screenshot straight in with Cmd+V.

Nothing is saved until you press **Save**. Closing the panel throws away the changes, including a recording you didn't save.

<br clear="right">

### Voice notes with personality
<img src="screenshots/day.png" alt="A saved day: profit, stickers, mood, plan, balances, trades, notes and two voice notes" width="330" align="right">

- **Record straight from the day.** Each recording gets its own colour: red, yellow, purple or blue.
- **Sticker play button** with eyes that glance around and blink while the note plays.
- **Hover the bar** to see the time you'd jump to, out of the full length.
- **Arrow keys skip** 5 seconds, or 1 second in clips under 30 seconds. A bubble on the line keeps a running count (+5, +10, back through 0 to −5) and stops counting at the start or end.
- **Speed:** 1×, 1.5×, 2× and 0.5×.
- **Playback stops** when you close the day or switch to Edit.
- **Recordings folder:** point it at the folder your Mac saves screen recordings and screenshots to, and new ones are added to the day you have open.

<br clear="right">

<p align="center"><img src="screenshots/seek.gif" alt="Skipping through a voice note with the arrow keys: the bubble counts +5, +10, +15 then back down" width="560"></p>

### See what actually works
![Running total, drawdown, daily P&L and average win vs loss](screenshots/charts.png)

- **Running total** for the year, with your peak and biggest drop.
- **Drawdown:** how far below your last peak you are at any point.
- **Daily P&L:** one bar per day. A single huge day is capped so it doesn't flatten the rest.
- **Average win vs loss** in one line ("Wins are 1.3× bigger than losses"), with average win, average loss, average day and biggest loss.

![By month, by plan and by market mood tables](screenshots/tables.png)

**By month, by plan and by market mood:** see whether you make more on the days you follow your plan, and how your results change with the market's mood.

### On your phone
<p align="center">
  <img src="screenshots/phone.png" alt="The journal on a phone" width="260">
  &nbsp;&nbsp;
  <img src="screenshots/phone-day.png" alt="A day opened on a phone as a bottom sheet" width="260">
</p>

It's the same page. Open the live link in Safari and use **Share → Add to Home Screen** to open it like an app. Days open as a sheet from the bottom.

### Your data stays yours
<img src="screenshots/settings.png" alt="Settings: export and import, theme patterns and glows, recordings folder" width="330" align="right">

- **Export:** one .zip with the CSV plus every screenshot and voice note.
- **Import:** takes either the CSV or an export, and can be undone.
- **Sync (optional):** sign in with Google to save to Supabase and use the same journal on every device. Without it, everything stays in this browser.

<br clear="right">

## Supabase setup (optional, once)

1. Create a free project at [supabase.com](https://supabase.com).
2. In the **SQL Editor**, paste [`supabase/schema.sql`](supabase/schema.sql) and click **Run**. It's safe to run again after updates, because it only adds what's missing. **Run it before you deploy a new version of the page**, because the page now relies on the database to stamp each save's time. It creates:
   - the `trades` table, including the followed-plan and market-mood columns
   - a private `media` bucket for voice notes and screenshots
   - rules so each user only sees their own rows and files
   - a trigger that stamps each save with the server's time, so the account's copy is timed by one clock (an edit made offline is still timed by that device's own clock)
3. Under **Authentication → URL Configuration**, set **Site URL** to `https://codebymohsin.github.io/trade-tracker/`.
4. Turn on Google sign-in: in [Google Cloud](https://console.cloud.google.com/auth/clients), create an OAuth **Web application** client with the redirect URI `https://<project-ref>.supabase.co/auth/v1/callback`. Then, under **Authentication → Sign In / Providers → Google** in Supabase, paste its Client ID and Client secret and click **Save**.
5. In this GitHub repo, open **Settings → Secrets and variables → Actions** and add two repository secrets: `SUPABASE_URL` (the project URL) and `SUPABASE_ANON_KEY` (the `anon` public key from **Project Settings → API keys**). The deploy workflow fills them into the published page, so the repo never contains them. Set **Settings → Pages → Source** to **GitHub Actions**.
6. Open the journal and click **Settings → Sign in with Google** once, so your account exists.
7. **Then close the door:** in Supabase, under **Authentication → Sign In / Providers**, turn off **Allow new users to sign up**. The page and its public key are visible to everyone, so otherwise any stranger with a Google account could sign in and use up your free storage. Keep the Google OAuth app in **Testing** with only your own email as a test user.

Without the secrets, for example when you open `docs/index.html` yourself, **Settings → Sync** asks for the project URL and anon key instead, and keeps them in that browser.

Never use the `service_role` (secret) key. The page and the deploy both refuse it. Row Level Security is what keeps each user's data private.

## Tests

The tests run the page in your browser against a fake Supabase, so they need no account. From the repo root run `python3 -m http.server 8000`, then open one of these (the tab title says PASS or FAIL):

- http://localhost:8000/tests/sync.html: saving, syncing, sign-in and sign-out, backups, file types, CSV round trip.
- http://localhost:8000/tests/buddy.html: the candle buddy stays still at rest, and blinks, waves and sings only on hover or when you click him. Keep the tab visible while it runs.
- http://localhost:8000/tests/market.html: the greeting banner's NYSE open and closed times, including holidays, early closes and summer time.

Both pages clear this site's saved journal on localhost, so don't run them on a copy you care about. Every deploy also checks that the page's scripts parse before publishing.

## Roadmap

- [x] CSV and zip export, and import
- [x] Sign-in and cloud sync
- [x] More than one trade per day, with commissions
- [x] Market mood, plan check and stickers, with tables for each
- [x] Voice notes with keyboard seeking

# Trade Tracker

A one-year trading journal. Each day is a square you mark **Profit**, **Loss** or **Neutral**, with an optional amount and note. The page adds up net result, win rate and day counts, and shows a bar for each month's net result.

There are two versions:

| | Where it runs | Where data is saved |
|---|---|---|
| `web/` | Any browser (Mac, iPhone, anywhere) | Your claude.ai account, synced across devices |
| `TradeTracker/` | iPhone and iPad, iOS 17+ (SwiftUI) | On the device only |

## Web

A single `web/index.html` file with no build step. It's hosted as a claude.ai artifact and saves entries to your account. Opened anywhere else, it saves in that browser only.

## iOS

Requires Xcode 16 or later.

1. Open `TradeTracker.xcodeproj`.
2. Set your signing team and change the bundle ID from `com.example.TradeTracker`.
3. Pick a simulator or your iPhone and press **Run**.

Files in `TradeTracker/` are added to the build automatically.

## Roadmap

- [ ] Sync the iOS app across devices (iCloud; needs a paid Apple Developer account)
- [ ] Mac app
- [ ] CSV export
- [ ] More than one trade per day

# Trading Journal for Mac

A small native Mac app that opens the live Trading Journal site in its own window.
Because it loads the website, it updates itself whenever the site is updated.

## Install

1. Open the [latest release](../../releases/latest) and download **TradingJournal-mac.zip**.
2. Double-click the zip to unpack it, then drag **Trading Journal** into your **Applications** folder.
3. The first time you open it, macOS shows a warning because the app is not signed by an Apple
   developer account. To open it anyway:
   - **Right-click** the app, choose **Open**, then click **Open**; or
   - if there is no Open button (macOS 15 and later): open **System Settings > Privacy & Security**,
     scroll down to "Trading Journal was blocked", and click **Open Anyway**.

Works on Apple Silicon and Intel Macs running macOS 13 or later. It needs an internet connection.

## Updates

The journal itself updates on its own, because the app opens the live site. When a new version of the
**app** is released, it asks to send you a notification, then shows a message with an
**Update and Restart** button. One click downloads the new version, replaces the app and reopens it. You can
also choose **Trading Journal > Check for Updates…** at any time. (Version 1.0 had no updater, so install 1.1
or later by hand once.)

## Signing in

Google does not allow sign-in inside app windows, so **Sign in with Google** opens your normal browser and
returns you to the app when you are done. Your journal is stored in the app and synced to your account.

## Build it yourself

You need the Swift command-line tools (`xcode-select --install`).

```bash
cd mac
./build.sh
```

This creates `Trading Journal.app` next to the script.

For sign-in to return to the app, the site's Supabase project must list `tradetracker://auth` under
Authentication > URL Configuration > Redirect URLs.

# App Store listing (draft)

## Name (30 characters at most)

Pick one. "Counter" alone is too generic.

1. **Tally Tiles** (recommended: short, says what it looks like)
2. **Tally Tiles: Count & Since**
3. **Since Last Tap**

A web search on 27 December 2026 found no app called "Tally Tiles". That is not
a guarantee: App Store Connect confirms it when you reserve the name.

## Subtitle (30)

Count it. See how long since.

## Promotional text (170)

Big colorful tiles: tap to count, and see at a glance how long it has been.
Groups, history and Home Screen widgets. No account, no ads.

## Description

Tap a tile to count. That's it.

Each tile shows your count, how long it has been since the last tap, and your
all-time total. Use it for glasses of water, coffees, push-ups, the last time
you watered the plants, or anything else you want to keep track of.

- Big, colorful tiles that are easy to hit
- "How long since" on every counter
- Groups with totals
- History with a 14-day chart
- Home Screen widgets
- Undo, for the tap you didn't mean
- Light and dark mode, iPhone and iPad

Private by design: no account, no ads, no analytics. Your data stays on your
device.

## Keywords (100, comma separated)

tally,counter,clicker,habit,tracker,count,since,last time,widget,score,log

## Category

Primary: Utilities. Secondary: Productivity.

## Screenshots (in `screenshots/`)

- iPhone 6.3" (1206 × 2622): `iphone-63-1-home.png`,
  `iphone-63-2-history.png`, `iphone-63-3-dark.png`. Take these on an
  iPhone 17 Pro simulator.
- iPad 13": `ipad-13-1-home.png`

Retake them with `python3 store/seed_screenshots.py <simulator-udid>`. App Store
Connect does not accept transparency, so remove the alpha channel from
simulator screenshots before uploading. A widget screenshot would be worth
adding by hand.

## App preview video

`video/app-preview.mp4` (886 × 1920, about 25 s) goes in the iPhone medium
display slot. Remake it with `python3 store/video/make.py <simulator-udid>` on
an iPhone 17 Pro. The tour and its captions are in `video/demo.dart`. It shows
only the app itself, as Apple asks, so the widget is mentioned but not shown.

## App Privacy answers

"Data Not Collected". No tracking.

## Review notes

No login is needed. Add a counter with +, tap the tile to count. To see the
widget, add "Counter" from the Home Screen widget gallery (iOS 17 or later).

## Before you submit

- [ ] Choose a name; then update `CFBundleDisplayName` in
      `ios/Runner/Info.plist` and `ios/CounterWidget/Info.plist`
- [ ] Upload the `site/` folder to Cloudflare; the support URL is its address
      and the privacy policy URL is that address plus `/privacy/`
- [ ] Check you have a paid Apple Developer Program membership
- [ ] Check the current minimum Xcode version:
      https://developer.apple.com/support/upcoming-requirements/
- [ ] Run it on your own iPhone, including the widget
- [ ] `flutter build ipa`, upload, and try it through TestFlight with a few people
- [ ] Fill in age rating, price and availability in App Store Connect

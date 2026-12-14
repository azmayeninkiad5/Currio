# Currio · Flutter front end (with backend)

A currency converter app built from the Currio mockups (in `design/`) for
CSE 464. Five designed screens plus a Currencies tab — now connected to
the Currio backend, so rates are live and history / favorites / settings
are saved on the server and survive an app restart.

**Dark theme only, premium look:** deep midnight-emerald background,
warm gold accent, subtle emerald-to-gold gradients on the convert hero
and cards, soft shadows, gold-gradient pills and swap button, polished
chart and stat cards. Same screens, same flows, Plus Jakarta Sans —
just more refined than the original mockups.

## Run it

Needs Flutter 3.27 or newer. The `android/` folder is included, with
the INTERNET permission in the main manifest (a release APK needs it —
without it every backend call fails) and the Currio launcher icon.

The app points at the **hosted backend on Cloudflare Workers** by
default, so it works from any phone anywhere:

```
https://currio.currio.workers.dev
```

```bash
cd currio
flutter pub get
flutter analyze
flutter test
flutter run                      # or: flutter build apk --release
```

If `flutter run` complains about a missing `gradlew` or
`local.properties` (fresh checkout), run this once first — it only adds
missing platform files and keeps `lib/` and `android/` as they are:

```bash
flutter create . --project-name currio
```

### Run against a local backend instead

Start the backend in the folder next to this one, then pass its URL —
no code change needed:

```bash
cd currio-backend && node server.js        # http://localhost:3000

cd currio
flutter run --dart-define=CURRIO_API_URL=http://10.0.2.2:3000
```

- **Android emulator:** `http://10.0.2.2:3000` (the emulator's address
  for your computer's localhost)
- **Web / Windows / macOS / Linux:** `http://localhost:3000`
- **A real phone on the same Wi-Fi:** your computer's LAN IP, e.g.
  `http://192.168.1.5:3000` — `localhost` means the phone itself,
  so it will NOT work from a real phone.

The hosted backend never sleeps, so live rates load instantly.
on its built-in sample data (label shows "Sample rate") and swaps in
live data when the backend answers ("Live rate", or "Saved rate" when
the backend itself is on fallback rates). Request timeout is 60 s for
exactly this wake-up.

## What works

| Screen | Interactions |
| --- | --- |
| Convert | Type an amount, quick-amount chips, swap button (animated), tap a currency pill to pick a currency, tap the rate line to open Rate trend, Convert saves to History (on the server too), Recent cards reload a conversion, settings button opens a settings sheet |
| Select currency | Search by code or name, recent chips, selected row with check mark, returns the picked code to the caller |
| History | All / Saved / Today filters, grouped by day, star to save, tap to reload into Convert, Clear all with Undo |
| Favorites | Tap a pair for its Rate trend, unstar with Undo, "Add a currency pair" (two-step picker), settings (default currency, decimal places, two switches) |
| Rate trend | Hand-drawn chart with draw-in animation, 1D to 1Y ranges, high/low/average computed from the chart, rate alert switch, tap the alert to edit the target |
| Currencies | Not in the mockups. Every rate against your default currency, searchable, tap for its Rate trend |

## Project structure

```
lib/
  main.dart                  App root: creates AppState, theme, home
  theme/                     Colors, type scale, ThemeData (dark premium theme)
  models/                    Currency, CurrencyPair, Conversion, RateAlert, TrendRange
  services/
    currio_api.dart          Talks to the backend (http, 5s timeout, baseUrl)
  data/
    mock_data.dart           Sample rates + seed history/favorites/alerts (offline fallback)
    trend_data.dart          Seeded chart data, stats, axis labels (used if backend is off)
  state/
    app_state.dart           ChangeNotifier holding all app state, synced to backend
    app_scope.dart           InheritedNotifier that shares AppState
  utils/format.dart          Number, rate, percent and time formatting
  widgets/                   Reusable pieces (cards, chips, badges, nav, chart painter)
  screens/                   One file per screen
test/widget_test.dart        Unit and widget tests
assets/fonts/                Plus Jakarta Sans + a one-glyph Taka font (OFL)
design/                      The original mockups + app icon
android/                     Android project (INTERNET permission + icon included)
```

Only one third-party package: `http: ^1.2.0` (for the backend).
Everything else is Flutter SDK.

## What the backend adds (vs the original UI-only version)

- **Live rates** from open.er-api.com via the backend (10-minute cache);
  offline it falls back to the sample rates, labelled "Saved rate".
- **History, favorites, settings, alerts and recents are saved on the
  server** (`currio-backend/data/db.json`, or Postgres when `DATABASE_URL` is set) and reloaded when the app
  starts — they survive an app restart.
- **Rate trend** still draws the same seeded chart, ending at the
  current (live) rate.
- Rate alerts are stored but do not send notifications.
- Auto-refresh switches the label between "Live rate" and "Saved rate".

## Design — what was polished vs the original mockups

- **Dark premium palette:** deeper midnight-emerald background
  (`#04211D`), richer card surfaces, warm gold gradient
  (`#FFD97A → #FFC83D → #F5A623`) on the Convert button, swap button,
  selected pills and accent badges, with soft gold glows.
- **Convert hero:** the two amount cards are gradient cards with soft
  shadows; the "They get" card has a gold tint; the swap button is a
  gold-gradient circle with a glow, centred exactly over the gap
  between the two cards.
- **Cards everywhere:** subtle emerald gradient + soft border + drop
  shadow, so they lift off the background. Chart card and High / Low /
  Average stat cards use the same treatment, evenly spaced.
- **Bottom nav:** the active tab gets a gold-tinted pill behind its
  icon and a small gold dot underneath.
- **Alignment (checked in code):** consistent 20px side padding on
  every screen, 12px card spacing, chart axis labels evenly spread
  (one `Expanded` per label, centred, ellipsis if narrow), no text
  overflow — long amounts / rates shrink with `FittedBox` or ellipsis
  (Convert Recent result, Currencies rate, chart labels, rate line).
- **Typography:** Plus Jakarta Sans kept; screen titles a touch
  heavier (800) with tighter letter-spacing, big rate 48pt.
- Contrast stays high throughout: near-white text on deep emerald,
  dark text on gold — no light theme, no white background.

## Changes from the mockups

- Rate trend shows the same 4-tab bar as the other screens (the mockup had 3).
- Favorites badges show ৳ (the mockup showed "&").
- Rate trend High/Low/Average are calculated from the chart. The mockup's High of 121.90 is above its own line, which peaks at the current 121.50.
- Chart axis labels use real dates (for example the last 7 days ending today) instead of a fixed Mon to Sun.
- A small chevron after the rate line hints that it opens Rate trend.

## Concepts this covers

- **Layout**: `Row`, `Column`, `Stack` (swap button over two cards, overlapping badges), `Expanded`, `FittedBox`
- **State**: `ChangeNotifier` + `InheritedNotifier` (what `provider` does internally), plus local `setState`
- **Navigation**: tabs with `IndexedStack`, pushing screens and getting a result back with `await Navigator.push`, `PopScope`
- **Input**: `TextField` with `inputFormatters`, syncing a controller with app state
- **Custom painting**: line chart, dashed border and background rings drawn with `CustomPainter`
- **Animation**: `AnimatedRotation`, `TweenAnimationBuilder`
- **Theming**: one `AppColors` file, one type scale, bundled fonts with a fallback font for ৳
- **Dart 3**: enums with fields, records, switch expressions
- **Backend**: `http` calls with timeout, JSON parsing, offline fallback

# Currio

Currency converter app for CSE 464 — Flutter front end + a small
backend hosted free on Cloudflare Workers. The app talks to it over
HTTPS from anywhere, and it never sleeps, so rates load instantly.

```
currio/            Flutter app (Convert, History, Favorites, Currencies, Rate trend)
currio-backend/    Backend: worker.js (Cloudflare) + server.js (local Node)
```

**Hosted backend:** https://currio.currio.workers.dev
(the app already points there — check `/api/health` in a browser)

## Host the backend (one time)

The backend runs on Cloudflare Workers' free plan (no card needed).
History, favorites and settings persist in Workers KV.

```bash
cd currio-backend
npx wrangler login                          # sign in to Cloudflare
npx wrangler kv namespace create CURRIO_KV  # paste the id into wrangler.toml
npx wrangler deploy
```

Then open https://currio.currio.workers.dev/api/health — it
should say `"status":"ok"` and `"source":"live"`.

For local development instead: `node server.js` in `currio-backend/`
runs the same API on http://localhost:3000.

## Build the app

```bash
cd currio
flutter pub get
flutter build apk --release
```

The APK is at `build/app/outputs/flutter-apk/app-release.apk`. It
already contains the hosted backend URL, the INTERNET permission and
the Currio icon — install it on any Android phone and it works.

For local development against your own backend, see `currio/README.md`
(`--dart-define=CURRIO_API_URL=...`).

## What works

- **Live rates** for 13 currencies (USD, EUR, GBP, BDT, INR, JPY, AUD,
  CAD, SGD, AED, SAR, MYR, CHF) from open.er-api.com via the backend,
  with sample-rate fallback when offline.
- **Convert** with quick amounts, animated swap, currency picker,
  recent conversions; conversions save to server-side History.
- **History** with All / Saved / Today filters, star to save, tap to
  reload, Clear all with Undo — all synced to the backend.
- **Favorites** pairs with daily change, add/remove with Undo, plus
  settings (default currency, decimal places, auto-refresh, save
  conversions) stored on the server.
- **Rate trend** chart (1D–1Y) with high/low/average and a stored
  rate alert per pair.
- **Currencies** tab: every rate against your default currency.

There is no login in the design, so the hosted backend is one shared
dataset — everyone with the app sees the same history and favorites.

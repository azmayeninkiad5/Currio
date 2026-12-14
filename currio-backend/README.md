# Currio backend

Serves live exchange rates and stores the app's history, favorites,
settings, rate alerts and recent currencies. Two versions of the same
API: `worker.js` for Cloudflare Workers (the hosted one) and
`server.js`, plain Node.js (>= 18) with no required dependencies, for
running locally.

## Run locally

```bash
node server.js          # http://localhost:3000 — no install step
npm test                # end-to-end API tests
```

Open http://localhost:3000/ in a browser to see the endpoint list, or
http://localhost:3000/api/health for the status the app checks.

## Host it (Cloudflare Workers, free)

```bash
npx wrangler login                          # sign in to Cloudflare
npx wrangler kv namespace create CURRIO_KV  # paste the id into wrangler.toml
npx wrangler deploy
```

That publishes `worker.js` at:

```
https://currio.currio.workers.dev
```

which is the URL the Flutter app already points at. Workers' free plan
needs no payment card and never sleeps, so the app gets live rates
instantly. State (history, favorites, settings, alerts, recents) is
stored in the `CURRIO_KV` KV namespace and persists between deploys.
`/api/health` reports `"storage":"cloudflare-kv"` when hosted.

Running `server.js` locally instead keeps state in `data/db.json`
(or in Postgres if `DATABASE_URL` is set and `npm install` has been
run for the optional `pg` package).

## Rates

Live rates come from [open.er-api.com](https://open.er-api.com)
(free, no API key, updated daily), cached for 10 minutes. If it cannot
be reached, the backend serves the sample rates from the app mockups
and reports `"source": "fallback"` in `/api/health`; the app labels
those "Saved rate" instead of "Live rate".

## Endpoints

| Method | Path | What |
| --- | --- | --- |
| GET | `/api/health` | status + rates source (`live` / `fallback`) |
| GET | `/api/currencies` | the 13 currencies with per-USD rates |
| GET | `/api/rate?from=USD&to=BDT` | one rate |
| GET | `/api/convert?from=USD&to=BDT&amount=100` | convert (saves to history if that setting is on) |
| GET | `/api/trend?from=USD&to=BDT&range=1W` | chart points (`1D 1W 1M 6M 1Y`), high/low/average |
| GET | `/api/history?filter=all\|saved\|today` | conversions, newest first |
| POST | `/api/history` | add `{from, to, amount}` |
| PATCH | `/api/history/:id` | star/unstar `{saved}` |
| DELETE | `/api/history` | clear all |
| POST | `/api/history/restore` | undo a clear `{items: [...]}` |
| GET / POST | `/api/favorites` | list / add `{from, to}` |
| DELETE | `/api/favorites/USD-BDT` | remove a pair |
| GET / PUT | `/api/settings` | default currency, decimals, switches |
| GET | `/api/alerts` | all rate alerts |
| GET / PUT | `/api/alerts/USD-BDT` | one alert `{target, enabled}` |
| GET / POST | `/api/recent` | recently picked currency codes (max 3) |

There is no login in the Currio design, so this is one shared dataset:
anyone who can reach the URL sees the same history and favorites.

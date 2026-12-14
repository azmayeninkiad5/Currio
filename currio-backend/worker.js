// Currio backend — Cloudflare Worker version.
//
// Same API as server.js (the Node version), adapted for Cloudflare's
// free Workers plan: no card, no sleeping, instant answers.
//   * Live exchange rates from open.er-api.com (free, no key), cached
//     in memory for 10 minutes, sample-rate fallback if unreachable.
//   * History, favorites, settings, alerts and recents live in one
//     Workers KV entry ("state"), so they persist between requests.
//
// Deploy:  npx wrangler deploy     (see wrangler.toml)
// There is no login in the Currio design, so this is a single shared
// dataset: everyone who can reach the URL sees the same history.

const RATES_URL = 'https://open.er-api.com/v6/latest/USD';
const RATES_CACHE_MS = 10 * 60 * 1000;
const STATE_KEY = 'state';

// Currencies — same 13, same order, same sample rates as the app mockups.
// perUsd = how many units of the currency 1 USD buys.
const CURRENCIES = [
  { code: 'USD', name: 'US Dollar', symbol: '$', perUsd: 1 },
  { code: 'EUR', name: 'Euro', symbol: '€', perUsd: 121.5 / 132 },
  { code: 'GBP', name: 'British Pound', symbol: '£', perUsd: 121.5 / 150 },
  { code: 'BDT', name: 'Bangladeshi Taka', symbol: '৳', perUsd: 121.5 },
  { code: 'INR', name: 'Indian Rupee', symbol: '₹', perUsd: 83 },
  { code: 'JPY', name: 'Japanese Yen', symbol: '¥', perUsd: 152.3 },
  { code: 'AUD', name: 'Australian Dollar', symbol: 'A$', perUsd: 1.53 },
  { code: 'CAD', name: 'Canadian Dollar', symbol: 'C$', perUsd: 1.37 },
  { code: 'SGD', name: 'Singapore Dollar', symbol: 'S$', perUsd: 1.34 },
  { code: 'AED', name: 'UAE Dirham', symbol: 'Dh', perUsd: 3.6725 },
  { code: 'SAR', name: 'Saudi Riyal', symbol: 'SR', perUsd: 3.75 },
  { code: 'MYR', name: 'Malaysian Ringgit', symbol: 'RM', perUsd: 4.68 },
  { code: 'CHF', name: 'Swiss Franc', symbol: 'Fr', perUsd: 0.88 },
];
const FALLBACK_PER_USD = Object.fromEntries(CURRENCIES.map((c) => [c.code, c.perUsd]));
const isCode = (code) => typeof code === 'string' && code in FALLBACK_PER_USD;

// ---------------------------------------------------------------------------
// Live rates with a 10-minute in-memory cache and sample-rate fallback.
// ---------------------------------------------------------------------------
let ratesCache = {
  perUsd: { ...FALLBACK_PER_USD },
  source: 'fallback',
  fetchedAt: 0,
  providerUpdatedAt: null,
};
let ratesInFlight = null;

async function refreshRates() {
  const fresh = Date.now() - ratesCache.fetchedAt < RATES_CACHE_MS;
  if (fresh && ratesCache.source === 'live') return ratesCache;
  if (ratesInFlight) return ratesInFlight;

  ratesInFlight = (async () => {
    try {
      const res = await fetch(RATES_URL, { signal: AbortSignal.timeout(8000) });
      if (!res.ok) throw new Error(`rates API ${res.status}`);
      const data = await res.json();
      if (data.result !== 'success' || !data.rates) throw new Error('rates API bad payload');
      const perUsd = {};
      for (const c of CURRENCIES) {
        const value = Number(data.rates[c.code]);
        if (!Number.isFinite(value) || value <= 0) throw new Error(`missing rate ${c.code}`);
        perUsd[c.code] = value;
      }
      ratesCache = {
        perUsd,
        source: 'live',
        fetchedAt: Date.now(),
        providerUpdatedAt: data.time_last_update_utc || null,
      };
    } catch (err) {
      ratesCache = { ...ratesCache, fetchedAt: Date.now() - RATES_CACHE_MS + 60 * 1000 };
    } finally {
      ratesInFlight = null;
    }
    return ratesCache;
  })();
  return ratesInFlight;
}

const rateOf = (from, to) => ratesCache.perUsd[to] / ratesCache.perUsd[from];

// ---------------------------------------------------------------------------
// Stored state (history / favorites / settings / alerts / recents) in KV.
// ---------------------------------------------------------------------------
function seedState(now = new Date()) {
  const at = (daysAgo, hour, minute) => {
    const t = new Date(Date.UTC(
      now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - daysAgo, hour, minute,
    ));
    return (t > now ? new Date(now.getTime() - 60 * 1000) : t).toISOString();
  };
  const item = (id, amount, from, to, time, saved = false) => ({
    id, from, to, amount,
    rate: FALLBACK_PER_USD[to] / FALLBACK_PER_USD[from],
    time, saved,
  });
  return {
    nextId: 100,
    history: [
      item(1, 100, 'USD', 'BDT', at(0, 10, 42), true),
      item(2, 50, 'USD', 'BDT', at(0, 9, 15)),
      item(3, 200, 'EUR', 'BDT', at(0, 8, 50)),
      item(4, 75, 'GBP', 'BDT', at(1, 18, 30)),
      item(5, 20, 'USD', 'INR', at(1, 14, 5)),
    ],
    favorites: [
      { from: 'USD', to: 'BDT' },
      { from: 'EUR', to: 'BDT' },
      { from: 'GBP', to: 'BDT' },
    ],
    settings: {
      defaultCurrency: 'USD',
      decimalPlaces: 2,
      autoRefresh: true,
      saveConversions: true,
    },
    alerts: { 'USD-BDT': { target: 123.0, enabled: true } },
    recents: ['USD', 'BDT', 'EUR'],
  };
}

function normaliseState(raw) {
  const seed = seedState();
  if (!raw || typeof raw !== 'object') return seed;
  return {
    nextId: Number.isInteger(raw.nextId) && raw.nextId > 0 ? raw.nextId : seed.nextId,
    history: Array.isArray(raw.history) ? raw.history : seed.history,
    favorites: Array.isArray(raw.favorites) ? raw.favorites : seed.favorites,
    settings: { ...seed.settings, ...(raw.settings || {}) },
    alerts: raw.alerts && typeof raw.alerts === 'object' ? raw.alerts : seed.alerts,
    recents: Array.isArray(raw.recents) ? raw.recents : seed.recents,
  };
}

async function loadState(env) {
  const raw = await env.CURRIO_KV.get(STATE_KEY, 'json');
  return normaliseState(raw);
}

const saveState = (env, state) => env.CURRIO_KV.put(STATE_KEY, JSON.stringify(state));

const withResult = (item) => ({ ...item, result: item.amount * item.rate });

function addHistoryItem(state, from, to, amount, extra = {}) {
  const item = {
    id: extra.id ?? state.nextId++,
    from,
    to,
    amount,
    rate: extra.rate ?? rateOf(from, to),
    time: extra.time ?? new Date().toISOString(),
    saved: extra.saved ?? false,
  };
  if (item.id >= state.nextId) state.nextId = item.id + 1;
  state.history.unshift(item);
  state.history.sort((a, b) => new Date(b.time) - new Date(a.time));
  return item;
}

// Deterministic chart data, mirroring the app's seeded trend generator.
const RANGES = {
  '1D': { points: 25, volatility: 0.3 },
  '1W': { points: 7, volatility: 0.6 },
  '1M': { points: 31, volatility: 1.5 },
  '6M': { points: 27, volatility: 4.0 },
  '1Y': { points: 53, volatility: 7.0 },
};
const KNOWN_CHANGE = { 'USD-BDT-1D': 0.4, 'EUR-BDT-1D': 0.2, 'GBP-BDT-1D': -0.3, 'USD-BDT-1W': 0.8 };

function seededRandom(seedText) {
  let h = 17;
  for (const ch of seedText) h = ((h * 31 + ch.codePointAt(0)) >>> 0) || 1;
  return () => {
    h ^= h << 13; h ^= h >>> 17; h ^= h << 5; h >>>= 0;
    return h / 4294967296;
  };
}

function buildTrend(from, to, rangeLabel) {
  const range = RANGES[rangeLabel];
  const current = rateOf(from, to);
  const key = `${from}-${to}`;
  let change = KNOWN_CHANGE[`${key}-${rangeLabel}`];
  if (change === undefined) {
    const reverse = KNOWN_CHANGE[`${to}-${from}-${rangeLabel}`];
    change = reverse !== undefined
      ? (1 / (1 + reverse / 100) - 1) * 100
      : (seededRandom(`${key}-${rangeLabel}-change`)() * 2 - 1) * range.volatility;
  }
  const n = range.points;
  const start = current / (1 + change / 100);
  const random = seededRandom(`${key}-${rangeLabel}`);
  const walk = [0];
  for (let i = 1; i < n; i++) walk.push(walk[i - 1] + (random() * 2 - 1));
  const wiggle = (current * range.volatility) / 100 / Math.sqrt(n);
  const values = Array.from({ length: n }, (_, i) => {
    const t = i / (n - 1);
    return start + (current - start) * t + (walk[i] - walk[n - 1] * t) * wiggle;
  });
  return {
    from, to, range: rangeLabel,
    rate: current,
    source: ratesCache.source,
    values,
    high: Math.max(...values),
    low: Math.min(...values),
    average: values.reduce((a, b) => a + b, 0) / n,
    changePercent: ((values[n - 1] - values[0]) / values[0]) * 100,
  };
}

// ---------------------------------------------------------------------------
// HTTP plumbing
// ---------------------------------------------------------------------------
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

const sendJson = (status, body) => new Response(JSON.stringify(body), {
  status,
  headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS },
});

const bad = (message) => sendJson(400, { error: message });

async function readBody(request) {
  const text = await request.text();
  if (!text) return {};
  if (text.length > 1024 * 1024) {
    throw Object.assign(new Error('body too large'), { status: 413 });
  }
  try { return JSON.parse(text); }
  catch { throw Object.assign(new Error('invalid JSON body'), { status: 400 }); }
}

const pairOk = (from, to) => isCode(from) && isCode(to);
const pairBad = (from, to) => bad(`unknown currency code (from=${from}, to=${to})`);

function parseAmount(value) {
  const amount = Number(value);
  return Number.isFinite(amount) && amount >= 0 && amount <= 1e12 ? amount : null;
}

// ---------------------------------------------------------------------------
// Routes — exactly the endpoints lib/services/currio_api.dart calls.
// ---------------------------------------------------------------------------
async function handle(request, env) {
  const url = new URL(request.url);
  const route = url.pathname.replace(/\/+$/, '') || '/';
  const method = request.method;
  const query = url.searchParams;

  if (method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });

  if (route === '/' && method === 'GET') {
    await refreshRates();
    return sendJson(200, {
      name: 'Currio backend',
      status: 'ok',
      ratesSource: ratesCache.source,
      endpoints: [
        'GET /api/health', 'GET /api/currencies', 'GET /api/rate?from=USD&to=BDT',
        'GET /api/convert?from=USD&to=BDT&amount=100', 'GET /api/trend?from=USD&to=BDT&range=1W',
        'GET|POST|DELETE /api/history', 'PATCH /api/history/:id', 'POST /api/history/restore',
        'GET|POST /api/favorites', 'DELETE /api/favorites/USD-BDT',
        'GET|PUT /api/settings', 'GET /api/alerts', 'GET|PUT /api/alerts/USD-BDT',
        'GET|POST /api/recent',
      ],
    });
  }

  if (route === '/api/health' && method === 'GET') {
    await refreshRates();
    return sendJson(200, {
      status: 'ok',
      source: ratesCache.source,
      providerUpdatedAt: ratesCache.providerUpdatedAt,
      storage: 'cloudflare-kv',
      time: new Date().toISOString(),
    });
  }

  if (route === '/api/currencies' && method === 'GET') {
    await refreshRates();
    return sendJson(200, CURRENCIES.map((c) => ({ ...c, perUsd: ratesCache.perUsd[c.code] })));
  }

  if (route === '/api/rate' && method === 'GET') {
    const from = query.get('from'); const to = query.get('to');
    if (!pairOk(from, to)) return pairBad(from, to);
    await refreshRates();
    return sendJson(200, { from, to, rate: rateOf(from, to), source: ratesCache.source });
  }

  if (route === '/api/convert' && method === 'GET') {
    const from = query.get('from'); const to = query.get('to');
    if (!pairOk(from, to)) return pairBad(from, to);
    const amount = parseAmount(query.get('amount'));
    if (amount === null) return bad('amount must be a number between 0 and 1e12');
    await refreshRates();
    const rate = rateOf(from, to);
    const state = await loadState(env);
    let historyId = null;
    if (state.settings.saveConversions) {
      historyId = addHistoryItem(state, from, to, amount).id;
      await saveState(env, state);
    }
    return sendJson(200, {
      from, to, amount, rate, result: amount * rate,
      source: ratesCache.source, historyId,
    });
  }

  if (route === '/api/trend' && method === 'GET') {
    const from = query.get('from'); const to = query.get('to');
    const range = (query.get('range') || '1W').toUpperCase();
    if (!pairOk(from, to)) return pairBad(from, to);
    if (!RANGES[range]) return bad(`range must be one of ${Object.keys(RANGES).join(', ')}`);
    await refreshRates();
    return sendJson(200, buildTrend(from, to, range));
  }

  if (route === '/api/history' && method === 'GET') {
    const filter = query.get('filter') || 'all';
    const state = await loadState(env);
    let items = [...state.history].sort((a, b) => new Date(b.time) - new Date(a.time));
    if (filter === 'saved') items = items.filter((i) => i.saved);
    else if (filter === 'today') {
      const today = new Date().toISOString().slice(0, 10);
      items = items.filter((i) => i.time.slice(0, 10) === today);
    } else if (filter !== 'all') return bad('filter must be all, saved or today');
    return sendJson(200, items.map(withResult));
  }

  if (route === '/api/history' && method === 'POST') {
    const body = await readBody(request);
    if (!pairOk(body.from, body.to)) return pairBad(body.from, body.to);
    const amount = parseAmount(body.amount);
    if (amount === null) return bad('amount must be a number between 0 and 1e12');
    await refreshRates();
    const state = await loadState(env);
    const item = addHistoryItem(state, body.from, body.to, amount);
    await saveState(env, state);
    return sendJson(201, withResult(item));
  }

  if (route === '/api/history' && method === 'DELETE') {
    await readBody(request).catch(() => ({}));
    const state = await loadState(env);
    const cleared = state.history.length;
    state.history = [];
    await saveState(env, state);
    return sendJson(200, { ok: true, cleared });
  }

  if (route === '/api/history/restore' && method === 'POST') {
    const body = await readBody(request);
    if (!Array.isArray(body.items)) return bad('items must be a list');
    const state = await loadState(env);
    const restored = [];
    for (const raw of body.items) {
      if (!isCode(raw.from) || !isCode(raw.to)) continue;
      const amount = Number(raw.amount);
      if (!Number.isFinite(amount) || amount < 0) continue;
      const keepId = Number.isInteger(raw.id) && !state.history.some((i) => i.id === raw.id)
        ? raw.id : undefined;
      restored.push(addHistoryItem(state, raw.from, raw.to, amount, {
        id: keepId,
        rate: Number.isFinite(Number(raw.rate)) && Number(raw.rate) > 0 ? Number(raw.rate) : undefined,
        time: raw.time && !Number.isNaN(Date.parse(raw.time)) ? new Date(raw.time).toISOString() : undefined,
        saved: raw.saved === true,
      }));
    }
    await saveState(env, state);
    return sendJson(200, { ok: true, restored: restored.length, items: restored.map(withResult) });
  }

  const historyIdMatch = route.match(/^\/api\/history\/(\d+)$/);
  if (historyIdMatch && method === 'PATCH') {
    const body = await readBody(request);
    const state = await loadState(env);
    const item = state.history.find((i) => i.id === Number(historyIdMatch[1]));
    if (!item) return sendJson(404, { error: 'history item not found' });
    if (typeof body.saved !== 'boolean') return bad('saved must be true or false');
    item.saved = body.saved;
    await saveState(env, state);
    return sendJson(200, withResult(item));
  }

  if (route === '/api/favorites' && method === 'GET') {
    const state = await loadState(env);
    return sendJson(200, state.favorites);
  }

  if (route === '/api/favorites' && method === 'POST') {
    const body = await readBody(request);
    if (!pairOk(body.from, body.to)) return pairBad(body.from, body.to);
    const state = await loadState(env);
    if (!state.favorites.some((f) => f.from === body.from && f.to === body.to)) {
      state.favorites.push({ from: body.from, to: body.to });
      await saveState(env, state);
    }
    return sendJson(200, { ok: true, favorites: state.favorites });
  }

  const favoriteMatch = route.match(/^\/api\/favorites\/([A-Z]{3})-([A-Z]{3})$/);
  if (favoriteMatch && method === 'DELETE') {
    const [, from, to] = favoriteMatch;
    const state = await loadState(env);
    state.favorites = state.favorites.filter((f) => !(f.from === from && f.to === to));
    await saveState(env, state);
    return sendJson(200, { ok: true, favorites: state.favorites });
  }

  if (route === '/api/settings' && method === 'GET') {
    const state = await loadState(env);
    return sendJson(200, state.settings);
  }

  if (route === '/api/settings' && method === 'PUT') {
    const body = await readBody(request);
    const state = await loadState(env);
    const next = { ...state.settings };
    if ('defaultCurrency' in body) {
      if (!isCode(body.defaultCurrency)) return bad('unknown defaultCurrency');
      next.defaultCurrency = body.defaultCurrency;
    }
    if ('decimalPlaces' in body) {
      if (!Number.isInteger(body.decimalPlaces) || body.decimalPlaces < 0 || body.decimalPlaces > 4) {
        return bad('decimalPlaces must be 0-4');
      }
      next.decimalPlaces = body.decimalPlaces;
    }
    for (const key of ['autoRefresh', 'saveConversions']) {
      if (key in body) {
        if (typeof body[key] !== 'boolean') return bad(`${key} must be true or false`);
        next[key] = body[key];
      }
    }
    state.settings = next;
    await saveState(env, state);
    return sendJson(200, state.settings);
  }

  if (route === '/api/alerts' && method === 'GET') {
    const state = await loadState(env);
    return sendJson(200, state.alerts);
  }

  const alertMatch = route.match(/^\/api\/alerts\/([A-Z]{3})-([A-Z]{3})$/);
  if (alertMatch && method === 'GET') {
    const [, from, to] = alertMatch;
    const state = await loadState(env);
    const alert = state.alerts[`${from}-${to}`];
    if (!alert) return sendJson(404, { error: 'no alert for this pair' });
    return sendJson(200, { from, to, ...alert });
  }

  if (alertMatch && method === 'PUT') {
    const [, from, to] = alertMatch;
    if (!pairOk(from, to)) return pairBad(from, to);
    const body = await readBody(request);
    const target = Number(body.target);
    if (!Number.isFinite(target) || target <= 0) return bad('target must be a positive number');
    if (typeof body.enabled !== 'boolean') return bad('enabled must be true or false');
    const state = await loadState(env);
    state.alerts[`${from}-${to}`] = { target, enabled: body.enabled };
    await saveState(env, state);
    return sendJson(200, { from, to, target, enabled: body.enabled });
  }

  if (route === '/api/recent' && method === 'GET') {
    const state = await loadState(env);
    return sendJson(200, state.recents);
  }

  if (route === '/api/recent' && method === 'POST') {
    const body = await readBody(request);
    if (!isCode(body.code)) return bad('unknown currency code');
    const state = await loadState(env);
    state.recents = [body.code, ...state.recents.filter((c) => c !== body.code)].slice(0, 3);
    await saveState(env, state);
    return sendJson(200, { ok: true, recent: state.recents });
  }

  return sendJson(404, { error: `no route for ${method} ${route}` });
}

export default {
  async fetch(request, env) {
    try {
      return await handle(request, env);
    } catch (err) {
      return sendJson(err.status || 500, { error: err.message || 'server error' });
    }
  },
};

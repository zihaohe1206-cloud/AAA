#!/usr/bin/env node
// Amap (Gaode) Web Service helper for the travel-planner skill. No dependencies (Node >= 18 fetch).
// Throttles every request (free personal keys hit QPS limits) and retries QPS errors.
// Errors start with a code: NO_KEY, NETWORK_DOWN, BAD_KEY, QUOTA, FAILED.
//
//   node tools/travel/amap.mjs check
//   node tools/travel/amap.mjs poi <keywords> <city> [limit]
//   node tools/travel/amap.mjs walk <lng,lat> <lng,lat>
//   node tools/travel/amap.mjs transit <lng,lat> <lng,lat> <city> [cityd]
//   node tools/travel/amap.mjs drive <lng,lat> <lng,lat>
//   node tools/travel/amap.mjs pois <in.json> <out.json>    in: {"city":"..","items":{"P01":"keywords",..}}
//   node tools/travel/amap.mjs legs <in.json> <out.json>    in: {"city":"..","points":{"P01":"lng,lat",..},"legs":[["P01","P02"],..]}
//
// legs picks modes by straight-line distance: <=800 m walk; 800-1500 m walk + transit; >1500 m transit + drive.
// The key comes from AMAP_WEBSERVICE_KEY; on macOS, if unset, it is read from an interactive zsh (~/.zshrc). Never printed.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';

const BASE = 'https://restapi.amap.com';
const GAP_MS = 500;
const QPS_CODES = new Set(['10019', '10020', '10021', '10014', '10015']);
let last = 0;

function fail(code, msg) { const e = new Error(`${code}: ${msg}`); e.code = code; throw e; }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function getKey() {
  let k = process.env.AMAP_WEBSERVICE_KEY || '';
  if (!k && process.platform === 'darwin') {
    try { k = execFileSync('zsh', ['-ic', 'printf %s "$AMAP_WEBSERVICE_KEY"'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 10000 }).trim(); } catch { /* ignore */ }
  }
  if (!/^[0-9a-f]{32}$/i.test(k)) fail('NO_KEY', 'AMAP_WEBSERVICE_KEY missing or not 32 hex chars. Ask the user to create a Web服务 key at console.amap.com and export it in their shell profile; never ask them to paste it in chat.');
  return k;
}

async function call(path, params) {
  const key = getKey();
  const qs = new URLSearchParams({ ...params, key, output: 'json' });
  for (let attempt = 0; attempt < 5; attempt++) {
    const wait = last + GAP_MS * (attempt + 1) - Date.now();
    if (wait > 0) await sleep(wait);
    last = Date.now();
    let j;
    try {
      const r = await fetch(`${BASE}${path}?${qs}`, { signal: AbortSignal.timeout(15000) });
      j = await r.json();
    } catch (e) {
      fail('NETWORK_DOWN', `cannot reach restapi.amap.com (${e.cause?.code || e.name}). Check proxy/VPN; do not keep retrying.`);
    }
    if (j.status === '1') return j;
    if (QPS_CODES.has(j.infocode)) continue;
    if (['10001', '10009', '10012'].includes(j.infocode)) fail('BAD_KEY', `${j.infocode} ${j.info} (key invalid, wrong platform type, or no permission; it must be a Web服务 key)`);
    if (['10003', '10044', '10045'].includes(j.infocode)) fail('QUOTA', `${j.infocode} ${j.info} (daily/monthly quota used up)`);
    fail('FAILED', `${j.infocode} ${j.info}`);
  }
  fail('QUOTA', 'still QPS-limited after 5 tries; wait a minute and rerun');
}

const km = (a, b) => {
  const [x1, y1] = a.split(',').map(Number), [x2, y2] = b.split(',').map(Number);
  const R = 6371000, r = Math.PI / 180;
  const h = Math.sin((y2 - y1) * r / 2) ** 2 + Math.cos(y1 * r) * Math.cos(y2 * r) * Math.sin((x2 - x1) * r / 2) ** 2;
  return Math.round(2 * R * Math.asin(Math.sqrt(h)));
};
const min = (s) => Math.round(Number(s) / 60);

async function poi(keywords, city, limit = 3) {
  const j = await call('/v3/place/text', { keywords, city, citylimit: 'true', offset: String(limit), page: '1' });
  return (j.pois || []).slice(0, limit).map((p) => ({ name: p.name, location: p.location, address: Array.isArray(p.address) ? '' : p.address, district: p.adname, type: p.type, id: p.id }));
}
async function walk(o, d) {
  const p = (await call('/v3/direction/walking', { origin: o, destination: d })).route?.paths?.[0];
  return p ? { mode: 'walk', distance_m: Number(p.distance), minutes: min(p.duration) } : null;
}
async function transit(o, d, city, cityd) {
  const r = (await call('/v3/direction/transit/integrated', { origin: o, destination: d, city, cityd: cityd || city, strategy: '0' })).route;
  const t = r?.transits?.[0];
  if (!t) return null;
  const lines = t.segments.flatMap((s) => (s.bus?.buslines?.[0] ? [s.bus.buslines[0].name.replace(/\(.*\)$/, '')] : []));
  return { mode: 'transit', minutes: min(t.duration), cost_yuan: Array.isArray(t.cost) ? null : Number(t.cost), walking_m: Number(t.walking_distance), lines };
}
async function drive(o, d) {
  const r = (await call('/v3/direction/driving', { origin: o, destination: d, strategy: '0' })).route;
  const p = r?.paths?.[0];
  return p ? { mode: 'drive', distance_m: Number(p.distance), minutes: min(p.duration), taxi_yuan: r.taxi_cost ? Number(r.taxi_cost) : null } : null;
}

async function legs(input) {
  const { city, points, legs: pairs } = input;
  const out = [];
  for (const [a, b] of pairs) {
    const o = points[a], d = points[b];
    if (!o || !d) { out.push({ from: a, to: b, error: 'unknown point id' }); continue; }
    const line = km(o, d);
    const leg = { from: a, to: b, straight_m: line, options: [] };
    try {
      if (line <= 1500) leg.options.push(await walk(o, d));
      if (line > 800) leg.options.push(await transit(o, d, city));
      if (line > 1500) leg.options.push(await drive(o, d));
    } catch (e) { if (e.code === 'NETWORK_DOWN' || e.code === 'NO_KEY' || e.code === 'BAD_KEY') throw e; leg.error = e.message; }
    leg.options = leg.options.filter(Boolean);
    out.push(leg);
    process.stderr.write(`${a}->${b} ${line}m ${leg.options.map((x) => `${x.mode} ${x.minutes}min`).join(' | ')}${leg.error ? ' ERR ' + leg.error : ''}\n`);
  }
  return out;
}

async function main() {
  const [cmd, ...a] = process.argv.slice(2);
  let res;
  switch (cmd) {
    case 'check': await poi('天安门', '北京', 1); res = 'ok: key valid and restapi.amap.com reachable'; break;
    case 'poi': res = await poi(a[0], a[1], Number(a[2] || 3)); break;
    case 'walk': res = await walk(a[0], a[1]); break;
    case 'transit': res = await transit(a[0], a[1], a[2], a[3]); break;
    case 'drive': res = await drive(a[0], a[1]); break;
    case 'pois': {
      const inp = JSON.parse(readFileSync(a[0], 'utf8')); res = {};
      for (const [id, kw] of Object.entries(inp.items)) {
        const top = (await poi(kw, inp.city, 1))[0];
        res[id] = top ? { query: kw, ...top } : { query: kw, name: null };
        process.stderr.write(`${id} ${kw} => ${top ? `${top.name} | ${top.district} | ${top.address}` : 'NOT FOUND'}\n`);
      }
      writeFileSync(a[1], JSON.stringify(res, null, 1)); res = `wrote ${a[1]} (check that each name/address is really the shop you meant)`; break;
    }
    case 'legs': res = await legs(JSON.parse(readFileSync(a[0], 'utf8'))); writeFileSync(a[1], JSON.stringify(res, null, 1)); res = `wrote ${a[1]}`; break;
    default: console.error('usage: see header of tools/travel/amap.mjs'); process.exit(2);
  }
  console.log(typeof res === 'string' ? res : JSON.stringify(res, null, 1));
}
main().catch((e) => { console.error(e.message); process.exit(1); });

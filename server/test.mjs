// node test.mjs : the server with a storage in memory and no internet.
import assert from 'node:assert/strict';
import worker, { Times } from './worker.js';

export function storage() {
  const data = new Map();
  let alarm = null;
  const copy = (v) => (v === undefined ? undefined : structuredClone(v));
  return {
    data,
    get: async (k) => copy(data.get(k)),
    put: async (k, v) => { data.set(k, copy(v)); },
    delete: async (k) => data.delete(k),
    list: async ({ prefix }) => new Map([...data].filter(([k]) => k.startsWith(prefix)).map(([k, v]) => [k, copy(v)])),
    getAlarm: async () => alarm,
    setAlarm: async (t) => { alarm = t; },
    takeAlarm: () => { const a = alarm; alarm = null; return a; },
  };
}

const APP = 'https://caynanshe63.github.io/maanshe-quran-app/';
const origin = 'https://caynanshe63.github.io';
const store = storage();
const object = new Times({ storage: store }, { APP });
const env = { APP, TIMES: { idFromName: (n) => n, get: () => ({ fetch: (u, o) => object.fetch(new Request(u, o)) }) } };
const call = (path, body, from = origin) => worker.fetch(new Request('https://x.dev' + path, body === undefined ? {}
  : { method: 'POST', headers: { Origin: from }, body: typeof body === 'string' ? body : JSON.stringify(body) }), env);

let clock = Date.UTC(2026, 11, 17, 9, 0, 20);
Date.now = () => clock;
const now = () => Math.floor(clock / 60000);
const sent = [];
let reply = () => 201;
globalThis.fetch = async (url, o) => { sent.push({ url, ...o }); return new Response(null, { status: reply(url) }); };
async function run() {
  clock = Math.max(clock, store.takeAlarm());
  await object.alarm();
}

const phone = (n) => `https://web.push.apple.com/phone-${n}`;
const phones = () => [...store.data.keys()].filter((k) => k.startsWith('phone:')).length;

// the key stays the same
const { key } = await (await call('/key')).json();
assert.equal((await (await call('/key')).json()).key, key);
assert.equal(Buffer.from(key, 'base64url').length, 65);

// what is refused
const t0 = now();
for (const [body, from, status] of [
  [{ endpoint: phone(1), times: [t0 + 5] }, 'https://other.example', 403],
  ['no json', origin, 400],
  [{ endpoint: 'https://example.com/x', times: [t0 + 5] }, origin, 400],
  [{ endpoint: 'https://example.com/?.push.apple.com/', times: [t0 + 5] }, origin, 400],
  [{ endpoint: phone(1), times: [] }, origin, 400],
  [{ endpoint: phone(1), times: [t0 - 5] }, origin, 400],
  [{ endpoint: phone(1), times: ['5'] }, origin, 400],
  [{ endpoint: phone(1), times: [t0 + 71 * 24 * 60] }, origin, 400],
  [{ endpoint: phone(1), times: Array.from({ length: 401 }, (_, i) => t0 + 1 + i) }, origin, 400],
]) assert.equal((await call('/times', body, from)).status, status, JSON.stringify(body).slice(0, 80));
assert.equal((await call('/else', {})).status, 404);
assert.equal(phones(), 0);

// each phone is woken at its own minutes, in order
assert.equal((await call('/times', { endpoint: phone(1), times: [t0 + 30, t0 + 10, t0 + 10] })).status, 200);
await call('/times', { endpoint: phone(2), times: [t0 + 5, t0 + 30] });
assert.equal(await store.getAlarm(), (t0 + 5) * 60000);
await run();
assert.deepEqual(sent.map((s) => s.url), [phone(2)]);
await run();
assert.deepEqual(sent.map((s) => s.url), [phone(2), phone(1)]);
assert.equal(now(), t0 + 10);

// the signature
const { Authorization, TTL } = sent[0].headers;
const [, words, sign, k] = Authorization.match(/^vapid t=([^.]+\.[^.]+)\.([^,]+), k=(.+)$/);
assert.equal(k, key);
assert.equal(TTL, '600');
const open = await crypto.subtle.importKey('raw', Buffer.from(key, 'base64url'), { name: 'ECDSA', namedCurve: 'P-256' }, false, ['verify']);
assert.ok(await crypto.subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, open, Buffer.from(sign, 'base64url'), Buffer.from(words)));
const claims = JSON.parse(Buffer.from(words.split('.')[1], 'base64url'));
assert.deepEqual([claims.aud, claims.sub], ['https://web.push.apple.com', APP]);

// a phone that turned it off is forgotten, by itself or by the answer 410
await call('/times', { endpoint: phone(3), times: [t0 + 30, t0 + 40] });
await call('/stop', { endpoint: phone(2) });
assert.equal(phones(), 2);
reply = (u) => (u === phone(3) ? 410 : 201);
sent.length = 0;
await run();
assert.deepEqual(sent.map((s) => s.url).sort(), [phone(1), phone(3)]);
assert.equal(phones(), 0);

// more phones than one run may call; a late run sends nothing old
reply = () => 201;
sent.length = 0;
const t1 = now() + 3;
for (let i = 0; i < 95; i++) await call('/times', { endpoint: phone(100 + i), times: [t1, t1 + 100] });
await run();
assert.equal(sent.length, 40);
await run();
await run();
assert.equal(new Set(sent.map((s) => s.url)).size, 95);
assert.equal(sent.length, 95);
clock = (t1 + 130) * 60000;
while (await store.getAlarm() !== null) await run();
assert.equal(sent.length, 95);
console.log('server: all right');

// Maanshe Quran — offline service worker.
// Install: downloads EVERY file listed in precache.json (written at build time
// by tool/gen_web_precache.py) and only succeeds when all of them arrived with
// the expected size. After that the app always loads from the phone; the
// network is never required again.
const PREFIX = 'maanshe-';

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const res = await fetch('precache.json', { cache: 'no-store' });
    const man = await res.json();
    const cache = await caches.open(PREFIX + man.version);
    for (const f of man.files) {
      const r = await fetch(f.url, { cache: 'reload' });
      if (!r.ok) throw new Error('fetch failed: ' + f.url);
      const blob = await r.clone().blob();
      if (f.size && blob.size !== f.size) throw new Error('incomplete: ' + f.url);
      await cache.put(new Request(f.url), r);
    }
    await cache.put('precache.json', new Response(JSON.stringify(man)));
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    // keep only the newest complete copy
    const mine = keys.filter((k) => k.startsWith(PREFIX));
    for (const k of mine.slice(0, -1)) await caches.delete(k);
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  event.respondWith((async () => {
    // cache first: works with no internet at all
    const hit = await caches.match(req, { ignoreSearch: true });
    if (hit) return hit;
    if (req.mode === 'navigate') {
      const index = await caches.match('index.html') || await caches.match('./');
      if (index) return index;
    }
    try {
      return await fetch(req);
    } catch (e) {
      return Response.error();
    }
  })());
});

// The app asks whether everything is stored: reply with "ready" or "missing".
self.addEventListener('message', (event) => {
  if (event.data !== 'offline-status') return;
  event.waitUntil((async () => {
    let status = 'missing';
    try {
      const m = await caches.match('precache.json');
      if (m) {
        const man = await m.json();
        status = 'ready';
        for (const f of man.files) {
          if (!(await caches.match(f.url))) { status = 'missing'; break; }
        }
      }
    } catch (e) { status = 'missing'; }
    event.source && event.source.postMessage({ offline: status });
  })());
});

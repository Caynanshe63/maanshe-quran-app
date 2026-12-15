// Maanshe Quran: serves the app from the phone, so no internet is needed.
// The files are downloaded by offline.js (resumable). A cache counts as
// complete only once it holds 'precache.json', which is written last.
const PREFIX = 'mq-';

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

async function completeCache() {
  const names = (await caches.keys()).filter((k) => k.startsWith(PREFIX));
  for (const name of names.reverse()) {
    const cache = await caches.open(name);
    if (await cache.match('precache.json')) return cache;
  }
  return null;
}

self.addEventListener('fetch', (event) => {
  const req = event.request;
  const url = new URL(req.url);
  if (req.method !== 'GET' || url.origin !== self.location.origin) return;
  // Update checks and update downloads must reach the server.
  if (url.pathname.endsWith('/precache.json') || url.searchParams.has('mq-v')) return;
  event.respondWith((async () => {
    const cache = await completeCache();
    if (cache) {
      const hit = await cache.match(req.mode === 'navigate' ? 'index.html' : req,
        { ignoreSearch: true });
      if (hit) return hit;
    }
    return fetch(req);
  })());
});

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

// A prayer time has come (server/worker.js). The message is empty: the times
// and the words are on the phone (web/phone.js). Every message must show
// something, otherwise the iPhone ends the notices.
self.addEventListener('push', (event) => {
  event.waitUntil((async () => {
    let notice = null;
    try {
      const kept = await (await caches.open('prayer-times')).match('prayer-times');
      const now = Date.now() / 60000;
      notice = (await kept.json()).filter((x) => x.at <= now + 1.5 && x.at > now - 30).pop();
    } catch (e) { /* nothing kept */ }
    await self.registration.showNotification(notice ? notice.title : 'Maanshe Quran', {
      body: notice ? notice.body : 'Waqtiga salaadda',
      icon: 'icons/Icon-192.png',
      tag: 'prayer',
      renotify: true,
    });
  })());
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil((async () => {
    const open = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (open.length) return open[0].focus();
    return self.clients.openWindow('./');
  })());
});

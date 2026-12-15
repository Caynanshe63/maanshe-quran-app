// Stores the whole app on the phone. Each file is checked (sha256) and kept as
// soon as it arrives, so a slow or broken connection resumes where it stopped.
// window.mqOffline is read by the app: 'ready', or the percentage stored.
(function () {
  if (!('serviceWorker' in navigator) || !('caches' in window)) return;
  const PREFIX = 'mq-';
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  window.mqOffline = '0';

  async function completeName() {
    for (const name of (await caches.keys()).filter((k) => k.startsWith(PREFIX))) {
      if (await (await caches.open(name)).match('precache.json')) return name;
    }
    return null;
  }

  async function sha256(buffer) {
    const d = new Uint8Array(await crypto.subtle.digest('SHA-256', buffer));
    return Array.from(d, (b) => b.toString(16).padStart(2, '0')).join('');
  }

  async function store(cache, file, bypass) {
    const url = bypass ? file.url + '?mq-v=' + file.sha256.slice(0, 12) : file.url;
    const res = await fetch(url, { cache: bypass ? 'reload' : 'default' });
    if (!res.ok) throw new Error(res.status + ' ' + file.url);
    const body = await res.arrayBuffer();
    if (await sha256(body) !== file.sha256) throw new Error('changed: ' + file.url);
    await cache.put(file.url, new Response(body, {
      headers: { 'Content-Type': res.headers.get('Content-Type') || 'application/octet-stream' },
    }));
  }

  async function sync() {
    const old = await completeName();
    if (old) window.mqOffline = 'ready';
    const res = await fetch('precache.json', { cache: 'no-store' });
    if (!res.ok) throw new Error('precache.json ' + res.status);
    const man = await res.json();
    const name = PREFIX + man.version;
    if (old === name) return;

    const cache = await caches.open(name);
    const total = man.files.reduce((a, f) => a + f.size, 0);
    let done = 0;
    for (const file of man.files) {
      if (!(await cache.match(file.url))) {
        try {
          await store(cache, file, !!old);
        } catch (e) {
          await store(cache, file, true); // stale copy: ask the server again
        }
      }
      done += file.size;
      if (!old) window.mqOffline = String(Math.min(99, Math.floor(done * 100 / total)));
    }
    await cache.put('precache.json', new Response(JSON.stringify(man)));
    await navigator.serviceWorker.ready;
    window.mqOffline = 'ready';
    for (const k of await caches.keys()) {
      if (/^(mq|maanshe)-/.test(k) && k !== name) await caches.delete(k);
    }
  }

  async function run() {
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {});
    for (let delay = 3000; ; delay = Math.min(delay * 2, 30000)) {
      try { await navigator.serviceWorker.register('sw.js'); await sync(); return; } catch (e) {
        if (window.mqOffline === 'ready') return; // already stored; try updating next time
        await wait(delay);
      }
    }
  }
  let started = false;
  let visible = false;
  function start() {
    if (!started) { started = true; run(); }
  }

  // Normal case: begin once the app is visible, so the files it just loaded
  // are reused instead of being downloaded twice.
  window.addEventListener('flutter-first-frame', () => { visible = true; start(); }, { once: true });

  // The connection dropped while the app itself was loading: fetch everything
  // with retries, show the progress on the splash screen, then open the app.
  async function rescue() {
    if (visible || started) return;
    start();
    const label = document.querySelector('#splash div');
    while (!visible) {
      if (window.mqOffline === 'ready') {
        // Once per session, so a real error cannot cause endless reloads.
        if (!sessionStorage.getItem('mq-reloaded')) {
          sessionStorage.setItem('mq-reloaded', '1');
          location.reload();
        }
        return;
      }
      if (label) label.textContent = 'Maanshe Quran · ' + window.mqOffline + '%';
      await wait(500);
    }
  }
  window.addEventListener('error', (e) => {
    if (e.target && e.target.tagName === 'SCRIPT') rescue();
  }, true);
  window.addEventListener('unhandledrejection', rescue);
  setTimeout(rescue, 90000);
})();

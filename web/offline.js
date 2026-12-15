// Stores the whole app on the phone, then opens it from there.
//
// First visit: every file is downloaded (several at once, from the fastest
// source that answers) while the splash shows the real progress. Each file is
// checked (sha256) and kept as soon as it arrives, so a slow or broken
// connection resumes where it stopped. Later visits open at once, without
// internet, and look for an update in the background.
// window.mqOffline is read by the app: 'ready', or the percentage stored.
(function () {
  const PREFIX = 'mq-';
  const STALL = 7000; // no data for this long: ask the other source as well
  const DEAD = 30000; // no data at all for this long: give up and retry
  const TYPES = { html: 'text/html; charset=utf-8', js: 'text/javascript', json: 'application/json',
    wasm: 'application/wasm', png: 'image/png', ttf: 'font/ttf', otf: 'font/otf' };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const $ = (id) => document.getElementById(id);

  // ---- splash and start-up -------------------------------------------------
  let launched = false;
  function show(percent, text) {
    if (!$('splash')) return;
    $('loading').style.visibility = 'visible';
    if (percent !== null) $('fill').style.width = percent + '%';
    $('msg').innerText = text;
  }
  const firstFrame = new Promise((r) => window.addEventListener('flutter-first-frame', r, { once: true }));
  firstFrame.then(() => { const s = $('splash'); if (s) s.remove(); });

  function launch() {
    if (launched) return;
    launched = true;
    const s = document.createElement('script');
    s.src = 'flutter_bootstrap.js';
    const failed = () => {
      if (!$('splash')) return;
      show(null, 'Could not open.\nTap here to try again.');
      $('splash').onclick = () => location.reload();
    };
    s.onerror = failed;
    document.body.appendChild(s);
    setTimeout(failed, 45000);
  }

  // ---- download ------------------------------------------------------------
  async function sha256(buffer) {
    const d = new Uint8Array(await crypto.subtle.digest('SHA-256', buffer));
    return Array.from(d, (b) => b.toString(16).padStart(2, '0')).join('');
  }

  // One source. onData(bytes so far) is called for every piece received.
  async function fromSource(url, file, signal, onData) {
    const res = await fetch(url, { signal, credentials: 'omit' });
    if (!res.ok) throw new Error(res.status + ' ' + url);
    let body;
    if (res.body && res.body.getReader) {
      const reader = res.body.getReader();
      const parts = [];
      let got = 0;
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        parts.push(value);
        got += value.length;
        onData(got);
      }
      body = await new Blob(parts).arrayBuffer();
    } else {
      body = await res.arrayBuffer();
    }
    if (await sha256(body) !== file.sha256) throw new Error('changed: ' + url);
    return body;
  }

  // Starts with the first source; when that fails or stalls, the next one
  // joins in and whichever finishes first wins.
  function download(file, allSources, onProgress) {
    const sources = allSources.slice();
    return new Promise((resolve, reject) => {
      const ctrl = new AbortController();
      let next = 0, running = 0, last = Date.now(), best = 0;
      const end = (fn, v) => { clearInterval(timer); fn(v); ctrl.abort(); };
      const add = () => {
        const url = sources[next++] + file.url + '?mq-v=' + file.sha256.slice(0, 12);
        running++;
        last = Date.now();
        fromSource(url, file, ctrl.signal, (got) => {
          last = Date.now();
          if (got > best) { best = got; onProgress(Math.min(best, file.size)); }
        }).then((body) => end(resolve, body), (e) => {
          running--;
          if (next < sources.length) add();
          else if (!running) end(reject, e);
        });
      };
      const timer = setInterval(() => {
        const idle = Date.now() - last;
        if (idle > STALL && next < sources.length) {
          // Let the remaining files begin with the other source.
          if (allSources[0] === sources[0]) allSources.push(allSources.shift());
          add();
        }
        else if (idle > DEAD) end(reject, new Error('no data: ' + file.url));
      }, 500);
      add();
    });
  }

  // A dropped connection is common: try a file a few times before giving up.
  async function downloadRetry(file, sources, onProgress) {
    for (let tries = 1; ; tries++) {
      try { return await download(file, sources, onProgress); } catch (e) {
        if (tries === 4 || navigator.onLine === false) throw e;
        await wait(400 * tries);
      }
    }
  }

  async function appCaches() {
    const out = [];
    for (const name of (await caches.keys()).filter((k) => k.startsWith(PREFIX))) {
      const cache = await caches.open(name);
      const man = await cache.match('precache.json');
      out.push({ name, cache, man: man ? await man.json() : null });
    }
    return out;
  }

  async function manifest() {
    const ctrl = new AbortController();
    const t = setTimeout(() => ctrl.abort(), 15000);
    try {
      const res = await fetch('precache.json', { cache: 'no-store', signal: ctrl.signal });
      if (!res.ok) throw new Error('precache.json ' + res.status);
      return await res.json();
    } finally { clearTimeout(t); }
  }

  // Brings the stored copy up to date. onPercent is called while downloading.
  async function sync(onPercent) {
    const man = await manifest();
    const name = PREFIX + man.version;
    const stored = await appCaches();
    if (stored.some((c) => c.name === name && c.man)) return;

    const cache = await caches.open(name);
    const sources = (man.mirror ? [man.mirror] : []).concat(new URL('./', document.baseURI).href);
    const total = man.files.reduce((a, f) => a + f.size, 0);
    const got = {};
    const report = (f, n) => {
      got[f.url] = n;
      onPercent(Math.min(99, Math.floor(Object.values(got).reduce((a, b) => a + b, 0) * 100 / total)));
    };
    const queue = man.files.slice().sort((a, b) => b.size - a.size);
    let failure = null;
    const worker = async () => {
      while (queue.length && !failure) {
        const f = queue.shift();
        try {
          if (!(await cache.match(f.url))) {
            // Unchanged since the stored version: copy instead of downloading.
            let body = null;
            for (const c of stored) {
              if (!c.man || !c.man.files.some((x) => x.url === f.url && x.sha256 === f.sha256)) continue;
              const hit = await c.cache.match(f.url);
              if (hit) body = await hit.arrayBuffer();
            }
            body = body || await downloadRetry(f, sources, (n) => report(f, n));
            await cache.put(f.url, new Response(body, {
              headers: { 'Content-Type': TYPES[f.url.split('.').pop()] || 'application/octet-stream' },
            }));
          }
          report(f, f.size);
        } catch (e) { failure = failure || e; }
      }
    };
    await Promise.all([worker(), worker(), worker(), worker()]);
    if (failure) throw failure;
    await cache.put('precache.json', new Response(JSON.stringify(man)));
    for (const k of await caches.keys()) {
      if (/^(mq|maanshe)-/.test(k) && k !== name) await caches.delete(k);
    }
  }

  // The service worker hands out the stored files; wait until it is in charge.
  async function controlled() {
    for (let i = 0; i < 50 && !navigator.serviceWorker.controller; i++) await wait(100);
  }

  async function main() {
    await navigator.serviceWorker.register('sw.js').catch(() => {});
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {});

    if ((await appCaches()).some((c) => c.man)) {
      window.mqOffline = 'ready';
      await controlled();
      launch();
      await firstFrame;
      await sync(() => {}).catch(() => {}); // no internet: try again next time
      return;
    }

    let percent = 0;
    const text = () => 'Downloading… ' + percent + '%\nOnly the first time';
    show(0, text());
    for (let delay = 1000; ; delay = Math.min(delay * 2, 15000)) {
      try {
        await navigator.serviceWorker.register('sw.js');
        await sync((p) => {
          if (p > percent) delay = 1000;
          percent = Math.max(percent, p);
          window.mqOffline = String(percent);
          show(percent, text());
        });
        break;
      } catch (e) {
        // No room or storage switched off (private tab): just open online.
        if (e && (e.name === 'QuotaExceededError' || e.name === 'SecurityError')) {
          window.mqOffline = undefined;
          return launch();
        }
        show(percent, percent + '% · waiting for internet…\nIt continues by itself');
        await wait(delay);
      }
    }
    window.mqOffline = 'ready';
    show(100, 'Opening…');
    await controlled();
    launch();
  }

  if (!('serviceWorker' in navigator) || !('caches' in window) || !window.crypto || !crypto.subtle) {
    launch();
  } else {
    window.mqOffline = '0';
    main().catch(launch);
  }
})();

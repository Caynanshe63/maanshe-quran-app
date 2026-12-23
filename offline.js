// Stores the whole app on the phone, then opens it from there.
//
// First visit: every file is downloaded (several at once, from the fastest
// source that answers) while the splash shows the real progress. Each file is
// checked (sha256) and kept as soon as it arrives, so a slow or broken
// connection resumes where it stopped. Later visits open at once, without
// internet, and look for an update in the background; it opens by itself.
// window.mqOffline: 'ready', or the percentage stored (for checking/tests).
(function () {
  const PREFIX = 'mq-';
  const TRIAL = 3000; // time a source gets to show its speed
  const PATIENCE = 4000; // expected wait above this: try another source
  const DEAD = 30000; // no data at all for this long: give up and retry
  const TYPES = { html: 'text/html; charset=utf-8', js: 'text/javascript', json: 'application/json',
    wasm: 'application/wasm', png: 'image/png', ttf: 'font/ttf', otf: 'font/otf' };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const $ = (id) => document.getElementById(id);

  // Interface language, saved by the app (Somali until the user chooses).
  const TEXT = {
    so: {
      down: (p) => 'Waa la soo dejinayaa… ' + p + '%\nMarka ugu horreysa oo keliya',
      wait: (p) => p + '% · internet ayaa la sugayaa…\nIskiis ayuu u sii wadanayaa',
      open: 'Waa la furayaa…',
      fail: 'Waa la furi waayay.\nTaabo si aad mar kale u isku daydo.',
      update: 'Cusboonaysii',
      fresh: 'Nooc cusub ayaa yimid',
      back: 'Waxaad ku soo noqonaysaa meeshii aad joogtay. Xogtaada waxba kama lumayaan.',
      updated: 'Waa la cusboonaysiiyay…',
      coming: (p) => 'Nooc cusub ayaa imanaya · ' + p + '%',
    },
    en: {
      down: (p) => 'Downloading… ' + p + '%\nOnly the first time',
      wait: (p) => p + '% · waiting for internet…\nIt continues by itself',
      open: 'Opening…',
      fail: 'Could not open.\nTap here to try again.',
      update: 'Update',
      fresh: 'A new version is here',
      back: 'You come back to where you are. Nothing of yours is lost.',
      updated: 'Updated…',
      coming: (p) => 'A new version is coming · ' + p + '%',
    },
  };
  function text() {
    let lang = null;
    try { lang = localStorage.getItem('mq-lang'); } catch (e) { /* storage off */ }
    return TEXT[lang] || TEXT.so;
  }

  // ---- splash and start-up -------------------------------------------------
  try {
    if (localStorage.getItem('mq-dark') !== '') document.documentElement.className = 'dark';
  } catch (e) { /* storage off */ }
  let launched = false;
  function show(percent, text) {
    if (!$('splash')) return;
    $('loading').style.visibility = 'visible';
    if (percent !== null) $('fill').style.width = percent + '%';
    $('msg').innerText = text;
  }
  const firstFrame = new Promise((r) => window.addEventListener('flutter-first-frame', r, { once: true }));
  firstFrame.then(() => { const s = $('splash'); if (s) s.remove(); });

  // ---- new version -----------------------------------------------------------
  // The app (lib/place.dart) keeps the place of the user in sessionStorage.
  // Once a new version is stored, "Update" covers the whole app; after the tap
  // the page loads again and the app goes back to that place. It waits while a
  // finger is on the screen, while something is typed and while a dialog or
  // the search is open ('mq-busy').
  const session = (k, v) => {
    try {
      if (v === undefined) return sessionStorage.getItem(k);
      sessionStorage.setItem(k, v);
      return v;
    } catch (e) { return null; }
  };
  const updated = session('mq-restore') !== null;
  let touched = 0, fingers = 0;
  for (const type of ['pointerdown', 'pointermove', 'wheel', 'keydown', 'touchstart', 'touchmove', 'touchend']) {
    window.addEventListener(type, (e) => {
      touched = Date.now();
      if (e.touches) fingers = e.touches.length;
    }, { capture: true, passive: true });
  }
  function quiet() {
    const a = document.activeElement;
    return Date.now() - touched > 1500 && !fingers && !session('mq-busy')
      && !(a && /^(INPUT|TEXTAREA)$/.test(a.tagName));
  }
  async function openNewVersion() {
    if ($('update')) return;
    while (!quiet() || document.hidden) await wait(250);
    const t = text();
    const box = document.createElement('div');
    box.id = 'update';
    box.setAttribute('role', 'dialog');
    box.setAttribute('aria-modal', 'true');
    const add = (tag, words) => {
      const e = document.createElement(tag);
      e.textContent = words;
      box.appendChild(e);
      return e;
    };
    const icon = document.createElement('img');
    icon.src = 'icons/Icon-192.png';
    icon.alt = '';
    box.appendChild(icon);
    add('b', t.fresh);
    add('p', t.back);
    const go = add('button', t.update);
    go.onclick = () => {
      go.disabled = true;
      session('mq-restore', '1'); // without storage the app opens at Home
      location.reload();
    };
    document.body.appendChild(box);
    go.focus();
  }

  // While a new version downloads, a small note above the bottom bar says
  // how far it is, so the app is left open a moment. Touches go through it.
  function coming(percent) {
    let note = $('coming');
    if (percent === null) { if (note) note.remove(); return; }
    if (!note) {
      note = document.createElement('div');
      note.id = 'coming';
      note.setAttribute('aria-live', 'polite');
      document.body.appendChild(note);
    }
    note.textContent = text().coming(percent);
  }

  function launch() {
    if (launched) return;
    launched = true;
    if (updated) show(100, text().updated);
    const s = document.createElement('script');
    s.src = 'flutter_bootstrap.js';
    const failed = () => {
      if (!$('splash')) return;
      show(null, text().fail);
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

  // Some networks reach one source ten times slower than another, so the speed
  // of every source is remembered (bytes/ms) and the best one is asked first.
  const speed = {};
  const byspeed = (list) => list.slice().sort((a, b) =>
    (b in speed ? speed[b] : 300) - (a in speed ? speed[a] : 300));

  // Downloads one file. If the source fails or is slow, the next one is tried
  // beside it for a moment and the slower of the two is dropped.
  function download(file, allSources, onProgress) {
    return new Promise((resolve, reject) => {
      const left = byspeed(allSources);
      let active = [], best = 0, last = Date.now();
      const rate = (a) => a.got / Math.max(1, Date.now() - a.start);
      const eta = (a) => (file.size - a.got) / Math.max(rate(a), 0.001);
      const age = (a) => Date.now() - a.start;
      const drop = (a) => { active = active.filter((x) => x !== a); a.ctrl.abort(); };
      const end = (fn, v) => { clearInterval(timer); active.slice().forEach(drop); fn(v); };
      const add = () => {
        const a = { source: left.shift(), ctrl: new AbortController(), start: Date.now(), got: 0 };
        active.push(a);
        fromSource(a.source + file.url + '?mq-v=' + file.sha256.slice(0, 12), file, a.ctrl.signal, (got) => {
          a.got = got;
          last = Date.now();
          if (got > best) { best = got; onProgress(Math.min(best, file.size)); }
        }).then((body) => {
          if (file.size > 200000) speed[a.source] = rate(a);
          end(resolve, body);
        }, (e) => {
          if (!active.includes(a)) return; // dropped on purpose
          speed[a.source] = 0;
          drop(a);
          if (left.length) add();
          else if (!active.length) end(reject, e);
        });
      };
      const timer = setInterval(() => {
        if (active.every((a) => age(a) > TRIAL)) {
          for (const a of active) speed[a.source] = rate(a);
          if (active.length > 1) {
            drop(active.slice().sort((a, b) => eta(b) - eta(a))[0]);
          } else if (left.length && eta(active[0]) > PATIENCE) {
            left.splice(0, left.length, ...byspeed(left));
            // Only a source that is not already known to be slower.
            if (!(speed[left[0]] < rate(active[0]))) add();
          }
        }
        if (Date.now() - last > DEAD) end(reject, new Error('no data: ' + file.url));
      }, 300);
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

  // Brings the stored copy up to date; true when a new version was stored.
  // onPercent is called while downloading.
  async function sync(onPercent) {
    const man = await manifest();
    const name = PREFIX + man.version;
    const stored = await appCaches();
    if (stored.some((c) => c.name === name && c.man)) return false;

    const cache = await caches.open(name);
    const sources = (man.mirrors || []).concat(new URL('./', document.baseURI).href);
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
    return true;
  }

  // The service worker hands out the stored files; wait until it is in charge.
  async function controlled() {
    for (let i = 0; i < 50 && !navigator.serviceWorker.controller; i++) await wait(100);
  }

  // Looks for a new version now, and whenever the app comes back to the front:
  // on a phone it often stays open for days.
  async function watch(checked) {
    let busy = false;
    const check = async () => {
      if (busy || document.hidden || Date.now() - checked < 60000) return;
      busy = true;
      try {
        const fresh = await sync((p) => coming(p));
        coming(null);
        if (fresh) await openNewVersion();
        checked = Date.now();
      } catch (e) { coming(null); /* no internet: next time */ }
      busy = false;
    };
    document.addEventListener('visibilitychange', check);
    window.addEventListener('pageshow', check);
    window.addEventListener('online', check);
    setInterval(check, 60000); // also while it stays open
    await check();
  }

  async function main() {
    await navigator.serviceWorker.register('sw.js').catch(() => {});
    if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(() => {});

    if ((await appCaches()).some((c) => c.man)) {
      window.mqOffline = 'ready';
      await controlled();
      launch();
      await firstFrame;
      await watch(0);
      return;
    }

    let percent = 0;
    show(0, text().down(0));
    for (let delay = 1000; ; delay = Math.min(delay * 2, 15000)) {
      try {
        await navigator.serviceWorker.register('sw.js');
        await sync((p) => {
          if (p > percent) delay = 1000;
          percent = Math.max(percent, p);
          window.mqOffline = String(percent);
          show(percent, text().down(percent));
        });
        break;
      } catch (e) {
        // No room or storage switched off (private tab): just open online.
        if (e && (e.name === 'QuotaExceededError' || e.name === 'SecurityError')) {
          window.mqOffline = undefined;
          return launch();
        }
        show(percent, text().wait(percent));
        await wait(delay);
      }
    }
    window.mqOffline = 'ready';
    show(100, text().open);
    await controlled();
    launch();
    await watch(Date.now());
  }

  if (!('serviceWorker' in navigator) || !('caches' in window) || !window.crypto || !crypto.subtle) {
    launch();
  } else {
    window.mqOffline = '0';
    main().catch(launch);
  }
})();

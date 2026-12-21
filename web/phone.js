// What only the browser of the phone can give the app: the compass and the
// notices of the prayer times. Called from lib/platform/phone_web.dart.
(function () {
  const TIMES = 'prayer-times'; // cache and its one entry, read by sw.js

  // An iPhone shows its question only during a touch. Flutter hears the touch
  // a moment before the browser counts it as one, so the question is put both
  // now and when the finger is lifted.
  function ask(question) {
    return new Promise((done) => {
      const types = ['touchend', 'click'];
      const end = (answer) => {
        clearTimeout(timer);
        for (const t of types) window.removeEventListener(t, put, true);
        done(answer);
      };
      const put = () => {
        Promise.resolve().then(question).then((a) => {
          if (a === 'granted' || a === 'denied') end(a);
        }, () => { /* not during a touch: the next one */ });
      };
      const timer = setTimeout(() => end('default'), 60000);
      for (const t of types) window.addEventListener(t, put, true);
      put();
    });
  }

  // ---- compass ---------------------------------------------------------------
  let stop = null;

  // onHeading: degrees clockwise from north to the top of the phone.
  function listen(onHeading) {
    let last = 0;
    const turned = (e) => {
      let h = null;
      if (typeof e.webkitCompassHeading === 'number') {
        if (e.webkitCompassAccuracy >= 0) h = e.webkitCompassHeading;
      } else if (e.absolute && typeof e.alpha === 'number') {
        h = 360 - e.alpha;
      }
      const now = Date.now();
      if (h === null || now - last < 50) return;
      last = now;
      onHeading(h % 360);
    };
    const type = 'ondeviceorientationabsolute' in window ? 'deviceorientationabsolute' : 'deviceorientation';
    window.addEventListener(type, turned);
    stop = () => window.removeEventListener(type, turned);
  }

  const compass = {
    // Whether the user has to be asked first (iPhone).
    asks: () => typeof DeviceOrientationEvent !== 'undefined'
      && typeof DeviceOrientationEvent.requestPermission === 'function',
    async start(onHeading) {
      compass.stop();
      if (typeof DeviceOrientationEvent === 'undefined') return false;
      if (compass.asks()
        && await ask(() => DeviceOrientationEvent.requestPermission()) !== 'granted') return false;
      compass.stop();
      listen(onHeading);
      return true;
    },
    stop() { if (stop) stop(); stop = null; },
  };

  // ---- notices of the prayer times ---------------------------------------------
  // The phone keeps the list of times with their words. The server gets the
  // minutes only, and at each of them wakes sw.js, which writes the notice.
  const able = () => 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
  const keep = (v) => {
    try {
      if (v === undefined) return localStorage.getItem('mq-notices');
      localStorage.setItem('mq-notices', v);
    } catch (e) { /* storage off */ }
    return null;
  };
  const registration = () => navigator.serviceWorker.getRegistration();

  async function send(server, path, body) {
    const ctrl = new AbortController();
    const t = setTimeout(() => ctrl.abort(), 20000);
    try {
      const res = await fetch(server + path, {
        method: body ? 'POST' : 'GET', body: body ? JSON.stringify(body) : undefined,
        credentials: 'omit', cache: 'no-store', signal: ctrl.signal,
      });
      if (!res.ok) throw new Error(path + ' ' + res.status);
      return await res.json();
    } finally { clearTimeout(t); }
  }

  function bytes(text) {
    const s = atob(text.replace(/-/g, '+').replace(/_/g, '/'));
    return Uint8Array.from(s, (c) => c.charCodeAt(0));
  }
  const same = (a, b) => a.length === b.length && a.every((x, i) => x === b[i]);

  async function give(server, list, mark) {
    const reg = await registration();
    const key = bytes((await send(server, '/key')).key);
    let sub = await reg.pushManager.getSubscription();
    if (sub && !same(new Uint8Array(sub.options.applicationServerKey || []), key)) {
      await sub.unsubscribe();
      sub = null;
    }
    sub = sub || await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key });
    const cache = await caches.open(TIMES);
    await cache.put(TIMES, new Response(list));
    await send(server, '/times', { endpoint: sub.endpoint, times: JSON.parse(list).map((x) => x.at) });
    keep(mark);
  }

  const notices = {
    // 'no': this browser cannot; 'denied': the user refused; 'on', 'off'.
    async state() {
      if (!able() || !await registration()) return 'no';
      if (Notification.permission === 'denied') return 'denied';
      const sub = await (await registration()).pushManager.getSubscription();
      return sub && keep() ? 'on' : 'off';
    },
    // list: JSON [{at: minute, title, body}]; mark: what it was made from.
    async on(server, list, mark) {
      if (await ask(() => Notification.requestPermission()) !== 'granted') return 'denied';
      try {
        await give(server, list, mark);
        return 'on';
      } catch (e) {
        console.warn(e);
        return 'failed';
      }
    },
    async off(server) {
      const reg = await registration();
      const sub = await reg.pushManager.getSubscription();
      keep('');
      await caches.delete(TIMES);
      if (!sub) return;
      const endpoint = sub.endpoint;
      await sub.unsubscribe(); // from now on nothing arrives
      await send(server, '/stop', { endpoint }).catch(() => {});
    },
    // New times when the day, the place or the language is another one.
    async renew(server, list, mark) {
      if (await notices.state() !== 'on' || keep() === mark) return;
      await give(server, list, mark).catch(() => { /* no internet: next time */ });
    },
  };

  // The screen stays on while the Quran moves by itself.
  let lock = null;
  let wanted = false;
  async function takeLock() {
    try {
      if (wanted && !lock && navigator.wakeLock) {
        lock = await navigator.wakeLock.request('screen');
        lock.addEventListener('release', () => { lock = null; });
      }
    } catch (e) { /* not allowed: the screen may dim */ }
  }
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') takeLock();
  });
  const awake = {
    set(on) {
      wanted = on;
      if (on) takeLock();
      else if (lock) { lock.release(); lock = null; }
    },
  };

  // A picture of an ayah or a link, through the phone's own sheet. Flutter hears the
  // touch a moment before the browser counts it as one: should the browser
  // refuse, it is asked again as the finger is lifted.
  const pictureOf = (png, name) => ({ files: [new File([png], name, { type: 'image/png' })] });
  async function toOthers(data) {
    const put = () => navigator.share(data).then(() => true);
    try {
      return await put();
    } catch (e) {
      if (e.name !== 'NotAllowedError') return false; // closed by the user
    }
    return new Promise((done) => {
      const again = () => {
        clearTimeout(timer);
        put().then(done, () => done(false));
      };
      const timer = setTimeout(() => {
        window.removeEventListener('click', again, true);
        done(false);
      }, 1000);
      window.addEventListener('click', again, { capture: true, once: true });
    });
  }
  const share = {
    able() {
      try {
        return !!(navigator.share && navigator.canShare
          && navigator.canShare(pictureOf(new Uint8Array(1), 'a.png')));
      } catch (e) { return false; }
    },
    picture: (png, name) => toOthers(pictureOf(png, name)),
    canLink: () => !!navigator.share,
    link: (url, title) => toOthers({ url, title }),
  };

  // On the home screen of an iPhone, a swipe from the edge is the app's own
  // way back. Safari has one too: it draws its picture of the page before,
  // which here is the start screen, over the app. So it gets no page before
  // (phone_web.dart), and no touch that starts at the edge.
  const ownBack = navigator.standalone === true;
  if (ownBack) {
    window.addEventListener('touchstart', (e) => {
      const x = e.touches[0].clientX;
      if (e.cancelable && (x < 24 || x > window.innerWidth - 24)) e.preventDefault();
    }, { capture: true, passive: false });
  }

  window.mqPhone = { compass, notices, awake, share, ownBack };
})();

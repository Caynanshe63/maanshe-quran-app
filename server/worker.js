// Maanshe Quran: wakes the phones at prayer times. A Cloudflare Worker.
//
// A phone sends the address its browser got for notices and the minutes of its
// prayer times, nothing else: no name, no city, no words. One object keeps
// them and sleeps until the next minute; then it sends an empty message to
// each phone whose time has come. The phone knows the words (web/sw.js).
//
//   GET  /key                        the public key the browser asks for
//   POST /times {endpoint, times}    minutes since 1970, at most 400
//   POST /stop  {endpoint}

// The notice services of the browsers: messages go nowhere else.
const SERVICES = /^https:\/\/([a-z0-9-]+\.push\.apple\.com|fcm\.googleapis\.com|updates\.push\.services\.mozilla\.com|[a-z0-9.-]+\.notify\.windows\.com)\//;
const MOST_TIMES = 400;
const MOST_PHONES = 5000;
const AHEAD = 70 * 24 * 60; // minutes
const AT_ONCE = 40; // a free Worker may call out 50 times in one run
const LATE = 10; // minutes after which a notice is of no use

const minute = () => Math.floor(Date.now() / 60000);

function base64url(data) {
  const b = typeof data === 'string' ? new TextEncoder().encode(data) : new Uint8Array(data);
  return btoa(String.fromCharCode(...b)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export default {
  async fetch(request, env) {
    const origin = new URL(env.APP).origin;
    const headers = {
      'Access-Control-Allow-Origin': origin,
      'Access-Control-Allow-Headers': 'Content-Type',
      'Content-Type': 'application/json',
    };
    const answer = (status, body) => new Response(JSON.stringify(body), { status, headers });
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    const path = new URL(request.url).pathname;
    const times = env.TIMES.get(env.TIMES.idFromName('all'));
    if (request.method === 'GET' && path === '/key') {
      return answer(200, await (await times.fetch('https://times/key')).json());
    }
    if (request.method !== 'POST' || (path !== '/times' && path !== '/stop')) return answer(404, {});
    if (request.headers.get('Origin') !== origin) return answer(403, {});

    let body;
    try {
      const text = await request.text();
      if (text.length > 20000) return answer(413, {});
      body = JSON.parse(text);
    } catch (e) { return answer(400, {}); }
    const endpoint = body && body.endpoint;
    if (typeof endpoint !== 'string' || endpoint.length > 1000 || !SERVICES.test(endpoint)) return answer(400, {});
    let list = [];
    if (path === '/times') {
      if (!Array.isArray(body.times) || body.times.length > MOST_TIMES) return answer(400, {});
      const now = minute();
      list = [...new Set(body.times)].sort((a, b) => a - b);
      if (!list.every((t) => Number.isInteger(t) && t < now + AHEAD)) return answer(400, {});
      list = list.filter((t) => t > now);
      if (!list.length) return answer(400, {});
    }
    const res = await times.fetch('https://times' + path, {
      method: 'POST', body: JSON.stringify({ endpoint, times: list }),
    });
    return answer(res.status, {});
  },
};

export class Times {
  constructor(state, env) {
    this.storage = state.storage;
    this.app = env.APP;
  }

  async keys() {
    let k = await this.storage.get('key');
    if (!k) {
      const pair = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify']);
      k = {
        secret: await crypto.subtle.exportKey('jwk', pair.privateKey),
        open: base64url(await crypto.subtle.exportKey('raw', pair.publicKey)),
      };
      await this.storage.put('key', k);
    }
    return k;
  }

  async name(endpoint) {
    return 'phone:' + base64url(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(endpoint)));
  }

  async fetch(request) {
    const path = new URL(request.url).pathname;
    if (path === '/key') return Response.json({ key: (await this.keys()).open });
    const { endpoint, times } = await request.json();
    const name = await this.name(endpoint);
    if (path === '/stop') {
      await this.storage.delete(name);
      return Response.json({});
    }
    if (!await this.storage.get(name)
      && (await this.storage.list({ prefix: 'phone:' })).size >= MOST_PHONES) return new Response('{}', { status: 503 });
    await this.storage.put(name, { endpoint, times });
    const set = await this.storage.getAlarm();
    if (set === null || times[0] * 60000 < set) await this.storage.setAlarm(times[0] * 60000);
    return Response.json({});
  }

  async alarm() {
    const now = minute();
    const phones = await this.storage.list({ prefix: 'phone:' });
    const due = [];
    let next = Infinity;
    for (const [name, p] of phones) {
      if (p.times[0] > now) {
        next = Math.min(next, p.times[0]);
      } else if (due.length === AT_ONCE) {
        next = now; // the rest at once, in another run
      } else {
        const last = p.times.filter((t) => t <= now).pop();
        const left = p.times.filter((t) => t > now);
        // Written down first: a run that is repeated sends nothing twice.
        if (left.length) await this.storage.put(name, { endpoint: p.endpoint, times: left });
        else await this.storage.delete(name); // the app was not opened for two months
        if (left.length) next = Math.min(next, left[0]);
        due.push([name, p.endpoint, now - last <= LATE]);
      }
    }
    if (next !== Infinity) await this.storage.setAlarm(Math.max(next * 60000, Date.now()));
    const tokens = {};
    await Promise.all(due.filter((d) => d[2]).map(async ([name, endpoint]) => {
      const to = new URL(endpoint).origin;
      const token = await (tokens[to] = tokens[to] || this.token(to));
      const status = await this.send(endpoint, token);
      if (status === 404 || status === 410) await this.storage.delete(name); // turned off on the phone
      else if (status >= 300) console.log('not sent', to, status);
    }));
  }

  async send(endpoint, token) {
    try {
      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { Authorization: token, TTL: String(LATE * 60), Urgency: 'high' },
      });
      await res.arrayBuffer();
      return res.status;
    } catch (e) { return 599; }
  }

  // The signature that lets this server, and no other, write to the phones.
  async token(audience) {
    const { secret, open } = await this.keys();
    const key = await crypto.subtle.importKey('jwk', secret, { name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign']);
    const claims = { aud: audience, exp: Math.floor(Date.now() / 1000) + 12 * 3600, sub: this.app };
    const words = base64url(JSON.stringify({ typ: 'JWT', alg: 'ES256' })) + '.' + base64url(JSON.stringify(claims));
    const sign = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, key, new TextEncoder().encode(words));
    return `vapid t=${words}.${base64url(sign)}, k=${open}`;
  }
}

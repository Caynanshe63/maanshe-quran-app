// "Install" on the first visits: puts Maanshe Quran on the home screen.
//
// Android (and Chrome on a computer): the browser's own install window opens
// at a tap (beforeinstallprompt). iPhone and iPad have no such window: a
// page cannot add itself, so the three steps of Safari are shown instead.
// Not shown inside the installed app. "Not now" hides it for a week.
(function () {
  const KEY = 'mq-install';
  const WEEK = 7 * 24 * 3600 * 1000;
  const store = (v) => {
    try {
      if (v === undefined) return localStorage.getItem(KEY);
      localStorage.setItem(KEY, v);
    } catch (e) { /* storage off */ }
    return null;
  };
  const installed = () => navigator.standalone === true
    || (window.matchMedia && matchMedia('(display-mode: standalone)').matches);
  if (installed()) return;
  const later = Number(store() || 0);
  if (store() === 'done' || Date.now() - later < WEEK) return;

  const apple = /iPhone|iPad|iPod/.test(navigator.userAgent)
    || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

  const TEXT = {
    so: {
      title: 'Ku rakib Maanshe Quran',
      sub: 'Shaashadda hore ayuu kaaga soo baxayaa sida app kale',
      go: 'Ku rakib',
      later: 'Hadda maya',
      steps: [
        'Taabo badhanka wadaagista ⬆ (hoose ama kore)',
        'Dooro «Add to Home Screen» · «Ku dar Shaashadda Hore»',
        'Taabo «Add» · «Ku dar»',
      ],
      ok: 'Waa fahmay',
    },
    en: {
      title: 'Install Maanshe Quran',
      sub: 'It goes on your home screen like any app',
      go: 'Install',
      later: 'Not now',
      steps: [
        'Tap the Share button ⬆ (at the bottom or the top)',
        'Choose «Add to Home Screen»',
        'Tap «Add»',
      ],
      ok: 'Got it',
    },
  };
  const t = () => {
    let lang = null;
    try { lang = localStorage.getItem('mq-lang'); } catch (e) { /* storage off */ }
    return TEXT[lang] || TEXT.so;
  };

  const css = document.createElement('style');
  css.textContent = `
    #install { position: fixed; z-index: 10; left: 10px; right: 10px;
      top: calc(env(safe-area-inset-top) + 8px); max-width: 460px; margin: 0 auto;
      display: flex; align-items: center; gap: 12px; padding: 12px 12px 12px 14px;
      border-radius: 18px; background: #FFF8EE; color: #221e19;
      box-shadow: 0 6px 24px rgba(0,0,0,.28); font: 14px -apple-system, system-ui, sans-serif; }
    #install img { width: 46px; height: 46px; border-radius: 11px; flex: none; }
    #install .words { flex: 1; min-width: 0; }
    #install b { display: block; font-size: 16px; margin-bottom: 2px; }
    #install .sub { color: #6e665a; line-height: 18px; }
    #install .buttons { display: flex; flex-direction: column; gap: 6px; flex: none; }
    #install button { border: 0; border-radius: 12px; font: 700 14px -apple-system, system-ui, sans-serif; }
    #install .go { background: #8A5A2B; color: #FFF8EE; padding: 10px 16px; }
    #install .later { background: none; color: #6e665a; padding: 4px; font-weight: 500; }
    #install ol { margin: 8px 0 4px; padding-left: 22px; line-height: 22px; }
    #install.steps { flex-wrap: wrap; align-items: flex-start; }
    #install.steps .buttons { width: 100%; }
    .dark #install { background: #2A221A; color: #F2E8D9; }
    .dark #install .sub, .dark #install .later { color: #B5A690; }
    .dark #install .go { background: #D4A373; color: #2B1A0C; }`;
  document.head.appendChild(css);

  let prompt = null; // the browser's install window, where there is one
  let box = null;
  const close = () => { if (box) box.remove(); box = null; };

  function el(tag, cls, words) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (words) e.textContent = words;
    return e;
  }

  function show() {
    if (box || installed()) return;
    const w = t();
    box = el('div');
    box.id = 'install';
    box.setAttribute('role', 'dialog');
    const icon = el('img');
    icon.src = 'icons/Icon-192.png';
    icon.alt = '';
    const words = el('div', 'words');
    words.append(el('b', null, w.title), el('div', 'sub', w.sub));
    const buttons = el('div', 'buttons');
    const go = el('button', 'go', w.go);
    const no = el('button', 'later', w.later);
    buttons.append(go, no);
    box.append(icon, words, buttons);
    no.onclick = () => { store(String(Date.now())); close(); };
    go.onclick = async () => {
      if (prompt) {
        const p = prompt;
        prompt = null;
        p.prompt();
        const choice = await p.userChoice.catch(() => null);
        if (choice && choice.outcome === 'accepted') store('done');
        close();
        return;
      }
      // iPhone: the steps, in place of the words
      const list = el('ol');
      for (const s of w.steps) list.appendChild(el('li', null, s));
      words.replaceChildren(el('b', null, w.title), list);
      box.classList.add('steps');
      go.textContent = w.ok;
      no.remove();
      go.onclick = () => { store(String(Date.now())); close(); };
    };
    document.body.appendChild(box);
  }

  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault(); // our own button opens it
    prompt = e;
    setTimeout(show, 1500);
  });
  window.addEventListener('appinstalled', () => { store('done'); close(); });
  if (apple) setTimeout(show, 2500);
})();

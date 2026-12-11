'use strict';
/* 日本語 Dojo — web version. Reuses the same JSON content as the iOS app. */

// ---------- helpers ----------
const $ = s => document.querySelector(s);
// Make append/replaceChildren accept nested arrays and skip null/false (like JSX children).
const norm = a => a.flat(Infinity).filter(k => k != null && k !== false);
for (const m of ['append', 'prepend', 'replaceChildren']) {
  const orig = Element.prototype[m];
  Element.prototype[m] = function (...a) { return orig.apply(this, norm(a)); };
}
function h(tag, attrs, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v == null || v === false) continue;
    if (k === 'class') e.className = v;
    else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
    else if (k === 'html') e.innerHTML = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  e.append(...norm(kids));
  return e;
}
const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0; [a[i], a[j]] = [a[j], a[i]]; } return a; };
const sample = (a, n) => shuffle(a).slice(0, n);
const first = s => (s || '').split(/[,;]/)[0].trim();
const isKanji = c => c >= '一' && c <= '鿿';
const sameDay = (a, b) => new Date(a).toDateString() === new Date(b).toDateString();

const LEVELS = { n5: 'Beginner', n4: 'Elementary', n3: 'Intermediate', n2: 'Upper intermediate', n1: 'Advanced' };
const PASS = { n5: [80, 38, 19], n4: [90, 38, 19] }; // [total, knowledge min, listening min]
const passMarks = lv => PASS[lv] || [95, 19, 19];

// ---------- state (localStorage) ----------
// Profiles: several named learners can share one device. Each has its own progress blob.
const LEGACY_KEY = 'nihongodojo.web.v1', REG_KEY = 'nihongodojo.profiles';
const dataKey = id => `nihongodojo.web.v1.${id}`;
const blank = () => ({ level: 'n5', goal: 20, examDate: null, cards: {}, exams: [], drills: [], xp: 0, streak: 0, lastDay: null, today: 0, todayDay: null, weak: [] });
const loadReg = () => { try { return JSON.parse(localStorage.getItem(REG_KEY)); } catch { return null; } };
let REG = loadReg();
if (!REG || !REG.list?.length) {
  REG = { current: 'p1', list: [{ id: 'p1', name: 'Me', created: Date.now(), lastBackup: null }] };
  const old = localStorage.getItem(LEGACY_KEY); // migrate progress saved before profiles existed
  if (old) { localStorage.setItem(dataKey('p1'), old); localStorage.removeItem(LEGACY_KEY); }
  localStorage.setItem(REG_KEY, JSON.stringify(REG));
}
const saveReg = () => localStorage.setItem(REG_KEY, JSON.stringify(REG));
const curProfile = () => REG.list.find(p => p.id === REG.current) || REG.list[0];
const KEY = dataKey(curProfile().id);
function sanitize(raw) { // merge untrusted/old data onto defaults and fix types
  const d = blank(), o = raw && typeof raw === 'object' ? raw : {};
  for (const k of Object.keys(d)) if (k in o && o[k] != null && typeof o[k] === typeof d[k] && Array.isArray(o[k]) === Array.isArray(d[k])) d[k] = o[k];
  for (const k of ['level', 'examDate', 'lastDay', 'todayDay']) if (k in o) d[k] = o[k];
  if (!LEVELS[d.level]) d.level = 'n5';
  return d;
}
function readData(id) { try { return sanitize(JSON.parse(localStorage.getItem(dataKey(id)) || '{}')); } catch { return blank(); } }
const S = Object.assign(blank(), readData(curProfile().id));
const save = () => { localStorage.setItem(KEY, JSON.stringify(S)); };
const newId = () => 'p' + Date.now().toString(36) + Math.random().toString(36).slice(2, 5);
function switchProfile(id) { REG.current = id; saveReg(); location.hash = '#/home'; location.reload(); }
function addProfile(name, state) {
  const id = newId(); REG.list.push({ id, name: name.trim().slice(0, 30) || 'Learner', created: Date.now(), lastBackup: null });
  localStorage.setItem(dataKey(id), JSON.stringify(sanitize(state))); saveReg(); return id;
}
if (navigator.storage?.persist) navigator.storage.persist().catch(() => {}); // ask the browser not to evict our data
function rollDay() {
  if (S.todayDay && !sameDay(S.todayDay, Date.now())) S.today = 0;
  if (S.lastDay && !sameDay(S.lastDay, Date.now()) && !sameDay(S.lastDay, Date.now() - 864e5)) S.streak = 0;
}
function markStudied() {
  rollDay();
  if (!S.lastDay || !sameDay(S.lastDay, Date.now())) { S.streak++; S.lastDay = Date.now(); }
  S.todayDay = Date.now();
}
const INTERVALS = [0, 1, 2, 4, 8, 16];
const isDue = id => (S.cards[id]?.due ?? 0) <= Date.now();
function review(id, knew) {
  const c = S.cards[id] || { box: 0, due: 0 };
  c.box = knew ? Math.min(c.box + 1, 5) : 0;
  c.due = knew ? Date.now() + INTERVALS[c.box] * 864e5 : Date.now() + 6e5;
  S.cards[id] = c; S.today++; S.xp += knew ? 10 : 2; markStudied(); save();
}
function noteQuestion(id, ok) {
  const i = S.weak.indexOf(id);
  if (ok && i >= 0) S.weak.splice(i, 1);
  if (!ok && i < 0) S.weak.push(id);
}
function recordDrill(kind, correct, total) { S.drills.push({ date: Date.now(), kind, correct, total }); S.xp += correct * 5; markStudied(); save(); }
rollDay();

// ---------- data ----------
const cache = {};
async function data(name) {
  if (!cache[name]) {
    cache[name] = fetch(`data/${name}.json`).then(r => r.ok ? r.json() : []).catch(() => []);
  }
  return cache[name];
}
const D = {
  vocab: () => data(`${S.level}_vocab`), kanji: () => data(`${S.level}_kanji`), sentences: () => data(`${S.level}_sentences`),
  lessons: () => data(`${S.level}_lessons`), gq: () => data(`${S.level}_grammar_questions`), mocks: () => data(`${S.level}_mock_tests`),
  strokes: () => data(`${S.level}_strokes`), kana: () => data('n5_kana'),
};
const qid = q => q.prompt + '|' + [...q.choices].sort().join('|');

// ---------- speech ----------
const Speech = {
  voice: null,
  init() { const pick = () => { this.voice = speechSynthesis.getVoices().find(v => v.lang.startsWith('ja')) || null; }; if ('speechSynthesis' in window) { pick(); speechSynthesis.onvoiceschanged = pick; } },
  speak(text, who = 'N', rate = 0.9) {
    if (!('speechSynthesis' in window)) return;
    const u = new SpeechSynthesisUtterance(text); u.lang = 'ja-JP'; if (this.voice) u.voice = this.voice;
    u.rate = rate; u.pitch = who === 'F' ? 1.4 : who === 'M' ? 0.7 : 1; speechSynthesis.speak(u);
  },
  script(lines) { this.stop(); lines.forEach(l => this.speak(l.text, l.who, 0.85)); },
  stop() { if ('speechSynthesis' in window) speechSynthesis.cancel(); },
};
Speech.init();
const spk = (text, who) => h('button', { class: 'spk', 'aria-label': 'Play', onclick: e => { e.stopPropagation(); Speech.stop(); Speech.speak(text, who); } }, '🔊');

// ---------- router ----------
const view = $('#view');
const routes = [];
const route = (re, fn) => routes.push([re, fn]);
let cleanup = null;
function setHeader(title, back, actions) {
  $('#title').textContent = title;
  const b = $('#back'); b.hidden = !back; b.onclick = () => (back === true ? history.back() : (location.hash = back));
  const a = $('#actions'); a.replaceChildren(...(actions ? [].concat(actions) : []));
}
async function render() {
  if (cleanup) { cleanup(); cleanup = null; }
  Speech.stop();
  const path = location.hash.slice(1) || '/home';
  document.querySelectorAll('#tabs a').forEach(a => a.classList.toggle('on', path.startsWith('/' + a.dataset.tab) || (a.dataset.tab === 'practice' && path.startsWith('/quiz')) || (a.dataset.tab === 'exam' && path.startsWith('/exam'))));
  for (const [re, fn] of routes) {
    const m = path.match(re);
    if (m) { view.replaceChildren(); view.scrollTop = 0; try { await fn(...m.slice(1).map(decodeURIComponent)); } catch (e) { view.replaceChildren(h('div', { class: 'card' }, 'Something went wrong: ' + e.message)); console.error(e); } return; }
  }
  location.hash = '#/home';
}
window.addEventListener('hashchange', render);

const levelMenu = () => {
  const s = h('select', { 'aria-label': 'JLPT level', onchange: e => { S.level = e.target.value; save(); render(); } },
    Object.keys(LEVELS).map(l => h('option', { value: l, selected: l === S.level }, l.toUpperCase())));
  s.style.width = 'auto'; s.style.margin = '0'; s.style.padding = '6px'; return s;
};
const link = (href, title, sub) => h('a', { href }, h('div', {}, h('div', { class: 't' }, title), sub && h('div', { class: 's' }, sub)));
const empty = msg => h('div', { class: 'card mut' }, msg);

// ---------- home ----------
route(/^\/home$/, async () => {
  setHeader('日本語 Dojo', false, [levelMenu(), h('a', { href: '#/settings', style: 'margin-left:10px' }, '⚙︎')]);
  const [v, k, l] = await Promise.all([D.vocab(), D.kanji(), D.lessons()]);
  rollDay();
  const due = v.filter(x => isDue(x.id)).length;
  const pct = Math.min(S.today / Math.max(S.goal, 1), 1) * 100;
  const days = S.examDate ? Math.ceil((new Date(S.examDate) - Date.now()) / 864e5) : null;
  view.append(
    h('div', { class: 'card' }, h('div', { class: 'row' }, h('div', { class: 'big sp' }, 'JLPT ' + S.level.toUpperCase()), h('a', { href: '#/profiles', style: 'color:var(--red);text-decoration:none;font-size:14px' }, '👤 ' + curProfile().name)), h('div', { class: 'mut' }, `${LEVELS[S.level]} · ${v.length} words · ${k.length} kanji · ${l.length} grammar lessons`)),
    h('div', { class: 'card' }, h('b', {}, 'Daily goal'), h('div', { class: 'bar' }, h('i', { style: `width:${pct}%` })), h('div', { class: 'mut' }, `${S.today} / ${S.goal} cards today`)),
    h('div', { class: 'tiles' },
      h('div', { class: 'tile' }, h('b', {}, '🔥 ' + S.streak), 'Streak'),
      h('div', { class: 'tile' }, h('b', {}, '⭐ ' + S.xp), 'XP'),
      days != null ? h('div', { class: 'tile' }, h('b', {}, '📅 ' + Math.max(days, 0) + 'd'), 'Exam in') : h('div', { class: 'tile' }, h('b', {}, '🧠 ' + Object.values(S.cards).filter(c => c.box >= 3).length), 'Learned')),
    S.xp > 50 && (!curProfile().lastBackup || Date.now() - curProfile().lastBackup > 14 * 864e5) && h('a', { class: 'card', href: '#/profiles', style: 'display:block;color:var(--fg);text-decoration:none' }, '💾 You have not backed up your progress recently. ', h('b', { style: 'color:var(--red)' }, 'Back up now')),
    h('a', { class: 'btn', href: '#/learn/flash/due' }, `Review due words (${due} due)`),
    h('div', { class: 'card' }, h('b', {}, 'Study plan'), h('div', { class: 'mut', style: 'white-space:pre-line;margin-top:6px' }, '1. Learn hiragana and katakana\n2. Work through vocabulary, kanji and grammar\n3. Practise listening, reading and writing daily\n4. Take the mock exams in order and review every mistake')));
});

// ---------- learn hub ----------
route(/^\/learn$/, async () => {
  setHeader('Learn', false, levelMenu());
  const [v, k, l] = await Promise.all([D.vocab(), D.kanji(), D.lessons()]);
  view.append(h('div', { class: 'list' },
    link('#/learn/kana', 'Hiragana & Katakana', 'Charts, sound, quiz'),
    link('#/learn/vocab', 'Vocabulary', `${v.length} ${S.level.toUpperCase()} words with audio and examples`),
    link('#/learn/flash', 'Flashcards', 'Spaced repetition'),
    link('#/learn/kanji', 'Kanji', `${k.length} kanji with stroke order and writing`),
    link('#/learn/grammar', 'Grammar', l.length ? `${l.length} lessons with examples` : 'Not available yet for this level')));
});

// kana
route(/^\/learn\/kana$/, async () => {
  setHeader('Kana', '#/learn');
  const kana = await D.kana(); let kata = false, group = 'Basic';
  const box = h('div');
  const draw = () => {
    box.replaceChildren(
      h('div', { class: 'seg' }, ['Hiragana', 'Katakana'].map(n => h('button', { class: (n === 'Katakana') === kata ? 'on' : '', onclick: () => { kata = n === 'Katakana'; draw(); } }, n))),
      h('div', { class: 'seg' }, ['Basic', 'Dakuten', 'Combinations'].map(g => h('button', { class: g === group ? 'on' : '', onclick: () => { group = g; draw(); } }, g))),
      h('div', { class: 'grid' }, kana.filter(x => x.group === group).map(x => h('button', { class: 'cell', onclick: () => { Speech.stop(); Speech.speak(x.hira); } }, h('b', {}, kata ? x.kata : x.hira), h('small', {}, x.romaji)))),
      h('button', { class: 'btn', onclick: () => { location.hash = '#/quiz/kana'; } }, 'Kana quiz'));
  };
  draw(); view.append(box);
});

// vocab list
route(/^\/learn\/vocab$/, async () => {
  setHeader('Vocabulary', '#/learn');
  const v = await D.vocab(); const out = h('div', { class: 'list' });
  const input = h('input', { type: 'search', placeholder: 'Search word, reading or meaning' });
  const show = () => {
    const t = input.value.trim().toLowerCase();
    const items = (t ? v.filter(x => x.word.includes(t) || x.reading.includes(t) || x.meaning.toLowerCase().includes(t)) : v).slice(0, 150);
    out.replaceChildren(...items.map(x => h('div', { class: 'item', onclick: () => { location.hash = '#/learn/vocab/' + x.id; } },
      h('div', { class: 'sp' }, h('div', { class: 't' }, `${x.word}　${x.reading}`), h('div', { class: 's' }, x.meaning)), spk(x.reading))));
    if (!items.length) out.replaceChildren(empty('No matches.'));
  };
  input.oninput = show; show(); view.append(input, out);
});
route(/^\/learn\/vocab\/([^/]+)$/, async id => {
  const x = (await D.vocab()).find(a => a.id === id); setHeader(x.word, true);
  view.append(h('div', { class: 'card' }, h('div', { class: 'row' }, h('div', { class: 'big sp' }, x.word), spk(x.reading)), h('div', {}, x.reading), h('div', { class: 'mut' }, x.pos), h('p', {}, x.meaning),
    x.examples.map(e => h('div', { class: 'ex' }, h('div', { class: 'row' }, h('div', { class: 'sp' }, e.ja), spk(e.ja)), h('div', { class: 'mut' }, e.en)))));
});

// flashcards
route(/^\/learn\/flash(?:\/(due))?$/, async due => {
  setHeader(due ? 'Due words' : 'Flashcards', '#/learn');
  const all = await D.vocab(); let deck = shuffle(all.filter(x => !due || isDue(x.id))).slice(0, 30); let i = 0, shown = false;
  if (!deck.length) { view.append(empty('Nothing due right now. 🎉')); return; }
  const box = h('div');
  const draw = () => {
    if (i >= deck.length) { box.replaceChildren(h('div', { class: 'card' }, h('h2', {}, 'Session complete'), h('p', {}, `${deck.length} cards reviewed.`)), h('a', { class: 'btn', href: '#/learn' }, 'Done')); return; }
    const x = deck[i];
    box.replaceChildren(h('div', { class: 'mut' }, `${i + 1} / ${deck.length}`), h('div', { class: 'bar' }, h('i', { style: `width:${i / deck.length * 100}%` })),
      h('div', { class: 'card flash', onclick: () => { shown = true; draw(); } },
        h('div', { class: 'w' }, x.word),
        shown ? [h('div', { style: 'font-size:22px' }, x.reading), h('div', {}, x.meaning), x.examples[0] && h('div', { class: 'ex' }, x.examples[0].ja, h('div', { class: 'mut' }, x.examples[0].en))] : h('div', { class: 'mut' }, 'Tap to reveal'),
        spk(x.reading)),
      shown && h('div', { class: 'row' }, h('button', { class: 'btn sec', onclick: () => { review(x.id, false); i++; shown = false; draw(); } }, 'Again'), h('button', { class: 'btn', onclick: () => { review(x.id, true); i++; shown = false; draw(); } }, 'Got it')));
    if (!shown) Speech.speak(x.reading);
  };
  draw(); view.append(box);
});

// kanji
route(/^\/learn\/kanji$/, async () => {
  setHeader('Kanji', '#/learn'); const k = await D.kanji();
  if (!k.length) { view.append(empty('No kanji for this level.')); return; }
  view.append(h('div', { class: 'grid' }, k.map(x => h('button', { class: 'cell', onclick: () => { location.hash = '#/learn/kanji/' + x.codepoint; } }, h('b', {}, x.kanji), h('small', {}, x.meanings[0] || '')))));
});
route(/^\/learn\/kanji\/([^/]+)$/, async cp => {
  const [ks, st] = await Promise.all([D.kanji(), D.strokes()]); const k = ks.find(a => a.codepoint === cp); setHeader(k.kanji, '#/learn/kanji');
  const paths = st[cp] || []; const NS = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(NS, 'svg'); svg.setAttribute('viewBox', '0 0 109 109');
  const mk = (d, col, op) => { const p = document.createElementNS(NS, 'path'); p.setAttribute('d', d); p.setAttribute('stroke', col); p.setAttribute('opacity', op); p.setAttribute('pathLength', '1'); return p; };
  const pad = h('div', { class: 'draw' }, svg);
  let timer = null;
  const animate = () => {
    clearTimeout(timer); svg.replaceChildren();
    paths.forEach((d, i) => { const p = mk(d, 'var(--fg)', 1); p.style.strokeDasharray = 1; p.style.strokeDashoffset = 1; p.style.transition = 'stroke-dashoffset .5s ease'; p.style.transitionDelay = (i * 0.6) + 's'; svg.append(p); requestAnimationFrame(() => requestAnimationFrame(() => { p.style.strokeDashoffset = 0; })); });
  };
  view.append(h('div', { class: 'card' }, h('div', { class: 'big' }, k.kanji), h('div', {}, 'On: ' + (k.on.join('、') || '—')), h('div', {}, 'Kun: ' + (k.kun.join('、') || '—')), h('div', { class: 'mut' }, `${k.strokes} strokes · ${k.meanings.join(', ')}`)),
    paths.length ? [pad, h('button', { class: 'btn sec', onclick: animate }, '▶ Show stroke order'), h('a', { class: 'btn', href: '#/learn/write/' + cp }, '✍️ Practise writing')] : null,
    h('h3', {}, 'Words'), h('div', { class: 'list' }, k.words.map(w => h('div', { class: 'item' }, h('div', { class: 'sp' }, h('div', { class: 't' }, `${w.word}　${w.reading}`), h('div', { class: 's' }, w.meaning)), spk(w.reading)))));
  animate(); cleanup = () => clearTimeout(timer);
});
route(/^\/learn\/write\/([^/]+)$/, async cp => {
  const [ks, st] = await Promise.all([D.kanji(), D.strokes()]); const k = ks.find(a => a.codepoint === cp); const paths = st[cp] || [];
  setHeader('Write ' + k.kanji, '#/learn/kanji/' + cp);
  const NS = 'http://www.w3.org/2000/svg'; const svg = document.createElementNS(NS, 'svg'); svg.setAttribute('viewBox', '0 0 109 109');
  const refs = paths.map(d => { const p = document.createElementNS(NS, 'path'); p.setAttribute('d', d); p.setAttribute('stroke', 'var(--mut)'); p.setAttribute('opacity', '.35'); svg.append(p); return p; });
  const canvas = h('canvas'); const pad = h('div', { class: 'draw' }, svg, canvas);
  const info = h('div', { class: 'mut', style: 'text-align:center' }, `Draw ${paths.length} strokes in order.`);
  const ref = h('div', {}); view.append(pad, info, h('div', { class: 'row' }, h('button', { class: 'btn sec', onclick: clear }, 'Clear'), h('button', { class: 'btn', onclick: check }, 'Check')), h('div', { class: 'row' }, h('label', {}, h('input', { type: 'checkbox', checked: true, onchange: e => { svg.style.visibility = e.target.checked ? 'visible' : 'hidden'; } }), ' Show guide')), ref);
  let strokes = [], cur = null; const ctx = canvas.getContext('2d');
  const size = () => { const r = pad.getBoundingClientRect(); canvas.width = r.width * 2; canvas.height = r.height * 2; redraw(); };
  const pt = e => { const r = canvas.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * 109, (e.clientY - r.top) / r.height * 109]; };
  function redraw() {
    ctx.clearRect(0, 0, canvas.width, canvas.height); ctx.lineWidth = 8; ctx.lineCap = ctx.lineJoin = 'round'; ctx.strokeStyle = getComputedStyle(document.body).color;
    const s = canvas.width / 109;
    for (const st of strokes.concat(cur ? [cur] : [])) { ctx.beginPath(); st.forEach(([x, y], i) => i ? ctx.lineTo(x * s, y * s) : ctx.moveTo(x * s, y * s)); ctx.stroke(); }
  }
  canvas.addEventListener('pointerdown', e => { canvas.setPointerCapture(e.pointerId); cur = [pt(e)]; });
  canvas.addEventListener('pointermove', e => { if (cur) { cur.push(pt(e)); redraw(); } });
  const up = () => { if (cur && cur.length > 1) strokes.push(cur); cur = null; redraw(); };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
  function clear() { strokes = []; ref.replaceChildren(); redraw(); }
  function check() {
    const R = 30, d = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]); let good = 0;
    const msgs = [];
    paths.forEach((_, i) => {
      const s = strokes[i]; if (!s) { msgs.push(`Stroke ${i + 1}: missing`); return; }
      const L = refs[i].getTotalLength(), a = refs[i].getPointAtLength(0), b = refs[i].getPointAtLength(L);
      const ok = d(s[0], [a.x, a.y]) < R && d(s[s.length - 1], [b.x, b.y]) < R;
      if (ok) good++; else msgs.push(`Stroke ${i + 1}: check start/end position and direction`);
    });
    if (strokes.length > paths.length) msgs.push(`${strokes.length - paths.length} extra stroke(s)`);
    const score = Math.round(good / Math.max(paths.length, 1) * 100);
    ref.replaceChildren(h('div', { class: 'card' }, h('b', { class: score === 100 && strokes.length === paths.length ? 'good' : 'warn' }, `Score ${score}%`), msgs.map(m => h('div', { class: 'mut' }, m))));
    if (score === 100) { S.xp += 5; markStudied(); save(); }
  }
  size(); window.addEventListener('resize', size); cleanup = () => window.removeEventListener('resize', size);
});

// grammar lessons
route(/^\/learn\/grammar$/, async () => {
  setHeader('Grammar', '#/learn'); const l = await D.lessons();
  if (!l.length) { view.append(empty('Grammar lessons for this level are not written yet.')); return; }
  view.append(h('div', { class: 'list' }, link('#/quiz/grammar', '❓ Grammar quiz', '15 fill-in-the-blank questions')),
    h('div', { class: 'list' }, l.map((x, i) => link('#/learn/grammar/' + i, `${i + 1}. ${x.title}`, x.meaning))));
});
route(/^\/learn\/grammar\/(\d+)$/, async i => {
  const x = (await D.lessons())[+i]; if (!x) { location.hash = '#/learn/grammar'; return; } setHeader(x.title, '#/learn/grammar');
  view.append(h('h2', {}, x.meaning), h('div', { class: 'card' }, h('b', {}, 'Formation'), h('div', {}, x.formation)), h('h3', {}, 'Examples'),
    x.examples.map(e => h('div', { class: 'card row' }, h('div', { class: 'sp' }, h('div', { style: 'font-size:19px' }, e.ja), e.reading !== e.ja && h('div', { class: 'mut' }, e.reading), h('div', {}, e.en)), spk(e.reading))),
    x.note && h('div', { class: 'card' }, x.note));
});

// ---------- practice ----------
route(/^\/practice$/, async () => {
  setHeader('Practice', false, levelMenu()); const gq = await D.gq();
  view.append(h('div', { class: 'list' },
    link('#/quiz/vocab', 'Vocabulary meanings', 'Choose the right English meaning'),
    link('#/quiz/vread', 'Kanji readings', 'Read words written in kanji'),
    link('#/quiz/kmean', 'Kanji meanings', 'What does each kanji mean?'),
    link('#/quiz/sentence', 'Sentence listening', 'Hear a sentence, pick what you heard'),
    link('#/quiz/listening', 'Listening', 'Dialogues from the practice exams'),
    link('#/quiz/reading', 'Reading', 'Passages from the practice exams'),
    link('#/quiz/grammar', 'Grammar', gq.length ? `${gq.length} fill-in-the-blank questions` : 'Not available yet for this level')),
    h('div', { class: 'list' }, link('#/quiz/weak', 'Review my mistakes', `${S.weak.length} questions to revisit`)));
});

const mc = (correct, wrongs) => { const ch = shuffle([correct, ...wrongs]); return { choices: ch, answer: ch.indexOf(correct) }; };
const builders = {
  title: { vocab: 'Vocabulary', vread: 'Kanji readings', kmean: 'Kanji meanings', sentence: 'Sentence listening', listening: 'Listening', reading: 'Reading', grammar: 'Grammar', weak: 'Review mistakes', kana: 'Kana' },
  async vocab(n = 15) {
    const pool = (await D.vocab()).filter(v => !v.word.includes('～') && v.pos);
    return sample(pool, n).map(v => { const c = first(v.meaning); const w = sample(pool.filter(p => p.id !== v.id && first(p.meaning) !== c), 3).map(p => first(p.meaning)); return { prompt: `What does 「${v.word}」(${v.reading}) mean?`, ...mc(c, w), why: `${v.word} (${v.reading}) = ${v.meaning}`, speak: v.reading }; });
  },
  async vread(n = 15) {
    const pool = (await D.vocab()).filter(v => [...v.word].some(isKanji) && !v.word.includes('～'));
    return sample(pool, n).map(v => { const w = sample(pool.filter(p => p.reading !== v.reading && Math.abs(p.reading.length - v.reading.length) <= 1), 3).map(p => p.reading); return { prompt: `「${v.word}」の よみかたは？`, ...mc(v.reading, w), why: `${v.word} (${v.reading}) = ${v.meaning}` }; });
  },
  async kmean(n = 15) {
    const pool = await D.kanji();
    return sample(pool, n).map(k => { const c = k.meanings[0] || ''; const w = sample(pool.filter(p => p.kanji !== k.kanji && p.meanings[0] && p.meanings[0] !== c), 3).map(p => p.meanings[0]); return { prompt: `What does 「${k.kanji}」 mean?`, ...mc(c, w), why: `${k.kanji}: ${k.meanings.join(', ')} · On ${k.on.join('、')} · Kun ${k.kun.join('、')}` }; });
  },
  async sentence(n = 10) {
    const pool = (await D.sentences()).filter(s => s.ja.length <= 16);
    return sample(pool, n).map(s => { const w = sample(pool.filter(p => p.ja !== s.ja && Math.abs(p.ja.length - s.ja.length) <= 3), 3).map(p => p.ja); return { prompt: 'Listen, then choose the sentence you heard.', ...mc(s.ja, w), why: s.en, speak: s.ja, autoSpeak: true }; });
  },
  async grammar(n = 15) { return sample(await D.gq(), n).map(g => ({ prompt: g.prompt, ...mc(g.correct, g.wrong), why: g.why })); },
  async mockQs() { return (await D.mocks()).flatMap(t => t.sections.flatMap(s => s.questions)); },
  async listening(n = 10) { return sample((await this.mockQs()).filter(q => q.script), n); },
  async reading(n = 10) { return sample((await this.mockQs()).filter(q => q.type === 'reading'), n); },
  async weak() {
    const all = [...await this.mockQs(), ...await this.grammarAll()]; const set = new Set(S.weak);
    return sample(all.filter(q => set.has(qid(q))), 15);
  },
  async grammarAll() { return (await D.gq()).map(g => ({ prompt: g.prompt, ...mc(g.correct, g.wrong), why: g.why })); },
  async kana(n = 15) { const k = await D.kana(); return sample(k, n).map(x => { const kt = Math.random() < .5; const w = sample(k.filter(p => p.romaji !== x.romaji), 3).map(p => p.romaji); return { prompt: `How do you read 「${kt ? x.kata : x.hira}」?`, ...mc(x.romaji, w), why: `${x.hira} / ${x.kata} = ${x.romaji}`, speak: x.hira }; }); },
};
route(/^\/quiz\/(\w+)$/, async kind => {
  setHeader(builders.title[kind] || 'Quiz', '#/practice');
  const qs = (await builders[kind]()).filter(q => q.choices?.length);
  if (!qs.length) { view.append(empty('Not enough content for this drill yet.')); return; }
  runQuiz(qs, builders.title[kind], kind === 'weak' ? 'Review' : builders.title[kind]);
});
function qView(q, picked, reveal, onPick, playsLeft, onPlay) {
  return [q.passage && h('div', { class: 'passage' }, q.passage),
    q.script && h('button', { class: 'btn sec', disabled: playsLeft === 0, onclick: onPlay }, playsLeft == null ? '▶ Play audio' : playsLeft === 0 ? 'No plays left' : `▶ Play audio (${playsLeft} left)`),
    q.speak && h('div', { class: 'row' }, h('button', { class: 'btn sec', onclick: () => { Speech.stop(); Speech.speak(q.speak); } }, '🔊 Play')),
    h('div', { class: 'q' }, q.prompt),
    q.choices.map((c, i) => h('button', { class: 'choice' + (reveal ? (i === q.answer ? ' ok' : i === picked ? ' no' : '') : (i === picked ? ' sel' : '')), onclick: () => onPick(i) }, c))];
}
function runQuiz(qs, title, kind) {
  let i = 0, correct = 0, picked = null; const box = h('div'); view.append(box);
  const draw = () => {
    if (i >= qs.length) {
      recordDrill(kind, correct, qs.length);
      box.replaceChildren(h('div', { class: 'card', style: 'text-align:center' }, h('div', { class: 'big' }, `${correct} / ${qs.length}`), h('p', { class: 'mut' }, correct / qs.length >= .8 ? 'Excellent!' : 'Keep practising.')), h('button', { class: 'btn', onclick: () => { location.reload(); } }, 'Again'), h('a', { class: 'btn sec', href: '#/practice' }, 'Done'));
      return;
    }
    const q = qs[i]; const reveal = picked != null;
    box.replaceChildren(h('div', { class: 'mut' }, `Question ${i + 1} / ${qs.length}`), h('div', { class: 'bar' }, h('i', { style: `width:${i / qs.length * 100}%` })),
      qView(q, picked, reveal, n => { if (picked != null) return; picked = n; const ok = n === q.answer; if (ok) correct++; noteQuestion(qid(q), ok); save(); draw(); }, null, () => Speech.script(q.script)),
      reveal && [h('div', { class: 'card' }, h('b', { class: picked === q.answer ? 'good' : 'warn' }, picked === q.answer ? 'Correct! 🎉' : 'Not quite.'), q.why && h('div', { class: 'mut' }, q.why),
        q.script && h('details', {}, h('summary', {}, 'Transcript'), q.script.map(l => h('div', {}, (l.who === 'N' ? '' : l.who === 'F' ? '女: ' : '男: ') + l.text)))),
        h('button', { class: 'btn', onclick: () => { i++; picked = null; draw(); } }, i + 1 === qs.length ? 'Finish' : 'Next')]);
    if (q.autoSpeak && !reveal) Speech.speak(q.speak);
  };
  draw();
}

// ---------- mock exams ----------
route(/^\/exam$/, async () => {
  setHeader('Mock Exams', false, levelMenu()); const tests = await D.mocks();
  view.append(h('div', { class: 'card mut' }, `Original practice exams in the JLPT ${S.level.toUpperCase()} format. Written for this app; not copies of official papers.`));
  if (!tests.length) { view.append(empty(`Practice exams for ${S.level.toUpperCase()} are not available yet.`)); return; }
  view.append(h('div', { class: 'list' }, tests.map(t => {
    const best = Math.max(0, ...S.exams.filter(e => e.testID === t.id && e.level === S.level).map(e => e.knowledge + e.listening));
    return link('#/exam/' + t.id, t.title, `${t.sections.reduce((a, s) => a + s.questions.length, 0)} questions · ${t.sections.reduce((a, s) => a + s.minutes, 0)} min` + (best ? ` · best ${best}/180` : ''));
  })));
});
route(/^\/exam\/(\d+)$/, async id => {
  const test = (await D.mocks()).find(t => t.id === +id); if (!test) { location.hash = '#/exam'; return; } setHeader(test.title, '#/exam');
  const answers = {}, plays = {}; let sec = -1, i = 0, remaining = 0, tick = null;
  cleanup = () => clearInterval(tick);
  const box = h('div'); view.append(box);
  const intro = () => box.replaceChildren(h('h2', {}, 'Before you start'), test.sections.map(s => h('div', { class: 'card' }, h('b', {}, s.name), h('div', { class: 'mut' }, `${s.questions.length} questions · ${s.minutes} minutes`))),
    h('p', { class: 'mut' }, 'Each section is timed and cannot be reopened once finished. Listening audio can be played twice per question. No feedback is shown until the end.'),
    h('button', { class: 'btn', onclick: () => start(0) }, 'Start exam'));
  const start = s => { sec = s; i = 0; remaining = test.sections[s].minutes * 60; clearInterval(tick); tick = setInterval(() => { remaining--; if (remaining <= 0) endSection(); else { const t = $('#tm'); if (t) { t.textContent = fmt(); t.classList.toggle('low', remaining < 120); } } }, 1000); run(); };
  const fmt = () => `${remaining / 60 | 0}:${String(remaining % 60).padStart(2, '0')}`;
  const endSection = () => { Speech.stop(); if (sec + 1 < test.sections.length) start(sec + 1); else { clearInterval(tick); finish(); } };
  function run() {
    const S_ = test.sections[sec], q = S_.questions[i], k = qid(q), left = q.script ? 2 - (plays[k] || 0) : null;
    box.replaceChildren(h('div', { class: 'row' }, h('div', { class: 'mut sp' }, `${S_.name} · ${i + 1}/${S_.questions.length}`), h('div', { class: 'timer', id: 'tm' }, fmt())),
      h('div', { class: 'bar' }, h('i', { style: `width:${(i + 1) / S_.questions.length * 100}%` })),
      qView(q, answers[k], false, n => { answers[k] = n; run(); }, left, () => { if ((plays[k] || 0) < 2) { plays[k] = (plays[k] || 0) + 1; Speech.script(q.script); run(); } }),
      h('div', { class: 'row' }, h('button', { class: 'btn sec', disabled: i === 0, onclick: () => { Speech.stop(); i--; run(); } }, 'Previous'),
        i + 1 < S_.questions.length ? h('button', { class: 'btn', onclick: () => { Speech.stop(); i++; run(); } }, 'Next') : h('button', { class: 'btn', onclick: endSection }, sec + 1 < test.sections.length ? 'Finish section' : 'Finish exam')));
  }
  function finish() {
    const frac = secs => { const qs = secs.flatMap(s => s.questions); return qs.length ? qs.filter(q => answers[qid(q)] === q.answer).length / qs.length : 0; };
    const knowledge = Math.round(frac(test.sections.filter(s => s.name !== 'Listening')) * 120), listening = Math.round(frac(test.sections.filter(s => s.name === 'Listening')) * 60);
    const [pt, pk, pl] = passMarks(S.level), total = knowledge + listening, passed = total >= pt && knowledge >= pk && listening >= pl;
    S.exams.push({ date: Date.now(), testID: test.id, level: S.level, knowledge, listening, passed }); S.xp += total;
    test.sections.forEach(s => s.questions.forEach(q => noteQuestion(qid(q), answers[qid(q)] === q.answer))); markStudied(); save();
    box.replaceChildren(h('div', { class: 'card', style: 'text-align:center' }, h('div', { class: 'pass ' + (passed ? 'good' : 'warn') }, passed ? 'PASS' : 'NOT YET'), h('b', {}, `Total ${total} / 180 (pass mark ${pt})`),
      h('div', {}, `Vocabulary, Grammar & Reading: ${knowledge} / 120 (minimum ${pk})`), h('div', {}, `Listening: ${listening} / 60 (minimum ${pl})`), h('div', { class: 'mut' }, 'Scores are scaled estimates; real JLPT scoring uses equating that can differ.')),
      h('h2', {}, 'Review'), test.sections.map(s => [h('h3', {}, s.name), s.questions.map(q => {
        const a = answers[qid(q)];
        return h('div', { class: 'card' }, q.passage && h('div', { class: 'mut' }, q.passage), h('b', {}, q.prompt), h('div', { class: a === q.answer ? 'good' : 'warn' }, 'Your answer: ' + (a == null ? '—' : q.choices[a])), a !== q.answer && h('div', { class: 'good' }, 'Correct: ' + q.choices[q.answer]),
          q.why && h('div', { class: 'mut' }, q.why), q.script && h('div', { class: 'mut' }, q.script.map(l => h('div', {}, (l.who === 'N' ? '' : l.who === 'F' ? '女: ' : '男: ') + l.text))));
      })]), h('a', { class: 'btn', href: '#/exam' }, 'Close'));
  }
  intro();
});

// ---------- progress ----------
route(/^\/progress$/, async () => {
  setHeader('Progress', false, levelMenu());
  const ex = S.exams.filter(e => (e.level || 'n5') === S.level), pass = passMarks(S.level)[0];
  const avg = k => { const d = S.drills.filter(x => x.kind === k); const t = d.reduce((a, x) => a + x.total, 0); return t ? Math.round(d.reduce((a, x) => a + x.correct, 0) / t * 100) + '%' : '—'; };
  const drillKinds = [...new Set(S.drills.map(d => d.kind))];
  const W = 300, Hh = 120, pts = ex.map((e, i) => [ex.length < 2 ? W / 2 : 10 + i * (W - 20) / (ex.length - 1), Hh - 10 - (e.knowledge + e.listening) / 180 * (Hh - 20)]);
  const chart = ex.length ? `<svg viewBox="0 0 ${W} ${Hh}" width="100%"><line x1="0" x2="${W}" y1="${Hh - 10 - pass / 180 * (Hh - 20)}" y2="${Hh - 10 - pass / 180 * (Hh - 20)}" stroke="#2e9d4f" stroke-dasharray="4"/><polyline fill="none" stroke="#d32f2f" stroke-width="2" points="${pts.map(p => p.join(',')).join(' ')}"/>${pts.map(p => `<circle cx="${p[0]}" cy="${p[1]}" r="3.5" fill="#d32f2f"/>`).join('')}</svg>` : '';
  view.append(h('div', { class: 'card' }, [['Words/cards seen', Object.keys(S.cards).length], ['Cards learned', Object.values(S.cards).filter(c => c.box >= 3).length], ['Streak', S.streak + ' days'], ['XP', S.xp], [`Mock exams taken (${S.level.toUpperCase()})`, ex.length]].map(([a, b]) => h('div', { class: 'row' }, h('div', { class: 'sp' }, a), h('b', {}, String(b))))),
    h('h3', {}, 'Drill accuracy'), h('div', { class: 'card' }, drillKinds.length ? drillKinds.map(k => h('div', { class: 'row' }, h('div', { class: 'sp' }, k), h('b', {}, avg(k)))) : h('span', { class: 'mut' }, 'Complete a drill to see accuracy.')),
    h('h3', {}, 'Mock exam scores'), h('div', { class: 'card' }, ex.length ? [h('div', { html: chart }), ex.slice(-10).reverse().map(e => h('div', { class: 'row' }, h('div', { class: 'sp' }, `Practice Exam ${e.testID}`, h('div', { class: 'mut' }, new Date(e.date).toLocaleDateString())), h('b', { class: e.passed ? 'good' : 'warn' }, `${e.knowledge + e.listening}/180`)))] : h('span', { class: 'mut' }, 'Take a mock exam to see your score trend.')));
});

// ---------- backup / profiles ----------
const exportObj = () => ({ app: 'nihongodojo', format: 1, name: curProfile().name, exportedAt: new Date().toISOString(), state: S });
const toCode = o => btoa(unescape(encodeURIComponent(JSON.stringify(o))));
const fromCode = t => JSON.parse(decodeURIComponent(escape(atob(t.trim().replace(/\s+/g, '')))));
function markBackup() { curProfile().lastBackup = Date.now(); saveReg(); }
function parseImport(text) {
  let o; const t = text.trim();
  try { o = t.startsWith('{') ? JSON.parse(t) : fromCode(t); } catch { throw new Error('That is not a valid Nihongo Dojo backup.'); }
  if (!o || o.app !== 'nihongodojo' || typeof o.state !== 'object') throw new Error('That is not a valid Nihongo Dojo backup.');
  return o;
}
const ago = t => { if (!t) return 'never'; const d = Math.floor((Date.now() - t) / 864e5); return d <= 0 ? 'today' : d === 1 ? 'yesterday' : d + ' days ago'; };
const stats = st => `${Object.keys(st.cards || {}).length} cards · ${st.xp || 0} XP · ${st.streak || 0}-day streak · ${(st.level || 'n5').toUpperCase()}`;

route(/^\/profiles$/, async () => {
  setHeader('Profiles', '#/settings');
  const p = curProfile();
  const persisted = navigator.storage?.persisted ? await navigator.storage.persisted() : null;
  const list = h('div', { class: 'list' }, REG.list.map(x => h('div', { class: 'item' },
    h('div', { class: 'sp' }, h('div', { class: 't' }, (x.id === p.id ? '✓ ' : '') + x.name), h('div', { class: 's' }, stats(x.id === p.id ? S : readData(x.id)))),
    x.id !== p.id && h('button', { class: 'spk', style: 'width:auto;border-radius:18px;padding:0 12px', onclick: () => switchProfile(x.id) }, 'Switch'))));
  const code = h('textarea', { rows: 4, placeholder: 'Paste a backup code or backup file contents here', style: 'width:100%;padding:10px;border-radius:10px;border:1px solid var(--line);background:var(--card);color:var(--fg);font:13px monospace' });
  const msg = h('div', { class: 'mut', style: 'margin:6px 0' });
  const say = (t, ok = true) => { msg.textContent = t; msg.className = ok ? 'good' : 'warn'; };
  const doImport = text => {
    try {
      const o = parseImport(text); const st = sanitize(o.state);
      if (!confirm(`Import "${o.name || 'Learner'}" (${stats(st)}) as a new profile?`)) return;
      switchProfile(addProfile((o.name || 'Learner') + ' (imported)', st));
    } catch (e) { say(e.message, false); }
  };
  const file = h('input', { type: 'file', accept: '.json,application/json,text/plain', style: 'display:none', onchange: async e => { const f = e.target.files[0]; if (f) doImport(await f.text()); e.target.value = ''; } });
  view.append(
    h('h3', {}, 'Profiles on this device'), list,
    h('button', { class: 'btn sec', onclick: () => { const n = prompt('Name for the new profile?'); if (n && n.trim()) switchProfile(addProfile(n, blank())); } }, '＋ New profile'),
    h('button', { class: 'btn sec', onclick: () => { const n = prompt('Rename profile', p.name); if (n && n.trim()) { p.name = n.trim().slice(0, 30); saveReg(); render(); } } }, `Rename “${p.name}”`),
    REG.list.length > 1 && h('button', { class: 'btn sec', onclick: () => { if (confirm(`Delete profile “${p.name}” and its progress? This cannot be undone.`)) { localStorage.removeItem(KEY); REG.list = REG.list.filter(x => x.id !== p.id); REG.current = REG.list[0].id; saveReg(); location.hash = '#/home'; location.reload(); } } }, `Delete “${p.name}”`),
    h('h3', {}, 'Back up & transfer progress'),
    h('div', { class: 'card mut', style: 'font-size:14px' }, `Progress lives only in this browser. Last backup of “${p.name}”: ${ago(p.lastBackup)}.` + (persisted === false ? ' The browser has not promised to keep this data, so back up regularly.' : persisted ? ' The browser has marked this data as persistent.' : '')),
    h('button', { class: 'btn', onclick: () => {
      const blob = new Blob([JSON.stringify(exportObj(), null, 1)], { type: 'application/json' });
      const a = h('a', { href: URL.createObjectURL(blob), download: `nihongodojo-${p.name.replace(/\W+/g, '_')}-${new Date().toISOString().slice(0, 10)}.json` });
      document.body.append(a); a.click(); a.remove(); markBackup(); say('Backup file downloaded.'); setTimeout(render, 600);
    } }, '⬇︎ Download backup file'),
    h('button', { class: 'btn sec', onclick: async () => {
      const t = toCode(exportObj());
      try { await navigator.clipboard.writeText(t); say('Backup code copied. Paste it into Import on another device.'); } catch { code.value = t; code.select(); say('Copy the code above.'); }
      markBackup();
    } }, '📋 Copy backup code'),
    h('h3', {}, 'Restore'), code, msg,
    h('button', { class: 'btn sec', onclick: () => doImport(code.value) }, 'Import pasted code as new profile'),
    h('button', { class: 'btn sec', onclick: () => file.click() }, '📂 Import from file…'), file,
    h('div', { class: 'mut', style: 'font-size:13px' }, 'Importing always creates a new profile, so it never overwrites your current progress.'));
});

// ---------- settings ----------
route(/^\/settings$/, async () => {
  setHeader('Settings', '#/home');
  const goal = h('input', { type: 'text', inputmode: 'numeric', value: S.goal, onchange: e => { S.goal = Math.max(1, Math.min(500, +e.target.value || 20)); save(); } });
  const date = h('input', { type: 'date', value: S.examDate || '', onchange: e => { S.examDate = e.target.value || null; save(); } });
  const lv = h('select', { onchange: e => { S.level = e.target.value; save(); } }, Object.entries(LEVELS).map(([k, v]) => h('option', { value: k, selected: k === S.level }, `${k.toUpperCase()} · ${v}`)));
  view.append(h('h3', {}, 'Profile'), h('div', { class: 'list' }, link('#/profiles', curProfile().name, 'Switch profile · back up or restore progress')), h('h3', {}, 'Level'), lv, h('h3', {}, 'Daily goal (cards)'), goal, h('h3', {}, 'JLPT exam date'), date,
    h('button', { class: 'btn sec', onclick: () => { if (confirm(`Erase all progress of “${curProfile().name}”?`)) { localStorage.removeItem(KEY); location.hash = '#/home'; location.reload(); } } }, 'Reset this profile’s progress'),
    h('h3', {}, 'Credits'), h('div', { class: 'card mut', style: 'font-size:13px' },
      h('p', {}, 'JMdict / KANJIDIC2 © EDRDG, CC BY-SA 4.0 (via jmdict-simplified). Tatoeba sentences, CC BY 2.0 FR (tatoeba.org). KanjiVG stroke data © Ulrich Apel and contributors, CC BY-SA 3.0. N5 word list from github.com/elzup/jlpt-word-list (MIT).'),
      h('p', {}, 'Grammar lessons, grammar questions, reading passages, listening scripts and practice exams for N5 and N4 were written for this app and are not official JLPT questions. Nihongo Dojo is an independent study aid, not affiliated with the Japan Foundation or JEES.')));
});

if ('serviceWorker' in navigator && location.protocol.startsWith('http')) navigator.serviceWorker.register('sw.js').catch(() => {});
render();

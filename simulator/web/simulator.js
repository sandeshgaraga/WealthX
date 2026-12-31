(() => {
'use strict';
const $ = (s, el = document) => el.querySelector(s);
const make = (cls, parent, tag = 'div') => {
  const e = document.createElement(tag); if (cls) e.className = cls; parent?.append(e); return e;
};
const store = (k, v) => { try {
  if (v === undefined) return localStorage.getItem('sim.' + k); localStorage.setItem('sim.' + k, v);
} catch { return null; } };

/* ---------- The device ---------- */
// Sizes in points. safe: [top, right, bottom, left], upright then on its side
const MODELS = {
  'iPhone 17 Pro': { w: 402, h: 874, r: 62, safe: [62, 0, 34, 0], side: [0, 62, 20, 62] },
  'iPhone 17 Pro Max': { w: 440, h: 956, r: 62, safe: [62, 0, 34, 0], side: [0, 62, 20, 62] },
  'iPad Pro 11-inch': { w: 834, h: 1210, r: 30, pad: true, safe: [24, 0, 20, 0], side: [24, 0, 20, 0] },
};
const OS = '26.1';
const state = {
  model: MODELS[store('model')] ? store('model') : 'iPhone 17 Pro', wide: false,
  dark: store('dark') === '1', look: store('look') || 'clear', open: null,
};
const model = () => MODELS[state.model];

// The app asks the browser what it runs on; answer as an iPhone would
for (const [k, v] of Object.entries({ platform: 'iPhone', maxTouchPoints: 5 }))
  Object.defineProperty(navigator, k, { get: () => v, configurable: true });
const realMatch = window.matchMedia.bind(window), darkListeners = new Set();
window.matchMedia = (q) => {
  if (!/prefers-color-scheme/.test(q)) return realMatch(q);
  const on = () => /dark/.test(q) === state.dark;
  const add = (f) => darkListeners.add(f), cut = (f) => darkListeners.delete(f);
  return { media: q, get matches() { return on(); }, addListener: add, removeListener: cut,
    addEventListener: (_, f) => add(f), removeEventListener: (_, f) => cut(f) };
};
const tellDark = () => { for (const f of [...darkListeners])
  (f.handleEvent || f).call(f, { matches: state.dark, media: '(prefers-color-scheme: dark)' }); };

const root = document.documentElement, body = document.body, screen_ = $('#screen'), host = $('#flutter');
let deviceChanged = () => {}, scale = 1;
const insets = () => (state.wide ? model().side : model().safe);
window.SimDevice = {
  insets: () => insets(), get onChange() { return deviceChanged; }, set onChange(f) { deviceChanged = f; },
  ready: () => setTimeout(() => { if (state.open === null) open('app', true); }, 500),
};

function layout() {
  const m = model(), [w, h] = state.wide ? [m.h, m.w] : [m.w, m.h];
  for (const [k, v] of [['--w', w], ['--h', h], ['--r', m.r], ['--top', insets()[0]]]) root.style.setProperty(k, v + 'px');
  body.classList.toggle('wide', state.wide); body.classList.toggle('pad', !!m.pad);
  body.classList.toggle('dark', state.dark); body.dataset.look = state.look;
  $('#name b').textContent = state.model; $('#name span').textContent = 'iOS ' + OS;
  fit(); deviceChanged(); tint(); redrawGlass(); drawSettings();
}
function fit() {
  const s = $('#stage'), m = model(), [w, h] = state.wide ? [m.h, m.w] : [m.w, m.h];
  scale = Math.min(1, s.clientWidth / (w + 44), s.clientHeight / (h + 38));
  $('#fit').style.transform = `scale(${scale})`;
}
window.addEventListener('resize', fit);
const tint = () => screen_.style.setProperty('--ink',
  state.open === null ? '#fff' : state.dark ? '#fff' : '#000');

/* ---------- Touch: the mouse acts as a finger ---------- */
// Events go to the Flutter view itself: that is the only target for which
// Flutter works out positions rightly inside a scaled page.
let finger = null;
const view = () => $('flutter-view', host) || host;
const asTouch = (type, e) => view().dispatchEvent(new PointerEvent(type, {
  bubbles: true, cancelable: true, composed: true, pointerId: e.pointerId, pointerType: 'touch', isPrimary: true,
  clientX: e.clientX, clientY: e.clientY, button: type === 'pointermove' ? -1 : 0,
  buttons: type === 'pointerup' ? 0 : 1, pressure: type === 'pointerup' ? 0 : .5, width: 20, height: 20 }));
for (const type of ['pointerdown', 'pointermove', 'pointerup', 'pointercancel', 'pointerleave', 'pointerover', 'pointerout'])
  window.addEventListener(type, (e) => {
    if (!e.isTrusted) return;
    const inside = host.contains(e.target);
    if (type === 'pointerdown' && inside && e.button === 0) {
      e.stopImmediatePropagation(); if (finger === null) { finger = e.pointerId; asTouch(type, e); }
    } else if (finger === e.pointerId) {
      e.stopImmediatePropagation();
      if (type === 'pointermove') asTouch(type, e);
      if (type === 'pointerup' || type === 'pointercancel') { asTouch(type, e); finger = null; }
    } else if (inside) e.stopImmediatePropagation(); // a finger doesn't hover
  }, true);
// Flutter clips native views with clip-path, which would cut the glass off
// from the page behind it. Nothing here needs those clips.
new MutationObserver(() => { const r = $('flt-glass-pane', host)?.shadowRoot;
  if (r && !r.querySelector('#noclip')) { const s = document.createElement('style'); s.id = 'noclip'; s.textContent = 'flt-clip{clip-path:none!important}'; r.append(s); } })
  .observe(host, { childList: true, subtree: true });
window.addEventListener('wheel', (e) => {
  if (!e.isTrusted || !host.contains(e.target) || e.ctrlKey) return;
  e.stopImmediatePropagation(); e.preventDefault();
  view().dispatchEvent(new WheelEvent('wheel', { bubbles: true, cancelable: true, composed: true, clientX: e.clientX, clientY: e.clientY,
    deltaX: e.deltaX / scale, deltaY: e.deltaY / scale, deltaMode: e.deltaMode }));
}, { capture: true, passive: false });

/* ---------- The lens ---------- */
// How far light bends through a rounded glass edge, from the rim (0) inward
// (1): Snell's law on a squircle-shaped bevel.
const BEND = (() => {
  const n = 128, out = new Float32Array(n), y = (t) => Math.pow(1 - Math.pow(1 - t, 4), .25);
  for (let i = 0; i < n; i++) {
    const t = (i + .5) / n, slope = (y(Math.min(1, t + .002)) - y(Math.max(0, t - .002))) / .004;
    const a = Math.atan(slope), b = Math.asin(Math.sin(a) / 1.5);
    out[i] = Math.tan(a - b) * (.35 + y(t));
  }
  const max = Math.max(...out); return out.map((v) => v / max);
})();
const lensIds = new Map(); let lensCount = 0;
function lens(w, h, r, edge, power, zoom) {
  w = Math.round(w); h = Math.round(h); r = Math.min(r, w / 2, h / 2); edge = Math.min(edge, w / 2, h / 2);
  const key = [w, h, r, edge, power, zoom].join();
  if (lensIds.has(key)) return lensIds.get(key);
  const q = w * h < 60000 ? 2 : 1, c = document.createElement('canvas'); c.width = w * q; c.height = h * q;
  const ctx = c.getContext('2d'), img = ctx.createImageData(w * q, h * q), d = img.data;
  const span = power + zoom * Math.max(w, h) / 2;
  for (let y = 0, i = 0; y < h * q; y++) for (let x = 0; x < w * q; x++, i += 4) {
    const px = (x + .5) / q - w / 2, py = (y + .5) / q - h / 2;
    const qx = Math.abs(px) - (w / 2 - r), qy = Math.abs(py) - (h / 2 - r);
    let nx, ny, dist;
    if (qx > 0 && qy > 0) { const l = Math.hypot(qx, qy) || 1; nx = qx / l; ny = qy / l; dist = r - l; }
    else if (qx > qy) { nx = 1; ny = 0; dist = r - qx; } else { nx = 0; ny = 1; dist = r - qy; }
    const bend = dist < 0 ? 1 : dist >= edge ? 0 : BEND[Math.floor(dist / edge * 128)];
    const dx = -Math.sign(px) * nx * bend * power - px * zoom, dy = -Math.sign(py) * ny * bend * power - py * zoom;
    d[i] = 127.5 + dx / span * 127.5; d[i + 1] = 127.5 + dy / span * 127.5; d[i + 2] = 128; d[i + 3] = 255;
  }
  ctx.putImageData(img, 0, 0);
  const id = 'lens' + ++lensCount;
  const box = `x="0" y="0" width="${w}" height="${h}"`;
  $('#lenses').insertAdjacentHTML('beforeend', `<filter id="${id}" ${box} filterUnits="userSpaceOnUse" primitiveUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
    <feImage href="${c.toDataURL()}" ${box} preserveAspectRatio="none" result="m"/>
    <feDisplacementMap in="SourceGraphic" in2="m" scale="${span * 2}" xChannelSelector="R" yChannelSelector="G"/></filter>`);
  lensIds.set(key, id);
  if (lensIds.size > 60) { const [k, old] = lensIds.entries().next().value; lensIds.delete(k); document.getElementById(old)?.remove(); redrawGlass(); }
  return id;
}

const panes = new Set();
const redrawGlass = () => { for (const p of [...panes]) p.el.isConnected ? p.draw() : p.seen && panes.delete(p); };
const rgba = (argb, a = 1) => argb == null ? null :
  `rgba(${argb >> 16 & 255},${argb >> 8 & 255},${argb & 255},${((argb >>> 24) / 255 * a).toFixed(3)})`;
/// opts: radius, dark, tint (argb), clear (barely any material), blur, edge, power, zoom
class Pane {
  constructor(parent, opts) {
    this.el = make('glass', parent); this.lens = make('lens', this.el); this.fill = make('fill', this.el);
    make('glow', this.el); make('shine', this.el); make('rim', this.el); this.opts = opts; panes.add(this);
    this.watch = new ResizeObserver(() => this.draw()); this.watch.observe(this.el);
  }
  set(opts) { Object.assign(this.opts, opts); this.draw(); }
  draw() {
    const w = this.el.offsetWidth, h = this.el.offsetHeight, o = this.opts; if (!w || !h) return;
    this.seen = true;
    const r = Math.min(o.radius ?? 999, h / 2, w / 2), short = Math.min(w, h), solid = state.look === 'solid';
    this.el.style.setProperty('--gr', r + 'px'); this.el.classList.toggle('dk', !!o.dark); this.el.classList.toggle('clr', !!o.clear);
    const thick = state.look === 'tinted' ? .82 : solid ? .97 : null;
    const base = o.dark ? '28,28,32' : '255,255,255';
    let fill = `rgba(${base},${o.clear ? .06 : thick ?? (o.dark ? .62 : .56)})`;
    if (o.tint != null) fill = `linear-gradient(${rgba(o.tint, solid ? 1 : .88)},${rgba(o.tint, solid ? 1 : .8)})`;
    this.el.style.setProperty('--gf', fill);
    const bend = solid ? '' : `url(#${lens(w, h, r, o.edge ?? short * .42, o.power ?? short * .5, o.zoom ?? 0)})`;
    const blur = o.clear ? o.blur ?? .35 : o.blur ?? (thick ? 9 : 3.5);
    this.lens.style.backdropFilter = `${blur ? `blur(${blur}px) ` : ''}${bend} saturate(${o.clear ? 1.1 : 1.6})${o.dark || o.clear ? '' : ' brightness(1.04)'}`;
  }
  glow(x, y) { this.el.style.setProperty('--gx', x + 'px'); this.el.style.setProperty('--gy', y + 'px'); }
  remove() { panes.delete(this); this.watch.disconnect(); this.el.remove(); }
}

/* ---------- Springs ---------- */
class Spring {
  constructor(value, paint, stiff = 320, damp = 26) { Object.assign(this, { value, to: value, v: 0, paint, stiff, damp, on: false }); }
  set(to) { this.value = this.to = to; this.v = 0; this.paint(to); }
  go(to) { this.to = to; if (this.on) return; this.on = true; let last = performance.now();
    const step = (now) => { let dt = Math.min(.034, (now - last) / 1000); last = now;
      for (; dt > 0; dt -= .004) { this.v += ((this.to - this.value) * this.stiff - this.v * this.damp) * .004; this.value += this.v * .004; }
      if (Math.abs(this.v) < .02 && Math.abs(this.to - this.value) < .02) { this.value = this.to; this.on = false; } else requestAnimationFrame(step);
      this.paint(this.value); };
    requestAnimationFrame(step); }
}

/* ---------- Native controls ---------- */
const symbol = (name) => { if (name === 'target') { const t = make('sf', null, 'i'); // missing from CupertinoIcons
    t.innerHTML = '<svg width=".95em" height=".95em" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" style="display:block"><circle cx="10" cy="10" r="9"/><circle cx="10" cy="10" r="5.300"/><circle cx="10" cy="10" r="2.300" fill="currentColor" stroke="none"/></svg>'; return t; }
  const e = make('sf', null, 'i'), c = SimSymbols[name];
  e.textContent = c ? String.fromCodePoint(parseInt(c, 16)) : '\u25A2'; if (!c) e.title = name; return e; };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const white = 0xffffffff;

class Button {
  constructor(el, p, send) { this.el = el; this.p = p; this.send = send; el.classList.add('btn');
    this.pane = new Pane(el, {}); this.pane.el.style.inset = 0; this.row = make('row', el); this.draw(); }
  draw() { const p = this.p, st = p.buttonStyle || '', glass = /glass/i.test(st), strong = /prominent/i.test(st);
    const dark = p.appearance === 'dark' || (p.appearance !== 'light' && p.isDark), color = p.style?.tint;
    this.pane.el.hidden = !glass && !strong; this.pane.set({ dark, tint: strong ? color ?? 0xff0a7aff : null, clear: /clear/i.test(st), radius: p.borderRadius });
    const ink = rgba((dark ? p.labelColorDark : p.labelColorLight) ?? p.labelColor ?? (strong ? white : glass ? (dark ? white : 0xff000000) : color ?? 0xff0a7aff));
    this.row.replaceChildren(); Object.assign(this.row.style, { color: ink, gap: (p.imagePadding ?? 6) + 'px', padding: `0 ${this.pad()}px`,
      flexDirection: { trailing: 'row-reverse', top: 'column', bottom: 'column-reverse' }[p.imagePlacement] || 'row' });
    if (p.buttonIconName) { const i = symbol(p.buttonIconName); i.style.fontSize = (p.buttonIconSize ?? 17) * 1.12 + 'px';
      if (p.buttonIconColor != null) i.style.color = rgba(p.buttonIconColor); this.row.append(i); }
    if (p.buttonTitle) { const t = make('', this.row, 'span'); t.textContent = p.buttonTitle;
      t.style.font = `${p.labelFontWeight ?? 500} ${p.labelFontSize ?? 17}px var(--ui)`; }
    this.el.style.opacity = p.enabled === false ? .4 : 1; }
  pad() { return this.p.buttonTitle ? this.p.paddingLeft ?? this.p.paddingHorizontal ?? 16 : 0; }
  measure() { const s = this.row.style; s.position = 'absolute'; s.width = 'max-content'; s.maxWidth = 'none';
    const size = { width: Math.ceil(this.row.offsetWidth) + 1, height: Math.max(this.p.minHeight ?? 44, this.row.offsetHeight) };
    s.position = s.width = s.maxWidth = ''; return size; }
  pointer(phase, x, y) { if (this.p.enabled === false) return;
    if (phase === 'down') { this.pane.glow(x, y); this.el.style.setProperty('--ps', 1 + Math.min(.12, 5 / Math.max(44, this.el.offsetWidth) + .015)); this.el.classList.add('pressed'); this.t = performance.now(); return; }
    setTimeout(() => this.el.classList.remove('pressed'), Math.max(0, 130 - (performance.now() - this.t)));
    if (phase === 'up') this.send('pressed'); }
  call(m, a) { const p = this.p;
    if (m === 'getIntrinsicSize') return this.measure();
    if (m === 'measureTitle') { const old = p.buttonTitle; p.buttonTitle = a.title; this.draw(); const s = this.measure(); p.buttonTitle = old; this.draw(); return s; }
    if (m === 'setButtonTitle') p.buttonTitle = a.title; else if (m === 'setEnabled') p.enabled = a.enabled;
    else if (m === 'setBrightness') p.isDark = a.isDark ?? p.isDark;
    else if (m === 'setStyle') { if (a.tint != null || a.clearTint) p.style = { ...p.style, tint: a.tint }; if (a.buttonStyle) p.buttonStyle = a.buttonStyle; }
    else if (m === 'setLabelStyle' || m === 'setButtonIcon') { Object.assign(p, a); if (a.clearLabelColor) p.labelColor = null; }
    else return; this.draw(); }
}

class Container {
  constructor(el, p) { this.el = el; this.pane = new Pane(el, {}); this.p = p; this.draw(); }
  draw() { const p = this.p, i = p.inset || 0;
    Object.assign(this.pane.el.style, { top: i + 'px', bottom: i + 'px', left: (p.insetLeft ?? i) + 'px', right: (p.insetRight ?? i) + 'px' });
    this.pane.set({ dark: p.appearance === 'dark' || (p.appearance !== 'light' && p.isDark), tint: p.tint, clear: p.effect === 'clear',
      radius: p.shape === 'rect' ? p.cornerRadius ?? 0 : 999 }); }
  call(m, a) { if (m === 'updateConfig') { this.p = { ...this.p, tint: null, ...a }; this.draw(); } }
}

/// A row of cells with a highlight that lifts off as clear glass while held.
/// Segmented controls and tab bars both work this way.
class Slot {
  constructor(el, n, box, onPick) { Object.assign(this, { el, n, box, onPick, held: false }); }
  attach(rest, lensPane) { this.rest = rest; this.lens = lensPane; lensPane.el.style.opacity = 0; lensPane.el.style.transition = 'opacity .16s';
    this.x = new Spring(0, () => this.place()); this.lift = new Spring(0, () => this.place(), 420, 28); }
  cell() { const b = this.box(), pw = b.w / this.n + (b.extra ?? 0); return { ...b, pw, cw: b.w / this.n, step: (b.w - pw) / Math.max(1, this.n - 1) }; }
  at(x) { const b = this.cell(); return clamp(Math.floor((x - b.x) / b.cw), 0, this.n - 1); }
  place() { this.onMove?.(); const b = this.cell(), g = this.lift?.value ?? 0, grow = g * b.grow, gy = b.growY ?? b.grow, growY = g * gy, squash = clamp(Math.abs(this.x.v) / 2600, 0, .14) * g;
    const w = b.pw - 2 * b.gap, h = b.h - 2 * b.gap, x = b.x + this.x.value * b.step + b.gap, y = b.y + b.gap;
    Object.assign(this.rest.style, { left: x + 'px', top: y + 'px', width: w + 'px', height: h + 'px', opacity: 1 - g });
    Object.assign(this.lens.el.style, { left: x - b.grow + 'px', top: y - gy + 'px', width: w + 2 * b.grow + 'px', height: h + 2 * gy + 'px',
      transform: `scale(${(w + 2 * grow) / (w + 2 * b.grow) * (1 + squash)},${(h + 2 * growY) / (h + 2 * gy) * (1 - squash)})` }); }
  select(i, move = true) { this.i = i; move ? this.x.go(i) : this.x.set(i); }
  hold(on) { this.held = on; this.lens.el.style.opacity = on ? 1 : 0; this.lift.go(on ? 1 : 0); this.onMove?.(); }
  pointer(phase, x) { const b = this.cell();
    if (phase === 'down') { this.start = this.at(x); clearTimeout(this.off); this.hold(true); this.x.go(this.start); }
    else if (phase === 'move' && this.held) this.x.go(clamp((x - b.x) / b.cw - .5, 0, this.n - 1));
    else if (phase === 'up') { const i = this.at(x); this.x.go(i); this.off = setTimeout(() => this.hold(false), 260); this.i = i; this.onPick(i); }
    else if (phase === 'cancel') { this.x.go(this.i); this.hold(false); } }
}

class Segments {
  constructor(el, p, send) { this.el = el; this.p = p; el.classList.add('seg');
    this.trk = make('trk', el); this.rest = make('thumb', el); this.cells = [];
    this.slot = new Slot(el, p.labels.length, () => ({ x: 0, y: 0, w: el.offsetWidth, h: el.offsetHeight, gap: 2.5, grow: 5 }),
      (i) => { this.p.selectedIndex = i; this.draw(); send('valueChanged', { index: i }); });
    for (const l of p.labels) { const c = make('cell', el); c.textContent = l; this.cells.push(c); }
    this.pane = new Pane(el, { clear: true, edge: 10, power: 8, zoom: .06 }); this.slot.attach(this.rest, this.pane);
    this.watch = new ResizeObserver(() => { this.draw(); this.slot.select(this.p.selectedIndex, false); }); this.watch.observe(el); }
  draw() { const p = this.p, n = this.cells.length, tint_ = p.style?.tint;
    this.trk.style.background = p.isDark ? '#7676803d' : '#7676801f'; this.rest.style.background = tint_ != null ? rgba(tint_) : p.isDark ? '#6c6c71' : '#fff';
    this.cells.forEach((c, i) => Object.assign(c.style, { left: i / n * 100 + '%', width: 100 / n + '%', font: `${i === p.selectedIndex ? 600 : 500} 14px var(--ui)`, color: p.isDark ? '#fff' : '#000' }));
    this.el.style.opacity = p.enabled === false ? .5 : 1; this.pane.set({ dark: p.isDark }); }
  pointer(phase, x) { if (this.p.enabled !== false) this.slot.pointer(phase, x); }
  call(m, a) { if (m === 'getIntrinsicSize') return { width: this.cells.reduce((s, c) => Math.max(s, c.scrollWidth), 0) * this.cells.length + 40, height: 36 };
    if (m === 'setSelectedIndex') { this.p.selectedIndex = a.index; this.slot.select(a.index); }
    else if (m === 'setBrightness') this.p.isDark = a.isDark; else if (m === 'setEnabled') this.p.enabled = a.enabled;
    else if (m === 'setStyle') this.p.style = { ...this.p.style, ...a };
    else if (m === 'setItems' && a.labels) { this.cells.forEach((c, i) => c.textContent = a.labels[i] ?? ''); } else return;
    this.draw(); }
}

class TabBar {
  constructor(el, p, send) { this.el = el; this.p = p; el.classList.add('tabs');
    this.bar = new Pane(el, { edge: 24, power: 34 }); this.bar.el.style.setProperty('--gs', .12); this.rest = make('pill', el); this.cells = [];
    p.labels.forEach((l, i) => { const c = make('cell', el); const s = symbol(p.sfSymbols[i]); s.style.fontSize = (p.sfSymbolSizes?.[i] ?? 24) * 1.4 + 'px'; c.append(s); make('', c, 'span').textContent = l; this.cells.push(c); });
    this.slot = new Slot(el, p.labels.length, () => { const b = this.box(); return { ...b, x: b.x + 4, y: 4, w: b.w - 8, h: 54, gap: 0, grow: 8, growY: 8, extra: 4.6 }; }, (i) => { p.selectedIndex = i; this.draw(); send('valueChanged', { index: i }); });
    this.pane = new Pane(el, { clear: true, edge: 15, power: 11, zoom: .1 }); this.slot.attach(this.rest, this.pane);
    this.slot.onMove = () => { const i = Math.round(this.slot.x.value) + '' + this.slot.held; if (i !== this.lit) { this.lit = i; this.draw(); } };
    this.watch = new ResizeObserver(() => { this.draw(); this.slot.select(p.selectedIndex, false); }); this.watch.observe(el); }
  // Measured from Apple's simulator, iOS 26: an 83 pt view with a 62 pt
  // capsule at its top, 21 pt from the sides
  box() { const n = this.p.labels.length, w = Math.min(this.el.offsetWidth - 42, n * 96); return { x: (this.el.offsetWidth - w) / 2, y: 0, w, h: 62 }; }
  draw() { const p = this.p, b = this.box(), n = this.cells.length, dark = p.isDark, on = p.style?.tint ?? 0xff0a7aff;
    Object.assign(this.bar.el.style, { left: b.x + 'px', top: b.y + 'px', width: b.w + 'px', height: b.h + 'px' }); this.bar.set({ dark }); this.pane.set({ dark });
    this.rest.style.background = dark ? '#ffffff1f' : '#7878802b';
    const { pw, step } = this.slot ? this.slot.cell() : { pw: b.w / n, step: b.w / n };
    const lit = this.slot?.held ? clamp(Math.round(this.slot.x.value), 0, n - 1) : p.selectedIndex;
    this.cells.forEach((c, i) => { Object.assign(c.style, { left: b.x + 4 + i * step + 'px', width: pw + 'px', top: b.y + 'px', bottom: 'auto', height: b.h + 'px', color: i === lit ? rgba(on) : dark ? '#fff' : '#1a1a1c' });
      $('b', c)?.remove(); if (p.badges?.[i]) make('', c, 'b').textContent = p.badges[i]; }); }
  pointer(phase, x) { this.bar.glow(x - this.box().x, 31); this.el.classList.toggle('pressed', phase === 'down' || phase === 'move'); this.slot.pointer(phase, x); }
  call(m, a) { if (m === 'getIntrinsicSize') return { width: this.el.offsetWidth, height: 83 };
    if (m === 'setSelectedIndex') { if (this.p.selectedIndex !== a.index) { this.p.selectedIndex = a.index; this.slot.select(a.index); } }
    else if (m === 'setBrightness') this.p.isDark = a.isDark; else if (m === 'setStyle') this.p.style = { ...this.p.style, ...a };
    else if (m === 'setBadges') this.p.badges = a.badges; else return; this.draw(); }
}

class Slider {
  constructor(el, p, send) { this.el = el; this.p = p; this.send = send; el.classList.add('sld');
    this.t = make('t', el); this.f = make('', this.t, 'i'); this.k = make('k', el);
    this.pane = new Pane(el, { clear: true, edge: 9, power: 7, zoom: .05 }); Object.assign(this.pane.el.style, { width: '58px', height: '38px', opacity: 0, transition: 'opacity .16s' });
    this.lift = new Spring(0, () => this.draw(), 420, 26); this.watch = new ResizeObserver(() => this.draw()); this.watch.observe(el); }
  draw() { const p = this.p, w = this.el.offsetWidth, mid = this.el.offsetHeight / 2, f = clamp((p.value - p.min) / (p.max - p.min || 1), 0, 1), x = 2 + f * (w - 42), g = this.lift.value;
    Object.assign(this.t.style, { left: '2px', width: w - 4 + 'px', top: mid - 3 + 'px', background: rgba(p.style?.trackBackgroundTint) ?? (p.isDark ? '#78788052' : '#78788033') });
    Object.assign(this.f.style, { width: x + 17 + 'px', background: rgba(p.style?.trackTint) ?? '#0a7aff' });
    Object.assign(this.k.style, { left: x + 'px', top: mid - 12 + 'px', opacity: 1 - g });
    Object.assign(this.pane.el.style, { left: x - 10 + 'px', top: mid - 19 + 'px', transform: `scale(${.66 + .34 * g})` });
    this.el.style.opacity = p.enabled === false ? .5 : 1; }
  hold(on) { this.held = on; this.pane.el.style.opacity = on ? 1 : 0; this.lift.go(on ? 1 : 0); }
  pointer(phase, x) { const p = this.p; if (p.enabled === false) return; const w = this.el.offsetWidth - 42, now = (p.value - p.min) / (p.max - p.min || 1);
    if (phase === 'down') { const kx = 21 + now * w; if (Math.abs(x - kx) > 34 && !p.seekOnTap) return; this.from = x - now * w; this.hold(true); this.send('changeStart', { value: p.value }); return; }
    if (!this.held) return;
    if (phase === 'move') { let v = p.min + clamp((x - this.from) / w, 0, 1) * (p.max - p.min); if (p.step) v = clamp(p.min + Math.round((v - p.min) / p.step) * p.step, p.min, p.max);
      if (v !== p.value) { p.value = v; this.draw(); this.send('valueChanged', { value: v }); } }
    else { this.hold(false); this.send('changeEnd', { value: p.value }); } }
  call(m, a) { const p = this.p; if (m === 'setValue') { if (!this.held || a.value !== p.value) p.value = a.value; } else if (m === 'setRange') { p.min = a.min; p.max = a.max; }
    else if (m === 'setEnabled') p.enabled = a.enabled; else if (m === 'setBrightness') p.isDark = a.isDark; else if (m === 'setStep') p.step = a.step;
    else if (m === 'setStyle') p.style = { ...p.style, ...a }; else return; this.draw(); }
}

class Switch {
  constructor(el, p, send) { this.el = el; this.p = p; this.send = send; el.classList.add('sld');
    this.t = make('', el); this.k = make('k', el); this.x = new Spring(p.value ? 1 : 0, () => this.draw()); this.watch = new ResizeObserver(() => this.draw()); this.watch.observe(el); }
  draw() { const p = this.p, w = 63, x0 = (this.el.offsetWidth - w) / 2, y = (this.el.offsetHeight - 28) / 2;
    Object.assign(this.t.style, { position: 'absolute', left: x0 + 'px', top: y + 'px', width: w + 'px', height: '28px', borderRadius: '14px', transition: 'background .2s', background: p.value ? rgba(p.style?.tint) ?? '#34c759' : p.isDark ? '#78788052' : '#78788029' });
    Object.assign(this.k.style, { left: x0 + 2 + this.x.value * 21 + 'px', top: y + 2 + 'px' }); this.el.style.opacity = p.enabled === false ? .5 : 1; }
  set(v) { this.p.value = v; this.x.go(v ? 1 : 0); }
  pointer(phase) { if (phase === 'up' && this.p.enabled !== false) { this.set(!this.p.value); this.send('valueChanged', { value: this.p.value }); } }
  call(m, a) { if (m === 'setValue') this.set(a.value); else if (m === 'getIntrinsicSize') return { width: 63, height: 28 }; else if (m === 'setEnabled') this.p.enabled = a.enabled; else if (m === 'setBrightness') this.p.isDark = a.isDark; else return; this.draw(); }
}

/// The soft blur under bars where content scrolls beneath them
class Edge {
  constructor(el, p) { this.el = el; this.p = p; el.classList.add('edge'); this.layers = [1, 2.5, 5].map(() => make('', el, 'i')); this.shade = make('', el, 'i'); this.draw(); }
  draw() { const p = this.p, to = p.edge === 'top' ? 'bottom' : 'top', band = p.band ?? 50;
    this.layers.forEach((l, i) => { const m = `linear-gradient(to ${to},#000 ${band * (.75 - i * .25)}px,#0000 ${band * (1.15 - i * .25)}px)`; l.style.maskImage = m; l.style.backdropFilter = `blur(${[1, 2, 4][i]}px)`; });
    this.shade.style.background = `linear-gradient(to ${to},${rgba(p.color, .86)},${rgba(p.color, .7)} ${band * .5}px,${rgba(p.color, 0)} ${band * 1.1}px)`; this.el.style.opacity = p.underneath == null || p.underneath > 0 ? 1 : 0; }
  call(m, a) { if (m === 'update') { Object.assign(this.p, a); this.draw(); } }
}

const TYPES = { CupertinoNativeButton: Button, CupertinoNativeLiquidGlassContainer: Container, CupertinoNativeSegmentedControl: Segments,
  CupertinoNativeTabBar: TabBar, CupertinoNativeSlider: Slider, CupertinoNativeSwitch: Switch, CNScrollEdgeEffect: Edge };
const views = new Map();
let fontsIn;
window.SimNative = {
  create(id, type, params, element, send) {
    Object.assign(element.style, { width: '100%', height: '100%', position: 'relative' });
    const el = make('nv', element), tell = (m, a) => send(m, JSON.stringify(a ?? null)), T = TYPES[type];
    if (T) views.set(id, new T(el, JSON.parse(params) || {}, tell));
    else { el.classList.add('todo'); el.textContent = type.replace(/^(CupertinoNative|CN)/, '') + ' only shows on a real iPhone'; console.warn('Not simulated:', type); }
  },
  async call(id, method, args) {
    if (/^(getIntrinsicSize|measure)/.test(method)) { // needs the view on screen and the fonts in
      await fontsIn; for (let i = 0; i < 60 && views.get(id)?.el.isConnected === false; i++) await new Promise(requestAnimationFrame); }
    const out = views.get(id)?.call?.(method, JSON.parse(args)); return out === undefined ? null : JSON.stringify(out); },
  pointer(id, phase, x, y) { views.get(id)?.pointer?.(phase, x, y); },
  dispose(id) { const v = views.get(id); views.delete(id); v?.watch?.disconnect(); v?.pane?.remove(); v?.bar?.remove(); },
  alert(json) { const p = JSON.parse(json), dark = p.isDark ?? state.dark;
    return new Promise((done) => {
      const scrim = make('scrim', $('#alerts')), box = make('alert', scrim); box.style.color = dark ? '#fff' : '#000'; box.setAttribute('role', 'alertdialog');
      const pane = new Pane(box, { dark, radius: 34, blur: 14, edge: 22, power: 26 }); pane.el.style.inset = 0; pane.el.style.setProperty('--gs', .22);
      if (p.title) make('', box, 'h3').textContent = p.title; if (p.message) make('', box, 'p').textContent = p.message;
      const fields = p.textFields.map((f) => { const i = make('', box, 'input'); i.type = f.obscure ? 'password' : 'text'; i.placeholder = f.placeholder ?? ''; i.value = f.initialText ?? ''; return i; });
      const acts = make('acts' + (p.actions.length > 2 ? ' col' : ''), box);
      const close = (index) => { scrim.classList.remove('on'); setTimeout(() => { pane.remove(); scrim.remove(); }, 230); done(JSON.stringify({ index, textFields: fields.map((f) => f.value) })); };
      p.actions.forEach((a, i) => { const b = make((a.preferred ? 'default ' : '') + a.style, acts, 'button'); b.textContent = a.label; b.disabled = !a.enabled; b.onclick = () => close(i); });
      box.addEventListener('keydown', (e) => { e.stopPropagation(); const i = e.key === 'Enter' ? p.actions.findIndex((a) => a.preferred) : e.key === 'Escape' ? p.actions.findIndex((a) => a.style === 'cancel') : -1; if (i >= 0) { e.preventDefault(); close(i); } });
      requestAnimationFrame(() => { scrim.classList.add('on'); fields[0]?.focus(); });
    });
  },
};

/* ---------- Home screen ---------- */
const glyph = (name) => String.fromCodePoint(parseInt(SimSymbols[name], 16));
const icons = {};
function addIcon(parent, id, label, img) {
  const b = make('icon', parent, 'button'), s = make('', b, 'span'); b.setAttribute('aria-label', label);
  if (img) make('', s, 'img').src = img; else s.textContent = glyph('gear.alt.fill'); make('', b, 'b').textContent = label; $('b', b).style.fontWeight = 500; b.onclick = () => open(id); icons[id] = s;
}
addIcon($('#apps'), 'app', 'MoneyQuest', window.SimIcon || 'icon.png');
const dock = new Pane($('#dock'), { radius: 36, edge: 26, power: 36, clear: true, blur: 5 }); dock.el.style.inset = 0;
addIcon($('#dock'), 'settings', 'Settings');

const page = (id) => $('#' + id);
// Where the page has to go to sit exactly on its icon
function onIcon(id) { const a = icons[id].getBoundingClientRect(), s = screen_.getBoundingClientRect(), w = screen_.offsetWidth, h = screen_.offsetHeight, k = a.width / scale / w;
  const x = (a.left - s.left) / scale, y = (a.top - s.top) / scale, cut = h - a.height / scale / k;
  return { transform: `translate(${x}px,${y}px) scale(${k})`, clipPath: `inset(0 0 ${cut}px 0 round ${17 / k}px)`, opacity: 0 }; }
const full = () => ({ transform: 'none', clipPath: `inset(0 0 0 0 round ${model().r}px)`, opacity: 1 });
function open(id) { if (state.open === id) return; const el = page(id); el.style.transformOrigin = '0 0'; el.classList.add('open'); state.open = id; $('#grab').classList.remove('off'); tint();
  el.animate([onIcon(id), { opacity: 1, offset: .3 }, full()], { duration: 480, easing: 'cubic-bezier(.22,1,.3,1)' }); }
function goHome() { const id = state.open; if (!id) { $('#sleep').classList.remove('on'); return; } const el = page(id), from = el.style.transform || 'none'; el.style.transform = el.style.clipPath = ''; state.open = null; $('#grab').classList.add('off'); tint();
  el.animate([{ ...full(), transform: from }, { opacity: 1, offset: .65 }, onIcon(id)], { duration: 430, easing: 'cubic-bezier(.3,.9,.3,1)' }).onfinish = () => { if (state.open !== id) el.classList.remove('open'); }; }
$('#grab').classList.add('off');
{ let y0 = null; const g = $('#grab');
  g.onpointerdown = (e) => { y0 = e.clientY; g.setPointerCapture(e.pointerId); };
  g.onpointermove = (e) => { if (y0 === null || !state.open) return; const d = Math.max(0, (y0 - e.clientY) / scale), k = 1 - Math.min(.5, d / 900), el = page(state.open);
    el.style.transform = `translate(${screen_.offsetWidth * (1 - k) / 2}px,${screen_.offsetHeight * (1 - k) - d * .55}px) scale(${k})`; el.style.clipPath = `inset(0 round ${model().r}px)`; };
  g.onpointerup = g.onpointercancel = (e) => { if (y0 === null) return; const d = (y0 - e.clientY) / scale; y0 = null; if (!state.open) return; if (d > 60) goHome(); else { page(state.open).style.transform = page(state.open).style.clipPath = ''; } }; }

const LOOKS = { clear: 'Clear', tinted: 'Tinted', solid: 'Reduce Transparency' };
function drawSettings() { const s = $('#settings'); s.replaceChildren(); make('', s, 'h1').textContent = 'Settings';
  const list = (title, rows) => { make('', s, 'h2').textContent = title; const l = make('list', s); for (const [label, on, act] of rows) { const r = make('', l, act ? 'button' : 'div'); r.append(label); if (act) { if (on) make('', r, 'em').textContent = glyph('checkmark.alt'); r.onclick = act; } else make('', r, 'small').textContent = on; } };
  list('Appearance', [['Light', !state.dark, () => setDark(false)], ['Dark', state.dark, () => setDark(true)]]);
  list('Liquid Glass', Object.entries(LOOKS).map(([k, v]) => [v, state.look === k, () => { state.look = k; store('look', k); layout(); }]));
  list('MoneyQuest', [['Erase app data', false, eraseApp]]);
  list('About', [['Model', state.model], ['iOS', OS + ' (simulated)']]); }
async function eraseApp() { const r = JSON.parse(await SimNative.alert(JSON.stringify({ title: 'Erase MoneyQuest data?', message: 'Coins, goals and progress start over.', textFields: [], actions: [{ label: 'Cancel', style: 'cancel', enabled: true }, { label: 'Erase', style: 'destructive', enabled: true }] })));
  if (r.index !== 1) return; for (const k of Object.keys(localStorage)) if (k.startsWith('flutter.')) localStorage.removeItem(k); location.reload(); }

/* ---------- Toolbar ---------- */
function setDark(on) { state.dark = on; store('dark', on ? 1 : 0); layout(); tellDark(); }
function rotate() { state.wide = !state.wide; layout(); }
const note = (t) => { const n = $('#note'); n.textContent = t; n.classList.add('on'); clearTimeout(note.t); note.t = setTimeout(() => n.classList.remove('on'), 3500); };
async function shot() { // The browser hands over a picture of this tab; keep the screen part
  let media; try { media = await navigator.mediaDevices.getDisplayMedia({ video: { frameRate: 30 }, preferCurrentTab: true, selfBrowserSurface: 'include' }); } catch { note('Screenshot cancelled'); return; }
  try { const v = document.createElement('video'); v.srcObject = media; v.muted = true; await v.play(); await new Promise((r) => setTimeout(r, 350));
    const k = v.videoWidth / innerWidth, b = screen_.getBoundingClientRect(), c = document.createElement('canvas'); c.width = Math.round(b.width * k); c.height = Math.round(b.height * k);
    const x = c.getContext('2d'); x.beginPath(); x.roundRect(0, 0, c.width, c.height, model().r * scale * k); x.clip(); x.drawImage(v, -b.left * k, -b.top * k);
    const a = document.createElement('a'); a.href = c.toDataURL('image/png'); a.download = `Simulator Screenshot - ${state.model}.png`; a.click(); note('Screenshot saved to Downloads');
  } finally { media.getTracks().forEach((t) => t.stop()); } }
const act = { home: goHome, shot, rotate, dark: () => setDark(!state.dark) };
for (const [k, s] of Object.entries({ home: 'house', shot: 'camera', rotate: 'rotate.left', dark: 'circle.lefthalf.fill' })) { const b = $(`[data-do=${k}]`); b.textContent = glyph(s); b.setAttribute('aria-label', b.title); b.onclick = act[k]; }
const pick = $('#model'); for (const m of Object.keys(MODELS)) make('', pick, 'option').textContent = m; pick.value = state.model;
pick.onchange = () => { state.model = pick.value; store('model', pick.value); layout(); pick.blur(); };
$('.key.side').onclick = () => $('#sleep').classList.toggle('on'); $('#sleep').onclick = () => $('#sleep').classList.remove('on');
window.addEventListener('keydown', (e) => { if (!e.ctrlKey) return; const k = e.key.toLowerCase();
  const f = e.shiftKey && k === 'h' ? goHome : e.shiftKey && k === 'a' ? act.dark : k === 's' ? shot : k === 'arrowleft' || k === 'arrowright' ? rotate : null;
  if (f && !(k.startsWith('arrow') && document.activeElement?.matches('input,textarea'))) { e.preventDefault(); e.stopImmediatePropagation(); f(); } }, true);

$('#signal').innerHTML = '<svg width="78" height="14" viewBox="0 0 78 14" fill="currentColor"><g opacity=".3"><circle cx="2" cy="11" r="1.7"/><circle cx="7" cy="11" r="1.7"/><circle cx="12" cy="11" r="1.7"/><circle cx="17" cy="11" r="1.7"/></g><path d="M33.5 2.6c2.4 0 4.600.9 6.200 2.500l1.200-1.200A10.600 10.600 0 0 0 33.500.9 10.600 10.600 0 0 0 26.100 3.900l1.200 1.200a8.900 8.900 0 0 1 6.200-2.500zm0 4c1.300 0 2.500.5 3.400 1.300l1.200-1.200a6.700 6.700 0 0 0-9.200 0l1.200 1.200c.9-.8 2.100-1.300 3.400-1.300zm0 3.700c-.8 0-1.500.3-2 .800l2 2 2-2c-.5-.5-1.200-.8-2-.8z"/><rect x="48.500" y=".5" width="24" height="12" rx="3.800" fill="none" stroke="currentColor" opacity=".4"/><rect x="50" y="2" width="21" height="9" rx="2.500"/><path d="M74 4.500v4c.8-.3 1.400-1.100 1.400-2s-.6-1.700-1.400-2z" opacity=".45"/></svg>';
const clock = () => { $('#status time').textContent = new Date().toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' }).replace(/ ?[AP]M/, ''); }; clock(); setInterval(clock, 5000);

// The controls use the app's own fonts
const FONTS = { CupertinoIcons: ['assets/packages/cupertino_icons/assets/CupertinoIcons.ttf', 400], ...Object.fromEntries([['Regular', 400], ['Medium', 500], ['SemiBold', 600], ['Bold', 700]].map(([n, w]) => ['Inter ' + w, ['assets/fonts/Inter-' + n + '.ttf', w]])) };
fontsIn = Promise.all(Object.entries(FONTS).map(([name, [url, weight]]) => fetch(url).then((r) => r.arrayBuffer()).then((b) => new FontFace(name.split(' ')[0], b, { weight: '' + weight }).load()).then((f) => document.fonts.add(f)).catch(() => {})));

// The app's pictures are filed under its package here
const realFetch = window.fetch.bind(window);
window.fetch = (u, o) => { const s = String(u?.url || u); return realFetch(/assets\/assets\//.test(s) ? s.replace('assets/assets/', 'assets/packages/money_quest/assets/') : u, o); };
layout();
})();

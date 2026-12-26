// Menggambar kota kertas: lantai memakai matriks miring, benda berdiri memakai proyeksi.
import * as D from './data.js';
import { F } from './sim.js';
import { C, sprite, art, star, dotPattern, headIcon, sticker, poly, frameCol } from './draw.js';
const TAU = Math.PI * 2, A = -.1, ca = Math.cos(A), sa = Math.sin(A), K = .72, WH = 44;
const { GALLERIES, WALLS, GW, GH, BX, BY } = D;
const seed = n => { const v = Math.sin(n * 127.1) * 43758.5453; return v - Math.floor(v); };
export const rp = n => { n = Math.round(n); return 'Rp' + (n < 10000 ? n.toLocaleString('id-ID') : n < 1e6 ? (n / 1000).toFixed(n < 1e5 ? 1 : 0).replace('.', ',').replace(',0', '') + '\u00a0rb' : (n / 1e6).toFixed(2).replace('.', ',') + '\u00a0jt'); };
export const stickToWorld = (x, y) => [x * ca + y * sa, -x * sa + y * ca];
const depth = (x, y) => x * sa + y * ca;

function torn(x0, y0, x1, y1, j, step, s) {
  const p = [], e = (ax, ay, bx, by, nx, ny) => { const n = Math.max(1, Math.round(Math.hypot(bx - ax, by - ay) / step)); for (let i = 0; i < n; i++) { const k = i / n, r = seed(s + p.length) * j; p.push(ax + (bx - ax) * k + nx * r, ay + (by - ay) * k + ny * r); } };
  e(x0, y0, x1, y0, 0, -1); e(x1, y0, x1, y1, 1, 0); e(x1, y1, x0, y1, 0, 1); e(x0, y1, x0, y0, -1, 0); return p;
}
const pathOf = pts => { const p = new Path2D(); for (let i = 0; i < pts.length; i += 2) i ? p.lineTo(pts[i], pts[i + 1]) : p.moveTo(pts[i], pts[i + 1]); p.closePath(); return p; };
const wedge = new Path2D(); for (let i = 0; i < 28; i += 2) { const a = i / 28 * TAU, b = (i + 1) / 28 * TAU; wedge.moveTo(0, 0); wedge.lineTo(Math.cos(a) * 2400, Math.sin(a) * 2400); wedge.lineTo(Math.cos(b) * 2400, Math.sin(b) * 2400); wedge.closePath(); }
const floorEdge = GALLERIES.map(g => pathOf(torn(g.x - GW / 2 - 12, g.y - GH / 2 - 12, g.x + GW / 2 + 12, g.y + GH / 2 + 12, 13, 22, g.i * 91)));
const plaza = (r, s) => { const p = []; for (let i = 0; i < 44; i++) { const a = i / 44 * TAU, q = r * (i % 2 ? 1 : .88) * (1 + (seed(i + s) - .5) * .06); p.push(Math.cos(a) * q * 1.12, Math.sin(a) * q); } return pathOf(p); };
const plazaW = plaza(318, 3), plazaB = plaza(300, 3);
const edge = pathOf(torn(-BX, -BY, BX, BY, 26, 34, 5));
const segs = []; for (const w of WALLS) { const hz = w.s === 'N' || w.s === 'S', L = hz ? w.x1 - w.x0 : w.y1 - w.y0, n = Math.max(1, Math.round(L / 84)); for (let i = 0; i < n; i++) { const o = { g: w.g, hz, a: i === 0, b: i === n - 1, x0: w.x0, x1: w.x1, y0: w.y0, y1: w.y1 }; if (hz) { o.x0 = w.x0 + L * i / n; o.x1 = w.x0 + L * (i + 1) / n; } else { o.y0 = w.y0 + L * i / n; o.y1 = w.y0 + L * (i + 1) / n; } o.d = depth((o.x0 + o.x1) / 2, o.y1); segs.push(o); } }
const lamps = [[-420, -400], [420, -400], [-420, 400], [420, 400], [-420, -1010], [420, -1010], [-420, 1010], [420, 1010], [-1230, -370], [1230, -370], [-1230, 370], [1230, 370]];
const scraps = Array.from({ length: 150 }, (_, i) => ({ x: (seed(i) - .5) * 2 * BX, y: (seed(i + 500) - .5) * 2 * BY, a: seed(i + 90) * 6, s: 4 + seed(i + 30) * 11, c: [C.ink, C.paper, C.rose, C.deep][i % 4] })).filter(s => D.inGallery(s.x, s.y, 40) < 0 && Math.hypot(s.x, s.y) > 330);
const signOf = g => { const d = g.door; return d.s === 'N' || d.s === 'S' ? [g.x + d.o + (d.o > 0 ? -108 : 108), g.y + (d.s === 'N' ? -1 : 1) * (GH / 2 + 4)] : [g.x + (d.s === 'W' ? -1 : 1) * (GW / 2 + 4), g.y + d.o + 104]; };

export class World {
  constructor(cv) { this.cv = cv; this.c = cv.getContext('2d'); this.cam = { x: 0, y: 0, z: 1 }; this.fx = []; this.anim = Array.from({ length: 8 }, () => ({ ph: 0, flip: 1, sq: 0, swing: 0, lx: 0, ly: 0 })); this.shake = 0; this.icons = new Map(); this.time = 0; this.calm = matchMedia('(prefers-reduced-motion: reduce)').matches; this.inset = { t: 120, b: 40 }; this.resize(); }
  resize() { const r = Math.min(2, devicePixelRatio || 1); this.dpr = r; this.W = this.cv.clientWidth || innerWidth; this.H = this.cv.clientHeight || innerHeight; const hs = getComputedStyle(document.getElementById('hud')); this.safe = [parseFloat(hs.paddingLeft) || 0, parseFloat(hs.paddingRight) || 0]; this.cv.width = this.W * r; this.cv.height = this.H * r; this.pat = null; this.base = Math.max(.64, Math.min(1.5, Math.sqrt(this.W * this.H) / 820)); }
  icon(l) { let s = this.icons.get(l); if (!s) { s = sticker(headIcon(l, 150), 6); this.icons.set(l, s); } return s; }
  proj(x, y, h = 0) { return [this.ox + this.z * (x * ca - y * sa), this.oy + this.z * ((x * sa + y * ca) * K - h)]; }
  ground() { const z = this.z; this.c.setTransform(z * ca, z * sa * K, -z * sa, z * ca * K, this.ox, this.oy); }
  flat() { this.c.setTransform(1, 0, 0, 1, 0, 0); }
  vis(x, y, m) { const [a, b] = this.proj(x, y); m *= this.z; return a > -m && b > -m && a < this.cv.width + m && b < this.cv.height + m; }
  tag(txt, x, y, size, bg, fg, skew = .12, ln) { const c = this.c, s = size * this.z; c.font = `italic 900 ${s}px "Barlow Condensed"`; const w = c.measureText(txt).width + s * .7, h = s * 1.22; c.save(); c.transform(1, -.05, -skew, 1, x, y); c.fillStyle = ln || C.paper; c.fillRect(-w / 2 - s * .13, -h / 2 - s * .13, w + s * .26, h + s * .26); c.fillStyle = bg; c.fillRect(-w / 2, -h / 2, w, h); c.fillStyle = fg; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(txt, 0, s * .06); c.restore(); }

  // ---------- Efek ----------
  scrapsAt(x, y, h, n, cols, v = 220) { if (this.calm) n = n / 3 | 0; for (let i = 0; i < n; i++) { const a = Math.random() * TAU, s = v * (.3 + Math.random()); this.fx.push({ k: 'scrap', x, y, h, vx: Math.cos(a) * s, vy: Math.sin(a) * s, vh: 120 + Math.random() * 240, r: Math.random() * 6, vr: (Math.random() - .5) * 16, s: 4 + Math.random() * 7, c: cols[i % cols.length], t: 0, T: .7 + Math.random() * .7 }); } if (this.fx.length > 260) this.fx.splice(0, this.fx.length - 260); }
  boom(x, y, txt, c1 = C.gold, c2 = C.ink, h = 60) { this.fx.push({ k: 'boom', x, y, h, txt, c1, c2, t: 0, T: .55, r: (Math.random() - .5) * .4 }); }
  float(x, y, txt, c = C.gold) { this.fx.push({ k: 'text', x, y, h: 96, txt, c, t: 0, T: 1.3 }); }
  fly(k, x, y, x1, y1) { this.fx.push({ k: 'fly', a: k, x, y, x1, y1, h: 40, t: 0, T: .75 }); }

  frame(v, me, dt, self) {
    const c = this.c, P = v.p, m = P[me], cw = this.cv.width, ch = this.cv.height; this.time += dt; const T = this.time;
    const pos = i => i === me && self ? [self.x, self.y] : [P[i][F.x], P[i][F.y]];
    this.ally = i => P[i][F.team] === m[F.team] && !P[i][F.off]; const night = v.x && v.x[0] === 0, sale = v.x && v.x[0] === 1; this.sale = sale; const [mx, my] = pos(me), carry = m[F.ck] >= 0, tz = this.base * (carry ? .9 : 1), cm = this.cam;
    if (!cm.on || Math.hypot(cm.x - mx, cm.y - my) > 700) { cm.x = mx; cm.y = my; cm.z = tz; cm.on = 1; }
    const f = 1 - Math.exp(-dt * 6); cm.x += (mx + m[F.vx] * .22 - cm.x) * f; cm.y += (my + m[F.vy] * .22 - cm.y) * f; cm.z += (tz - cm.z) * (1 - Math.exp(-dt * 3));
    this.z = cm.z * this.dpr; this.shake = Math.max(0, this.shake - dt * 3); const sk = this.calm ? 0 : this.shake * 14 * this.z;
    this.ox = cw / 2 - this.z * (cm.x * ca - cm.y * sa) + Math.sin(T * 71) * sk; this.oy = ch * .53 - this.z * (cm.x * sa + cm.y * ca) * K + Math.cos(T * 63) * sk;
    if (!this.pat) this.pat = { red: dotPattern(c, 26, 5.5, C.deep), paper: dotPattern(c, 22, 2.6, '#D9CDD2'), rose: dotPattern(c, 22, 4.2, '#D8415F'), ink: dotPattern(c, 20, 3.2, '#33313D'), glue: dotPattern(c, 14, 3, '#fff') };
    const near = GALLERIES.filter(g => this.vis(g.x, g.y, 470));

    // Langit kota
    this.flat(); c.fillStyle = C.ink; c.fillRect(0, 0, cw, ch);
    this.ground(); c.save(); c.lineJoin = 'round';
    c.fillStyle = C.paper; c.translate(0, 10); c.lineWidth = 16; c.strokeStyle = C.paper; c.stroke(edge); c.translate(0, -10);
    c.fillStyle = C.red; c.fill(edge); c.clip(edge);
    c.fillStyle = '#C41236'; c.fill(wedge); c.fillStyle = this.pat.red; c.fillRect(-BX, 380, BX * 2, BY); c.fillRect(-BX, -BY, 500, BY * 2);
    for (const s of scraps) { if (!this.vis(s.x, s.y, 30)) continue; c.save(); c.translate(s.x, s.y); c.rotate(s.a); c.fillStyle = s.c; poly(c, [-s.s, -s.s * .5, s.s * .7, -s.s * .8, s.s, s.s * .4, -s.s * .3, s.s * .7]); c.fill(); c.restore(); }
    // Zebra cross dari alun-alun ke tiap arah
    c.fillStyle = C.paper; for (let i = -3; i <= 3; i++) { c.fillRect(i * 26 - 8, -462, 15, 76); c.fillRect(i * 26 - 8, 386, 15, 76); c.fillRect(-520, i * 26 - 8, 100, 15); c.fillRect(420, i * 26 - 8, 100, 15); }
    c.restore();
    // Balai lelang
    if (this.vis(0, 0, 420)) {
      c.fillStyle = 'rgba(21,21,25,.35)'; c.save(); c.translate(12, 18); c.fill(plazaW); c.restore(); c.fillStyle = C.paper; c.fill(plazaW); c.fillStyle = C.ink; c.fill(plazaB); c.fillStyle = this.pat.ink; c.fill(plazaB);
      star(c, 0, 0, 5, 96, 236, -Math.PI / 2 + T * .05); c.fillStyle = C.red; c.fill(); c.lineWidth = 5; c.strokeStyle = C.paper; c.stroke();
      c.beginPath(); c.arc(0, 0, D.RING, 0, TAU); c.lineWidth = 34; c.strokeStyle = C.ink; c.stroke(); c.lineWidth = 3; c.strokeStyle = C.gold; c.setLineDash([12, 10]); c.lineDashOffset = -T * 18; c.stroke(); c.setLineDash([]);
      c.font = '400 40px "Bowlby One"'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = C.paper; c.fillText('LELANG', 0, 232); c.save(); c.rotate(Math.PI); c.fillText('LELANG', 0, 232); c.restore();
    }
    // Galeri
    for (const g of near) {
      const own = g.i === me, mate = this.ally(g.i), G = v.g[g.i], x = g.x, y = g.y;
      c.fillStyle = 'rgba(21,21,25,.4)'; c.save(); c.translate(14, 20); c.fill(floorEdge[g.i]); c.restore(); c.fillStyle = '#fff'; c.fill(floorEdge[g.i]);
      if (P[g.i][F.off]) { c.fillStyle = C.mid; c.fillRect(x - GW / 2, y - GH / 2, GW, GH); c.fillStyle = this.pat.ink; c.fillRect(x - GW / 2, y - GH / 2, GW, GH); c.save(); c.translate(x, y); c.rotate(-.2); c.fillStyle = C.ink; c.fillRect(-210, -48, 420, 96); c.fillStyle = C.grey; c.font = '400 66px "Bowlby One"'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('TUTUP', 0, 4); c.restore(); continue; }
      c.fillStyle = mate ? C.rose : C.paper; c.fillRect(x - GW / 2, y - GH / 2, GW, GH); c.fillStyle = mate ? this.pat.rose : this.pat.paper; c.fillRect(x - GW / 2, y - GH / 2, GW, GH);
      c.fillStyle = own ? 'rgba(21,21,25,.16)' : 'rgba(21,21,25,.1)'; poly(c, [x - GW / 2, y - GH / 2, x + GW / 2, y - GH / 2, x + GW / 2, y - GH / 2 + 40, x - GW / 2 + 40, y - GH / 2 + 40, x - GW / 2 + 40, y + GH / 2, x - GW / 2, y + GH / 2]); c.fill();
      // Karpet pintu
      c.save(); const d = g.door, a = { S: 0, N: Math.PI, E: -Math.PI / 2, W: Math.PI / 2 }[d.s], hz = d.s === 'N' || d.s === 'S'; c.translate(x + (hz ? d.o : d.s === 'W' ? -GW / 2 : GW / 2), y + (hz ? (d.s === 'N' ? -GH / 2 : GH / 2) : d.o)); c.rotate(a); c.fillStyle = own ? C.gold : C.ink; poly(c, [-52, -46, 50, -40, 54, 44, -48, 38]); c.fill(); c.fillStyle = own ? C.ink : C.paper; for (let i = 0; i < 2; i++) { poly(c, [-20, 12 - i * 26, 0, -8 - i * 26, 20, 12 - i * 26, 20, 22 - i * 26, 0, 2 - i * 26, -20, 22 - i * 26]); c.fill(); } c.restore();
      // Perangkap
      for (const [k, tx, ty] of G.t) {
        if (k === 0) { c.save(); c.translate(tx, ty); star(c, 0, 0, 9, D.GLUE_R * .82, D.GLUE_R, tx, .06); c.fillStyle = 'rgba(255,210,31,.85)'; c.fill(); c.lineWidth = 4; c.strokeStyle = C.ink; c.stroke(); c.fillStyle = this.pat.glue; c.globalAlpha = .55; c.fill(); c.restore(); }
        else if (mate || Math.hypot(tx - mx, ty - my) < 95) { c.save(); c.translate(tx, ty); c.rotate(T); star(c, 0, 0, 7, 10, 22); c.fillStyle = C.ink; c.fill(); c.lineWidth = 3; c.strokeStyle = own ? C.gold : C.red; c.stroke(); c.restore(); }
      }
      // Slot pajangan
      c.lineWidth = 4; for (let s = 0; s < 10; s++) { const [sx, sy] = D.slotPos(g.i, s); c.strokeStyle = s < G.o ? 'rgba(21,21,25,.5)' : 'rgba(21,21,25,.14)'; if (!G.s[s] || s >= G.o) { c.setLineDash([9, 7]); c.strokeRect(sx - 26, sy - 16, 52, 32); c.setLineDash([]); if (s >= G.o) { c.beginPath(); c.moveTo(sx - 10, sy - 8); c.lineTo(sx + 10, sy + 8); c.moveTo(sx + 10, sy - 8); c.lineTo(sx - 10, sy + 8); c.stroke(); } } }
      if (v.sh[g.i] > 0) { c.save(); c.beginPath(); c.rect(x - GW / 2, y - GH / 2, GW, GH); c.clip(); c.translate(x, y); c.rotate(-.42); c.fillStyle = C.gold; c.fillRect(-460, -21, 920, 42); c.fillStyle = C.ink; c.font = 'italic 900 34px "Barlow Condensed"'; c.textAlign = 'center'; c.textBaseline = 'middle'; const w = `SEGEL ${v.sh[g.i]}   /   `; c.fillText((w + w + w + w + w + w), 0, 2); c.restore(); }
    }

    for (const [o, x, y] of v.b || []) if (this.vis(x, y, 40)) { c.save(); c.translate(x, y); c.lineWidth = 3; c.strokeStyle = C.ink; c.lineJoin = 'round'; for (const a of [0, 1.6, 3.1, 4.7]) { c.save(); c.rotate(a + o); c.fillStyle = C.gold; c.beginPath(); c.moveTo(0, -6); c.quadraticCurveTo(20, -14, 27, 5); c.quadraticCurveTo(14, 2, 0, 7); c.closePath(); c.fill(); c.stroke(); c.restore(); } c.beginPath(); c.arc(0, 0, 7, 0, TAU); c.fillStyle = this.ally(o) ? C.paper : C.red; c.fill(); c.stroke(); c.restore(); }
    for (const [x, y, t] of v.k || []) { c.beginPath(); c.arc(x, y, t < D.BOMB_FLY ? 14 : D.BOMB_R, 0, TAU); if (t >= D.BOMB_FLY) { c.fillStyle = `rgba(216,24,63,${.2 + .25 * Math.abs(Math.sin(t * 22))})`; c.fill(); c.lineWidth = 5; c.strokeStyle = C.ink; c.setLineDash([14, 9]); c.stroke(); c.setLineDash([]); } else { c.fillStyle = 'rgba(21,21,25,.35)'; c.fill(); } }
    // ---------- Benda berdiri, diurutkan dari belakang ----------
    this.flat(); const L = [];
    if (cm.y - ch / this.z < -BY + 250) this.skyline();
    for (const s of segs) if (this.vis((s.x0 + s.x1) / 2, (s.y0 + s.y1) / 2, 90)) L.push([s.d, 0, s]);
    for (const g of near) { const G = v.g[g.i]; G.s.forEach((a, s) => { if (a) { const [x, y] = D.slotPos(g.i, s); if (this.vis(x, y, 80)) L.push([depth(x, y), 1, x, y, a, g.i, s]); } }); if (!P[g.i][F.off]) { const [x, y] = signOf(g); L.push([depth(x, y) + 3, 3, x, y, g.i]); } }
    if (v.x && v.x[0] === 2 && this.vis(v.x[2], v.x[3], 200)) L.push([depth(v.x[2], v.x[3]), 7, v.x[2], v.x[3]]); if (v.o && v.o[3] < 0) L.push([depth(v.o[1], v.o[2]), 8, v.o[1], v.o[2], v.o[0]]);
    v.l.forEach((l, i) => { if (l[0] >= 0) { const [x, y] = D.lotPos(i, v.t); if (this.vis(x, y, 80)) L.push([depth(x, y), 2, x, y, l, i]); } });
    for (const [x, y] of lamps) if (this.vis(x, y, 170) && !(v.x && v.x[0] === 2 && Math.hypot(x - v.x[2], y - v.x[3]) < 150)) L.push([depth(x, y), 4, x, y]);
    if (this.vis(0, 0, 150)) L.push([0, 6]);
    for (let i = 0; i < 8; i++) { if (P[i][F.off]) continue; const [x, y] = pos(i), a = this.anim[i], p = P[i], mv = Math.hypot(x - a.lx, y - a.ly); a.ph += Math.min(mv, 12) * .055; a.mv = a.mv ? a.mv * .7 + (mv / Math.max(dt, .008)) * .3 : mv; if (Math.abs(p[F.fx]) > .2) a.want = p[F.fx] > 0 ? 1 : -1; a.flip += ((a.want || 1) - a.flip) * Math.min(1, dt * 16); a.lx = x; a.ly = y; if (p[F.dash] && Math.random() < .7) this.fx.push({ k: 'streak', x, y, h: 10 + Math.random() * 50, dx: p[F.vx], t: 0, T: .22 }); if (this.vis(x, y, 110)) L.push([depth(x, y), 5, x, y, i]); }
    L.sort((a, b) => a[0] - b[0]);
    for (const o of L) this[['wall', 'stand', 'lot', 'sign', 'lamp', 'actor', 'podium', 'truck', 'prize'][o[1]]](v, me, o);
    for (const [x, y, t] of v.k || []) { const [X, Y] = this.proj(x, y, 14 + (t < D.BOMB_FLY ? Math.sin(t / D.BOMB_FLY * Math.PI) * 110 : 0)), z = this.z; c.fillStyle = C.ink; c.strokeStyle = '#fff'; c.lineWidth = 3 * z; c.beginPath(); c.arc(X, Y, 15 * z, 0, TAU); c.fill(); c.stroke(); c.fillStyle = C.rose; c.beginPath(); c.arc(X - 5 * z, Y - 5 * z, 4 * z, 0, TAU); c.fill(); star(c, X + 11 * z, Y - 18 * z, 7, 4 * z, 11 * z, this.time * 9); c.fillStyle = C.gold; c.fill(); }
    this.nite = Math.max(0, Math.min(1, (this.nite || 0) + (night ? dt * 2.5 : -dt * 2))); if (this.nite > 0) this.dark(P, pos, me);
    this.effects(dt);
    this.arrows(v, me, mx, my);
  }
  skyline() { const c = this.c, z = this.z; for (let i = 0; i < 34; i++) { const x = -BX - 40 + i * 80, h = 70 + seed(i + 7) * 190, w = 84, [X, Y] = this.proj(x, -BY - 6), [X1, Y1] = this.proj(x + w, -BY - 6); if (X1 < 0 || X > this.cv.width) continue; c.fillStyle = i % 3 ? '#0E0E12' : '#24222C'; c.beginPath(); c.moveTo(X, Y + 14 * z); c.lineTo(X, Y - h * z); c.lineTo(X1, Y1 - (h + 16 - seed(i) * 32) * z); c.lineTo(X1, Y1 + 14 * z); c.fill(); for (let r = 0; r < h / 24 - 1; r++) for (let q = 0; q < 3; q++) if (seed(i * 31 + r * 7 + q) > .55) { c.fillStyle = seed(i + r + q) > .8 ? C.red : C.gold; c.fillRect(X + (14 + q * 24) * z, Y - (h - 18 - r * 24) * z, 11 * z, 12 * z); } } }
  // Listrik padam: hanya sekitar pemain, teman, lampu, dan podium yang terang. Lawan tinggal sepasang mata.
  dark(P, pos, me) {
    const q = this.shade ||= document.createElement('canvas'), w = Math.ceil(this.cv.width / 2), h = Math.ceil(this.cv.height / 2), z = this.z / 2; if (q.width !== w || q.height !== h) { q.width = w; q.height = h; }
    const d = q.getContext('2d'); d.globalCompositeOperation = 'source-over'; d.clearRect(0, 0, w, h); d.fillStyle = `rgba(11,10,16,${.94 * this.nite})`; d.fillRect(0, 0, w, h); d.globalCompositeOperation = 'destination-out'; d.fillStyle = '#000';
    const hole = (x, y, r, n) => { const [X, Y] = this.proj(x, y, 30); if (X < -r * this.z || Y < -r * this.z || X > this.cv.width + r * this.z || Y > this.cv.height + r * this.z) return; d.save(); d.translate(X / 2, Y / 2); d.scale(1, .82); star(d, 0, 0, n, r * z * .88, r * z, this.time * .12 + x, .05); d.fill(); d.restore(); };
    hole(...pos(me), 165, 13); hole(0, 0, 150, 11); for (const [x, y] of lamps) hole(x, y, 95, 9); P.forEach((p, i) => { if (i !== me && this.ally(i)) hole(...pos(i), 95, 9); });
    this.c.drawImage(q, 0, 0, this.cv.width, this.cv.height);
    const c = this.c, k = this.z, [mx, my] = pos(me); P.forEach((p, i) => { if (this.ally(i) || p[F.off] || p[F.eff] & 4) return; const [x, y] = pos(i); if (Math.hypot(x - mx, y - my) < 150) return; const [X, Y] = this.proj(x, y, 66); c.globalAlpha = this.nite; c.fillStyle = p[F.ck] >= 0 ? C.red : C.gold; for (const s of [-1, 1]) { c.beginPath(); c.moveTo(X + s * 3 * k, Y + 2 * k); c.lineTo(X + s * 14 * k, Y - 5 * k); c.lineTo(X + s * 11 * k, Y + 4 * k); c.fill(); } c.globalAlpha = 1; });
  }
  truck(v, me, [, , x, y]) {
    const c = this.c, [X, Y] = this.proj(x, y); this.ground(); c.fillStyle = 'rgba(21,21,25,.35)'; c.fillRect(x - 96, y - 26, 206, 62); this.flat(); c.save(); c.translate(X, Y); c.scale(this.z, this.z); c.transform(1, -.1, 0, 1, 0, 0); c.lineJoin = 'round'; const B = (p, f) => { poly(c, p); c.lineWidth = 11; c.strokeStyle = '#fff'; c.stroke(); c.fillStyle = f; c.fill(); c.lineWidth = 4; c.strokeStyle = C.ink; c.stroke(); };
    B([-98, -14, -98, -112, 42, -116, 42, -14], C.paper); B([42, -14, 42, -86, 78, -86, 100, -52, 102, -14], C.ink); c.fillStyle = C.gold; poly(c, [54, -52, 54, -76, 73, -76, 87, -52]); c.fill(); c.fillStyle = C.red; c.fillRect(-96, -46, 136, 16); c.fillStyle = C.ink; c.font = '400 27px "Bowlby One"'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('SENI', -28, -76);
    for (const a of [-62, 66]) { c.fillStyle = C.ink; c.beginPath(); c.arc(a, -8, 19, 0, TAU); c.fill(); c.lineWidth = 3; c.strokeStyle = '#fff'; c.stroke(); c.fillStyle = C.grey; c.beginPath(); c.arc(a, -8, 7, 0, TAU); c.fill(); } if ((this.time * 4 | 0) % 2) { c.fillStyle = C.gold; star(c, 98, -24, 7, 6, 15); c.fill(); star(c, -98, -24, 7, 6, 15); c.fill(); } c.restore();
  }
  prize(v, me, [, , x, y, k]) { const [X, Y] = this.proj(x, y), z = this.z, b = Math.sin(this.time * 4) * 5; this.shadow(x, y, 26); this.ground(); this.c.lineWidth = 6; this.c.strokeStyle = C.gold; this.c.beginPath(); this.c.arc(x, y, 38 + b, 0, TAU); this.c.stroke(); this.flat(); this.picture(k, X, Y - (10 + b) * z, 62, Math.sin(this.time * 3) * .08); this.tag('REBUT!', X, Y - (104 + b) * z, 17, C.red, '#fff'); if (this.hot && this.hot.o) this.bracket(X, Y - (46 + b) * z, 42 * z); }
  wall(v, me, [, , s]) {
    const c = this.c, own = s.g === me, mate = this.ally(s.g), shut = v.p[s.g][F.off], z = this.z, A0 = this.proj(s.x0, s.y0, WH), B0 = this.proj(s.x1, s.y0, WH), C0 = this.proj(s.x1, s.y1, WH), D0 = this.proj(s.x0, s.y1, WH), h = WH * z;
    c.fillStyle = C.ink; c.beginPath(); c.moveTo(A0[0], A0[1]); c.lineTo(D0[0], D0[1]); c.lineTo(D0[0], D0[1] + h); c.lineTo(A0[0], A0[1] + h); c.fill();
    c.beginPath(); c.moveTo(D0[0] - .5, D0[1]); c.lineTo(C0[0] + .5, C0[1]); c.lineTo(C0[0] + .5, C0[1] + h); c.lineTo(D0[0] - .5, D0[1] + h); c.fill();
    if (s.hz) { c.fillStyle = shut ? C.grey : mate ? C.gold : C.red; c.beginPath(); c.moveTo(D0[0] - .5, D0[1] + h * .72); c.lineTo(C0[0] + .5, C0[1] + h * .72); c.lineTo(C0[0] + .5, C0[1] + h * .84); c.lineTo(D0[0] - .5, D0[1] + h * .84); c.fill(); }
    c.fillStyle = own ? C.gold : shut ? C.grey : mate ? '#FFE88A' : '#fff'; c.beginPath(); c.moveTo(A0[0] - .5, A0[1] - .5); c.lineTo(B0[0] + .5, B0[1] - .5); c.lineTo(C0[0] + .5, C0[1] + .5); c.lineTo(D0[0] - .5, D0[1] + .5); c.fill();
    c.strokeStyle = C.ink; c.lineWidth = 2.6 * z; c.lineCap = 'round'; const l = (a, b) => { c.beginPath(); c.moveTo(a[0], a[1]); c.lineTo(b[0], b[1]); c.stroke(); };
    if (s.hz) { l(A0, B0); l(D0, C0); if (s.a) l(A0, D0); if (s.b) l(B0, C0); } else { l(A0, D0); l(B0, C0); if (s.a) l(A0, B0); if (s.b) l(D0, C0); }
  }
  shadow(x, y, r) { this.ground(); const c = this.c; c.fillStyle = 'rgba(21,21,25,.34)'; c.beginPath(); c.ellipse(x + 5, y + 3, r, r * .7, 0, 0, TAU); c.fill(); this.flat(); }
  picture(k, X, Y, w, rot = 0, glow = true) {
    const c = this.c, a = art(k), z = this.z, W = w * z, H = W * a.height / a.width, r = D.ART[k].r;
    c.save(); c.translate(X, Y - H / 2); if (glow && r >= 2) { c.save(); star(c, 0, 0, r === 3 ? 14 : 10, W * .55, W * (.86 + Math.sin(this.time * 5) * .05), this.time * .7); c.fillStyle = r === 3 ? C.gold : '#fff'; c.fill(); c.restore(); } c.rotate(rot); c.drawImage(a, -W / 2, -H / 2, W, H); c.restore(); return H / z;
  }
  stand(v, me, [, , x, y, a, g, s]) {
    const c = this.c, [X, Y] = this.proj(x, y), z = this.z; this.shadow(x, y, 25);
    c.fillStyle = C.ink; c.fillRect(X - 17 * z, Y - 15 * z, 34 * z, 17 * z); c.fillStyle = '#fff'; c.fillRect(X - 19 * z, Y - 18 * z, 38 * z, 5 * z);
    if (a[1] >= 0) { c.strokeStyle = C.red; c.lineWidth = 3 * z; c.setLineDash([6 * z, 5 * z]); c.strokeRect(X - 20 * z, Y - 68 * z, 40 * z, 48 * z); c.setLineDash([]); this.tag('DICURI', X, Y - 44 * z, 13, C.red, '#fff'); return; }
    this.picture(a[0], X, Y - 16 * z, 50, (seed(g * 10 + s) - .5) * .14);
    if (this.hot && this.hot.g === g && this.hot.s === s) this.bracket(X, Y - 45 * z, 34 * z);
  }
  bracket(X, Y, r) { const c = this.c, k = r * (1 + Math.sin(this.time * 9) * .07), q = k * .45; c.strokeStyle = C.ink; for (let i = 0; i < 2; i++) { c.lineWidth = (i ? 4 : 9) * this.z; if (i) c.strokeStyle = C.gold; c.lineCap = 'square'; c.lineJoin = 'miter'; c.beginPath(); for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { c.moveTo(X + a * k, Y + b * (k * 1.12 - q)); c.lineTo(X + a * k, Y + b * k * 1.12); c.lineTo(X + a * (k - q), Y + b * k * 1.12); } c.stroke(); } }
  lot(v, me, [, , x, y, l, i]) {
    const c = this.c, z = this.z, [X, Y] = this.proj(x, y), pr = D.priceOf(l[0]) * (this.sale ? .5 : 1), ok = v.p[me][F.cash] >= pr; this.shadow(x, y, 24);
    c.fillStyle = C.gold; c.fillRect(X - 15 * z, Y - 12 * z, 30 * z, 13 * z); c.strokeStyle = C.ink; c.lineWidth = 2.5 * z; c.strokeRect(X - 15 * z, Y - 12 * z, 30 * z, 13 * z);
    const bob = Math.sin(this.time * 2.6 + i) * 3, H = this.picture(l[0], X, Y - (14 + bob) * z, 52, Math.sin(this.time * 1.7 + i * 2) * .05);
    this.tag(rp(pr), X, Y - (H + 24 + bob) * z, 15, ok ? (this.sale ? C.red : C.gold) : C.mid, ok ? (this.sale ? '#fff' : C.ink) : '#A9A5B0', .12, ok ? C.ink : C.paper);
    if (this.hot && this.hot.l === i) this.bracket(X, Y - (14 + bob + H / 2) * z, 36 * z);
  }
  podium() { const c = this.c, z = this.z, [X, Y] = this.proj(0, 0); this.shadow(0, 0, 50); c.fillStyle = C.ink; c.strokeStyle = '#fff'; c.lineWidth = 3 * z; c.beginPath(); c.ellipse(X, Y, 46 * z, 33 * z, 0, 0, Math.PI); c.lineTo(X - 46 * z, Y - 30 * z); c.lineTo(X + 46 * z, Y - 30 * z); c.closePath(); c.fill(); c.stroke(); c.fillStyle = C.red; c.beginPath(); c.ellipse(X, Y - 30 * z, 46 * z, 33 * z, 0, 0, TAU); c.fill(); c.stroke();
    // Palu lelang raksasa
    c.save(); c.translate(X + 2 * z, Y - 36 * z); c.scale(z, z); c.rotate(-.5 + Math.max(0, Math.sin(this.time * 2.2)) * .35); c.lineJoin = 'round'; for (const [s, w] of [['#fff', 9], [C.ink, 0]]) { c.fillStyle = s; c.strokeStyle = s; c.lineWidth = w; for (const r of [[-5, -62, 10, 62], [-34, -92, 68, 34], [-42, -97, 12, 44], [30, -97, 12, 44]]) { c.fillRect(...r); if (w) c.strokeRect(...r); } } c.fillStyle = C.gold; c.fillRect(-26, -86, 52, 7); c.fillRect(-2, -56, 4, 50); c.restore(); }
  sign(v, me, [, , x, y, g]) { const c = this.c, z = this.z, [X, Y] = this.proj(x, y), p = v.p[g], ic = this.icon(p[F.look]), s = 52 * z; c.strokeStyle = C.ink; c.lineWidth = 7 * z; c.beginPath(); c.moveTo(X, Y); c.lineTo(X, Y - 66 * z); c.stroke(); c.save(); c.translate(X, Y - 86 * z); c.rotate(-.08); c.fillStyle = C.ink; c.fillRect(-29 * z, -27 * z, 60 * z, 58 * z); c.fillStyle = this.ally(g) ? C.gold : '#fff'; c.fillRect(-32 * z, -31 * z, 60 * z, 58 * z); c.fillStyle = this.ally(g) ? C.ink : C.red; c.fillRect(-27 * z, -26 * z, 50 * z, 48 * z); c.drawImage(ic, -s / 2 - 2 * z, -s / 2 - 3 * z, s, s); c.restore(); if (v.g[g].c >= 0) { const b = this.time * 6; this.tag('DITANTANG!', X, Y - (132 + Math.sin(b) * 4) * z, 17, C.red, '#fff'); } else if (v.w === g) this.tag('BURONAN', X, Y - 132 * z, 17, C.ink, C.gold, .12, C.gold); }
  lamp(v, me, [, , x, y]) { const c = this.c, z = this.z, [X, Y] = this.proj(x, y); this.ground(); c.fillStyle = 'rgba(255,210,31,.3)'; star(c, x, y, 9, 62, 80, x); c.fill(); this.flat(); c.strokeStyle = C.ink; c.lineWidth = 8 * z; c.lineCap = 'butt'; c.beginPath(); c.moveTo(X, Y); c.lineTo(X, Y - 122 * z); c.stroke(); c.fillStyle = C.ink; c.beginPath(); c.moveTo(X - 21 * z, Y - 118 * z); c.lineTo(X + 23 * z, Y - 124 * z); c.lineTo(X + 12 * z, Y - 156 * z); c.lineTo(X - 12 * z, Y - 153 * z); c.fill(); c.fillStyle = C.gold; c.beginPath(); c.moveTo(X - 13 * z, Y - 123 * z); c.lineTo(X + 15 * z, Y - 127 * z); c.lineTo(X + 7 * z, Y - 147 * z); c.lineTo(X - 7 * z, Y - 145 * z); c.fill(); }
  actor(v, me, [, , x, y, i]) {
    const c = this.c, z = this.z, p = v.p[i], a = this.anim[i], T = this.time, stun = p[F.stun] > 0, air = p[F.air], ef = p[F.eff], mv = !stun && !air && a.mv > 45, carry = p[F.ck] >= 0, hid = ef & 4; if (hid && !this.ally(i)) return;
    this.shadow(x, y, 21); if (i === me) { this.ground(); c.strokeStyle = C.gold; c.lineWidth = 5; c.beginPath(); c.arc(x, y, 27, 0, TAU); c.stroke(); this.flat(); }
    if (hid) c.globalAlpha = .4; else if (p[F.safe] > 0 && !stun && ((T * 14) | 0) % 2) c.globalAlpha = .55;
    if ((ef & 1 || ef & 64) && Math.random() < .5) this.fx.push({ k: 'streak', x, y, h: 10 + Math.random() * 50, dx: p[F.vx] || a.flip, t: 0, T: .22 });
    if (ef & 50) { this.ground(); c.lineWidth = 6; c.strokeStyle = ef & 16 ? '#8E2C6E' : ef & 32 ? C.ink : C.paper; for (let q = 0; q < (ef & 16 ? 3 : 1); q++) { c.beginPath(); c.arc(x, y, 30 + q * 11, T * 5 + q, T * 5 + q + 4.4); c.stroke(); } this.flat(); }
    const pose = stun ? 4 : p[F.swing] ? 3 : mv ? (Math.sin(a.ph * 2.2) > 0 ? 1 : 2) : 0, s = sprite(p[F.look], pose, carry ? C.gold : '#fff'), hop = mv ? Math.abs(Math.sin(a.ph * 2.2)) * 7 : Math.sin(air * Math.PI) * 120, [X, Y] = this.proj(x, y, hop);
    const sq = mv ? 1 + Math.sin(a.ph * 4.4) * .035 : 1 + Math.sin(T * 3 + i) * .014;
    c.save(); c.translate(X, Y); c.rotate(stun ? Math.sin(T * 22) * .16 + 1.1 : mv ? Math.sin(a.ph * 2.2) * .07 : 0); if (stun) c.translate(0, 8 * z); const fl = Math.abs(a.flip) < .12 ? .12 : a.flip; c.scale(fl * (2 - sq), sq); c.drawImage(s, -s.ox * z, -s.oy * z, s.w * z, s.h * z); c.restore(); c.globalAlpha = 1;
    if (ef & 8) { c.save(); c.translate(X, Y - 46 * z); star(c, 0, 0, 10, 58 * z, 68 * z, T * 1.5); c.fillStyle = 'rgba(255,255,255,.28)'; c.fill(); c.lineWidth = 5 * z; c.strokeStyle = C.ink; c.stroke(); c.lineWidth = 2.5 * z; c.strokeStyle = C.gold; c.stroke(); c.restore(); }
    if (p[F.swing]) { c.save(); c.translate(X, Y - 42 * z); const d = a.flip > 0 ? 1 : -1; c.scale(d, 1); c.rotate(.35); c.fillStyle = '#fff'; c.strokeStyle = C.ink; c.lineWidth = 3 * z; c.beginPath(); c.moveTo(10 * z, 0); for (let q = 0; q <= 6; q++) { const g = -1.1 + q * .32; c.lineTo(Math.cos(g) * (q % 2 ? 62 : 54) * z, Math.sin(g) * (q % 2 ? 62 : 54) * z); } c.closePath(); c.fill(); c.stroke(); c.restore(); }
    if (stun) for (let q = 0; q < 3; q++) { const g = T * 6 + q * 2.1; star(c, X + Math.cos(g) * 30 * z, Y + (-62 + Math.sin(g) * 9) * z, 5, 4 * z, 10 * z, g); c.fillStyle = C.gold; c.fill(); c.strokeStyle = C.ink; c.lineWidth = 2 * z; c.stroke(); }
    let top = 104; if (carry) { this.picture(p[F.ck], X, Y - 92 * z, 48, Math.sin(T * 8) * .08); top = 164; }
    if (p[F.chan] > 0) { const w = 56 * z; c.fillStyle = C.ink; c.fillRect(X - w / 2 - 3 * z, Y - (top + 3) * z, w + 6 * z, 14 * z); c.fillStyle = C.gold; c.fillRect(X - w / 2, Y - top * z, w * p[F.chan], 8 * z); top += 18; }
    if (i === me) { const b = Math.sin(T * 5) * 4; c.fillStyle = C.gold; c.strokeStyle = C.ink; c.lineWidth = 3 * z; c.beginPath(); c.moveTo(X - 13 * z, Y - (top + 14 + b) * z); c.lineTo(X + 13 * z, Y - (top + 14 + b) * z); c.lineTo(X, Y - (top - 2 + b) * z); c.closePath(); c.fill(); c.stroke(); if (v.w === me) this.tag('BURONAN', X, Y - (top + 30 + b) * z, 13, C.ink, C.gold, .12, C.gold); }
    else { const al = this.ally(i), rev = v.p[me][F.revenge] === i, mine = p[F.cg] >= 0 && this.ally(p[F.cg]); if (al) { this.tag(this.name(p) + (p[F.held] ? ' (putus)' : ''), X, Y - (top + 4) * z, 13, C.gold, C.ink, .12, C.ink); return; } this.tag((mine ? 'PENCURI: ' : rev ? 'BALAS: ' : v.w === i ? 'BURONAN: ' : '') + this.name(p) + (p[F.held] ? ' (putus)' : ''), X, Y - (top + 4) * z, mine ? 16 : 13, mine ? C.red : p[F.human] ? C.red : C.ink, '#fff'); }
  }
  name(p) { return D.LOOKS[p[F.look]].n + ' ' + D.ADJ[p[F.adj]]; }
  effects(dt) {
    const c = this.c, z = this.z; this.fx = this.fx.filter(e => (e.t += dt) < e.T);
    for (const e of this.fx) {
      const k = e.t / e.T;
      if (e.k === 'scrap') { e.x += e.vx * dt; e.y += e.vy * dt; e.vh -= 620 * dt; e.h = Math.max(0, e.h + e.vh * dt); if (!e.h) { e.vx *= .85; e.vy *= .85; e.vr *= .85; } e.r += e.vr * dt; const [X, Y] = this.proj(e.x, e.y, e.h); c.save(); c.translate(X, Y); c.rotate(e.r); c.scale(1, Math.cos(e.r * 1.7)); c.globalAlpha = k > .7 ? (1 - k) / .3 : 1; c.fillStyle = e.c; const s = e.s * z; poly(c, [-s, -s * .6, s * .8, -s, s, s * .5, -s * .5, s * .8]); c.fill(); c.restore(); }
      else if (e.k === 'ring') { this.ground(); c.globalAlpha = 1 - k; for (const [w, s] of [[22, C.ink], [12, e.c]]) { c.lineWidth = w; c.strokeStyle = s; c.beginPath(); c.arc(e.x, e.y, e.r * Math.sqrt(k), 0, TAU); c.stroke(); } c.globalAlpha = 1; this.flat(); }
      else if (e.k === 'bolt') { const q = e.pts.map(([x, y]) => this.proj(x, y, 44)); c.lineJoin = 'round'; c.globalAlpha = k > .6 ? (1 - k) / .4 : 1; for (const [w, s] of [[15, C.ink], [9, e.c], [3.5, '#fff']]) { c.lineWidth = w * z; c.strokeStyle = s; c.beginPath(); for (let n = 1; n < q.length; n++) { const [a, b] = q[n - 1], [x, y] = q[n], m = e.zig ? 7 : 12, L = Math.hypot(x - a, y - b) || 1; c.moveTo(a, b); for (let j = 1; j <= m; j++) { const u = j / m, off = j === m ? 0 : e.zig ? (j % 2 ? 1 : -1) * (9 + 7 * seed(j + (this.time * 18 | 0))) * z : Math.sin(u * 9 + k * 14) * 13 * z * (1 - k); c.lineTo(a + (x - a) * u - (y - b) / L * off, b + (y - b) * u + (x - a) / L * off); } } c.stroke(); } c.globalAlpha = 1; }
      else if (e.k === 'fire') { this.ground(); const a = Math.atan2(e.dy, e.dx), r = 185 * Math.min(1, k * 2.4); c.globalAlpha = k > .6 ? (1 - k) / .4 : 1; for (const [m, s] of [[1.08, C.ink], [1, C.red], [.76, '#FF8A1F'], [.5, C.gold]]) { c.fillStyle = s; c.beginPath(); c.moveTo(e.x, e.y); for (let q = 0; q <= 12; q++) { const g = a + (q / 12 - .5) * 1.75 * (m > 1 ? 1.05 : m), l = r * m * (q % 2 ? 1 : .78 + Math.sin(this.time * 40 + q) * .08); c.lineTo(e.x + Math.cos(g) * l, e.y + Math.sin(g) * l); } c.closePath(); c.fill(); } c.globalAlpha = 1; this.flat(); }
      else if (e.k === 'boom') { const [X, Y] = this.proj(e.x, e.y, e.h), g = (k < .2 ? k * 5 : 1) * (1 + k * .12) * z; c.save(); c.translate(X, Y); c.rotate(e.r); c.globalAlpha = k > .75 ? (1 - k) * 4 : 1; star(c, 0, 0, 11, 44 * g, 84 * g, e.r, .12); c.fillStyle = '#fff'; c.fill(); star(c, 0, 0, 11, 37 * g, 72 * g, e.r, .12); c.fillStyle = e.c1; c.fill(); c.strokeStyle = C.ink; c.lineWidth = 3 * z; c.stroke(); c.font = `400 ${27 * g}px "Bowlby One"`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.lineWidth = 7 * z; c.lineJoin = 'round'; c.strokeStyle = '#fff'; c.strokeText(e.txt, 0, 0); c.fillStyle = e.c2; c.fillText(e.txt, 0, 0); c.restore(); }
      else if (e.k === 'text') { const [X, Y] = this.proj(e.x, e.y, e.h + k * 60); c.globalAlpha = k > .7 ? (1 - k) / .3 : 1; this.tag(e.txt, X, Y, 20, e.c, e.c === C.gold ? C.ink : '#fff', .12, C.ink); c.globalAlpha = 1; }
      else if (e.k === 'fly') { const q = k * k * (3 - 2 * k), [X, Y] = this.proj(e.x + (e.x1 - e.x) * q, e.y + (e.y1 - e.y) * q, 40 + Math.sin(k * Math.PI) * 190); c.globalAlpha = k > .8 ? (1 - k) * 5 : 1; this.picture(e.a, X, Y, 46, k * 9, false); c.globalAlpha = 1; }
      else if (e.k === 'streak') { const [X, Y] = this.proj(e.x, e.y, e.h), w = (60 * (1 - k)) * z * (e.dx > 0 ? -1 : 1); c.fillStyle = '#fff'; c.beginPath(); c.moveTo(X, Y - 3 * z); c.lineTo(X + w, Y); c.lineTo(X, Y + 3 * z); c.fill(); }
    }
  }
  arrows(v, me, mx, my) {
    const P = v.p, m = P[me], t = []; if (v.ph !== 'main') return; const H = GALLERIES[me], hm = P.map((p, i) => this.ally(i) ? D.homePos(i) : null).filter(Boolean).sort((a, b) => Math.hypot(a[0] - mx, a[1] - my) - Math.hypot(b[0] - mx, b[1] - my))[0], night = v.x && v.x[0] === 0;
    if (m[F.ck] >= 0) t.push([hm[0], hm[1], C.gold, C.ink, 'PULANG', 1]); else if (D.inGallery(mx, my) !== me && !this.vis(H.x, H.y, 150)) t.push([H.x, H.y, C.paper, C.ink, 'GALERIMU', 0]);
    P.forEach((p, i) => { if (!night && p[F.cg] >= 0 && this.ally(p[F.cg]) && !(p[F.eff] & 4)) t.push([p[F.x], p[F.y], C.red, '#fff', 'PENCURI!', 1]); });
    if (m[F.card] >= 0 && m[F.ck] < 0) { const g = GALLERIES[m[F.card]]; t.push([g.x, g.y, C.red, '#fff', 'TARGET', 1]); }
    if (v.o && m[F.ck] < 0) { const h = v.o[3]; if (h < 0) t.push([v.o[1], v.o[2], C.gold, C.ink, 'REBUT', 1]); else if (!this.ally(h) && !(P[h][F.eff] & 4)) t.push([P[h][F.x], P[h][F.y], C.red, '#fff', 'KEJAR', 1]); }
    if (v.w >= 0 && !this.ally(v.w) && t.length < 2) t.push([GALLERIES[v.w].x, GALLERIES[v.w].y, C.ink, C.gold, 'BURONAN', 0]);
    if (this.hint) t.push([...this.hint, C.gold, C.ink, 'KE SINI', 1]);
    const c = this.c, d = this.dpr, cw = this.cv.width, ch = this.cv.height, l = (46 + Math.max(...this.safe)) * d, padX = cw - (262 + this.safe[1]) * d, padY = ch - 236 * d, tp = this.inset.t * d, bt = this.inset.b * d;
    for (const [x, y, bg, fg, txt, big] of t) {
      const [X, Y] = this.proj(x, y, 30); if (X > l && X < cw - l && Y > tp && Y < ch - bt) continue;
      const cx = cw / 2, cy = (tp + ch - bt) / 2, dx = X - cx, dy = Y - cy, k = Math.min((cw / 2 - l) / Math.abs(dx || 1), ((ch - bt - tp) / 2) / Math.abs(dy || 1)), under = cx + dx * k > padX && cy + dy * k > padY, side = under && this.H < 520, ax = side ? padX : cx + dx * k, ay = under && !side ? padY : cy + dy * k, a = Math.atan2(dy, dx), s = (big ? 1 + Math.sin(this.time * 9) * .1 : .8) * d;
      c.save(); c.translate(ax, ay); c.save(); c.rotate(a); c.scale(s, s); poly(c, [22, 0, -12, -20, -4, 0, -12, 20]); c.lineJoin = 'round'; c.lineWidth = 9; c.strokeStyle = bg === C.paper ? C.ink : '#fff'; c.stroke(); c.fillStyle = bg; c.fill(); c.lineWidth = 3; c.strokeStyle = C.ink; c.stroke(); c.restore();
      const z = this.z; this.z = d; this.tag(txt, Math.max(-ax + 44 * d, Math.min(cw - ax - 44 * d, -Math.cos(a) * 40 * d)), -Math.sin(a) * 34 * d - (Math.abs(Math.sin(a)) < .35 ? 26 * d : 0), big ? 15 : 12, bg, fg, .12, C.ink); this.z = z; c.restore();
    }
  }
}
export { frameCol };

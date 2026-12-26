// Mesin permainan. Semua uang, curian, dan kepemilikan dihitung di sini:
// di browser untuk mode solo, di server Cloudflare untuk mode online.
import * as D from './data.js';
const { ART, RARITY, GALLERIES, SEATS, priceOf, incomeOf, slotPos, lotPos, inGallery } = D;

// ---------- Navigasi bot ----------
const CELL = 32, NX = Math.ceil(D.BX * 2 / CELL), NY = Math.ceil(D.BY * 2 / CELL);
const blocked = new Uint8Array(NX * NY);
const cellOf = (x, y) => Math.max(0, Math.min(NY - 1, (y + D.BY) / CELL | 0)) * NX + Math.max(0, Math.min(NX - 1, (x + D.BX) / CELL | 0));
const cx = c => (c % NX + .5) * CELL - D.BX, cy = c => ((c / NX | 0) + .5) * CELL - D.BY;
for (let c = 0; c < blocked.length; c++) {
  const b = { x: cx(c), y: cy(c) }; D.collide(b, D.R + 3);
  if (Math.hypot(b.x - cx(c), b.y - cy(c)) > 1) blocked[c] = 1;
}
const NB = [[1, 0, 10], [-1, 0, 10], [0, 1, 10], [0, -1, 10], [1, 1, 14], [1, -1, 14], [-1, 1, 14], [-1, -1, 14]];
const cache = new Map();
function openCell(c) {
  if (!blocked[c]) return c;
  for (let r = 1; r < 5; r++) for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) {
    const x = c % NX + i, y = (c / NX | 0) + j; if (x < 0 || y < 0 || x >= NX || y >= NY) continue;
    if (!blocked[y * NX + x]) return y * NX + x;
  }
  return c;
}
function field(goal) {
  goal = openCell(goal);
  let f = cache.get(goal); if (f) return f;
  f = new Uint16Array(NX * NY).fill(65535); f[goal] = 0;
  let q = [goal];
  while (q.length) {
    const nq = [];
    for (const c of q) {
      const x = c % NX, y = c / NX | 0;
      for (const [i, j, w] of NB) {
        const a = x + i, b = y + j; if (a < 0 || b < 0 || a >= NX || b >= NY) continue;
        const n = b * NX + a; if (blocked[n] || (i && j && (blocked[y * NX + a] || blocked[b * NX + x]))) continue;
        if (f[c] + w < f[n]) { f[n] = f[c] + w; nq.push(n); }
      }
    }
    q = nq;
  }
  if (cache.size > 90) cache.delete(cache.keys().next().value);
  cache.set(goal, f); return f;
}
function clear(x0, y0, x1, y1) {
  const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) / 14);
  for (let i = 1; i <= n; i++) if (blocked[cellOf(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n)]) return false;
  return true;
}
function steer(p, tx, ty) {
  if (clear(p.x, p.y, tx, ty)) return [tx - p.x, ty - p.y];
  const f = field(cellOf(tx, ty)); let c = openCell(cellOf(p.x, p.y)), best = c;
  for (let k = 0; k < 9; k++) {
    let m = f[c], n = c; const x = c % NX, y = c / NX | 0;
    for (const [i, j] of NB) { const a = x + i, b = y + j; if (a < 0 || b < 0 || a >= NX || b >= NY) continue; const q = b * NX + a; if ((i && j) && (blocked[y * NX + a] || blocked[b * NX + x])) continue; if (f[q] < m) { m = f[q]; n = q; } }
    if (n === c) break; c = n;
    if (k === 0 || clear(p.x, p.y, cx(c), cy(c))) best = c; else break;
  }
  return [cx(best) - p.x, cy(best) - p.y];
}

const NOFX = { boost: 0, quiet: 0, hide: 0, guard: 0, root: 0, howl: 0, charge: 0, flow: 0, leap: null };
const immune = q => q.safe > 0 || q.stun > 0 || q.guard > 0 || !!q.leap || q.off;
const dist = (a, x, y) => Math.hypot(a.x - x, a.y - y);

export class Sim {
  // team: 0 = bebas, 2-4 = jumlah pemain per tim. diff: 0 santai, 1 normal, 2 ganas.
  // len: indeks D.LENGTHS. nights: jumlah malam sebelum permainan selesai, 0 = tanpa batas.
  constructor(rand = Math.random, { team = 0, diff = 1, len = 1, nights = 0, train = 0 } = {}) {
    this.train = train; this.len = D.LENGTHS[len]; this.nights = nights; this.done = false; this.team = team; this.diff = diff; this.lv = D.BOTS[diff]; this.rand = rand; this.uid = 1; this.ev = []; this.night = 0;
    const looks = D.LOOKS.map((l, i) => i).sort(() => rand() - .5);
    this.p = Array.from({ length: SEATS }, (_, i) => ({ i, look: looks[i], adj: rand() * D.ADJ.length | 0, human: false, held: false, off: train ? i !== 2 && i !== 4 : !!team && !D.TEAMS[team].flat().includes(i), npc: false, team: team ? +D.TEAMS[team][1].includes(i) : i, skill: this.lv.skill[0] + rand() * this.lv.skill[1], ix: 0, iy: 0 }));
    this.newRound();
  }
  newRound() {
    this.t = 0; this.phase = 'main'; this.left = this.len.s; this.night++; this.gv = 1; this.bn = []; this.bm = []; this.evn = null; this.loot = null; this.wanted = -1; this.wt = 0;
    const ks = [0, 1, 2].sort(() => this.rand() - .5); this.sched = this.len.ev.map(([a, b], i) => ({ at: a + this.rand() * (b - a), k: ks[i] })); if (this.train) this.sched = [];
    this.lots = Array.from({ length: D.LOTS }, () => ({ k: this.roll(), life: 25 + this.rand() * 30, wait: 0 }));
    this.g = GALLERIES.map(() => ({ slots: Array(10).fill(null), open: 6, shield: this.train ? 0 : D.OPENING, card: -1, traps: [], heat: 0, hack: 0 }));
    for (const p of this.p) {
      const [hx, hy] = this.homeOf(p.i);
      Object.assign(p, { x: hx, y: hy, vx: 0, vy: 0, kx: 0, ky: 0, dash: 0, dx: 1, dy: 0, fx: 1, fy: 0, dashCd: 0, hitCd: 0, swing: 0, stun: 0, safe: 0, slow: 0, cash: D.START_CASH, rep: 0, carry: null, chan: null, card: null, cardCd: 0, revenge: -1, steals: 0, stops: 0, goal: null, think: this.rand(), ready: false, wish: 0, ...NOFX, skCd: 4, tp: (p.tp || 0) + 1 });
    }
    this.emit({ e: 'night', n: this.night });
  }
  homeOf(i) { return D.homePos(i); }
  // Markas terdekat untuk mengantar curian. Dalam tim, galeri teman juga boleh.
  dropOf(p) { let b = null, bd = 1e9; for (const q of this.p) { if (q.team !== p.team || q.off) continue; const h = this.homeOf(q.i), d = dist(p, ...h); if (d < bd) { bd = d; b = h; } } return b; }
  cost(k) { return Math.round(priceOf(k) * (this.evn && this.evn.k === 1 ? .5 : 1)); }
  mine(p, q) { return !!q.carry && q.carry.g >= 0 && q.team !== p.team && this.p[q.carry.g].team === p.team; }
  prey(p, q) { return this.mine(p, q) || (!!q.carry && q.carry.g < 0 && q.team !== p.team); }
  teamWorth(t) { return this.p.reduce((s, p) => s + (p.team === t && !p.off ? this.worth(p.i) : 0), 0); }

  // ---------- Kejadian malam dan buronan ----------
  events(dt) {
    if (this.sched.length && this.t >= this.sched[0].at) this.begin(this.sched.shift().k);
    if (this.evn && (this.evn.left -= dt) <= 0) { this.emit({ e: 'eventend', k: this.evn.k }); this.evn = null; }
    if (this.loot && this.loot.by < 0 && (this.loot.life -= dt) <= 0) { this.loot = null; this.emit({ e: 'lootgone' }); }
    if (this.t < D.WANTED_FROM || (this.wt -= dt) > 0) return; this.wt = D.WANTED_EVERY;
    const lead = this.team ? +(this.teamWorth(1) > this.teamWorth(0)) : -1, top = this.p.filter(p => !p.off && (lead < 0 || p.team === lead)).sort((a, b) => this.worth(b.i) - this.worth(a.i))[0].i;
    if (top !== this.wanted) { this.wanted = top; this.emit({ e: 'wanted', p: top }); }
  }
  begin(k) {
    this.evn = { k, left: D.EVENTS[k].t, x: 0, y: 0 };
    if (k === 1) for (const l of this.lots) { const a = this.roll(), b = this.roll(); l.k = priceOf(a) > priceOf(b) ? a : b; l.life = D.EVENTS[1].t + 2; }
    if (k === 2) {
      const [x, y] = D.TRUCKS[this.rand() * (this.team ? 2 : 4) | 0], c = ART.map((a, i) => i).filter(i => ART[i].r === (this.t > 180 ? 3 : 2));
      this.evn.x = x; this.evn.y = y; this.loot = { k: c[this.rand() * c.length | 0], x, y: y + 62, by: -1, id: this.uid++, life: D.EVENTS[2].t };
    }
    for (const p of this.p) if (!p.human) p.think = Math.min(p.think, .3 + this.rand() * 2);
    this.emit({ e: 'event', k, x: this.evn.x, y: this.evn.y });
  }
  emit(o) { this.ev.push(o); }
  roll() {
    const f = Math.min(1, this.t / D.ROUND * 1.15), w = [72 - 54 * f, 26 + 12 * f, 2 + 32 * f, f < .25 ? 0 : 12 * f];
    let r = this.rand() * (w[0] + w[1] + w[2] + w[3]), k = 0; while (r > w[k] && k < 3) r -= w[k++];
    const c = ART.map((a, i) => i).filter(i => ART[i].r === k); return c[this.rand() * c.length | 0];
  }
  income(i) { let s = D.TICKET; for (const a of this.g[i].slots) if (a && a.out < 0) s += incomeOf(a.k); return s; }
  worth(i) { let s = this.p[i].cash; for (const a of this.g[i].slots) if (a) s += priceOf(a.k); return Math.round(s); }
  trapCost(i, kind) { const v = Math.max(kind ? 160 : 100, this.income(i) * (kind ? 14 : 9)); return Math.round(v / 10) * 10; }
  has(i) { return this.g[i].slots.some(a => a && a.out < 0); }

  // ---------- Kursi pemain ----------
  seat(look, adj, side = -1) {
    let free = this.p.filter(p => !p.human && !p.held && !p.off); if (!free.length) return -1;
    if (this.train) free = [this.p[4]];
    if (this.team) { const n = t => this.p.filter(p => p.team === t && (p.human || p.held)).length, want = side === 0 || side === 1 ? side : n(0) > n(1) ? 1 : 0, f = free.filter(p => p.team === want); if (f.length) free = f; }
    const p = free.sort((a, b) => this.worth(b.i) - this.worth(a.i))[free.length >> 1];
    const twin = this.p.find(q => q !== p && !q.human && !q.held && q.look === look); if (twin) twin.look = p.look;
    p.human = true; p.look = look; p.adj = adj; Object.assign(p, NOFX); p.skCd = 2; p.ix = p.iy = 0; p.goal = null; this.gv++;
    if (!this.train) this.g[p.i].shield = Math.max(this.g[p.i].shield, D.OPENING);
    this.emit({ e: 'join', p: p.i }); return p.i;
  }
  // Sambungan putus: bot menjaga kursi sampai pemiliknya kembali.
  hold(i) { const p = this.p[i]; p.human = false; p.held = true; p.goal = null; p.ix = p.iy = 0; this.emit({ e: 'away', p: i }); }
  back(i) { const p = this.p[i]; if (!p.held) return false; p.held = false; p.human = true; p.goal = null; p.ix = p.iy = 0; this.emit({ e: 'back', p: i }); return true; }
  leave(i) { const p = this.p[i]; p.human = p.held = false; p.goal = null; p.ix = p.iy = 0; p.adj = this.rand() * D.ADJ.length | 0; this.emit({ e: 'leave', p: i }); }
  input(i, x, y) { const m = Math.hypot(x, y) || 1, k = m > 1 ? 1 / m : 1; this.p[i].ix = x * k; this.p[i].iy = y * k; }

  // Tempatkan karya baru; bila penuh, jual yang termurah separuh harga.
  store(i, k) {
    const g = this.g[i]; this.gv++;
    for (let s = 0; s < g.open; s++) if (!g.slots[s]) { g.slots[s] = { k, id: this.uid++, out: -1 }; return true; }
    let low = -1; for (let s = 0; s < g.open; s++) if (g.slots[s].out < 0 && (low < 0 || priceOf(g.slots[s].k) < priceOf(g.slots[low].k))) low = s;
    if (low < 0 || priceOf(g.slots[low].k) >= priceOf(k)) return false;
    this.p[i].cash += priceOf(g.slots[low].k) / 2; this.emit({ e: 'sold', p: i, k: g.slots[low].k });
    g.slots[low] = { k, id: this.uid++, out: -1 }; return true;
  }
  canStore(i, k) { const g = this.g[i]; for (let s = 0; s < g.open; s++) { const a = g.slots[s]; if (!a || (a.out < 0 && priceOf(a.k) < priceOf(k))) return true; } return false; }
  nearLot(p) { let b = -1, bd = D.BUY_REACH; this.lots.forEach((l, i) => { if (l.k < 0) return; const [x, y] = lotPos(i, this.t), d = dist(p, x, y); if (d < bd) { bd = d; b = i; } }); return b; }
  nearArt(p) {
    const gi = inGallery(p.x, p.y); if (gi < 0 || this.p[gi].team === p.team) return null; let b = null, bd = D.REACH;
    this.g[gi].slots.forEach((a, s) => { if (!a || a.out >= 0) return; const [x, y] = slotPos(gi, s), d = dist(p, x, y + 14); if (d < bd) { bd = d; b = { g: gi, s }; } }); return b;
  }
  cardTarget(p) {
    if (p.card || p.carry || p.cardCd > 0) return -1; const gi = inGallery(p.x, p.y, 150);
    return gi < 0 || this.p[gi].team === p.team || this.g[gi].shield > 0 || this.g[gi].card >= 0 || !this.has(gi) ? -1 : gi;
  }

  // ---------- Skill karakter ----------
  target(p, range, see) { let b = null, bd = range; for (const q of this.p) { if (q.team === p.team || immune(q) || q.hide > 0) continue; const d = dist(p, q.x, q.y); if (d < bd && (!see || clear(p.x, p.y, q.x, q.y))) { bd = d; b = q; } } return b; }
  leap(p, x, y, T, hit = -1) { x = Math.max(D.R - D.BX, Math.min(D.BX - D.R, x)); y = Math.max(D.R - D.BY, Math.min(D.BY - D.R, y)); p.leap = { x0: p.x, y0: p.y, x, y, t: 0, T, hit }; p.chan = null; p.dash = 0; }
  // Galeri lawan yang bisa diretas: yang sedang dimasuki, atau yang terdekat.
  hackTarget(p) { let b = -1, bd = this.train ? 1e9 : D.HACK_RANGE; for (const q of this.p) { if (q.team === p.team || q.off) continue; const d = dist(p, GALLERIES[q.i].x, GALLERIES[q.i].y); if (d < bd) { bd = d; b = q.i; } } return b; }
  skill(p) {
    let l = p.look; if (p.skCd > 0 || p.root > 0 || p.leap) return false; const own = D.SKILLS[l].cd;
    if (l === 12) { const q = this.p.filter(q => q.team !== p.team && !q.off && q.look !== 12).sort((a, b) => dist(p, a.x, a.y) - dist(p, b.x, b.y))[0]; if (!q) return false; l = q.look; }
    const S = D.SKILLS[l], no = m => { this.emit({ e: 'no', p: p.i, m }); return false; }; if (S.hit && p.carry) return p.look === 12 ? no('hands') : false;
    let q = null; const m = Math.hypot(p.ix, p.iy), dx = m > .1 ? p.ix / m : p.fx, dy = m > .1 ? p.iy / m : p.fy, o = { e: 'skill', p: p.i, l, x: Math.round(p.x), y: Math.round(p.y), dx: Math.round(dx * 100) / 100, dy: Math.round(dy * 100) / 100 };
    if (l !== p.look) o.w = 1;
    if ([0, 9, 11, 16, 17].includes(l)) { q = this.target(p, l === 0 || l === 17 ? 300 : 250, l !== 0); if (!q) return no('far'); o.v = q.i; o.x1 = Math.round(q.x); o.y1 = Math.round(q.y); }
    if (l === 0) { [p.x, p.y, q.x, q.y] = [q.x, q.y, p.x, p.y]; p.tp++; q.tp++; p.chan = q.chan = null; p.dash = q.dash = 0; }
    if (l === 1) p.quiet = 5;
    if (l === 2) { const r = p.carry ? 230 : 300; this.leap(p, p.x + dx * r, p.y + dy * r, .5); }
    if (l === 3) p.boost = 2.5;
    if (l === 4) for (const v of this.p) if (v.team !== p.team && !immune(v) && dist(p, v.x, v.y) < 250) v.howl = 3;
    if (l === 5) { p.hide = 3; for (const v of this.p) if (v.goal && v.goal.t === 'chase' && v.goal.q === p.i) v.goal = null; }
    if (l === 6) { p.dx = dx; p.dy = dy; p.dash = p.charge = .42; p.chan = null; }
    if (l === 7) for (const v of this.p) { if (v.team === p.team || immune(v)) continue; const d = dist(p, v.x, v.y) || 1, a = (v.x - p.x) / d, b = (v.y - p.y) / d; if (d < 175 && a * dx + b * dy > .6 && clear(p.x, p.y, v.x, v.y)) this.knock(v, p, a, b); }
    if (l === 8) p.guard = 2.5;
    if (l === 9) { q.root = 1.8; q.chan = null; q.dash = q.charge = 0; }
    if (l === 10) { const mine = this.bn.filter(b => b.o === p.i); if (mine.length > 1) this.bn.splice(this.bn.indexOf(mine[0]), 1); this.bn.push({ o: p.i, x: p.x, y: p.y, life: D.BANANA_LIFE }); }
    if (l === 11) this.leap(p, q.x, q.y, .32, q.i);
    if (l === 13) { const t = this.t > D.OPENING || this.train ? this.hackTarget(p) : -1; if (t < 0) return no('hack'); const g = this.g[t]; g.shield = 0; g.traps = []; g.hack = D.HACK; this.gv++; o.g = t; }
    if (l === 14) for (const v of this.p) if (v.team !== p.team && !immune(v) && dist(p, v.x, v.y) < 125 && clear(p.x, p.y, v.x, v.y)) { const d = dist(p, v.x, v.y) || 1; this.knock(v, p, (v.x - p.x) / d, (v.y - p.y) / d); }
    if (l === 15) { const b = { x: p.x + dx * 205, y: p.y + dy * 205 }; D.collide(b); this.bm.push({ o: p.i, x0: p.x, y0: p.y, x: b.x, y: b.y, t: 0 }); }
    if (l === 16) { const hit = [q]; while (hit.length < 3) { const a = hit[hit.length - 1]; let n = null, nd = 210; for (const v of this.p) { if (v.team === p.team || hit.includes(v) || immune(v)) continue; const d = dist(a, v.x, v.y); if (d < nd && clear(a.x, a.y, v.x, v.y)) { nd = d; n = v; } } if (!n) break; hit.push(n); } for (const v of hit) { v.root = 1.1; v.chan = null; v.dash = v.charge = 0; } o.pts = [p, ...hit].map(v => [Math.round(v.x), Math.round(v.y)]); o.hs = hit.map(v => v.i); }
    if (l === 17) { const d = dist(p, q.x, q.y) || 1, r = Math.min(d, 52); this.leap(q, p.x + (q.x - p.x) / d * r, p.y + (q.y - p.y) / d * r, .24); q.root = .7; q.charge = 0; }
    if (l === 18) { p.flow = 4; p.dashCd = 0; }
    if (l === 19) {
      const v = this.p.filter(v => this.mine(p, v) && !v.leap).sort((a, b) => dist(p, a.x, a.y) - dist(p, b.x, b.y))[0]; let x, y;
      if (v) { x = v.x - v.fx * 48; y = v.y - v.fy * 48; o.v = v.i; } else { if (inGallery(p.x, p.y) === p.i) return no('home'); [x, y] = this.homeOf(p.i); }
      p.x = x; p.y = y; p.vx = p.vy = p.kx = p.ky = 0; D.collide(p); p.tp++; p.chan = null; p.dash = 0; o.x1 = Math.round(p.x); o.y1 = Math.round(p.y);
    }
    p.skCd = own; this.emit(o); return true;
  }

  // ---------- Aksi: s=skill a=beli/curi h=pukul d=dash c=kartu g=lem i=tinta u=perluas ----------
  act(i, code, arg) {
    const p = this.p[i]; if (this.phase !== 'main' || p.stun > 0) return false; const g = this.g[i];
    if (p.leap) return false; if (code === 's') return this.skill(p);
    if (code === 'a') {
      if (p.carry) return false; const o = this.loot;
      if (o && o.by < 0 && dist(p, o.x, o.y) < D.REACH) { if (p.chan) return false; p.chan = { loot: 1, t: 0 }; return true; }
      const l = this.nearLot(p);
      if (l >= 0) {
        const k = this.lots[l].k, c = this.cost(k);
        if (p.cash < c) { this.emit({ e: 'no', p: i, m: 'cash' }); return false; }
        if (!this.canStore(i, k)) { this.emit({ e: 'no', p: i, m: 'full' }); return false; }
        p.cash -= c; this.store(i, k); this.lots[l].k = -1; this.lots[l].wait = 2.5; this.emit({ e: 'buy', p: i, k, l }); return true;
      }
      const a = this.nearArt(p); if (!a || p.chan) return false;
      if (this.g[a.g].shield > 0) { this.emit({ e: 'no', p: i, m: 'seal' }); return false; }
      if (p.card && p.card.g === a.g && p.card.prep > 0) { this.emit({ e: 'no', p: i, m: 'prep' }); return false; }
      p.chan = { ...a, t: 0 }; return true;
    }
    if (code === 'h') {
      if (p.hitCd > 0 || p.carry) return false; p.hitCd = D.HIT_CD; p.swing = .22; p.chan = null; p.hide = 0;
      let v = null, bd = 1e9;
      for (const q of this.p) { if (q.team === p.team || immune(q)) continue; const d = dist(p, q.x, q.y); if (d < D.HIT_RANGE && d - (q.carry ? 60 : 0) < bd && clear(p.x, p.y, q.x, q.y)) { bd = d - (q.carry ? 60 : 0); v = q; } }
      this.emit({ e: 'swing', p: i }); if (v) { const d = dist(p, v.x, v.y) || 1; p.fx = (v.x - p.x) / d; p.fy = (v.y - p.y) / d; this.knock(v, p, p.fx, p.fy); } return true;
    }
    if (code === 'd') {
      if (p.dashCd > 0 || p.root > 0 || p.charge > 0) return false; const m = Math.hypot(p.ix, p.iy); p.dx = m > .1 ? p.ix / m : p.fx; p.dy = m > .1 ? p.iy / m : p.fy;
      p.dash = p.carry ? D.DASH_TIME * .6 : D.DASH_TIME; p.dashCd = p.flow > 0 ? .4 : D.DASH_CD; p.chan = null; this.emit({ e: 'dash', p: i }); return true;
    }
    if (code === 'c') {
      const t = this.cardTarget(p); if (t < 0) return false;
      p.card = { g: t, prep: D.CARD_PREP, left: D.CARD_WINDOW }; this.g[t].card = i; this.g[t].alert = this.rand() < .6; this.gv++;
      this.emit({ e: 'card', p: i, g: t, m: arg === undefined ? this.rand() * D.CARDS.length | 0 : arg }); return true;
    }
    if (inGallery(p.x, p.y) !== i) return false;
    if (code === 'g' || code === 'i') {
      const kind = code === 'i' ? 1 : 0, c = this.trapCost(i, kind);
      if (g.traps.filter(t => t.kind === kind).length >= D.TRAP_MAX) { this.emit({ e: 'no', p: i, m: 'trap' }); return false; }
      if (p.cash < c) { this.emit({ e: 'no', p: i, m: 'cash' }); return false; }
      p.cash -= c; g.traps.push({ kind, x: p.x, y: p.y, life: kind ? 1e9 : D.GLUE_LIFE }); this.gv++; this.emit({ e: 'trap', p: i, kind }); return true;
    }
    if (code === 'u') {
      const c = D.EXPAND[g.open]; if (!c) return false; if (p.cash < c) { this.emit({ e: 'no', p: i, m: 'cash' }); return false; }
      p.cash -= c; g.open += 2; this.gv++; this.emit({ e: 'expand', p: i }); return true;
    }
    return false;
  }
  knock(v, by, nx, ny) {
    v.stun = D.STUN; v.safe = D.STUN + D.SAFE; v.kx = nx * 520; v.ky = ny * 520; v.chan = null; v.dash = v.charge = v.hide = v.boost = v.root = 0;
    this.emit({ e: 'hit', p: v.i, by: by ? by.i : -1 });
    if (v.carry && v.carry.g < 0) { v.carry = null; Object.assign(this.loot, { by: -1, x: v.x, y: v.y, life: Math.max(12, this.loot.life) }); this.emit({ e: 'lootdrop', p: v.i }); }
    else if (v.carry) {
      const c = v.carry, own = c.g; const a = this.g[own].slots[c.s]; if (a) a.out = -1; this.gv++; v.carry = null;
      const saver = by || this.p[own], r = Math.round((c.card ? 30 : 10) * this.lv.rep); saver.rep += r; saver.stops++;
      let cash = 0; if (saver.team === this.p[own].team) { cash = Math.round(priceOf(c.k) * (c.card ? .2 : .1)); saver.cash += cash; }
      this.emit({ e: 'save', p: saver.i, v: v.i, g: own, k: c.k, cash, r, x: Math.round(v.x), y: Math.round(v.y) });
    }
    if (v.card) this.endCard(v, true);
  }
  endCard(p, failed) { if (!p.card) return; this.g[p.card.g].card = -1; this.gv++; if (failed) this.emit({ e: 'cardfail', p: p.i, g: p.card.g }); p.card = null; p.cardCd = D.CARD_CD; }
  deliver(p, gi = p.i) {
    if (p.carry.g < 0) {
      const k = p.carry.k, r = Math.round(RARITY[ART[k].r].rep * this.lv.rep), cash = this.store(gi, k) ? 0 : priceOf(k) / 2; p.carry = null; this.loot = null; p.cash += cash; p.rep += r; p.steals++;
      if (this.evn && this.evn.k === 2) this.evn.left = 0; this.emit({ e: 'lootwin', p: p.i, k, r, cash }); return;
    }
    const c = p.carry, vic = this.p[c.g], gv = this.g[c.g], a = gv.slots[c.s]; p.carry = null; if (!a || a.id !== c.id) return;
    gv.slots[c.s] = null; this.gv++;
    const price = priceOf(c.k), rev = p.revenge === c.g, wt = this.wanted === c.g; let r = RARITY[ART[c.k].r].rep, cash = 0;
    if (c.card) { r *= 3; cash = price * .3; } if (rev) { r *= 2; cash += price * .3; p.revenge = -1; } if (wt) { r *= 1.5; cash += price * .4; }
    r = Math.round(r * this.lv.rep); if (!this.store(gi, c.k)) cash += price / 2;
    cash = Math.round(cash); p.cash += cash; p.rep += r; p.steals++;
    const ins = Math.round(price * D.INSURANCE); vic.cash += ins; vic.revenge = p.i; gv.shield = D.SHIELD;
    this.emit({ e: 'steal', p: p.i, g: c.g, k: c.k, card: c.card ? 1 : 0, rev: rev ? 1 : 0, wt: wt ? 1 : 0, cash, r, ins });
    if (p.card) this.endCard(p, false);
  }

  // ---------- Langkah waktu ----------
  step(dt) {
    if (this.phase === 'end') { this.left -= dt; if (this.left <= 0 && this.auto) { if (this.nights && this.night >= this.nights) this.done = true; else this.newRound(); } return; }
    this.t += dt; if (!this.train) this.left -= dt;
    if (this.left <= 0) return this.finish();
    if (!this.train) this.events(dt);
    this.lots.forEach(l => { if (l.k < 0) { l.wait -= dt; if (l.wait <= 0) { l.k = this.roll(); l.life = 26 + this.rand() * 26; } } else if ((l.life -= dt) <= 0) { l.k = -1; l.wait = .6; } });
    this.g.forEach((g, i) => {
      if (g.shield > 0 && (g.shield -= dt) <= 0) { g.shield = 0; this.gv++; } g.heat = Math.max(0, g.heat - dt); g.hack = Math.max(0, g.hack - dt);
      const n = g.traps.length; g.traps = g.traps.filter(t => (t.life -= dt) > 0); if (g.traps.length !== n) this.gv++;
      this.p[i].cash += this.income(i) * dt;
    });
    this.bn = this.bn.filter(b => (b.life -= dt) > 0);
    this.bm = this.bm.filter(b => {
      if ((b.t += dt) < D.BOMB_FUSE) return true; const by = this.p[b.o]; this.emit({ e: 'bomb', p: b.o, x: Math.round(b.x), y: Math.round(b.y) });
      for (const v of this.p) if (v.team !== by.team && !immune(v) && dist(v, b.x, b.y) < D.BOMB_R && clear(b.x, b.y, v.x, v.y)) { const d = dist(v, b.x, b.y) || 1; this.knock(v, by, (v.x - b.x) / d, (v.y - b.y) / d); } return false;
    });
    for (const p of this.p) {
      if (p.off) continue;
      for (const k of ['dashCd', 'hitCd', 'swing', 'stun', 'safe', 'cardCd', 'skCd', 'boost', 'quiet', 'hide', 'guard', 'root', 'howl', 'charge', 'flow']) if (p[k] > 0) p[k] = Math.max(0, p[k] - dt);
      if (!p.human && (!this.train || p.npc)) this.bot(p, dt);
      const m = Math.hypot(p.ix, p.iy); if (m > .15 && p.stun <= 0) { p.fx = p.ix / m; p.fy = p.iy / m; }
      const gi = inGallery(p.x, p.y); p.slow = 0;
      if (gi >= 0 && this.p[gi].team !== p.team && !p.leap && p.quiet <= 0) for (const t of this.g[gi].traps) {
        const d = dist(p, t.x, t.y);
        if (t.kind === 0 && d < D.GLUE_R) p.slow = 1;
        if (t.kind === 1 && d < D.INK_R && !immune(p)) { t.life = 0; this.emit({ e: 'ink', p: p.i, g: gi, x: Math.round(t.x), y: Math.round(t.y) }); this.knock(p, null, 0, 0); }
      }
      if (!immune(p) && p.quiet <= 0) { const b = this.bn.find(b => this.p[b.o].team !== p.team && dist(p, b.x, b.y) < D.BANANA_R); if (b) { this.bn.splice(this.bn.indexOf(b), 1); this.emit({ e: 'slip', p: p.i, o: b.o, x: Math.round(b.x), y: Math.round(b.y) }); this.knock(p, this.p[b.o], p.fx * .7, p.fy * .7); } }
      if (p.leap) {
        const j = p.leap, k = Math.min(1, (j.t += dt) / j.T); p.x = j.x0 + (j.x - j.x0) * k; p.y = j.y0 + (j.y - j.y0) * k; p.vx = p.vy = p.kx = p.ky = 0;
        if (k >= 1) { p.leap = null; D.collide(p); D.collide(p); p.tp++; const v = j.hit >= 0 ? this.p[j.hit] : null; if (v && !immune(v) && dist(p, v.x, v.y) < 95) { const d = dist(p, v.x, v.y) || 1; this.knock(v, p, (v.x - p.x) / d, (v.y - p.y) / d); } }
        else continue;
      } else stepSelf(p, dt);
      if (p.charge > 0) for (const v of this.p) if (v.team !== p.team && !immune(v) && dist(p, v.x, v.y) < 50) this.knock(v, p, p.dx, p.dy);
      if (p.chan && p.chan.loot) {
        const o = this.loot;
        if (!o || o.by >= 0 || p.stun > 0 || dist(p, o.x, o.y) > D.REACH + 16) p.chan = null;
        else if ((p.chan.t += dt * (p.quiet > 0 ? 3 : 1)) >= D.LIFT) { o.by = p.i; p.carry = { g: -1, s: 0, id: o.id, k: o.k, card: false }; p.chan = null; p.safe = Math.max(p.safe, .5); this.emit({ e: 'loot', p: p.i, k: o.k }); }
      } else if (p.chan) {
        const a = this.g[p.chan.g].slots[p.chan.s], [x, y] = slotPos(p.chan.g, p.chan.s);
        if (!a || a.out >= 0 || p.stun > 0 || dist(p, x, y + 14) > D.REACH + 16) p.chan = null;
        else if ((p.chan.t += dt * (p.quiet > 0 ? 3 : this.g[p.chan.g].hack > 0 ? 2.4 : 1)) >= D.LIFT) {
          a.out = p.i; this.gv++; const card = !!(p.card && p.card.g === p.chan.g);
          p.carry = { g: p.chan.g, s: p.chan.s, id: a.id, k: a.k, card }; p.chan = null; p.safe = Math.max(p.safe, .5); this.emit({ e: 'lift', p: p.i, g: p.carry.g, k: a.k, card: card ? 1 : 0 });
        }
      }
      if (p.card) {
        if (p.card.prep > 0) { p.card.prep -= dt; if (p.card.prep <= 0) this.emit({ e: 'show', p: p.i, g: p.card.g }); }
        else if (!(p.carry && p.carry.card) && (p.card.left -= dt) <= 0) this.endCard(p, true);
      }
      if (p.carry) { const h = inGallery(p.x, p.y); if (h >= 0 && this.p[h].team === p.team && !this.p[h].off) this.deliver(p, h); }
    }
  }
  finish() {
    for (const p of this.p) { if (p.carry && p.carry.g >= 0) { const a = this.g[p.carry.g].slots[p.carry.s]; if (a) a.out = -1; } p.carry = null; p.card = null; p.chan = null; p.ix = p.iy = 0; }
    this.evn = this.loot = null; this.wanted = -1; this.phase = 'end'; this.left = D.RESULTS; this.gv++;
    this.rank = this.p.filter(p => !p.off).map(p => ({ i: p.i, w: this.worth(p.i), rep: p.rep, st: p.steals, sv: p.stops })).sort((a, b) => b.w - a.w);
    this.emit({ e: 'end', rank: this.rank });
  }

  // ---------- Bot ----------
  bot(p, dt) {
    p.think -= dt; const g = this.g[p.i], go = (x, y, near = 10) => { const [a, b] = steer(p, x, y), m = Math.hypot(a, b); if (dist(p, x, y) < near) { p.ix = p.iy = 0; return true; } const s = (this.train ? .5 : Math.min(1, this.lv.speed + p.skill * .1)) / (m || 1); p.ix = a * s; p.iy = b * s; return false; };
    if (p.stun > 0) { p.ix = p.iy = 0; return; }
    const see = this.lv.sense * (this.evn && this.evn.k === 0 ? .5 : 1), act = dt * this.lv.act;
    if (p.chan) { p.ix = p.iy = 0; return; }
    const foe = this.p.reduce((b, q) => { if (q.team === p.team || immune(q) || q.hide > 0) return b; const d = dist(p, q.x, q.y); return !b || d < b.d ? { q, d } : b; }, null);
    this.botSkill(p, foe, dt); if (p.leap) return;
    if (p.carry) { const [x, y] = this.dropOf(p); go(x, y); if (foe && foe.d < 120 && this.rand() < dt * 3 * p.skill) this.act(p.i, 'd'); return; }
    // Pencuri membawa karya lewat di dekat bot
    if (foe && foe.d < D.HIT_RANGE - 8 && p.hitCd <= 0) {
      const q = foe.q, mine = this.prey(p, q), intr = inGallery(q.x, q.y) === p.i;
      if (this.rand() < act * (mine ? 3 : intr ? .4 + .8 * p.skill : q.carry ? .55 * p.skill : .06)) this.act(p.i, 'h');
    }
    let thief = null, td = (330 + p.skill * 420) * see; for (const q of this.p) if (q.hide <= 0 && this.prey(p, q)) { const d = dist(p, q.x, q.y) * (q.carry.g === p.i ? 1 : 1.3); if (d < td) { td = d; thief = q; } }
    if (thief) { p.goal = { t: 'chase', q: thief.i }; }
    else if (g.card >= 0 && g.alert && (!p.goal || p.goal.t !== 'guard') && dist(p, ...this.homeOf(p.i)) < (380 + p.skill * 620) * see) p.goal = { t: 'guard' };
    if (p.think <= 0 || !p.goal) { p.think = this.lv.think * (1 + this.rand()); if (!p.goal || !['chase', 'guard', 'rob'].includes(p.goal.t)) p.goal = this.plan(p); }
    if (this.loot && this.loot.by < 0 && !p.wish) { p.wish = 1; if (this.rand() < .8 && dist(p, this.loot.x, this.loot.y) < 1100 * see) p.goal = { t: 'loot' }; } else if (!this.loot) p.wish = 0;
    const o = p.goal;
    if (o.t === 'chase') {
      const q = this.p[o.q]; if (!this.prey(p, q) || q.hide > 0) { p.goal = null; return; }
      go(q.x + q.vx * .15, q.y + q.vy * .15, 30); const d = dist(p, q.x, q.y); if (d > 110 && d < 230 && this.rand() < dt * 2 * p.skill) this.act(p.i, 'd'); if (d < 62 && this.rand() < act * 4) this.act(p.i, 'h');
    } else if (o.t === 'guard') {
      if (g.card < 0) { p.goal = null; return; } const q = this.p[g.card];
      if (inGallery(q.x, q.y, 30) === p.i) { go(q.x, q.y, 34); if (dist(p, q.x, q.y) < 60 && this.rand() < act * (.5 + 1.3 * p.skill)) this.act(p.i, 'h'); } else go(GALLERIES[p.i].x, GALLERIES[p.i].y, 40);
    } else if (o.t === 'loot') {
      const l = this.loot; if (!l || l.by >= 0) { p.goal = null; return; } if (go(l.x, l.y + 24, 26)) this.act(p.i, 'a');
    } else if (o.t === 'buy') {
      const l = this.lots[o.l]; if (l.k !== o.k || p.cash < this.cost(l.k)) { p.goal = null; return; }
      const [x, y] = lotPos(o.l, this.t); go(x * 1.25, y * 1.25, 26); if (dist(p, x, y) < D.BUY_REACH - 14 && this.rand() < dt * 3) { this.act(p.i, 'a'); p.goal = null; }
    } else if (o.t === 'home') {
      const [x, y] = this.homeOf(p.i); if (go(x + o.x, y + o.y, 24)) { if (o.a) this.act(p.i, o.a); p.goal = null; }
    } else if (o.t === 'rob') {
      const v = this.g[o.g]; o.time = (o.time || 0) + dt; if (v.shield > 0 || o.time > 34 || (v.card >= 0 && v.card !== p.i)) { p.goal = null; return; }
      if (!v.slots[o.s] || v.slots[o.s].out >= 0) { const s = this.best(o.g); if (s < 0) { p.goal = null; return; } o.s = s; }
      if (o.card && !p.card && this.cardTarget(p) === o.g) { this.act(p.i, 'c'); o.card = false; }
      const [x, y] = slotPos(o.g, o.s), wait = p.card && p.card.g === o.g && p.card.prep > 0;
      if (wait) { const G = GALLERIES[o.g]; go(G.x * .62 + (o.jx || 0), G.y * .62, 40); } else if (go(x, y + 26, 22)) this.act(p.i, 'a');
    } else if (go(o.x, o.y, 30)) p.goal = null;
  }
  botSkill(p, foe, dt) {
    if (p.skCd > 0 || !foe || this.rand() > dt * 2.2 * p.skill * this.lv.act) return;
    const l = p.look, q = foe.q, near = foe.d, mine = this.prey(p, q), prey = mine || (q.carry && this.rand() < .3) || (this.g[p.i].card === q.i && inGallery(q.x, q.y) === p.i);
    const flee = p.carry && near < 170, aim = near < 160 && prey;
    if (l === 7 && aim) { p.ix = (q.x - p.x) / (near || 1); p.iy = (q.y - p.y) / (near || 1); }
    if (l === 15 && prey && near > 110) { p.ix = (q.x - p.x) / near; p.iy = (q.y - p.y) / near; }
    if (l === 6 && aim) { p.ix = (q.x - p.x) / (near || 1); p.iy = (q.y - p.y) / (near || 1); }
    if (l > 11) {
      const rob = p.goal && p.goal.t === 'rob' && inGallery(p.x, p.y) === p.goal.g, far = this.p.some(v => this.mine(p, v) && dist(p, v.x, v.y) > 260);
      if ([flee || aim, rob, aim && near < 115, prey && near > 120 && near < 290, flee || (prey && near < 230), prey && near > 80 && near < 280, flee || prey, far && !p.carry][l - 12]) this.skill(p); return;
    }
    if ([2, 3, 5, 8].includes(l) ? flee || (l === 3 && prey) : l === 1 ? p.goal && p.goal.t === 'rob' && inGallery(p.x, p.y) === p.goal.g : l === 10 ? flee || (prey && near < 220) : l === 0 ? flee && near > 70 : [4, 9].includes(l) ? flee || (prey && near < 240) : aim || (l === 11 && prey && near < 240)) this.skill(p);
  }
  best(gi) { let b = -1; this.g[gi].slots.forEach((a, s) => { if (a && a.out < 0 && (b < 0 || priceOf(a.k) > priceOf(this.g[gi].slots[b].k))) b = s; }); return b; }
  plan(p) {
    const g = this.g[p.i], cash = p.cash, r = this.rand(), n = g.slots.filter(Boolean).length;
    let l = -1; this.lots.forEach((a, i) => { if (a.k >= 0 && this.cost(a.k) <= cash && this.canStore(p.i, a.k) && (l < 0 || priceOf(a.k) > priceOf(this.lots[l].k))) l = i; });
    const worthIt = l >= 0 && (n < g.open || priceOf(this.lots[l].k) > cash * .12);
    if (worthIt && r < this.lv.shop) return { t: 'buy', l, k: this.lots[l].k };
    if (n >= g.open && D.EXPAND[g.open] && cash > D.EXPAND[g.open] * 1.3) return { t: 'home', x: 0, y: 0, a: 'u' };
    if (r > .93 && cash > this.trapCost(p.i, 1) * 3) { const d = GALLERIES[p.i].door, v = { N: [d.o, -160], S: [d.o, 165], W: [-225, d.o], E: [225, d.o] }[d.s], [hx, hy] = this.homeOf(p.i); return { t: 'home', x: GALLERIES[p.i].x + v[0] - hx, y: GALLERIES[p.i].y + v[1] - hy, a: this.rand() < .5 ? 'g' : 'i' }; }
    if (this.t > D.OPENING && !p.card) {
      let b = null;
      for (let i = 0; i < SEATS; i++) {
        if (this.p[i].team === p.team || this.g[i].shield > 0 || this.g[i].card >= 0 || this.g[i].heat > 0) continue; const s = this.best(i); if (s < 0 || !this.canStore(p.i, this.g[i].slots[s].k)) continue;
        const v = Math.sqrt(priceOf(this.g[i].slots[s].k)) * (i === p.revenge ? 1.8 : 1) * (i === this.wanted ? 1.5 : 1) * (.5 + this.rand()) / (500 + dist(p, GALLERIES[i].x, GALLERIES[i].y)); if (!b || v > b.v) b = { v, i, s };
      }
      if (b) { this.g[b.i].heat = this.p[b.i].human ? this.lv.heat * (b.i === this.wanted ? .65 : 1) : 9; return { t: 'rob', g: b.i, s: b.s, card: p.cardCd <= 0 && this.rand() < .3 + p.skill * .35, jx: this.rand() * 120 - 60 }; }
    }
    const a = this.rand() * 6.28; return { t: 'walk', x: Math.cos(a) * 240, y: Math.sin(a) * 230 };
  }

  // ---------- Potret keadaan untuk dikirim ke layar ----------
  snap(gvSeen) {
    const q = Math.round, f = v => q(v * 100) / 100, s = {
      t: f(this.t), ph: this.phase, left: f(this.left), night: this.night, nn: this.nights, gv: this.gv,
      p: this.p.map(p => [q(p.x * 10) / 10, q(p.y * 10) / 10, q(p.vx), q(p.vy), f(p.fx), f(p.fy), p.look, p.adj, p.human ? 1 : 0, q(p.cash), p.rep, p.carry ? p.carry.k : -1, p.carry ? p.carry.g : -1, f(p.stun), f(p.safe), f(p.dashCd), p.swing > 0 ? 1 : 0, p.slow, p.chan ? f(p.chan.t / D.LIFT) : 0, p.card ? p.card.g : -1, p.card ? f(p.card.prep) : 0, p.card ? f(p.card.left) : 0, f(p.cardCd), p.revenge, p.dash > 0 ? 1 : 0, this.worth(p.i), f(p.skCd), p.leap ? f(p.leap.t / p.leap.T) || .01 : 0, (p.boost > 0) | (p.quiet > 0) << 1 | (p.hide > 0) << 2 | (p.guard > 0) << 3 | (p.root > 0) << 4 | (p.howl > 0) << 5 | (p.charge > 0) << 6 | (p.flow > 0) << 7, q(speedOf(p)), p.tp, p.team, p.off ? 1 : 0, p.held ? 1 : 0]),
      m: this.team, d: this.diff, w: this.wanted, x: this.evn ? [this.evn.k, q(this.evn.left), this.evn.x, this.evn.y] : 0, o: this.loot ? [this.loot.k, q(this.loot.x), q(this.loot.y), this.loot.by] : 0,
      k: this.bm.map(b => [q(b.x0 + (b.x - b.x0) * Math.min(1, b.t / D.BOMB_FLY)), q(b.y0 + (b.y - b.y0) * Math.min(1, b.t / D.BOMB_FLY)), f(b.t), b.o]),
      b: this.bn.map(b => [b.o, q(b.x), q(b.y)]),
      l: this.lots.map(l => [l.k, f(l.life)]), sh: this.g.map(g => q(g.shield)),
    };
    if (gvSeen !== this.gv) s.g = this.g.map(g => ({ o: g.open, c: g.card, s: g.slots.map(a => a ? [a.k, a.out] : 0), t: g.traps.map(t => [t.kind, q(t.x), q(t.y)]) }));
    if (this.phase === 'end') s.rank = this.rank;
    return s;
  }
  drain() { const e = this.ev; this.ev = []; return e; }
}
export const F = Object.fromEntries('x y vx vy fx fy look adj human cash rep ck cg stun safe dashCd swing slow chan card prep win cardCd revenge dash worth skCd air eff spd tp team off held'.split(' ').map((k, i) => [k, i]));

export const speedOf = p => p.stun > 0 || p.root > 0 ? 0 : (p.carry ? D.CARRY_SPEED : D.SPEED) * (p.slow ? .45 : 1) * (p.boost > 0 ? 1.45 : 1) * (p.howl > 0 ? .55 : 1);
function stepSelf(p, dt) { D.stepBody(p, p.stun > 0 ? 0 : p.ix, p.stun > 0 ? 0 : p.iy, speedOf(p), dt); }

// Dua cara bermain dengan antarmuka yang sama: Local (lawan bot) dan Net (server Cloudflare).
import { Sim, F } from './sim.js';
import * as D from './data.js';

// Kunci kursi per tab: dipakai server untuk mengembalikan kursi setelah sambungan putus atau halaman dimuat ulang.
function seatKey() { let k = null; try { k = sessionStorage.getItem('pt.k'); } catch { /* mode privat */ } if (!k) { k = crypto.randomUUID ? crypto.randomUUID() : Array.from({ length: 24 }, () => (Math.random() * 36 | 0).toString(36)).join(''); try { sessionStorage.setItem('pt.k', k); } catch { /* mode privat */ } } return k; }

export class Local {
  constructor(look, adj, o = {}) { this.sim = new Sim(Math.random, o); this.me = this.sim.seat(look, adj); this.view = null; this.solo = true; this.pull(); }
  pull() { const s = this.sim.snap(this.view && this.view.gv); if (!s.g) s.g = this.view.g; this.view = s; }
  frame(dt) { const n = Math.max(1, Math.ceil(dt / .025)); for (let i = 0; i < n; i++) this.sim.step(dt / n); this.pull(); const p = this.view.p[this.me]; this.self = { x: p[F.x], y: p[F.y] }; }
  events() { return this.sim.drain(); }
  input(x, y) { this.sim.input(this.me, x, y); }
  act(c, a) { this.sim.act(this.me, c, a); }
  again() { this.sim.newRound(); }
  close() {}
}

export class Net {
  constructor(room, look, adj, cb, o = {}) {
    this.cb = cb; this.view = null; this.buf = []; this.ev = []; this.seq = 0; this.hist = new Map(); this.b = null; this.ix = this.iy = 0; this.sent = 0; this.room = room; this.off = 0; this.moved = performance.now();
    const u = new URL('ws/' + room, location.href); u.hash = ''; u.protocol = u.protocol === 'https:' ? 'wss:' : 'ws:'; for (const [k, v] of Object.entries({ look, adj, k: seatKey(), tm: o.team || 0, bd: o.diff ?? 1, ln: o.len ?? 1, sd: o.side ?? -1 })) u.searchParams.set(k, v);
    this.url = u; this.connect();
  }
  connect() {
    const ws = this.ws = new WebSocket(this.url); this.heard = performance.now();
    ws.onmessage = e => { if (ws === this.ws) { this.heard = performance.now(); this.recv(JSON.parse(e.data)); } }; ws.onclose = e => { if (ws === this.ws) this.lost(e.code); };
  }
  // Putus di tengah permainan: coba lagi terus selama server masih menjaga kursi kita.
  lost(code) {
    if (this.done) return; const now = performance.now();
    if (!this.view || (code >= 4000 && code < 4003)) { this.done = true; return this.cb.close(this.view ? { 4000: 'tab', 4001: 'selesai', 4002: 'diam' }[code] : 'gagal'); }
    if (!this.off) { this.off = now; this.tries = 0; }
    if (now - this.off > D.HOLD * 1000) { this.done = true; return this.cb.close('putus'); }
    clearTimeout(this.timer); this.timer = setTimeout(() => { if (!this.done) this.connect(); }, Math.min(3000, 300 * 2 ** this.tries++));
  }
  recv(m) {
    if (m.full) { this.done = true; this.ws.close(); if (this.view) this.cb.close('putus'); else this.cb.full(); return; }
    if (this.off) { const moved = m.y !== this.me; this.off = 0; this.buf = []; this.hist.clear(); this.ackd = 0; this.b = null; this.cb.back(moved); }
    const s = m.s; if (!s.g) { if (!this.view) return; s.g = this.last.g; } this.me = m.y; this.last = s; s.at = performance.now(); this.buf.push(s); if (this.buf.length > 12) this.buf.shift(); if (m.e) this.ev.push(...m.e); if (this.ev.length > 200) this.ev.splice(0, this.ev.length - 200);
    const p = s.p[m.y];
    if (!this.b) this.b = { x: p[F.x], y: p[F.y], vx: 0, vy: 0, kx: 0, ky: 0, dash: 0, dx: 0, dy: 0 };
    // Koreksi prediksi dengan posisi yang sudah disahkan server
    // Dibandingkan pada pesan yang sama: posisi kita saat mengirim, dan posisi server saat menerima.
    const [n, ax, ay] = m.a, jump = p[F.tp] !== this.tp || p[F.air] > 0 || (p[F.eff] & 64) > 0, down = p[F.stun] > 0 || jump, h = down ? this.b : n > (this.ackd || 0) && this.hist.get(n), ex = h ? (down ? p[F.x] : ax) - h.x : 0, ey = h ? (down ? p[F.y] : ay) - h.y : 0, er = Math.hypot(ex, ey), k = down || er > 90 ? 1 : er > 4 ? .35 : 0; this.ackd = Math.max(this.ackd || 0, n); this.tp = p[F.tp]; if (jump) { this.b.vx = this.b.vy = this.b.dash = 0; this.hist.clear(); }
    if (k) { this.b.x += ex * k; this.b.y += ey * k; for (const q of this.hist.values()) { q.x += ex * k; q.y += ey * k; } }
    for (const q of this.hist.keys()) if (q < n) this.hist.delete(q);
    if (!this.view) { this.view = s; this.cb.open(); }
  }
  frame(dt) {
    if (!this.last) return; const now = performance.now(); if (!this.done && this.ws && (now - this.heard > (this.off ? 6000 : 4000) || (!this.off && this.ws.readyState > 1))) { const w = this.ws; this.ws = null; this.heard = now; w.close(); this.lost(); }
    const at = now - 110, B = this.buf; let i = B.length - 1; while (i > 0 && B[i].at > at) i--;
    const a = B[i], b = B[i + 1] || a, k = b === a ? 0 : Math.max(0, Math.min(1, (at - a.at) / (b.at - a.at))), v = { ...this.last };
    v.p = this.last.p.map((p, n) => { const o = p.slice(), q = a.p[n], r = b.p[n]; if (Math.hypot(r[0] - q[0], r[1] - q[1]) < 260) { o[0] = q[0] + (r[0] - q[0]) * k; o[1] = q[1] + (r[1] - q[1]) * k; } return o; }); v.t = this.last.t + (now - this.last.at) / 1000; this.view = v;
    const p = this.last.p[this.me], f = this.off || v.ph !== 'main' || p[F.stun] > 0 || p[F.air] > 0 || (p[F.eff] & 64) > 0, sp = p[F.spd]; D.stepBody(this.b, f ? 0 : this.ix, f ? 0 : this.iy, sp, Math.min(dt, .05)); this.self = { x: this.b.x, y: this.b.y }; v.p[this.me][F.vx] = this.b.vx; v.p[this.me][F.vy] = this.b.vy;
    if (this.ix || this.iy || v.ph !== 'main') { this.moved = now; this.warned = false; } else if (!this.warned && now - this.moved > (D.AFK - 30) * 1000) { this.warned = true; this.cb.idle(); }
    // Kirim cepat saat arah berubah, jarang saat lurus atau diam.
    const turn = Math.hypot(this.ix - (this.lx || 0), this.iy - (this.ly || 0)), idle = !this.ix && !this.iy, due = turn > .1 || (idle && turn > 0) ? 50 : idle ? 1000 : 160;
    if (now - this.sent > due && this.ws && this.ws.readyState === 1) { this.sent = now; this.lx = this.ix; this.ly = this.iy; const n = ++this.seq; this.hist.set(n, { x: this.b.x, y: this.b.y }); this.ws.send(JSON.stringify([0, n, Math.round(this.ix * 100), Math.round(this.iy * 100)])); }
  }
  events() { const e = this.ev; this.ev = []; return e; }
  input(x, y) { const m = Math.max(1, Math.hypot(x, y)); this.ix = x / m; this.iy = y / m; }
  act(c, a) {
    if (!this.ws || this.ws.readyState !== 1) return; this.moved = performance.now(); this.warned = false; this.ws.send(JSON.stringify(a === undefined ? [1, c] : [1, c, a]));
    const p = this.last && this.last.p[this.me]; if (c === 'd' && p && p[F.dashCd] <= 0 && p[F.stun] <= 0 && !(p[F.eff] & 80) && !p[F.air] && !(performance.now() - this.dat < (p[F.eff] & 128 ? 380 : D.DASH_CD * 1000))) { this.dat = performance.now(); const m = Math.hypot(this.ix, this.iy); this.b.dx = m > .1 ? this.ix / m : p[F.fx]; this.b.dy = m > .1 ? this.iy / m : p[F.fy]; this.b.dash = p[F.ck] >= 0 ? D.DASH_TIME * .6 : D.DASH_TIME; }
  }
  close() { this.done = true; clearTimeout(this.timer); if (!this.ws) return; if (this.ws.readyState === 1) this.ws.send('[2]'); this.ws.close(); }
}

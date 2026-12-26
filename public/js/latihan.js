// Latihan: satu hal baru per langkah, dengan satu lawan yang dikendalikan skenario.
import * as D from './data.js';
import { F } from './sim.js';
import { Local } from './net.js';
const ME = 4, RIVAL = 2, KEYS = { ba: 'E', bc: 'Q', bh: 'F', bd: 'Spasi', bs: 'R' };

export class Latihan extends Local {
  constructor(look, adj, touch, cb) {
    super(look, adj, { train: 1 }); this.touch = touch; this.cb = cb; this.finished = false; const s = this.sim;
    s.p[ME].cash = 1000; s.store(RIVAL, 5); s.store(RIVAL, 2); s.store(RIVAL, 0); this.go(0); this.pull();
  }
  key(id) { return this.touch ? '' : ` (${KEYS[id]})`; }
  go(i) {
    const s = this.sim, me = s.p[ME], foe = s.p[RIVAL], door = D.GALLERIES[RIVAL]; this.i = i; this.cb.step(i);
    const T = [
      [this.touch ? 'Geser jempol di sisi kiri layar untuk berjalan. Ikuti panah ke balai lelang.' : 'Jalan dengan WASD atau tombol panah. Ikuti panah kuning ke balai lelang.', [0, 0]],
      [`Berdiri di dekat karya, lalu tekan Beli${this.key('ba')}.`, null, 'ba'],
      ['Karyamu sekarang menghasilkan uang tiap detik. Lanjut, datangi galeri lawan.', [door.x - 300, door.y]],
      [`Tekan Kartu${this.key('bc')}. Lawan jadi tahu kamu datang, tetapi hadiahmu 3x lipat.`, null, 'bc'],
      ['Hitungan dimulai. Berdirilah di dekat lukisan.', null, 'ba'],
      [`Dapat! Bawa pulang ke galerimu. Kamu jadi lebih lambat, jadi pakai Lesat${this.key('bd')}.`, null, 'bd'],
      [`Awas, ada pencuri di galerimu! Dekati dia, lalu tekan Pukul${this.key('bh')}.`, null, 'bh'],
      [`Terakhir, skill ${D.LOOKS[me.look].n}: ${D.SKILLS[me.look].n}. Tekan tombol bergambar karaktermu${this.key('bs')}.`, null, 'bs'],
    ][i];
    if (T) this.lesson = { i, n: 8, text: T[0], hint: T[1], focus: T[2] || '' };
    if (i === 6) this.raid(); if (i === 7) { foe.npc = false; me.skCd = 0; }
    if (i === 8) { this.finished = true; this.cb.done(); }
  }
  raid() { const s = this.sim, foe = s.p[RIVAL], me = s.p[ME]; if (!s.has(ME)) s.store(ME, 0); s.g[ME].shield = 0; Object.assign(foe, { x: 0, y: 400, vx: 0, vy: 0, carry: null, chan: null, safe: 0, stun: 0, npc: true, think: 99, tp: foe.tp + 1 }); me.hitCd = 0; foe.goal = { t: 'rob', g: ME, s: s.best(ME), card: false }; }
  events() {
    const ev = super.events();
    for (const e of ev) {
      const i = this.i, mine = e.p === ME;
      if (i === 1 && e.e === 'buy' && mine) this.go(2);
      if (i === 3 && e.e === 'card' && mine) { const c = this.sim.p[ME].card; c.prep = 3.2; c.left = 90; this.go(4); }
      if (i === 4 && e.e === 'show') this.lesson.text = `Sekarang tekan Curi${this.key('ba')}, dan tetap di dekat lukisan sampai terangkat.`;
      if (i === 4 && e.e === 'cardfail') this.go(3);
      if (i === 4 && e.e === 'lift' && mine) this.go(5);
      if (i === 5 && e.e === 'steal' && mine) this.go(6);
      if (i === 6 && e.e === 'steal' && e.p === RIVAL) { this.lesson.text = `Dia lolos! Tidak apa-apa, coba lagi. Dekati, lalu tekan Pukul${this.key('bh')}.`; this.raid(); }
      if (i === 6 && e.e === 'hit' && e.p === RIVAL && e.by === ME) this.go(7);
      if (i === 7 && mine && (e.e === 'skill' || (e.e === 'no' && ['hack', 'home', 'far', 'hands'].includes(e.m)))) { this.i = -1; this.wait = 1.3; }
    }
    return ev;
  }
  frame(dt) {
    super.frame(dt); const s = this.sim, me = s.p[ME], foe = s.p[RIVAL]; me.cardCd = 0;
    if (this.i === 0 && Math.hypot(me.x, me.y) < 235) this.go(1);
    if (this.i === 1) { let b = null, bd = 1e9; s.lots.forEach((l, i) => { if (l.k < 0 || s.cost(l.k) > me.cash) return; l.life = 30; const p = D.lotPos(i, s.t), d = Math.hypot(p[0] - me.x, p[1] - me.y); if (d < bd) { bd = d; b = p; } }); this.lesson.hint = bd > D.BUY_REACH ? b : null; }
    if (this.i === 2 && D.inGallery(me.x, me.y, 70) === RIVAL) this.go(3);
    // Lawan mendekat supaya skill punya sasaran
    if (this.i === 7 || this.i === -1) { const d = Math.hypot(me.x - foe.x, me.y - foe.y) || 1, m = foe.stun > 0 || d < 105 ? 0 : .8; foe.ix = (me.x - foe.x) / d * m; foe.iy = (me.y - foe.y) / d * m; if (foe.stun <= 0) foe.safe = 0; }
    if (this.wait > 0 && (this.wait -= dt) <= 0) this.go(8);
  }
}
export { F };

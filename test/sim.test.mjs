import test from 'node:test';
import assert from 'node:assert/strict';
import { Sim } from '../public/js/sim.js';
import * as D from '../public/js/data.js';

const seeded = s => () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
// Sim tanpa gangguan bot: semua kursi dianggap manusia yang diam.
function quiet() {
  const S = new Sim(seeded(7)); S.p.forEach(p => { p.human = true; }); S.drain();
  S.t = 20; S.g.forEach(g => { g.shield = 0; }); return S;
}
const run = (S, sec) => { const ev = []; for (let i = 0; i < sec * 30; i++) { S.step(1 / 30); ev.push(...S.drain()); } return ev; };
const put = (S, i, x, y) => Object.assign(S.p[i], { x, y, vx: 0, vy: 0, kx: 0, ky: 0 });
const kinds = ev => ev.map(e => e.e);
const atArt = (S, i, g, s = 0) => { const [x, y] = D.slotPos(g, s); put(S, i, x, y + 30); };

test('membeli memotong uang dan memajang karya', () => {
  const S = quiet(), p = S.p[0]; S.lots[0] = { k: 0, life: 50, wait: 0 };
  const [x, y] = D.lotPos(0, S.t); put(S, 0, x * 1.2, y * 1.2);
  S.lots.forEach((l, i) => { if (i) l.k = -1; });
  assert.ok(S.act(0, 'a')); assert.equal(Math.round(p.cash), 200); assert.equal(S.g[0].slots[0].k, 0); assert.equal(S.lots[0].k, -1);
});
test('tidak bisa membeli tanpa uang cukup', () => {
  const S = quiet(); S.lots.forEach((l, i) => { l.k = i ? -1 : 10; }); const [x, y] = D.lotPos(0, S.t); put(S, 0, x * 1.2, y * 1.2);
  assert.equal(S.act(0, 'a'), false); assert.equal(S.p[0].cash, 300);
});
test('karya tetap milik korban sampai pencuri tiba di markas, tanpa duplikasi', () => {
  const S = quiet(); S.store(1, 7); const id = S.g[1].slots[0].id; atArt(S, 0, 1); S.act(0, 'a');
  assert.ok(kinds(run(S, 1)).includes('lift')); assert.equal(S.g[1].slots[0].id, id); assert.equal(S.g[1].slots[0].out, 0); assert.equal(S.g[0].slots[0], null);
  put(S, 0, ...S.homeOf(0)); const ev = run(S, .1); assert.ok(kinds(ev).includes('steal'));
  assert.equal(S.g[1].slots[0], null); assert.equal(S.g[0].slots[0].k, 7);
  assert.equal(S.g.flatMap(g => g.slots).filter(a => a && a.k === 7).length, 1);
  assert.ok(S.g[1].shield > 0, 'galeri korban disegel'); assert.equal(S.p[1].revenge, 0); assert.ok(S.p[1].cash >= 300 + 2100, 'asuransi 30%');
});
test('pencuri yang dipukul menjatuhkan karya kembali ke pemilik', () => {
  const S = quiet(); S.store(1, 4); atArt(S, 0, 1); S.act(0, 'a'); run(S, 1.4); assert.ok(S.p[0].carry);
  put(S, 1, S.p[0].x + 40, S.p[0].y); S.act(1, 'h'); assert.equal(S.p[0].carry, null); assert.equal(S.g[1].slots[0].out, -1); assert.ok(S.p[0].stun > 0); assert.equal(S.p[1].rep, 10);
});
test('kartu menunda pencurian lalu melipatkan hadiah', () => {
  const S = quiet(); S.store(1, 4); atArt(S, 0, 1); assert.ok(S.act(0, 'c', 2)); assert.equal(S.act(0, 'a'), false);
  run(S, D.CARD_PREP + .2); atArt(S, 0, 1); assert.ok(S.act(0, 'a')); run(S, 1); put(S, 0, ...S.homeOf(0)); const e = run(S, .1).find(e => e.e === 'steal');
  assert.equal(e.card, 1); assert.equal(e.r, 75); assert.equal(e.cash, 270); assert.equal(S.g[1].card, -1);
});
test('kartu hangus bila waktunya habis', () => {
  const S = quiet(); S.store(1, 4); atArt(S, 0, 1); S.act(0, 'c'); assert.ok(kinds(run(S, D.CARD_PREP + D.CARD_WINDOW + 1)).includes('cardfail')); assert.equal(S.p[0].card, null);
});
test('galeri tersegel tidak bisa dicuri', () => { const S = quiet(); S.store(1, 4); S.g[1].shield = 10; atArt(S, 0, 1); assert.equal(S.act(0, 'a'), false); assert.equal(S.act(0, 'c'), false); });
test('bom tinta melumpuhkan pencuri, bukan pemiliknya', () => {
  const S = quiet(); S.p[1].cash = 999; put(S, 1, ...S.homeOf(1)); assert.ok(S.act(1, 'i')); run(S, .2); assert.equal(S.p[1].stun, 0);
  const t = S.g[1].traps[0]; put(S, 1, 300, 300); put(S, 0, t.x, t.y); run(S, .1); assert.ok(S.p[0].stun > 0); assert.equal(S.g[1].traps.length, 0);
});
test('galeri penuh menjual karya termurah, bukan menggandakan', () => { const S = quiet(); for (let i = 0; i < 6; i++) S.store(0, 0); const c = S.p[0].cash; assert.ok(S.store(0, 7)); assert.equal(S.p[0].cash, c + 50); assert.equal(S.g[0].slots.filter(Boolean).length, 6); assert.equal(S.store(0, 0), false); });
test('ronde penuh dengan bot: selesai, uang tidak minus, tak ada yang menembus dinding', () => {
  for (const seed of [1, 2, 3]) {
    const S = new Sim(seeded(seed)); const ev = [];
    while (S.phase === 'main') { S.step(1 / 30); ev.push(...S.drain()); for (const p of S.p) { assert.ok(p.cash >= -1e-6 && Number.isFinite(p.x) && Math.abs(p.x) <= D.BX && Math.abs(p.y) <= D.BY); if (!p.leap) for (const w of D.WALLS) assert.ok(!(p.x > w.x0 && p.x < w.x1 && p.y > w.y0 && p.y < w.y1)); } }
    assert.equal(S.rank.length, 8); assert.ok(kinds(ev).filter(e => e === 'steal').length > 10); const ids = S.g.flatMap(g => g.slots).filter(Boolean).map(a => a.id); assert.equal(new Set(ids).size, ids.length);
  }
});
test('masuk dan keluar kursi', () => { const S = new Sim(seeded(5)); const a = S.seat(2, 3), b = S.seat(1, 1); assert.notEqual(a, b); for (let i = 0; i < 6; i++) assert.ok(S.seat(0, 0) >= 0); assert.equal(S.seat(0, 0), -1); S.leave(a); assert.equal(S.seat(0, 0), a); });

// ---------- Skill ----------
function duel(look, dx = 100) { const S = quiet(); S.p.forEach((p, i) => { p.skCd = 0; put(S, i, -1100 + i * 40, 1000); }); S.p[0].look = look; put(S, 0, -400, 380); put(S, 1, -400 + dx, 380); S.p[0].fx = 1; S.p[0].fy = 0; return S; }
test('setiap karakter punya skill, dan jedanya berlaku', () => { assert.equal(D.SKILLS.length, D.LOOKS.length); D.LOOKS.forEach((l, i) => { const S = duel(i); assert.ok(S.act(0, 's'), l.n); assert.equal(S.p[0].skCd, D.SKILLS[i].cd); run(S, .7); assert.equal(S.act(0, 's'), false, l.n); }); });
test('tukar menukar posisi', () => { const S = duel(0); S.act(0, 's'); assert.equal(S.p[0].x, -300); assert.equal(S.p[1].x, -400); });
test('terbang melewati dinding tanpa tersangkut', () => { const S = duel(2), g = D.GALLERIES[0]; put(S, 0, g.x - 360, g.y); S.act(0, 's'); run(S, .7); assert.equal(D.inGallery(S.p[0].x, S.p[0].y), 0); });
test('seruduk, api, dan terkam menjatuhkan lawan, tetapi tidak saat membawa karya', () => { for (const l of [6, 7, 11]) { const S = duel(l); S.act(0, 's'); run(S, .4); assert.ok(S.p[1].stun > 0, D.LOOKS[l].n); const Z = duel(l); Z.p[0].carry = { g: 2, s: 0, id: 0, k: 0 }; assert.equal(Z.act(0, 's'), false); } });
test('perisai menahan pukulan', () => { const S = duel(8, 50); S.act(0, 's'); S.act(1, 'h'); assert.equal(S.p[0].stun, 0); });
test('hipnotis menghentikan lawan tanpa menjatuhkan karya', () => { const S = duel(9); S.p[1].carry = { g: 2, s: 0, id: 0, k: 0 }; S.act(0, 's'); S.input(1, 1, 0); const x = S.p[1].x; run(S, 1); assert.ok(Math.abs(S.p[1].x - x) < 2); assert.ok(S.p[1].carry); });
test('pisang mengenai lawan, bukan pemiliknya', () => { const S = duel(10); S.act(0, 's'); run(S, .3); assert.equal(S.p[0].stun, 0); put(S, 1, -400, 380); run(S, .1); assert.ok(S.p[1].stun > 0); assert.equal(S.bn.length, 0); });

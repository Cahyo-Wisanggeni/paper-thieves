// Semua gambar dibuat dari kode: karakter, topeng, dan karya seni.
import { ART } from './data.js';
export const C = { red: '#D8183F', deep: '#A60F2D', rose: '#EC5B77', paper: '#F5F0F1', ink: '#151519', gold: '#FFD21F', skin: '#FBE3D3', grey: '#8D8A93', mid: '#2B2A33' };
const TAU = Math.PI * 2;
export const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = Math.ceil(w); c.height = Math.ceil(h); return c; };
export const poly = (c, pts) => { c.beginPath(); for (let i = 0; i < pts.length; i += 2) i ? c.lineTo(pts[i], pts[i + 1]) : c.moveTo(pts[i], pts[i + 1]); c.closePath(); };
const P = (c, pts, f, s, w = 5) => { poly(c, pts); if (f) { c.fillStyle = f; c.fill(); } if (s) { c.strokeStyle = s; c.lineWidth = w; c.lineJoin = 'round'; c.stroke(); } };
const S = (c, d, f, s, w = 5) => { const p = new Path2D(d); if (f) { c.fillStyle = f; c.fill(p); } if (s) { c.strokeStyle = s; c.lineWidth = w; c.lineJoin = 'round'; c.lineCap = 'round'; c.stroke(p); } return p; };
const O = (c, x, y, rx, ry, f, s, w = 5, a = 0) => { c.beginPath(); c.ellipse(x, y, rx, ry, a, 0, TAU); if (f) { c.fillStyle = f; c.fill(); } if (s) { c.strokeStyle = s; c.lineWidth = w; c.stroke(); } };
const mirror = (c, fn) => { fn(1); c.save(); c.scale(-1, 1); fn(-1); c.restore(); };
export function dots(c, x0, y0, x1, y1, step, r, col, grad = 0) {
  c.fillStyle = col; let row = 0;
  for (let y = y0; y < y1; y += step * .5, row++) for (let x = x0 + (row % 2) * step / 2; x < x1; x += step) { const k = grad ? Math.max(0, grad > 0 ? (y - y0) / (y1 - y0) : 1 - (y - y0) / (y1 - y0)) : 1; const q = r * k; if (q > .35) { c.beginPath(); c.arc(x, y, q, 0, TAU); c.fill(); } }
}
export function dotPattern(ctx, step, r, col, bg) { const s = canvas(step, step), c = s.getContext('2d'); if (bg) { c.fillStyle = bg; c.fillRect(0, 0, step, step); } c.fillStyle = col; for (const [x, y] of [[0, 0], [step, 0], [0, step], [step, step], [step / 2, step / 2]]) { c.beginPath(); c.arc(x, y, r, 0, TAU); c.fill(); } return ctx.createPattern(s, 'repeat'); }
export function star(c, x, y, n, r0, r1, rot = 0, jag = 0) { c.beginPath(); for (let i = 0; i < n * 2; i++) { const a = rot + i * Math.PI / n, r = (i % 2 ? r0 : r1) * (jag ? 1 + Math.sin(i * 7.3) * jag : 1); c.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); } c.closePath(); }

// ---------- Topeng dan wajah. Pusat (0,0), lebar wajah kira-kira 150 ----------
const LK = [
  { hair: C.ink, hi: '#4A4757', mask: C.red, sh: C.deep, eye: C.gold, coat: C.ink, trim: C.gold, scarf: C.paper },
  { hair: C.rose, hi: '#FFB3C2', mask: '#24232C', sh: C.ink, eye: C.gold, coat: C.ink, trim: C.rose, scarf: C.red },
  { hair: '#22212B', hi: C.red, mask: C.paper, sh: '#CFC7CC', eye: C.red, coat: C.ink, trim: C.paper, scarf: C.red },
  { hair: C.red, hi: '#FF6E86', mask: C.paper, sh: '#E3CFD6', eye: C.rose, coat: C.ink, trim: C.rose, scarf: C.rose },
  { hair: C.paper, hi: '#fff', mask: '#77747F', sh: '#55525D', eye: C.gold, coat: C.ink, trim: C.grey, scarf: C.red },
  { hair: C.ink, hi: '#3B3947', mask: C.paper, sh: '#DDD3D7', eye: C.ink, coat: C.paper, trim: C.red, scarf: C.red },
  { hair: '#FFE9A8', hi: '#fff', mask: C.rose, sh: '#C63F5C', eye: C.ink, coat: C.ink, trim: C.gold, scarf: C.gold },
  { hair: C.red, hi: '#FF6E86', mask: C.gold, sh: '#E0A800', eye: C.red, coat: C.ink, trim: C.gold, scarf: C.red },
  { hair: C.ink, hi: '#4A4757', mask: C.paper, sh: '#D5CCD1', eye: C.gold, coat: C.ink, trim: C.paper, scarf: C.rose },
  { hair: '#3B1230', hi: C.rose, mask: '#5A1A48', sh: '#3B1230', eye: C.gold, coat: C.ink, trim: '#8E2C6E', scarf: C.gold },
  { hair: '#5B2A1E', hi: '#A65A3C', mask: '#8A4630', sh: '#6B3322', eye: C.gold, coat: C.ink, trim: C.red, scarf: C.gold },
  { hair: C.paper, hi: '#fff', mask: '#FF8A1F', sh: '#DB6A08', eye: C.gold, coat: C.ink, trim: '#FF8A1F', scarf: C.red },
  { hair: '#6C6976', hi: '#A9A5B4', mask: C.paper, sh: '#D5CCD1', eye: C.gold, coat: C.ink, trim: C.red, scarf: C.gold },
  { hair: C.ink, hi: C.rose, mask: '#BDB8C6', sh: '#9B95A6', eye: C.red, coat: C.ink, trim: '#2FC4B2', scarf: '#2FC4B2' },
  { hair: C.ink, hi: '#5A3A40', mask: '#5A2A30', sh: '#421D22', eye: C.gold, coat: C.ink, trim: C.red, scarf: C.gold },
  { hair: '#FFF6EC', hi: '#fff', mask: '#3A3845', sh: '#2A2833', eye: C.rose, coat: C.ink, trim: C.rose, scarf: C.rose },
  { hair: C.gold, hi: '#fff', mask: '#5C80A0', sh: '#456580', eye: C.gold, coat: C.ink, trim: '#5C80A0', scarf: C.red },
  { hair: '#123C49', hi: '#2FC4B2', mask: '#12857F', sh: '#0C6561', eye: C.rose, coat: C.ink, trim: '#2FC4B2', scarf: C.gold },
  { hair: C.red, hi: '#FF6E86', mask: C.paper, sh: '#DDD3D7', eye: C.red, coat: C.ink, trim: C.paper, scarf: C.red },
  { hair: '#5B3A1E', hi: '#8F6236', mask: '#D9A05B', sh: '#C08745', eye: C.gold, coat: '#4A3B32', trim: '#D9A05B', scarf: C.ink },
];
function ears(c, i, k) {
  const w = 6, I = C.ink;
  mirror(c, s => {
    if (i === 0) { P(c, [22, -62, 50, -156, 98, -44], k.mask, I, w); P(c, [44, -118, 50, -156, 71, -108, 58, -112], I); P(c, [48, -66, 56, -106, 76, -56], C.paper); }
    if (i === 1) { P(c, [18, -66, 62, -142, 96, -40], k.mask, I, w); P(c, [44, -70, 62, -116, 80, -56], C.rose); }
    if (i === 8) { O(c, 68, -92, 31, 30, C.ink, I, w); O(c, 70, -90, 15, 14, '#4A4757'); }
    if (i === 10) { O(c, 94, -14, 31, 33, k.mask, I, w); O(c, 96, -12, 18, 20, '#F2B7A4'); }
    if (i === 11) { S(c, 'M24 -72C28 -124 62 -146 88 -122C108 -102 104 -66 88 -40Z', k.mask, I, w); S(c, 'M46 -78C48 -108 66 -120 80 -108C92 -96 88 -72 80 -58Z', C.paper); S(c, 'M40 -110L56 -96M92 -112L80 -98', null, I, 8); }
    if (i === 12) { P(c, [26, -70, 52, -134, 92, -108, 94, -46], k.hair, I, w); P(c, [46, -78, 58, -112, 78, -98, 80, -62], I); }
    if (i === 13) { O(c, 80, -98, 47, 47, k.mask, I, w); O(c, 82, -96, 29, 29, C.rose); }
    if (i === 14) { S(c, 'M44 -84C92 -72 118 -102 108 -156C150 -112 148 -44 78 -36Z', C.paper, I, w); S(c, 'M112 -136C128 -110 126 -84 112 -66', null, '#CFC2C8', 8); S(c, 'M70 -30C96 -34 116 -24 124 -10C104 4 84 0 70 -8Z', k.mask, I, w); }
    if (i === 15) { S(c, 'M60 -62C112 -96 150 -44 122 -8C104 14 74 4 80 -20C84 -36 102 -34 102 -22', null, I, 31); S(c, 'M60 -62C112 -96 150 -44 122 -8C104 14 74 4 80 -20C84 -36 102 -34 102 -22', null, C.gold, 19); S(c, 'M96 -72L88 -56M126 -56L110 -48M132 -26L114 -26M112 2L102 -12', null, '#B98A00', 5); }
    if (i === 16) { P(c, [66, -34, 150, -66, 128, 6, 72, 26], k.mask, I, w); P(c, [78, -20, 126, -40, 112, 0, 78, 14], k.sh); }
    if (i === 19) { S(c, 'M58 -58C108 -74 132 -30 122 40C112 62 88 58 80 34C72 6 72 -20 60 -34Z', '#8F5A2B', I, w); S(c, 'M98 -30C108 -6 108 16 102 36', null, '#6E431E', 8); }
    if (i === 3) { if (s > 0) { S(c, 'M14 -66C6 -130 18 -206 46 -212C72 -204 70 -120 52 -62Z', k.mask, I, w); S(c, 'M28 -76C24 -130 32 -184 45 -190C56 -180 54 -120 44 -74Z', C.rose); } else { S(c, 'M14 -66C10 -120 22 -168 50 -176L112 -138C96 -128 78 -136 66 -138C64 -110 60 -84 52 -62Z', k.mask, I, w); S(c, 'M50 -176L112 -138C96 -128 78 -136 64 -139Z', C.rose, I, w); } }
    if (i === 4) { P(c, [14, -64, 34, -92, 40, -80, 68, -154, 78, -98, 90, -96, 98, -36], k.mask, I, w); P(c, [48, -72, 66, -122, 78, -58], I); }
    if (i === 6) { S(c, 'M34 -66C34 -104 44 -128 40 -166M39 -116C54 -124 66 -134 74 -158M41 -140C32 -148 24 -156 22 -172', null, I, 19); S(c, 'M34 -66C34 -104 44 -128 40 -166M39 -116C54 -124 66 -134 74 -158M41 -140C32 -148 24 -156 22 -172', null, C.gold, 8); S(c, 'M62 -58C84 -92 112 -98 132 -90C126 -62 104 -42 78 -38Z', k.mask, I, w); S(c, 'M80 -58C94 -76 108 -80 118 -80C112 -64 100 -54 84 -50Z', C.paper); }
    if (i === 7) { S(c, 'M30 -62C34 -112 66 -130 60 -184C100 -150 98 -96 76 -46Z', C.paper, I, w); S(c, 'M40 -84L80 -72M50 -108L88 -100M60 -132L86 -130', null, I, 5); }
  });
}
function backHair(c, i, k) {
  const I = C.ink, w = 6;
  if (i === 1) { S(c, 'M-70 -60C-150 -70 -190 0 -172 96L-146 70L-140 132L-112 92L-96 140L-66 60L66 60L96 140L112 92L140 132L146 70L172 96C190 0 150 -70 70 -60Z', k.hair, I, w); }
  else if (i === 3) { S(c, 'M50 -84C130 -130 214 -96 236 -8L200 -24L212 48L168 12L160 78L112 24L60 10Z', k.hair, I, w); S(c, 'M90 -76C140 -96 180 -74 204 -36M96 -44C130 -48 150 -26 160 14', null, k.hi, 7); S(c, 'M-60 -70L-96 60L-58 40Z', k.hair, I, w); }
  else if (i === 17) {
    // Ekor merak terkembang di belakang kepala
    for (const r of [0, 1]) for (let q = 0; q < (r ? 9 : 10); q++) { const a = Math.PI * (1.13 + (q + (r ? .5 : 0)) * .0822), L = r ? 158 : 196; c.save(); c.rotate(a); S(c, `M40 -7C${L * .6} -30 ${L} -34 ${L + 14} 0C${L} 34 ${L * .6} 30 40 7Z`, r ? '#12857F' : '#0C6561', I, 5); O(c, L - 13, 0, 21, 16, C.gold, I, 4); O(c, L - 10, 0, 11, 9, C.red); O(c, L - 8, 0, 5, 4, I); c.restore(); }
    S(c, 'M-60 -84C-104 -60 -104 30 -90 104L-58 60L58 60L90 104C104 30 104 -60 60 -84Z', k.hair, I, w);
  }
  else if (i === 15) { for (const [x, y, r] of [[-86, 44, 34], [86, 44, 34], [-98, 4, 36], [98, 4, 36], [-84, -44, 40], [84, -44, 40], [-46, -84, 42], [46, -84, 42], [0, -98, 44]]) O(c, x, y, r, r, k.hair, I, w); O(c, 0, -20, 90, 84, k.hair); }
  else if (i === 16) { S(c, 'M-26 -92C-22 -150 14 -186 58 -192C40 -156 46 -120 58 -86Z', k.mask, I, w); S(c, 'M10 -110C12 -140 24 -160 42 -176', null, k.sh, 9); P(c, [-56, -84, -104, -66, -88, -36, -118, -4, -88, 4, -92, 40, -60, 26, 60, 26, 92, 40, 88, 4, 118, -4, 88, -36, 104, -66, 56, -84], k.hair, I, w); }
  else if (i === 18) {
    // Sayap angsa dan ekor kuda berpita
    mirror(c, () => { S(c, 'M60 80C120 60 150 0 214 -52C210 -24 204 -12 196 0L222 -8C212 24 196 34 182 42L204 44C178 84 130 112 74 112Z', C.paper, I, w); S(c, 'M96 88C140 70 164 36 184 4M100 100C140 92 164 70 180 46', null, '#CFC2C8', 6); });
    S(c, 'M-10 -96C-60 -170 -150 -150 -168 -40L-146 -58L-150 0L-118 -40L-104 -4L-60 -60Z', k.hair, I, w); S(c, 'M-60 -118C-104 -124 -134 -96 -146 -62', null, k.hi, 7); P(c, [-60, -84, -80, 40, 80, 40, 60, -84], k.hair, I, w);
  }
  else if (i === 9) { S(c, 'M-34 -118C-120 -128 -178 -62 -160 20C-150 74 -108 118 -70 150L70 150C108 118 150 74 160 20C178 -62 120 -128 34 -118Z', '#8E2C6E', I, w); S(c, 'M-60 -92C-122 -84 -146 -36 -132 20C-124 56 -100 88 -74 112L74 112C100 88 124 56 132 20C146 -36 122 -84 60 -92Z', C.gold, I, 5); S(c, 'M-128 -20L-80 -20M-132 16L-80 16M-116 52L-76 52M128 -20L80 -20M132 16L80 16M116 52L76 52', null, I, 7); }
  else if (i === 5) { S(c, 'M-86 -60L-104 176L104 176L86 -60Z', k.hair, I, w); S(c, 'M-84 30L-90 170M-68 60L-72 172M86 30L92 170', null, k.hi, 5); }
  else if (i === 7) P(c, [-60, -80, -140, -96, -112, -58, -168, -40, -118, -16, -160, 30, -108, 26, -118, 76, -60, 50, 60, 50, 118, 76, 108, 26, 160, 30, 118, -16, 168, -40, 112, -58, 140, -96, 60, -80], k.hair, I, w);
  else if (i === 2) P(c, [-50, -90, -128, -128, -104, -80, -150, -66, -104, -40, -132, -4, -80, 10, 80, 10, 118, -10, 100, -44, 146, -76, 98, -84, 112, -136, 48, -96], k.hair, I, w);
  else if (i === 6) S(c, 'M-60 -84C-120 -70 -128 20 -96 74C-84 54 -80 50 -74 44L74 44C80 50 84 54 96 74C128 20 120 -70 60 -84Z', k.hair, I, w);
  else P(c, [-56, -84, -100, -70, -90, -44, -116, -14, -92, -6, -104, 36, -66, 26, 66, 26, 104, 36, 92, -6, 116, -14, 90, -44, 100, -70, 56, -84], k.hair, I, w);
}
function frontHair(c, i, k) {
  const I = C.ink, w = 5;
  if (i === 5) { S(c, 'M-86 -30C-90 -104 -44 -112 0 -112C44 -112 90 -104 86 -30L70 -62L-70 -62Z', k.hair, I, w); S(c, 'M-50 -98L-46 -70M-20 -102L-18 -70M14 -102L14 -70', null, k.hi, 4); return; }
  const f = { 0: [-80, -30, -88, -80, -40, -114, 20, -116, 74, -90, 86, -34, 66, -62, 52, -36, 34, -70, 12, -40, -4, -74, -30, -34, -42, -70, -62, -40], 1: [-82, -20, -86, -86, -20, -112, 50, -108, 86, -70, 82, -16, 60, -62, 20, -72, -20, -62, -48, -38, -58, -56], 2: [-76, -36, -84, -86, -60, -92, -70, -124, -26, -104, -18, -140, 14, -106, 48, -130, 50, -96, 82, -90, 78, -34, 58, -64, 30, -52, 10, -72, -22, -48, -40, -70], 3: [-82, -22, -84, -84, -30, -112, 34, -112, 82, -80, 84, -20, 62, -58, 38, -44, 8, -72, -24, -42, -52, -62], 4: [-86, -26, -104, -62, -78, -72, -84, -106, -40, -100, -20, -128, 14, -104, 56, -118, 62, -86, 100, -78, 84, -26, 60, -60, 40, -38, 16, -68, -14, -38, -40, -66], 6: [-80, -24, -84, -78, -40, -108, 30, -112, 80, -80, 82, -22, 58, -64, 6, -78, -40, -56], 7: [-78, -36, -90, -80, -56, -84, -44, -124, -8, -98, 24, -136, 42, -96, 78, -100, 80, -36, 52, -62, 24, -50, 0, -74, -28, -48, -50, -64], 8: [-80, -34, -86, -76, -52, -106, -8, -116, 44, -108, 84, -76, 80, -34, 62, -64, 30, -74, 0, -58, -30, -74, -60, -62], 9: [-80, -40, -84, -84, -46, -118, 0, -128, 46, -118, 84, -84, 80, -40, 46, -66, 0, -44, -46, -66], 10: [-80, -30, -86, -82, -54, -108, -40, -134, -14, -112, 8, -142, 26, -112, 58, -122, 60, -96, 86, -80, 80, -30, 56, -62, 26, -48, 0, -66, -26, -48, -56, -62], 11: [-82, -28, -94, -72, -66, -84, -62, -116, -26, -106, 0, -132, 26, -106, 62, -116, 66, -84, 94, -72, 82, -28, 60, -62, 34, -50, 14, -74, 0, -48, -14, -74, -34, -50, -60, -62],
    12: [-82, -30, -92, -74, -64, -84, -58, -116, -22, -104, 6, -130, 26, -104, 62, -114, 66, -82, 92, -72, 82, -28, 58, -62, 36, -46, 12, -72, -8, -44, -32, -72, -58, -56],
    13: [-80, -26, -86, -80, -44, -110, 0, -116, 46, -110, 86, -80, 80, -26, 64, -60, 40, -54, 14, -66, -14, -54, -40, -66, -64, -54], 14: [-82, -34, -90, -84, -50, -104, -30, -128, -10, -108, 10, -134, 26, -108, 54, -122, 60, -98, 90, -82, 82, -34, 56, -66, 28, -56, 0, -72, -28, -56, -56, -66],
    16: [-84, -28, -98, -70, -70, -80, -66, -110, -30, -100, -8, -124, 16, -100, 58, -112, 64, -82, 96, -70, 84, -28, 62, -62, 40, -40, 20, -72, -6, -44, -30, -70, -56, -44], 17: [-80, -30, -84, -82, -44, -112, 0, -118, 44, -112, 84, -82, 80, -30, 66, -66, 34, -76, 0, -50, -34, -76, -66, -66],
    18: [-82, -18, -86, -80, -46, -112, 10, -114, 62, -102, 86, -74, 82, -18, 68, -58, 30, -74, -8, -70, -40, -46, -60, -56], 19: [-80, -30, -88, -72, -60, -96, 60, -96, 88, -72, 80, -30, 58, -60, 34, -50, 12, -66, -14, -48, -36, -66, -58, -52] }[i];
  if (i === 15) { for (const [x, y, r] of [[-58, -66, 25], [58, -66, 25], [-22, -78, 29], [24, -78, 29], [0, -94, 28]]) O(c, x, y, r, r, k.hair, I, w); O(c, 0, -84, 46, 17, k.hair); S(c, 'M-30 -86C-26 -98 -12 -98 -8 -88M12 -92C18 -104 32 -100 34 -88', null, '#DCCBBE', 5); P(c, [58, -104, 92, -122, 84, -96, 104, -76, 72, -80, 48, -64], C.red, I, 5); return; }
  P(c, f, k.hair, I, w); S(c, 'M-52 -88C-26 -102 6 -104 28 -100', null, k.hi, 8);
}
export function bust(c, i, o = {}) {
  const k = LK[i], I = C.ink, w = 6, mood = o.mood || 'smirk';
  c.save(); c.lineJoin = 'round';
  if (!o.headOnly) {
    backHair(c, i, k);
    // Jubah berkerah tinggi
    S(c, 'M-60 96L-196 150L-236 300L236 300L196 150L60 96Z', k.coat, I, w);
    const cl = S(c, 'M-60 96L-196 150L-236 300L236 300L196 150L60 96Z'); c.save(); c.clip(cl); dots(c, 20, 110, 240, 300, 15, 4.4, i === 5 ? C.rose : '#3E3C49', 1); c.restore();
    S(c, 'M-34 66L-34 130L0 164L34 130L34 66Z', C.skin, I, w); S(c, 'M-34 74L34 74L34 96L-20 118Z', '#E9A795');
    mirror(c, () => { P(c, [30, 92, 96, 34, 126, 128, 40, 236, 0, 176], k.coat, I, w); P(c, [44, 100, 92, 56, 108, 122, 34, 212, 12, 176], k.trim); P(c, [58, 112, 96, 76, 104, 126, 42, 196], k.coat); });
    P(c, [-44, 122, 44, 122, 34, 158, -34, 158], k.scarf, I, w); P(c, [-14, 154, 16, 154, 40, 252, 6, 232, -26, 262], k.scarf, I, w); P(c, [4, 158, 16, 158, 34, 236, 12, 224], 'rgba(21,21,25,.25)');
  } else backHair(c, i, k);
  ears(c, i, k);
  // Wajah
  const face = 'M-76 -50C-80 0 -70 40 -38 74L0 100L38 74C70 40 80 0 76 -50Z', fp = S(c, face, C.skin, I, w);
  c.save(); c.clip(fp); P(c, [76, -60, 80, 60, 0, 104, 30, 70, 44, 20], '#F2B7A4'); dots(c, 8, 20, 80, 100, 9, 2.5, C.rose, 1); c.restore();
  if (mood === 'shock') O(c, 0, 66, 11, 15, C.deep, I, 5); else if (mood === 'grin') { S(c, 'M-30 52C-10 62 14 62 34 46C30 76 -14 86 -30 52Z', '#fff', I, 5); S(c, 'M-10 58L-8 74M10 58L12 72', null, I, 3); } else { S(c, 'M-24 62C-4 70 16 66 32 50', null, I, 6); S(c, 'M28 44L38 54', null, I, 5); S(c, 'M-8 80L10 80', null, '#D98C7C', 4); }
  // Topeng menutup separuh atas
  const M = { 0: 'M-84 -58L84 -58C88 -10 78 22 44 30L14 34L0 58L-14 34L-44 30C-78 22 -88 -10 -84 -58Z', 1: 'M-84 -58L84 -58C90 -14 76 24 40 28L12 26L0 40L-12 26L-40 28C-76 24 -90 -14 -84 -58Z', 2: 'M-82 -58L82 -58C86 -14 70 18 34 22L16 40L-6 116L-16 40L-34 22C-70 18 -86 -14 -82 -58Z', 3: 'M-82 -58L82 -58C92 -4 74 30 38 30C22 30 16 24 10 32L0 40L-10 32C-16 24 -22 30 -38 30C-74 30 -92 -4 -82 -58Z', 4: 'M-84 -58L84 -58L98 -18L82 -14L92 14L68 12L66 34L36 28L16 36L0 60L-16 36L-36 28L-66 34L-68 12L-92 14L-82 -14L-98 -18Z', 5: 'M-80 -62L80 -62C86 0 74 50 40 76L0 104L-40 76C-74 50 -86 0 -80 -62Z', 6: 'M-82 -58L82 -58C88 -10 72 24 34 28L16 44L0 62L-16 44L-34 28C-72 24 -88 -10 -82 -58Z', 7: 'M-84 -58L84 -58L104 -30L84 -20L96 6L72 10L62 32L34 28L18 50L0 40L-18 50L-34 28L-62 32L-72 10L-96 6L-84 -20L-104 -30Z', 8: 'M-82 -58L82 -58C94 -6 78 34 42 36L18 40L0 52L-18 40L-42 36C-78 34 -94 -6 -82 -58Z', 9: 'M-82 -60L82 -60C90 -16 70 16 38 24L20 50L0 66L-20 50L-38 24C-70 16 -90 -16 -82 -60Z', 10: 'M-82 -58L82 -58C90 -14 82 22 48 28C40 48 20 54 0 54C-20 54 -40 48 -48 28C-82 22 -90 -14 -82 -58Z', 11: 'M-84 -58L84 -58L98 -6L82 -2L88 26L56 30L30 32L16 46L0 56L-16 46L-30 32L-56 30L-88 26L-82 -2L-98 -6Z',
    12: 'M-84 -58L84 -58L94 -10L78 6L82 26L48 28L20 38L0 58L-20 38L-48 28L-82 26L-78 6L-94 -10Z', 13: 'M-82 -58L82 -58C90 -12 70 20 36 26L16 42L0 60L-16 42L-36 26C-70 20 -90 -12 -82 -58Z', 14: 'M-84 -58L84 -58C90 -14 74 14 44 24L36 56C20 72 -20 72 -36 56L-44 24C-74 14 -90 -14 -84 -58Z', 15: 'M-80 -58L80 -58C88 -10 66 26 34 34L18 54L0 62L-18 54L-34 34C-66 26 -88 -10 -80 -58Z',
    16: 'M-84 -58L84 -58C94 -20 86 14 58 32L42 22L28 42L14 26L0 46L-14 26L-28 42L-42 22L-58 32C-86 14 -94 -20 -84 -58Z', 17: 'M-84 -58L84 -58C96 -24 84 10 52 20L26 22L0 74L-26 22L-52 20C-84 10 -96 -24 -84 -58Z', 18: 'M-84 -58L84 -58C98 -30 92 4 58 18L24 20L0 34L-24 20L-58 18C-92 4 -98 -30 -84 -58Z', 19: 'M-82 -58L82 -58C90 -12 72 18 40 24C40 50 22 62 0 62C-22 62 -40 50 -40 24C-72 18 -90 -12 -82 -58Z' }[i];
  const mp = S(c, M, k.mask, I, w);
  c.save(); c.clip(mp); P(c, [12, -70, 110, -70, 110, 120, 0, 120, 26, 10], k.sh); if (i !== 5) dots(c, -90, -10, 14, 60, 10, 2.8, k.sh, 1);
  if (i === 0) { P(c, [-100, 0, -44, 8, -14, 34, -60, 60], C.paper); P(c, [100, 0, 44, 8, 14, 34, 60, 60], '#E3CFD6'); O(c, 0, 48, 12, 9, I); }
  if (i === 1) O(c, 0, 30, 9, 7, C.rose);
  if (i === 2) { P(c, [-18, 30, 16, 30, 18, 44, -6, 120, -18, 44], C.gold, I, 5); P(c, [2, 34, 16, 34, 18, 44, -4, 112], '#E0A800'); }
  if (i === 3) { O(c, 0, 30, 9, 6, C.red); O(c, -58, 10, 14, 8, C.rose); O(c, 58, 10, 14, 8, C.rose); }
  if (i === 4) { P(c, [-20, 6, 20, 6, 0, 64], C.paper); O(c, 0, 50, 12, 9, I); }
  if (i === 5) { O(c, -36, -42, 13, 7, I); O(c, 36, -42, 13, 7, I); S(c, 'M-12 58C-6 52 6 52 12 58C6 68 -6 68 -12 58Z', C.red); S(c, 'M-46 24L-40 58M46 24L40 58', null, C.red, 7); }
  if (i === 6) { for (const [x, y] of [[-58, 4], [-44, 16], [56, 2], [42, 16], [-66, -34], [66, -36]]) O(c, x, y, 6, 5, C.paper); O(c, 0, 50, 13, 10, I); }
  if (i === 8) { O(c, -40, -8, 40, 27, I, null, 0, -.45); O(c, 40, -8, 40, 27, I, null, 0, .45); O(c, 0, 36, 13, 9, I); }
  if (i === 9) { for (const [x, y] of [[0, -40], [-13, -26], [13, -26], [0, -12], [-10, 4], [10, 4], [0, 18]]) P(c, [x, y - 8, x + 8, y, x, y + 8, x - 8, y], C.gold); O(c, -7, 44, 3, 4, I); O(c, 7, 44, 3, 4, I); }
  if (i === 10) { S(c, 'M-34 52C-40 20 -18 8 0 14C18 8 40 20 34 52C20 62 -20 62 -34 52Z', '#F2B7A4', I, 4); O(c, -8, 32, 4, 5, I); O(c, 8, 32, 4, 5, I); }
  if (i === 11) { P(c, [-100, 4, -40, 14, -12, 26, 0, 60, 12, 26, 40, 14, 100, 4, 90, 50, -90, 50], C.paper); O(c, 0, 26, 13, 9, I); S(c, 'M0 -60L0 -30M-90 -28L-66 -20M90 -28L66 -20M-94 0L-66 4M94 0L66 4M-84 22L-60 18M84 22L60 18', null, I, 9); }
  if (i === 12) { P(c, [-104, -40, 0, -22, 104, -40, 100, 14, 44, 24, 0, 2, -44, 24, -100, 14], I); P(c, [-9, -60, 9, -60, 6, 8, -6, 8], '#8D8A93'); O(c, 0, 46, 12, 9, I); }
  if (i === 13) { O(c, 0, 48, 10, 8, C.red); O(c, -54, 14, 13, 8, C.rose); O(c, 54, 14, 13, 8, C.rose); }
  if (i === 14) { S(c, 'M-38 34C-24 26 24 26 38 34L34 60C16 70 -16 70 -34 60Z', '#C98A7A', I, 4); O(c, -13, 46, 5, 7, I); O(c, 13, 46, 5, 7, I); P(c, [-16, -58, 0, -20, 16, -58], C.paper); }
  if (i === 15) { O(c, 0, 48, 9, 6, C.rose); S(c, 'M0 54L0 62', null, C.rose, 4); O(c, -50, 16, 5, 4, C.rose); O(c, 50, 16, 5, 4, C.rose); }
  if (i === 16) { P(c, [-60, 34, -58, 14, 58, 14, 60, 34, 42, 20, 28, 44, 14, 24, 0, 48, -14, 24, -28, 44, -42, 20], '#fff'); S(c, 'M-60 14L60 14', null, I, 5); S(c, 'M-86 -2L-66 4M-84 10L-68 14M86 -2L66 4M84 10L68 14', null, I, 5); }
  if (i === 17) { P(c, [-15, 22, 15, 22, 0, 74], C.gold, I, 4); P(c, [2, 24, 15, 22, 0, 74], '#E0A800'); S(c, 'M-84 -34C-70 -52 -40 -50 -20 -40M84 -34C70 -52 40 -50 20 -40', null, C.gold, 7); for (const s of [-1, 1]) O(c, s * 74, 6, 6, 6, C.gold); }
  if (i === 18) { P(c, [-26, 18, 0, 8, 26, 18, 0, 36], '#FF8A1F', I, 4); P(c, [-34, 14, 0, -34, 34, 14, 0, 6], I); S(c, 'M-88 -14L-60 10M88 -14L60 10', null, C.red, 6); }
  if (i === 19) { P(c, [-14, -60, 14, -60, 20, 10, -20, 10], C.paper); S(c, 'M-40 24C-26 12 26 12 40 24C40 50 22 62 0 62C-22 62 -40 50 -40 24Z', C.paper, I, 4); O(c, 0, 26, 15, 11, I); S(c, 'M0 36L0 50', null, I, 5); O(c, -58, -20, 26, 24, '#8F5A2B'); }
  if (i === 7) { S(c, 'M-10 30L-4 38M10 30L4 38', null, I, 6); S(c, 'M-70 -4L-52 14M70 -4L52 14M-84 -30L-68 -20M84 -30L68 -20', null, C.red, 7); }
  c.restore(); S(c, M, null, I, w);
  if (i === 9) S(c, 'M0 66L0 84L-9 95M0 84L9 95', null, C.red, 5);
  if (i === 1) S(c, 'M-40 14L-108 4M-40 22L-104 28M40 14L108 4M40 22L104 28', null, C.paper, 4);
  // Mata: kelopak tebal dan miring
  const blink = o.blink ? .12 : 1;
  mirror(c, () => {
    c.save(); c.translate(38, -12); c.scale(1, blink);
    S(c, 'M-24 8C-16 -14 10 -24 34 -20C32 4 8 20 -24 8Z', '#fff', I, 6);
    c.save(); c.clip(new Path2D('M-24 8C-16 -14 10 -24 34 -20C32 4 8 20 -24 8Z')); O(c, 4, -4, mood === 'shock' ? 8 : 13, mood === 'shock' ? 8 : 14, k.eye === C.ink ? C.red : k.eye); O(c, 4, -4, mood === 'shock' ? 3 : 6, mood === 'shock' ? 3 : 8, I); O(c, 0, -10, 4, 4, '#fff'); c.restore();
    S(c, 'M-26 6C-16 -16 10 -27 40 -24', null, I, 10); c.restore();
  });
  frontHair(c, i, k);
  // Aksesori kepala
  if (i === 13) { S(c, 'M-86 -66C-40 -88 40 -88 86 -66', null, I, 17); S(c, 'M-86 -66C-40 -88 40 -88 86 -66', null, '#2FC4B2', 8); for (const s of [-1, 1]) { O(c, s * 31, -82, 26, 23, '#2FC4B2', I, 6); O(c, s * 31, -82, 15, 13, I); S(c, `M${s * 31 - 8} -88L${s * 31} -92`, null, '#fff', 5); } }
  if (i === 14) { O(c, 0, 64, 15, 13, null, I, 11); O(c, 0, 64, 15, 13, null, C.gold, 6); }
  if (i === 17) for (const a of [-.42, 0, .42]) { c.save(); c.translate(0, -106); c.rotate(a); S(c, 'M0 6L0 -34', null, I, 9); S(c, 'M0 6L0 -34', null, '#2FC4B2', 4); O(c, 0, -42, 11, 13, C.gold, I, 5); c.restore(); }
  if (i === 18) { P(c, [-34, -98, -38, -132, -18, -114, 0, -142, 18, -114, 38, -132, 34, -98], C.gold, I, 5); O(c, 0, -112, 6, 7, C.red); P(c, [-70, -96, -104, -116, -98, -88, -118, -66, -84, -72, -58, -62], C.paper, I, 5); }
  if (i === 19) { S(c, 'M-60 -80C-66 -146 -30 -152 0 -134C30 -152 66 -146 60 -80Z', '#4A3B32', I, w); S(c, 'M-62 -98C-30 -84 30 -84 62 -98L60 -76C30 -64 -30 -64 -60 -76Z', C.red, I, 4); S(c, 'M-126 -58C-70 -96 70 -96 126 -58C76 -50 -76 -50 -126 -58Z', '#4A3B32', I, w); S(c, 'M-20 -130L-26 -106', null, '#33281F', 6); }
  c.restore();
}

// Tempelkan garis luar putih seperti stiker pada gambar apa pun.
export function sticker(src, pad, col = '#fff', shadow) {
  const o = canvas(src.width + pad * 2 + 4, src.height + pad * 2 + 4), c = o.getContext('2d'), t = canvas(src.width, src.height), q = t.getContext('2d');
  q.drawImage(src, 0, 0); q.globalCompositeOperation = 'source-in'; q.fillStyle = col; q.fillRect(0, 0, t.width, t.height);
  for (let i = 0; i < 18; i++) { const a = i / 18 * TAU, r = pad * (.82 + (i * 5 % 7) / 7 * .3); c.drawImage(t, pad + 2 + Math.cos(a) * r, pad + 2 + Math.sin(a) * r); }
  c.drawImage(src, pad + 2, pad + 2); return o;
}

// ---------- Badan kecil di peta. Kaki di (0,0) ----------
const SC = 3.2;
function body(c, i, pose) {
  const k = LK[i], I = C.ink, leg = i === 5 ? C.deep : '#2B2A33', shoe = C.red, st = pose === 1 ? 1 : pose === 2 ? -1 : 0;
  const L = (x, dx, up) => { S(c, `M${x} -20L${x + dx} ${-7 - up}`, null, I, 9.5); S(c, `M${x} -20L${x + dx} ${-7 - up}`, null, leg, 6); S(c, `M${x + dx - 4} ${-1 - up}L${x + dx - 4} ${-7 - up}L${x + dx + 3} ${-7 - up}L${x + dx + 8} ${-1 - up}Z`, shoe, I, 2); };
  if (st) { L(-5, -10 * st, st > 0 ? 5 : 0); L(5, 9 * st, st > 0 ? 0 : 5); } else { L(-6, -2, 0); L(6, 2, 0); }
  // Ekor jubah
  S(c, `M-13 -40L${-25 - Math.abs(st) * 5} ${-12 - Math.abs(st) * 4}L-12 -16L-3 -9L6 -16L${19 + Math.abs(st) * 2} -11L13 -40Z`, k.coat, I, 2.4);
  S(c, `M-13 -40L-7 -14L0 -20Z`, k.trim); P(c, [3, -38, 13, -40, 17, -14, 7, -17], i === 5 ? '#DDD3D7' : '#2F2D39');
  for (const y of [-34, -27]) O(c, 1, y, 1.6, 1.6, C.gold);
  if (pose === 3) { S(c, 'M10 -36L30 -44', null, I, 10); S(c, 'M10 -36L30 -44', null, k.coat === C.paper ? C.paper : '#3A3845', 6); } else { S(c, `M-12 -36L${-19 - st * 5} ${-22 - Math.abs(st) * 2}`, null, I, 8.5); S(c, `M-12 -36L${-19 - st * 5} ${-22 - Math.abs(st) * 2}`, null, k.coat === C.paper ? C.paper : '#3A3845', 5); S(c, `M12 -36L${19 - st * 5} ${-22 - Math.abs(st) * 2}`, null, I, 8.5); S(c, `M12 -36L${19 - st * 5} ${-22 - Math.abs(st) * 2}`, null, k.coat === C.paper ? C.paper : '#3A3845', 5); }
  P(c, [-10, -44, 12, -44, 9, -37, -8, -37], k.scarf, I, 2); P(c, [-8, -42, -26 - Math.abs(st) * 4, -46 + st * 2, -20, -39, -27 - Math.abs(st) * 3, -35, -8, -37], k.scarf, I, 2);
  c.save(); c.translate(2, -66); c.scale(.3, .3); c.rotate(.04); bust(c, i, { headOnly: true, mood: pose === 4 ? 'shock' : 'smirk' }); c.restore();
}
const sprites = new Map();
export function sprite(i, pose, rim = '#fff') {
  const key = i + '|' + pose + '|' + rim; let s = sprites.get(key); if (s) return s;
  const a = canvas(150 * SC, 150 * SC), c = a.getContext('2d'); c.scale(SC, SC); c.translate(75, 142); body(c, i, pose);
  s = sticker(a, 2.6 * SC, rim); s.ox = (75 * SC + 2.6 * SC + 2) / SC; s.oy = (142 * SC + 2.6 * SC + 2) / SC; s.w = s.width / SC; s.h = s.height / SC; sprites.set(key, s); return s;
}
export function bustSprite(i, size, o) { const a = canvas(size, size), c = a.getContext('2d'), k = size / 500; c.scale(k, k); c.translate(250, 225); bust(c, i, o); return a; }
export function headIcon(i, size) { const a = canvas(size, size), c = a.getContext('2d'), k = size / 330; c.scale(k, k); c.translate(165, 208); bust(c, i, { headOnly: true }); return a; }

// ---------- 12 karya seni, bidang 100 x 120 ----------
const A = [
  c => { c.fillStyle = C.rose; c.fillRect(0, 0, 100, 120); c.save(); c.translate(50, 70); c.rotate(-.28); P(c, [-26, 40, -30, -6, -34, -44, -12, -26, 12, -26, 34, -44, 30, -6, 26, 40], C.ink); O(c, -13, -8, 7, 9, C.gold); O(c, 13, -8, 7, 9, C.gold); O(c, -13, -8, 2, 8, C.ink); O(c, 13, -8, 2, 8, C.ink); P(c, [-4, 4, 4, 4, 0, 9], C.rose); S(c, 'M26 34C50 30 44 0 58 -6', null, C.ink, 7); c.restore(); },
  c => { c.fillStyle = C.paper; c.fillRect(0, 0, 100, 120); S(c, 'M46 58C70 66 96 84 88 104C70 122 24 116 20 98C18 84 34 70 46 58Z', '#5B2A1E'); c.save(); c.translate(40, 44); c.rotate(.6); S(c, 'M20 -10C40 -12 40 14 18 12', null, C.ink, 6); P(c, [-24, -20, 24, -20, 18, 22, -18, 22], C.red, C.ink, 4); O(c, 0, -20, 24, 6, '#5B2A1E', C.ink, 4); c.restore(); },
  c => { c.fillStyle = C.red; c.fillRect(0, 0, 100, 120); S(c, 'M30 18L40 14L44 26C40 60 54 86 82 92C64 114 20 100 20 56C20 42 26 32 32 28Z', C.gold, C.ink, 4); S(c, 'M34 50L46 47M52 64L62 58', null, C.ink, 5); S(c, 'M40 78C48 74 54 76 58 82', null, C.ink, 4); O(c, 43, 58, 3, 3, C.ink); O(c, 58, 69, 3, 3, C.ink); },
  c => { c.fillStyle = C.ink; c.fillRect(0, 0, 100, 120); P(c, [66, 60, 94, 36, 90, 62, 94, 88], C.rose); S(c, 'M10 62C24 28 58 34 74 60C58 90 24 94 10 62Z', C.paper); O(c, 32, 54, 11, 11, '#fff', C.ink, 3); O(c, 32, 54, 4, 4, C.ink); O(c, 15, 68, 5, 7, C.red); for (const [x, y, r] of [[18, 30, 5], [30, 16, 7], [12, 12, 3]]) O(c, x, y, r, r, null, C.paper, 3); },
  c => { c.fillStyle = C.ink; c.fillRect(0, 0, 100, 120); O(c, 54, 52, 36, 36, C.paper); c.save(); c.beginPath(); c.arc(54, 52, 36, 0, TAU); c.clip(); dots(c, 54, 20, 96, 96, 9, 3, C.grey, 1); c.restore(); P(c, [2, 78, 60, 40, 66, 50, 8, 90], C.ink); O(c, 14, 100, 10, 10, null, C.red, 6); O(c, 36, 106, 10, 10, null, C.red, 6); S(c, 'M22 94L62 34M30 98L74 52', null, C.red, 6); },
  c => { c.fillStyle = C.gold; c.fillRect(0, 0, 100, 120); S(c, 'M16 22C38 12 62 12 84 22C88 70 76 98 50 108C24 98 12 70 16 22Z', C.paper, C.ink, 4); S(c, 'M50 15C66 14 76 18 84 22C88 70 76 98 50 108Z', C.red); S(c, 'M26 46C32 36 42 36 46 46M56 46C60 36 70 36 76 46', null, C.ink, 6); S(c, 'M26 64C40 74 62 74 76 64C72 92 32 94 26 64Z', C.ink); S(c, 'M34 70L66 70L62 76L38 76Z', '#fff'); },
  c => { c.fillStyle = C.paper; c.fillRect(0, 0, 100, 120); [[C.red, -.7], [C.rose, -.25], [C.ink, .25], [C.gold, .7]].forEach(([f, a]) => { c.save(); c.translate(50, 118); c.rotate(a); S(c, 'M-9 0L-11 -62L-15 -78L-9 -80L-6 -68L-7 -94L-1 -95L0 -70L3 -94L9 -92L7 -66L14 -78L18 -74L10 -54L9 0Z', f, C.ink, 3); c.restore(); }); },
  c => { c.fillStyle = C.red; c.fillRect(0, 0, 100, 120); P(c, [8, 98, 34, 62, 24, 40, 52, 52, 50, 24, 74, 18, 94, 34, 72, 40, 78, 70, 58, 92], C.paper, C.ink, 3); P(c, [34, 62, 52, 52, 58, 92, 8, 98], '#D9CBD0', C.ink, 3); P(c, [52, 52, 72, 40, 78, 70, 58, 92], C.gold, C.ink, 3); P(c, [50, 24, 74, 18, 72, 40, 52, 52], C.paper, C.ink, 3); O(c, 74, 29, 3, 3, C.red); P(c, [58, 20, 48, 4, 68, 16], C.gold, C.ink, 3); },
  c => { c.fillStyle = C.gold; c.fillRect(0, 0, 100, 120); [[4, 60, 18], [22, 84, 16], [38, 50, 20], [58, 96, 18], [76, 68, 20]].forEach(([x, h, w], i) => { P(c, [x, 0, x + w, 0, x + w, h, x + w / 2, h + (i % 2 ? 10 : 0), x, h], i % 2 ? C.ink : C.mid); for (let y = 8; y < h - 8; y += 14) for (let q = 4; q < w - 4; q += 7) { c.fillStyle = (y + q + i) % 3 ? C.gold : C.red; c.fillRect(x + q, y, 4, 7); } }); O(c, 50, 122, 24, 14, C.red); },
  c => { c.fillStyle = C.ink; c.fillRect(0, 0, 100, 120); [[50, 58, 30], [18, 22, 13], [80, 20, 15], [16, 96, 14], [82, 98, 13], [50, 14, 10], [50, 106, 10], [10, 58, 8], [92, 58, 8]].forEach(([x, y, r], i) => { S(c, `M${x - r} ${y}Q${x} ${y - r * 1.3} ${x + r} ${y}Q${x} ${y + r * 1.3} ${x - r} ${y}Z`, C.paper); O(c, x, y, r * .45, r * .5, i % 2 ? C.gold : C.red); O(c, x, y, r * .2, r * .3, C.ink); }); },
  c => { c.fillStyle = C.red; c.fillRect(0, 0, 100, 120); star(c, 50, 58, 14, 34, 80, 0); c.fillStyle = C.deep; c.fill(); P(c, [22, 38, 18, 8, 36, 24, 50, 2, 64, 24, 82, 8, 78, 38], C.gold, C.ink, 4); S(c, 'M26 38L74 38C78 70 66 88 50 94C34 88 22 70 26 38Z', C.paper, C.ink, 4); S(c, 'M50 38L74 38C78 70 66 88 50 94Z', '#D9CBD0'); S(c, 'M32 56L46 60M68 56L54 60', null, C.ink, 5); P(c, [44, 76, 50, 72, 56, 76, 50, 82], C.red); P(c, [14, 120, 30, 88, 50, 100, 70, 88, 86, 120], C.ink); O(c, 50, 108, 5, 5, C.gold); },
  c => { c.fillStyle = C.paper; c.fillRect(0, 0, 100, 120); star(c, 50, 60, 16, 32, 58, .1, .12); c.fillStyle = C.red; c.fill(); star(c, 50, 60, 16, 30, 42, .3); c.fillStyle = C.gold; c.fill(); O(c, 50, 60, 27, 27, C.ink); S(c, 'M36 56C40 50 46 50 48 56M54 56C58 50 64 50 66 56', null, C.gold, 4); S(c, 'M38 68C46 76 56 76 64 68', null, C.gold, 4); },
];
const frames = [C.paper, C.rose, C.red, C.gold], arts = new Map();
export function art(k) {
  let s = arts.get(k); if (s) return s; const r = ART[k].r, q = 1.5, a = canvas(132 * q, 152 * q), c = a.getContext('2d'); c.scale(q, q); c.translate(16, 16);
  P(c, [-12, -10, 111, -13, 113, 131, -10, 133], frames[r], C.ink, 5); if (r === 2) P(c, [-6, -5, 105, -7, 107, 126, -5, 127], null, C.gold, 4); if (r === 3) P(c, [-6, -5, 105, -7, 107, 126, -5, 127], null, C.red, 4);
  c.save(); poly(c, [0, 1, 100, -1, 101, 120, 1, 121]); c.clip(); A[k](c); P(c, [70, -4, 104, -4, 104, 40], 'rgba(255,255,255,.22)'); c.restore(); P(c, [0, 1, 100, -1, 101, 120, 1, 121], null, C.ink, 4); arts.set(k, a); return a;
}
export const frameCol = r => frames[r];

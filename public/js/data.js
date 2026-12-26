// Data bersama: dipakai browser dan server Cloudflare.
export const ROUND = 360, OPENING = 18, RESULTS = 16;
export const SEATS = 8, R = 17;
export const SPEED = 235, CARRY_SPEED = 178, DASH_SPEED = 640, DASH_TIME = 0.17, DASH_CD = 2.6;
export const HIT_RANGE = 76, HIT_CD = 0.65, STUN = 1.15, SAFE = 1.7;
export const LIFT = 0.7, REACH = 62, BUY_REACH = 66;
export const CARD_PREP = 8, CARD_WINDOW = 22, CARD_CD = 14, SHIELD = 25;
export const START_CASH = 300, TICKET = 6, INSURANCE = 0.3;
export const GLUE_R = 58, GLUE_LIFE = 70, INK_R = 34, TRAP_MAX = 3;
export const EXPAND = { 6: 1500, 8: 9000 };

export const RARITY = [
  { n: 'Common', price: 100, inc: 4, rep: 10 },
  { n: 'Rare', price: 900, inc: 28, rep: 25 },
  { n: 'Epic', price: 7000, inc: 170, rep: 60 },
  { n: 'Legendary', price: 45000, inc: 900, rep: 150 },
];
export const ART = [
  { n: 'Kucing Miring', r: 0 }, { n: 'Kopi Tumpah', r: 0 }, { n: 'Pisang Serius', r: 0 }, { n: 'Ikan Kaget', r: 0 },
  { n: 'Bulan Digunting', r: 1 }, { n: 'Topeng Tertawa', r: 1 }, { n: 'Tangan Keempat', r: 1 },
  { n: 'Naga Lipat', r: 2 }, { n: 'Kota Terbalik', r: 2 }, { n: 'Seribu Mata', r: 2 },
  { n: 'Ratu Kertas', r: 3 }, { n: 'Matahari Hitam', r: 3 },
];
export const priceOf = k => RARITY[ART[k].r].price;
export const incomeOf = k => RARITY[ART[k].r].inc;

export const LOOKS = [
  { n: 'Rubah', rep: 0 }, { n: 'Kucing', rep: 0 }, { n: 'Gagak', rep: 0 }, { n: 'Kelinci', rep: 0 },
  { n: 'Serigala', rep: 0 }, { n: 'Hantu', rep: 300 }, { n: 'Kancil', rep: 400 }, { n: 'Naga', rep: 1200 },
  { n: 'Panda', rep: 0 }, { n: 'Kobra', rep: 220 }, { n: 'Monyet', rep: 0 }, { n: 'Harimau', rep: 650 },
  { n: 'Rakun', rep: 1000 }, { n: 'Tikus', rep: 0 }, { n: 'Banteng', rep: 150 }, { n: 'Domba', rep: 520 },
  { n: 'Hiu', rep: 0 }, { n: 'Merak', rep: 800 }, { n: 'Angsa', rep: 0 }, { n: 'Anjing', rep: 60 },
];
// Satu skill per karakter, urutannya sama dengan LOOKS. cd = jeda (detik), hit = tidak bisa dipakai sambil membawa karya.
export const SKILLS = [
  { n: 'Tukar', cd: 13, d: 'Bertukar tempat dengan lawan terdekat.' },
  { n: 'Senyap', cd: 15, d: '5 detik mencuri lebih cepat dan kebal lem serta tinta.' },
  { n: 'Terbang', cd: 14, d: 'Melompati dinding ke arah depan.' },
  { n: 'Ngebut', cd: 13, d: 'Lari jauh lebih cepat selama 2,5 detik.' },
  { n: 'Auman', cd: 15, d: 'Memperlambat semua lawan di sekitar selama 3 detik.' },
  { n: 'Hilang', cd: 21, d: 'Tidak terlihat lawan selama 3 detik.' },
  { n: 'Seruduk', cd: 12, hit: 1, d: 'Menerjang lurus dan menjatuhkan siapa pun di jalur.' },
  { n: 'Api', cd: 15, hit: 1, d: 'Semburan api yang menjatuhkan lawan di depan.' },
  { n: 'Perisai', cd: 18, d: 'Kebal pukulan dan perangkap selama 2,5 detik.' },
  { n: 'Hipnotis', cd: 15, d: 'Membuat lawan terdekat diam di tempat selama 1,8 detik.' },
  { n: 'Pisang', cd: 11, d: 'Menaruh kulit pisang di mana saja. Yang menginjak terpeleset.' },
  { n: 'Terkam', cd: 11, hit: 1, d: 'Melompat ke lawan terdekat dan menjatuhkannya.' },
  { n: 'Kartu Liar', cd: 14, d: 'Meniru skill lawan terdekat.' },
  { n: 'Retas', cd: 18, d: 'Membobol segel dan perangkap galeri lawan terdekat.' },
  { n: 'Hantam', cd: 11, hit: 1, d: 'Menjatuhkan semua lawan di sekeliling.' },
  { n: 'Bom', cd: 13, hit: 1, d: 'Melempar bom ke depan yang meledak setelah sesaat.' },
  { n: 'Setrum', cd: 16, d: 'Menyambar hingga 3 lawan berdekatan sampai kaku.' },
  { n: 'Cambuk', cd: 13, d: 'Menarik lawan terdekat ke depanmu.' },
  { n: 'Salto', cd: 16, d: '4 detik bisa Lesat berkali-kali hampir tanpa jeda.' },
  { n: 'Sergap', cd: 17, hit: 1, d: 'Muncul di dekat pencuri karyamu, atau langsung pulang.' },
];
export const BOMB_R = 108, BOMB_FLY = .4, BOMB_FUSE = .95, HACK = 8, HACK_RANGE = 620;
export const BANANA_R = 30, BANANA_LIFE = 25;

// Kursi tiap tim untuk 2v2, 3v3, 4v4. Letaknya simetris terhadap balai lelang. Kursi lain ditutup.
export const TEAMS = { 2: [[0, 2], [4, 6]], 3: [[0, 1, 2], [4, 5, 6]], 4: [[0, 1, 2, 3], [4, 5, 6, 7]] };
// skill = [minimum, rentang], act = keagresifan, sense = jangkauan sadar, heat = jeda antar-incaran ke pemain.
export const BOTS = [
  { n: 'Santai', skill: [.08, .25], act: .45, sense: .6, heat: 48, speed: .82, think: 6, shop: .7, rep: .5 },
  { n: 'Normal', skill: [.35, .6], act: 1, sense: 1, heat: 26, speed: .9, think: 5, shop: .8, rep: 1 },
  { n: 'Ganas', skill: [.85, .3], act: 1.8, sense: 1.35, heat: 13, speed: .92, think: 1.5, shop: .97, rep: 1.5 },
];
export const EVENTS = [
  { n: 'Listrik padam', t: 25, d: 'Kota gelap. Alarm mati, saatnya mencuri.' },
  { n: 'Lelang kilat', t: 20, d: 'Semua karya setengah harga.' },
  { n: 'Truk mogok', t: 45, d: 'Ada karya mahal di truk. Siapa cepat, dia dapat.' },
];
export const TRUCKS = [[-420, -360], [420, 360], [-420, 360], [420, -360]];
// Batas waktu. Lama satu malam (detik) dan jadwal kejadiannya.
export const LENGTHS = [
  { s: 180, n: '3 menit', ev: [[65, 85]] },
  { s: 360, n: '6 menit', ev: [[95, 115], [210, 240]] },
  { s: 600, n: '10 menit', ev: [[95, 125], [260, 300], [430, 470]] },
];
// Permainan online berhenti setelah sekian malam. Pemain yang diam terlalu lama dikeluarkan.
export const NIGHTS = 3, AFK = 120;
export const WANTED_FROM = 75, WANTED_EVERY = 20, HOLD = 45;
export const ADJ = ['Gesit', 'Senyap', 'Nekat', 'Licik', 'Sobek', 'Kusut', 'Tajam', 'Miring', 'Lipat', 'Bandel', 'Necis', 'Misterius'];
export const CARDS = [
  'Karyamu jadi milikku malam ini.',
  'Simpan air matamu. Simpan juga bingkainya.',
  'Aku datang untuk yang paling mahal.',
  'Kunci pintumu. Percuma juga, sih.',
  'Galerimu terlalu rapi. Biar kubantu.',
  'Tersenyumlah, kamu sedang dirampok.',
];

// ---------- Peta: 8 galeri mengelilingi balai lelang ----------
export const PX = 840, PY = 720, GW = 600, GH = 460, WALL = 18;
export const BX = 1270, BY = 1080, PODIUM = 46, RING = 138, LOTS = 6;
const spec = [
  [0, -1, 'S', 0, 'E', -100], [1, -1, 'S', -150, 'W', -80], [1, 0, 'W', 0, 'N', 120], [1, 1, 'N', -150, 'W', 80],
  [0, 1, 'N', 0, 'W', 100], [-1, 1, 'N', 150, 'E', 80], [-1, 0, 'E', 0, 'S', -120], [-1, -1, 'S', 150, 'E', -80],
];
export const GALLERIES = spec.map(([gx, gy, ds, doff, ws, woff], i) => ({ i, x: gx * PX, y: gy * PY, door: { s: ds, o: doff, w: 130 }, win: { s: ws, o: woff, w: 92 } }));
const xs = [0, -110, 110, -220, 220];
export const SLOT = [...xs.map(x => [x, -128]), ...xs.map(x => [x, 52])];
export const HOME = [0, 145];

export const WALLS = [];
for (const g of GALLERIES) {
  for (const s of 'NSWE') {
    const horiz = s === 'N' || s === 'S', half = horiz ? GW / 2 : GH / 2;
    const gaps = [g.door, g.win].filter(d => d.s === s).map(d => [d.o - d.w / 2, d.o + d.w / 2]).sort((a, b) => a[0] - b[0]);
    let a = -half; const segs = [];
    for (const [p, q] of gaps) { segs.push([a, p]); a = q; }
    segs.push([a, half]);
    for (const [p, q] of segs) {
      if (horiz) { const y = g.y + (s === 'N' ? -1 : 1) * (GH / 2 - WALL / 2); WALLS.push({ x0: g.x + p, x1: g.x + q, y0: y - WALL / 2, y1: y + WALL / 2, g: g.i, s }); }
      else { const x = g.x + (s === 'W' ? -1 : 1) * (GW / 2 - WALL / 2); WALLS.push({ x0: x - WALL / 2, x1: x + WALL / 2, y0: g.y + p, y1: g.y + q, g: g.i, s }); }
    }
  }
}
export const inGallery = (x, y, pad = 0) => {
  for (const g of GALLERIES) if (Math.abs(x - g.x) < GW / 2 - WALL + pad && Math.abs(y - g.y) < GH / 2 - WALL + pad) return g.i;
  return -1;
};
// Galeri berpintu utara dicerminkan supaya karya utama selalu jauh dari pintu.
const flip = g => GALLERIES[g].door.s === 'N' ? -1 : 1;
export const slotPos = (g, s) => [GALLERIES[g].x + SLOT[s][0], GALLERIES[g].y + SLOT[s][1] * flip(g)];
export const homePos = g => [GALLERIES[g].x + HOME[0], GALLERIES[g].y + HOME[1] * flip(g)];
export const lotPos = (i, t) => { const a = t * 0.13 + i * Math.PI * 2 / LOTS; return [Math.cos(a) * RING, Math.sin(a) * RING]; };

// Dorong lingkaran keluar dari dinding. Mengubah b.x / b.y.
export function collide(b, r = R) {
  for (let pass = 0; pass < 2; pass++) for (const w of WALLS) {
    const cx = Math.max(w.x0, Math.min(b.x, w.x1)), cy = Math.max(w.y0, Math.min(b.y, w.y1));
    let dx = b.x - cx, dy = b.y - cy; const d2 = dx * dx + dy * dy;
    if (d2 >= r * r) continue;
    if (d2 > 1e-6) { const d = Math.sqrt(d2); b.x = cx + dx / d * r; b.y = cy + dy / d * r; }
    else {
      const l = b.x - w.x0, ri = w.x1 - b.x, u = b.y - w.y0, dn = w.y1 - b.y, m = Math.min(l, ri, u, dn);
      if (m === l) b.x = w.x0 - r; else if (m === ri) b.x = w.x1 + r; else if (m === u) b.y = w.y0 - r; else b.y = w.y1 + r;
    }
  }
  const d = Math.hypot(b.x, b.y), m = PODIUM + r;
  if (d < m) { if (d < 1e-3) b.y = m; else { b.x *= m / d; b.y *= m / d; } }
  b.x = Math.max(-BX + r, Math.min(BX - r, b.x)); b.y = Math.max(-BY + r, Math.min(BY - r, b.y));
}

// Satu langkah gerak. Dipakai server dan prediksi di browser.
export function stepBody(b, ix, iy, speed, dt) {
  const k = Math.min(1, dt * 14);
  b.vx += (ix * speed - b.vx) * k; b.vy += (iy * speed - b.vy) * k;
  let vx = b.vx, vy = b.vy;
  if (b.dash > 0) { b.dash -= dt; vx = b.dx * DASH_SPEED; vy = b.dy * DASH_SPEED; }
  vx += b.kx; vy += b.ky;
  const f = Math.exp(-dt * 7); b.kx *= f; b.ky *= f;
  const n = Math.max(1, Math.ceil(Math.hypot(vx, vy) * dt / 8));
  for (let i = 0; i < n; i++) { b.x += vx * dt / n; b.y += vy * dt / n; collide(b); }
}

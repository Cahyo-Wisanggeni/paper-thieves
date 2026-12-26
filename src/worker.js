// Server Paper Thieves: satu Durable Object per ruangan, menjalankan mesin yang sama dengan mode solo.
import { DurableObject } from 'cloudflare:workers';
import { Sim } from '../public/js/sim.js';
import { LOOKS, ADJ, CARDS, BOTS, HOLD, LENGTHS, NIGHTS, AFK } from '../public/js/data.js';
import { FILES, VERSION } from './files.gen.js';

const clampInt = (v, n) => { v = Number(v); return Number.isInteger(v) && v >= 0 && v < n ? v : 0; };

// Penghitung yang boleh dikirim browser. Selain ini diabaikan.
const STAT = /^(visit|new|again|share|dev:(touch|desk)|start:(solo|online|room):[0234]|finish:(solo|online|room):[0234]|quit:[abc]|look:\d{1,2}:(n|win|fn|rank)|diff:[012]:(n|win)|train:([0-7]|done))$/;
const same = (a, b) => { if (!a || !b || a.length !== b.length) return false; let d = 0; for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i); return d === 0; };

export default {
  async fetch(req, env, ctx) {
    const url = new URL(req.url);
    if (url.pathname === '/api/health') return Response.json({ ok: true, online: true }, { headers: { 'cache-control': 'no-store' } });
    if (url.pathname === '/api/stat' && req.method === 'POST') {
      if (req.headers.get('origin') !== url.origin) return new Response(null, { status: 403 });
      const raw = await req.text(); let items = []; if (raw.length <= 700) try { items = JSON.parse(raw); } catch { /* diabaikan */ }
      items = (Array.isArray(items) ? items : []).filter(x => Array.isArray(x) && typeof x[0] === 'string' && STAT.test(x[0]) && Number.isInteger(x[1]) && x[1] > 0 && x[1] <= 20).slice(0, 12);
      if (items.length) ctx.waitUntil(env.STATS.get(env.STATS.idFromName('semua')).add(items)); return new Response(null, { status: 204 });
    }
    if (url.pathname === '/api/stats') {
      if (!same((req.headers.get('authorization') || '').replace('Bearer ', ''), env.STATS_KEY)) return Response.json({ error: 'kunci salah' }, { status: 401 });
      return Response.json(await env.STATS.get(env.STATS.idFromName('semua')).read(), { headers: { 'cache-control': 'no-store' } });
    }
    const m = url.pathname.match(/^\/ws\/([a-z0-9-]{3,16})$/);
    if (m) {
      if (req.headers.get('Upgrade') !== 'websocket') return new Response('Perlu WebSocket', { status: 426 });
      return env.ROOMS.get(env.ROOMS.idFromName(m[1])).fetch(req);
    }
    if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Tidak didukung', { status: 405 });
    return serve(url.pathname, req);
  },
};

const fonts = new Map();
function serve(path, req) {
  const v = path.match(/^\/v\/([0-9a-f]{10})\/(.+)$/), name = v ? v[2] : path === '/' ? 'index.html' : path === '/statistik' ? 'statistik.html' : path.slice(1), f = Object.hasOwn(FILES, name) ? FILES[name] : null;
  if (!f) return new Response('Tidak ditemukan', { status: 404 });
  const etag = `"${VERSION}"`, headers = { 'content-type': f.type, etag, 'cache-control': v && v[1] === VERSION ? 'public, max-age=31536000, immutable' : 'no-cache', 'x-content-type-options': 'nosniff' };
  if (req.headers.get('if-none-match')?.includes(etag)) return new Response(null, { status: 304, headers });
  let body = f.text;
  if (f.b64) { body = fonts.get(name); if (!body) { body = Uint8Array.from(atob(f.b64), c => c.charCodeAt(0)); fonts.set(name, body); } }
  return new Response(req.method === 'HEAD' ? null : body, { headers });
}

// Statistik anonim: hanya jumlah per hari (WIB). Tidak ada alamat IP, nama, atau ID pemain.
export class Stats extends DurableObject {
  constructor(ctx, env) { super(ctx, env); this.sql = ctx.storage.sql; this.sql.exec('CREATE TABLE IF NOT EXISTS counts (day TEXT, key TEXT, n INTEGER NOT NULL, PRIMARY KEY (day, key)) WITHOUT ROWID'); this.today = ''; this.used = 0; }
  add(items) {
    const day = new Date(Date.now() + 7 * 36e5).toISOString().slice(0, 10); if (day !== this.today) { this.today = day; this.used = 0; }
    if ((this.used += items.length) > 40000) return; // jatah tulis harian, supaya kiriman iseng tidak menghabiskan paket gratis
    for (const [k, by] of items) this.sql.exec('INSERT INTO counts VALUES (?, ?, ?) ON CONFLICT (day, key) DO UPDATE SET n = n + excluded.n', day, k, by);
  }
  read() { return { today: new Date(Date.now() + 7 * 36e5).toISOString().slice(0, 10), rows: this.sql.exec('SELECT day, key, n FROM counts ORDER BY day').raw().toArray() }; }
}

export class Room extends DurableObject {
  constructor(ctx, env) { super(ctx, env); this.clients = new Map(); this.held = new Map(); this.sim = null; this.loop = null; }

  async fetch(req) {
    const url = new URL(req.url), pair = new WebSocketPair(), [client, ws] = Object.values(pair); ws.accept();
    const q = k => url.searchParams.get(k), token = /^[a-z0-9-]{16,40}$/i.test(q('k') || '') ? q('k') : '';
    if (!this.sim) {
      // Ruang publik memakai mode dari namanya. Ruang teman memakai pilihan orang pertama yang masuk.
      const pub = url.pathname.match(/\/tim([234])-/), own = url.pathname.startsWith('/ws/r-'), team = pub ? +pub[1] : own ? clampInt(q('tm'), 5) : 0;
      this.sim = new Sim(Math.random, { team: team === 1 ? 0 : team, diff: own && q('bd') !== null ? clampInt(q('bd'), BOTS.length) : 1, len: own && q('ln') !== null ? clampInt(q('ln'), LENGTHS.length) : 1, nights: NIGHTS }); this.sim.auto = true;
    }
    // Sambungan lama milik pemain yang sama dilepas dulu, lalu kursinya dipakai lagi.
    if (token) for (const [old, o] of this.clients) if (o.token === token) { this.drop(old, o); try { old.close(4000, 'diganti'); } catch { /* sudah mati */ } }
    const h = this.held.get(token); this.held.delete(token);
    const seat = h && this.sim.back(h.seat) ? h.seat : this.sim.seat(clampInt(q('look'), LOOKS.length), clampInt(q('adj'), ADJ.length), q('sd') === '0' ? 0 : q('sd') === '1' ? 1 : -1);
    if (seat < 0) { ws.send('{"full":1}'); ws.close(1000, 'penuh'); return new Response(null, { status: 101, webSocket: client }); }
    const c = { seat, token, moved: Date.now(), ack: [0, 0, 0], gv: -1, tokens: 60 }; this.clients.set(ws, c);
    ws.addEventListener('message', e => this.message(c, e.data));
    const bye = () => this.drop(ws, c);
    ws.addEventListener('close', () => { bye(); try { ws.close(); } catch { /* sudah tertutup */ } }); ws.addEventListener('error', bye);
    this.start(); return new Response(null, { status: 101, webSocket: client });
  }

  // Keluar sengaja: kursi langsung bebas. Putus: bot menjaga kursi selama HOLD detik.
  drop(ws, c) {
    if (!this.clients.delete(ws) || !this.sim) return;
    if (c.left || !c.token) this.sim.leave(c.seat); else { this.sim.hold(c.seat); this.held.set(c.token, { seat: c.seat, until: Date.now() + HOLD * 1000 }); }
    if (!this.clients.size && !this.held.size) this.stop();
  }

  // Klien hanya boleh mengirim arah gerak dan kode aksi. Hasilnya diputuskan mesin.
  message(c, raw) {
    if (typeof raw !== 'string' || raw.length > 64 || c.tokens < 1) return; c.tokens--;
    let m; try { m = JSON.parse(raw); } catch { return; } if (!Array.isArray(m)) return;
    if (m[0] === 0) { const x = Number(m[2]) / 100, y = Number(m[3]) / 100; if (Number.isFinite(x) && Number.isFinite(y)) { this.sim.input(c.seat, x, y); if (x || y) c.moved = Date.now(); } if (Number.isInteger(m[1])) { const p = this.sim.p[c.seat]; c.ack = [m[1], Math.round(p.x * 10) / 10, Math.round(p.y * 10) / 10]; } }
    else if (m[0] === 1 && typeof m[1] === 'string' && 'ahdcgius'.includes(m[1]) && m[1].length === 1) { c.moved = Date.now(); this.sim.act(c.seat, m[1], m[2] === undefined ? undefined : clampInt(m[2], CARDS.length)); }
    else if (m[0] === 2) c.left = true;
  }

  start() { if (this.loop) return; this.last = Date.now(); this.acc = 0; this.n = 0; this.ev = []; this.loop = setInterval(() => this.tick(), 33); }
  stop() { clearInterval(this.loop); this.loop = null; this.sim = null; this.held.clear(); }

  finish() { const all = [...this.clients.keys()]; this.clients.clear(); this.stop(); for (const ws of all) try { ws.close(4001, 'selesai'); } catch { /* sudah mati */ } }

  tick() {
    const now = Date.now(); this.acc = Math.min(.25, this.acc + (now - this.last) / 1000); this.last = now;
    for (const [t, h] of this.held) if (now > h.until) { this.held.delete(t); this.sim.leave(h.seat); }
    if (!this.clients.size && !this.held.size) return this.stop();
    while (this.acc >= 1 / 30) { this.sim.step(1 / 30); this.acc -= 1 / 30; }
    // Batas waktu: setelah malam terakhir ruangan ditutup, dan pemain yang diam terlalu lama dikeluarkan.
    if (this.sim.done) return this.finish();
    if (this.sim.phase === 'main') for (const [ws, c] of this.clients) if (now - c.moved > AFK * 1000) { c.left = true; this.drop(ws, c); try { ws.close(4002, 'diam'); } catch { /* sudah mati */ } }
    if (!this.sim) return;
    for (const c of this.clients.values()) { c.tokens = Math.min(60, c.tokens + 1.4); }
    this.ev.push(...this.sim.drain()); if (this.n++ % 2) return;
    const lean = JSON.stringify(this.sim.snap(this.sim.gv)); let full; const ev = this.ev.length ? ',"e":' + JSON.stringify(this.ev) : ''; this.ev = [];
    for (const [ws, c] of this.clients) {
      let s = lean; if (c.gv !== this.sim.gv) { s = full ||= JSON.stringify(this.sim.snap(-1)); c.gv = this.sim.gv; }
      try { ws.send(`{"y":${c.seat},"a":[${c.ack}]${ev},"s":${s}}`); } catch { /* ditutup lewat event close */ }
    }
  }
}

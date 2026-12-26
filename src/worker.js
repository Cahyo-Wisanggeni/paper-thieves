// Server Paper Thieves: satu Durable Object per ruangan, menjalankan mesin yang sama dengan mode solo.
import { DurableObject } from 'cloudflare:workers';
import { Sim } from '../public/js/sim.js';
import { LOOKS, ADJ, CARDS } from '../public/js/data.js';
import { FILES, VERSION } from './files.gen.js';

const clampInt = (v, n) => { v = Number(v); return Number.isInteger(v) && v >= 0 && v < n ? v : 0; };

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (url.pathname === '/api/health') return Response.json({ ok: true, online: true }, { headers: { 'cache-control': 'no-store' } });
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
  const v = path.match(/^\/v\/([0-9a-f]{10})\/(.+)$/), name = v ? v[2] : path === '/' ? 'index.html' : path.slice(1), f = Object.hasOwn(FILES, name) ? FILES[name] : null;
  if (!f) return new Response('Tidak ditemukan', { status: 404 });
  const etag = `"${VERSION}"`, headers = { 'content-type': f.type, etag, 'cache-control': v && v[1] === VERSION ? 'public, max-age=31536000, immutable' : 'no-cache', 'x-content-type-options': 'nosniff' };
  if (req.headers.get('if-none-match')?.includes(etag)) return new Response(null, { status: 304, headers });
  let body = f.text;
  if (f.b64) { body = fonts.get(name); if (!body) { body = Uint8Array.from(atob(f.b64), c => c.charCodeAt(0)); fonts.set(name, body); } }
  return new Response(req.method === 'HEAD' ? null : body, { headers });
}

export class Room extends DurableObject {
  constructor(ctx, env) { super(ctx, env); this.clients = new Map(); this.sim = null; this.loop = null; }

  async fetch(req) {
    const url = new URL(req.url), pair = new WebSocketPair(), [client, ws] = Object.values(pair); ws.accept();
    if (!this.sim) { this.sim = new Sim(); this.sim.auto = true; }
    const seat = this.sim.seat(clampInt(url.searchParams.get('look'), LOOKS.length), clampInt(url.searchParams.get('adj'), ADJ.length));
    if (seat < 0) { ws.send('{"full":1}'); ws.close(1000, 'penuh'); return new Response(null, { status: 101, webSocket: client }); }
    const c = { seat, ack: [0, 0, 0], gv: -1, tokens: 60 }; this.clients.set(ws, c);
    ws.addEventListener('message', e => this.message(c, e.data));
    const bye = () => { if (this.clients.delete(ws)) this.sim.leave(seat); if (!this.clients.size) this.stop(); };
    ws.addEventListener('close', bye); ws.addEventListener('error', bye);
    this.start(); return new Response(null, { status: 101, webSocket: client });
  }

  // Klien hanya boleh mengirim arah gerak dan kode aksi. Hasilnya diputuskan mesin.
  message(c, raw) {
    if (typeof raw !== 'string' || raw.length > 64 || c.tokens < 1) return; c.tokens--;
    let m; try { m = JSON.parse(raw); } catch { return; } if (!Array.isArray(m)) return;
    if (m[0] === 0) { const x = Number(m[2]) / 100, y = Number(m[3]) / 100; if (Number.isFinite(x) && Number.isFinite(y)) this.sim.input(c.seat, x, y); if (Number.isInteger(m[1])) { const p = this.sim.p[c.seat]; c.ack = [m[1], Math.round(p.x * 10) / 10, Math.round(p.y * 10) / 10]; } }
    else if (m[0] === 1 && typeof m[1] === 'string' && 'ahdcgius'.includes(m[1]) && m[1].length === 1) this.sim.act(c.seat, m[1], m[2] === undefined ? undefined : clampInt(m[2], CARDS.length));
  }

  start() { if (this.loop) return; this.last = Date.now(); this.acc = 0; this.n = 0; this.ev = []; this.loop = setInterval(() => this.tick(), 33); }
  stop() { clearInterval(this.loop); this.loop = null; this.sim = null; }

  tick() {
    const now = Date.now(); this.acc = Math.min(.25, this.acc + (now - this.last) / 1000); this.last = now;
    while (this.acc >= 1 / 30) { this.sim.step(1 / 30); this.acc -= 1 / 30; }
    for (const c of this.clients.values()) { c.tokens = Math.min(60, c.tokens + 1.4); }
    this.ev.push(...this.sim.drain()); if (this.n++ % 2) return;
    const lean = JSON.stringify(this.sim.snap(this.sim.gv)); let full; const ev = this.ev.length ? ',"e":' + JSON.stringify(this.ev) : ''; this.ev = [];
    for (const [ws, c] of this.clients) {
      let s = lean; if (c.gv !== this.sim.gv) { s = full ||= JSON.stringify(this.sim.snap(-1)); c.gv = this.sim.gv; }
      try { ws.send(`{"y":${c.seat},"a":[${c.ack}]${ev},"s":${s}}`); } catch { /* ditutup lewat event close */ }
    }
  }
}

// Halaman statistik untuk pemilik game. Data diambil dari /api/stats dengan kunci.
import { LOOKS, SKILLS, BOTS } from './data.js';
import { headIcon } from './draw.js';
const $ = id => document.getElementById(id), num = n => n.toLocaleString('id-ID'), pct = (a, b) => b ? Math.round(a / b * 100) + '%' : '-';
const mem = { get: () => { try { return localStorage.getItem('pt.statkey') || ''; } catch { return ''; } }, set: v => { try { localStorage.setItem('pt.statkey', v); } catch { /* mode privat */ } } };
let data = null, span = 7, key = location.hash.slice(1) || mem.get();
const el = (t, a = {}, ...k) => { const e = document.createElement(t); for (const [n, v] of Object.entries(a)) n === 'style' ? e.style.cssText = v : e.setAttribute(n, v); e.append(...k); return e; };

function tip(e, text) { const t = $('tip'); if (!text) { t.hidden = true; return; } const r = e.getBoundingClientRect(); t.textContent = text; t.hidden = false; const w = t.offsetWidth / 2 + 8; t.style.left = Math.max(w, Math.min(innerWidth - w, r.left + r.width / 2)) + 'px'; t.style.top = r.top + 'px'; }
const hover = (e, text) => { e.tabIndex = 0; e.setAttribute('aria-label', text); for (const n of ['pointerenter', 'focus']) e.addEventListener(n, () => tip(e, text)); for (const n of ['pointerleave', 'blur']) e.addEventListener(n, () => tip(e)); return e; };
// rows: [label, nilai, teks nilai, keterangan]
function bars(id, rows, max) { const m = max || Math.max(1, ...rows.map(r => r[1])); $(id).replaceChildren(...rows.map(([l, v, t, d]) => hover(el('div', { class: 'bar' }, el('span', {}, l), el('div', {}, el('i', { style: `width:${v / m * 100}%` })), el('span', {}, t)), d || `${l}: ${t}`))); }

function draw() {
  const from = span ? new Date(Date.parse(data.today) - (span - 1) * 864e5).toISOString().slice(0, 10) : '', rows = data.rows.filter(r => r[0] >= from), sum = {}, day = {};
  for (const [d, k, n] of rows) { sum[k] = (sum[k] || 0) + n; if (k.startsWith('start:')) day[d] = (day[d] || 0) + n; }
  const g = k => sum[k] || 0, pre = p => Object.entries(sum).reduce((s, [k, n]) => s + (k.startsWith(p) ? n : 0), 0), visit = g('visit'), start = pre('start:'), fin = pre('finish:'), quit = pre('quit:');
  document.querySelectorAll('.chips button').forEach(b => b.setAttribute('aria-pressed', +b.dataset.d === span));
  $('lead').textContent = !start ? (visit ? `${num(visit)} kunjungan, tetapi belum ada ronde yang dimulai.` : 'Belum ada data di rentang ini. Bagikan link gamenya dulu!') : `${num(start)} ronde dimulai dari ${num(visit)} kunjungan, dan ${num(fin)} dimainkan sampai selesai.`;
  $('kpi').replaceChildren(...[[num(visit), `kunjungan, ${num(g('new'))} pengunjung baru`], [num(start), 'ronde dimulai'], [pct(quit, quit + fin), 'ronde ditinggal di tengah jalan'], [visit ? (start / visit).toLocaleString('id-ID', { maximumFractionDigits: 1 }) : '-', 'ronde per kunjungan']].map(([a, b]) => el('div', {}, el('b', {}, a), el('small', {}, b))));
  bars('funnel', [['Kunjungan', visit], ['Ronde dimulai', start], ['Ronde selesai', fin], ['Main lagi', g('again')], ['Bagikan hasil', g('share')]].map(([l, v]) => [l, v, num(v)]));
  const list = []; const first = span ? from : (data.rows[0] || [data.today])[0]; for (let t = Date.parse(first); t <= Date.parse(data.today); t += 864e5) list.push(new Date(t).toISOString().slice(0, 10));
  const top = Math.max(1, ...list.map(d => day[d] || 0)), nice = d => new Date(d + 'T00:00:00Z').toLocaleDateString('id-ID', { day: 'numeric', month: 'short', timeZone: 'UTC' });
  $('days').replaceChildren(...list.map(d => hover(el('button', { type: 'button' }, el('i', { style: `height:${(day[d] || 0) / top * 100}%` })), `${nice(d)}: ${num(day[d] || 0)} ronde`))); $('axis').replaceChildren(el('span', {}, nice(list[0])), el('span', {}, `terbanyak ${num(start ? top : 0)} per hari`), el('span', {}, nice(list[list.length - 1])));
  const ch = LOOKS.map((l, i) => ({ i, n: g(`look:${i}:n`), w: g(`look:${i}:win`), f: g(`look:${i}:fn`), r: g(`look:${i}:rank`) })).sort((a, b) => b.n - a.n), cm = Math.max(1, ch[0].n);
  $('chars').replaceChildren(el('tr', {}, ...[['', ''], ['Karakter', ''], ['Skill', ''], ['Dimainkan', ''], ['', 'n'], ['Menang', 'n'], ['Rata-rata peringkat', 'n']].map(([t, c]) => el('th', { class: c }, t))), ...ch.map(c => { const few = c.n < 20 ? ' few' : ''; return el('tr', {}, el('td', { style: 'width:46px' }, headIcon(c.i, 76)), el('td', {}, LOOKS[c.i].n), el('td', { class: few }, SKILLS[c.i].n), el('td', { style: 'width:32%' }, el('span', { class: 'm', style: `width:${c.n / cm * 100}%` })), el('td', { class: 'n' }, num(c.n)), el('td', { class: 'n' + few }, pct(c.w, c.n)), el('td', { class: 'n' + few }, c.f ? (c.r / c.f).toLocaleString('id-ID', { minimumFractionDigits: 1, maximumFractionDigits: 1 }) : '-')); }));
  bars('modes', [['Solo', 'solo'], ['Online publik', 'online'], ['Ruang teman', 'room']].map(([l, m]) => { const v = pre(`start:${m}:`), t = v - g(`start:${m}:0`); return [l, v, num(v), `${l}: ${num(v)} ronde, ${num(t)} di antaranya mode tim`]; }));
  bars('bots', BOTS.map((b, i) => [b.n, g(`diff:${i}:n`) ? g(`diff:${i}:win`) / g(`diff:${i}:n`) * 100 : 0, pct(g(`diff:${i}:win`), g(`diff:${i}:n`)), `${b.n}: menang ${num(g(`diff:${i}:win`))} dari ${num(g(`diff:${i}:n`))} ronde`]), 100);
  bars('train', ['Mulai berjalan', 'Membeli karya', 'Ke galeri lawan', 'Mengirim kartu', 'Mencuri', 'Membawa pulang', 'Memukul pencuri', 'Memakai skill', 'Selesai'].map((l, i) => { const v = g(i < 8 ? `train:${i}` : 'train:done'); return [l, v, num(v), `${l}: dicapai ${num(v)} kali, ${pct(v, g('train:0'))} dari yang mulai`]; }));
  bars('quit', [['Menit pertama', 'a'], ['Menit 1 sampai 3', 'b'], ['Setelah 3 menit', 'c']].map(([l, k]) => [l, g('quit:' + k), num(g('quit:' + k))]));
  $('dev').textContent = `Perangkat: ${pct(g('dev:touch'), g('dev:touch') + g('dev:desk'))} HP atau tablet, ${pct(g('dev:desk'), g('dev:touch') + g('dev:desk'))} laptop.`;
  $('raw').replaceChildren(el('tr', {}, el('th', {}, 'Penghitung'), el('th', { class: 'n' }, 'Jumlah')), ...Object.entries(sum).sort().map(([k, n]) => el('tr', {}, el('td', {}, k), el('td', { class: 'n' }, num(n)))));
}
async function load() {
  if (!key) { $('login').hidden = false; return; }
  let r; try { r = await fetch('/api/stats', { headers: { authorization: 'Bearer ' + key }, cache: 'no-store' }); } catch { $('login').hidden = false; $('err').textContent = 'Tidak bisa tersambung. Coba muat ulang.'; return; }
  if (!r.ok) { $('login').hidden = false; $('page').hidden = true; $('err').textContent = 'Kuncinya tidak cocok.'; return; }
  data = await r.json(); mem.set(key); if (location.hash) history.replaceState(null, '', location.pathname); $('login').hidden = true; $('page').hidden = false; await document.fonts.ready; draw();
}
$('login').onsubmit = e => { e.preventDefault(); key = $('key').value.trim(); $('err').textContent = ''; load(); };
document.querySelectorAll('.chips button').forEach(b => { b.onclick = () => { span = +b.dataset.d; draw(); }; });
load();

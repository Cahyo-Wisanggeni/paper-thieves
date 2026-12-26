// Koran hasil sebagai gambar 1080 x 1350, untuk dibagikan.
import { LOOKS, BOTS } from './data.js';
import { C, bustSprite, sticker, canvas, dots, art } from './draw.js';
import { rp } from './world.js';
const F9 = s => `italic 900 ${s}px "Barlow Condensed"`, F6 = s => `600 ${s}px "Barlow Condensed"`;
function wrap(c, text, x, y, w, lh, max = 3) { const out = []; let l = ''; for (const t of text.split(' ')) { if (l && c.measureText(l + ' ' + t).width > w) { out.push(l); l = t; } else l = l ? l + ' ' + t : t; } out.push(l); out.slice(0, max).forEach((t, i) => c.fillText(t, x, y + i * lh)); return y + Math.min(out.length, max) * lh; }
// d: { name, look, pos, of, worth, steals, stops, rep, team, win, diff, solo, best: [[nama, nilai, aku]], site }
export function poster(d) {
  const cv = canvas(1080, 1350), c = cv.getContext('2d'); c.fillStyle = C.red; c.fillRect(0, 0, 1080, 1350); c.fillStyle = '#C41236'; for (let i = 0; i < 18; i++) { c.beginPath(); c.moveTo(540, 620); c.arc(540, 620, 1300, i * .349, i * .349 + .1745); c.fill(); } dots(c, 0, 1000, 1080, 1350, 30, 10, C.deep, 1);
  c.save(); c.translate(540, 575); c.rotate(-.022); c.translate(-540, -575); c.fillStyle = 'rgba(21,21,25,.35)'; c.beginPath(); c.rect(78, 82, 960, 1040); c.fill(); c.fillStyle = C.paper; c.beginPath(); [[58, 60], [300, 50], [560, 62], [800, 52], [1020, 58], [1014, 600], [1022, 1098], [760, 1106], [480, 1096], [200, 1108], [56, 1098], [64, 560]].forEach(([x, y]) => c.lineTo(x, y)); c.fill();
  c.fillStyle = C.ink; c.textBaseline = 'alphabetic'; c.font = '400 76px "Abril Fatface"'; c.fillText('Koran Tengah Malam', 100, 150); c.fillRect(100, 176, 880, 10); c.font = F6(30); c.fillText(d.team ? `Mode tim ${d.team}v${d.team}` : 'Mode bebas', 100, 222); c.textAlign = 'right'; c.fillText(d.solo ? 'Lawan bot ' + BOTS[d.diff].n : 'Main online', 980, 222); c.textAlign = 'left';
  const head = d.team ? (d.win ? `Tim ${d.name} menguasai kota!` : `Tim ${d.name} kalah tipis`) : d.win ? `${d.name} menguasai kota!` : `${d.name} finis di peringkat ${d.pos}`; c.font = F9(104); const y = wrap(c, head, 98, 322, 890, 94, 2) - 58;
  const ph = 1050 - y - 190; c.save(); c.beginPath(); c.rect(100, y, 470, ph); c.clip(); c.fillStyle = C.red; c.fillRect(100, y, 470, ph); c.fillStyle = '#C41236'; for (let i = 0; i < 14; i++) { c.beginPath(); c.moveTo(335, y + ph / 2); c.arc(335, y + ph / 2, 700, i * .4488, i * .4488 + .2244); c.fill(); } const b = sticker(bustSprite(d.look, 570, { mood: d.win ? 'grin' : 'smirk' }), 12); c.drawImage(b, 335 - b.width / 2, y + ph - b.height + 62); c.restore();
  const X = 604; c.fillStyle = C.gold; c.beginPath(); c.moveTo(X, y); c.lineTo(982, y + 5); c.lineTo(976, y + 142); c.lineTo(X + 5, y + 136); c.fill(); c.fillStyle = C.ink; c.font = F6(30); c.fillText('Nilai galeri', X + 22, y + 42); c.font = F9(84); c.fillText(rp(d.worth), X + 20, y + 118);
  [[d.steals, 'karya dicuri'], [d.stops, 'pencurian digagalkan'], ...(d.rep ? [['+' + d.rep, 'reputasi']] : [])].forEach(([n, t], i) => { const yy = y + 212 + i * 82; c.font = F9(70); c.fillText(String(n), X + 4, yy); const w = c.measureText(String(n)).width; c.font = F6(33); c.fillText(t, X + 18 + w, yy - 4); });
  d.best.forEach(([n, w, me], i) => { const yy = 918 + i * 54; if (me) { c.fillStyle = C.ink; c.fillRect(100, yy - 39, 880, 52); } else { c.fillStyle = C.ink; c.fillRect(100, yy - 42, 880, 3); } c.fillStyle = me ? '#fff' : C.ink; c.font = F9(40); c.fillText(String(i + 1), 116, yy); c.font = F6(36); c.fillText(n, 168, yy); c.font = F9(40); c.textAlign = 'right'; c.fillText(rp(w), 964, yy); c.textAlign = 'left'; });
  c.restore();
  c.save(); c.translate(540, 1196); c.rotate(-.03); c.fillStyle = C.ink; c.fillRect(-392, -52, 796, 112); c.fillStyle = C.gold; c.fillRect(-400, -60, 796, 112); c.fillStyle = C.ink; c.textAlign = 'center'; c.font = F9(80); c.fillText('Berani curi galeriku?', 0, 24); c.restore();
  c.textAlign = 'center'; c.font = F9(47); const w = c.measureText(d.site).width; c.fillStyle = '#fff'; c.fillRect(540 - w / 2 - 26, 1262, w + 52, 66); c.fillStyle = C.ink; c.fillText(d.site, 540, 1311); return cv;
}
export { LOOKS, art };

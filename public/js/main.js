import * as D from './data.js';
import { F } from './sim.js';
import { C, bustSprite, bust, headIcon, sticker, canvas, dots } from './draw.js';
import { World, rp, stickToWorld } from './world.js';
import { Local, Net } from './net.js';
import * as au from './audio.js';
import { Latihan } from './latihan.js';
import { poster } from './poster.js';
import { track, flush, enable } from './stat.js';

const $ = id => document.getElementById(id), W = new World($('cv')), pick = a => a[Math.random() * a.length | 0];
const store = { get(k, d) { try { const v = JSON.parse(localStorage.getItem('pt.' + k)); return v ?? d; } catch { return d; } }, set(k, v) { try { localStorage.setItem('pt.' + k, JSON.stringify(v)); } catch { /* mode privat */ } } };
let rep = store.get('rep', 0), look = store.get('look', 0), adj = store.get('adj', Math.random() * D.ADJ.length | 0), sound = store.get('sound', true), taught = store.get('taught', 0);
if (!(D.LOOKS[look] && rep >= D.LOOKS[look].rep)) look = 0; if (!D.ADJ[adj]) adj = 0;
let G = null, play = false, mode = '', roundRep = 0;

// ---------- Huruf potongan majalah ----------
const FONTS = ['"Bowlby One"', '"Abril Fatface"', '"Rubik Mono One"', 'italic 900 1em "Barlow Condensed"'], TINT = [[C.ink, '#fff'], ['#fff', C.ink], [C.gold, C.ink], ['#fff', C.red], [C.ink, C.gold], [C.rose, C.ink]];
function ransom(txt, s = 1) {
  const el = document.createElement('span'); el.className = 'rs';
  [...txt].forEach((ch, i) => { if (ch === ' ') { el.append(' '); return; } const n = i * 7 + s * 13, l = document.createElement('i'), f = FONTS[(n * 5 + (n >> 2)) % 4], [b, c] = TINT[(n * 3 + (i >> 1)) % 6], j = k => ((n * 37 + k * 53) % 11); l.textContent = ch; if (f.includes('900')) l.style.font = f; else l.style.fontFamily = f; l.style.cssText += `;background:${b};color:${c};transform:rotate(${(j(1) - 5) * 1.5}deg) translateY(${(j(2) - 5) * .9}%) scale(${.9 + j(3) * .018});clip-path:polygon(${j(4) * .6}% ${j(5) * .7}%,${100 - j(6) * .6}% ${j(7) * .6}%,${100 - j(8) * .5}% ${100 - j(9) * .6}%,${j(10) * .6}% ${100 - j(1) * .5}%)`; el.append(l); }); return el;
}

// ---------- Menu ----------
$('t1').append(ransom('PAPER', 2)); $('t2').append(ransom('THIEVES', 5));
const nameOf = (l, a) => D.LOOKS[l].n + ' ' + D.ADJ[a];
const heroC = new Map();
function drawHero(blink) { const k = look + (blink ? 'b' : ''); if (!heroC.has(k)) heroC.set(k, sticker(bustSprite(look, 1000, { mood: look % 2 ? 'grin' : 'smirk', blink }), 17)); const c = $('hero').getContext('2d'); c.clearRect(0, 0, 1100, 1100); c.drawImage(heroC.get(k), 32, 32); }
const showSkill = i => { const b = document.createElement('b'); b.textContent = D.SKILLS[i].n; $('skill').replaceChildren(b, D.SKILLS[i].d); };
const say = t => { $('repline').className = ''; $('repline').textContent = t; };
const ORDER = D.LOOKS.map((l, i) => i).sort((a, b) => D.LOOKS[a].rep - D.LOOKS[b].rep || a - b);
function menu() {
  const sx = $('masks').scrollLeft;
  $('who').textContent = nameOf(look, adj); drawHero();
  const nx = D.LOOKS[ORDER.find(i => D.LOOKS[i].rep > rep)]; $('repline').className = 'idle'; showSkill(look); $('repline').textContent = `Reputasi ${rep.toLocaleString('id-ID')}` + (nx ? `. Topeng ${nx.n} terbuka di ${nx.rep.toLocaleString('id-ID')}.` : '. Semua topeng terbuka.');
  $('masks').replaceChildren(...ORDER.map(i => { const l = D.LOOKS[i], b = document.createElement('button'), open = rep >= l.rep; b.type = 'button'; b.setAttribute('role', 'radio'); b.setAttribute('aria-checked', i === look); b.setAttribute('aria-label', l.n + (open ? '' : `, terkunci, butuh reputasi ${l.rep}`)); if (!open) b.className = 'lock'; b.append(headIcon(i, 130)); b.onclick = () => { au.wake(); if (!open) { au.sfx('no'); showSkill(i); say(`${l.n} butuh reputasi ${l.rep.toLocaleString('id-ID')}. Curi pakai kartu untuk 3x lipat.`); return; } au.sfx('click'); look = i; store.set('look', i); menu(); }; return b; })); $('masks').scrollLeft = sx; const on = $('masks').querySelector('[aria-checked=true]'), over = on.offsetLeft + on.offsetWidth - $('masks').clientWidth; if (over > $('masks').scrollLeft || on.offsetLeft < $('masks').scrollLeft) $('masks').scrollLeft = Math.max(0, over + 60);
}
setInterval(() => { if (!play && !$('menu').hidden) { drawHero(true); setTimeout(() => !play && drawHero(), 130); } }, 3400);
$('reroll').onclick = () => { au.wake(); au.sfx('click'); let a; do a = Math.random() * D.ADJ.length | 0; while (a === adj); adj = a; store.set('adj', a); menu(); };

function dialog(html, after) { $('dlgbody').innerHTML = html; $('dlg').showModal(); after && after(); }
$('dlgx').onclick = () => $('dlg').close();
$('how').onclick = () => { au.wake(); dialog(`<h3>Cara main</h3><ol><li>Beli karya di balai lelang. Karya yang dipajang menghasilkan uang tiap detik.</li><li>Masuk ke galeri lawan, tekan <b>Curi</b> di dekat karya, lalu bawa pulang ke galerimu.</li><li>Kirim <b>Kartu</b> sebelum mencuri. Lawan diberi waktu ${D.CARD_PREP} detik untuk bersiap, tetapi reputasimu 3x lipat dan ada bonus uang.</li><li>Galerimu didatangi pencuri? <b>Pukul</b> dia sampai karyanya jatuh, atau pasang lem dan bom tinta.</li><li>Yang kecurian mendapat asuransi 30%, segel ${D.SHIELD} detik, dan bonus balas dendam.</li><li>Tiap karakter punya satu <b>skill</b> dengan jeda pakai. Daftarnya ada di bawah.</li><li>Dua kali semalam ada kejadian: ${D.EVENTS.map(e => `<b>${e.n.toLowerCase()}</b>`).join(', ')}. Pemimpin peringkat jadi <b>buronan</b>, dan mencuri darinya memberi bonus 40%.</li><li>Mode tim 2v2 sampai 4v4: teman setim tidak bisa dipukul atau dicuri, dan curian boleh diantar ke galeri mereka.</li><li>Saat waktu habis, galeri paling berharga menang. Lama ronde bisa dipilih 3, 6, atau 10 menit. Permainan online selesai setelah ${D.NIGHTS} malam.</li></ol><p>HP: geser di sisi kiri layar untuk bergerak. Laptop: WASD atau panah, lalu E, F, Q, R, dan Spasi.</p><p>Game ini menghitung statistik anonim, misalnya jumlah ronde dan karakter yang dipakai. Tidak ada nama, alamat IP, atau pelacak yang disimpan.</p><h3>Skill</h3><ul>${ORDER.map(i => `<li><b>${D.LOOKS[i].n}, ${D.SKILLS[i].n}:</b> ${D.SKILLS[i].d} Jeda ${D.SKILLS[i].cd} detik.</li>`).join('')}</ul>`); };
// ---------- Pilihan permainan ----------
const cfg = { team: store.get('team', 0), diff: store.get('diff', 1), len: store.get('len', 1), side: -1 }; if (!D.LENGTHS[cfg.len]) cfg.len = 1; if (![0, 2, 3, 4].includes(cfg.team)) cfg.team = 0; if (!D.BOTS[cfg.diff]) cfg.diff = 1;
const vs = x => x ? `${x}v${x}` : 'bebas';
function setup(kind, code, from) {
  au.wake(); const room = kind === 'room', chip = (k, name, list) => `<div class="chips" role="radiogroup" aria-label="${name}" data-k="${k}"><b>${name}</b>${list.map(([v, t]) => `<button type="button" role="radio" data-v="${v}">${t}</button>`).join('')}</div>`;
  cfg.side = -1; if (from) cfg.team = from.team;
  dialog(`<h3>${{ solo: 'Main solo', online: 'Main online', room: 'Ruang teman' }[kind]}</h3>${room ? '<input id="code" maxlength="8" autocomplete="off" autocapitalize="characters" aria-label="Kode ruang">' : ''}${chip('team', 'Mode', [[0, 'Bebas'], [2, '2v2'], [3, '3v3'], [4, '4v4']])}${room ? chip('side', 'Tim', [[-1, 'Otomatis'], [0, 'Tim A'], [1, 'Tim B']]) : ''}${kind === 'online' ? '' : chip('diff', 'Bot', D.BOTS.map((b, i) => [i, b.n])) + chip('len', 'Waktu', D.LENGTHS.map((l, i) => [i, l.n]))}<p id="note"></p><div class="opt"><button class="y" id="join">Mulai</button>${room ? '<button id="copy">Salin tautan</button>' : ''}</div>`, () => {
    const c = $('code'), clean = () => c.value.toLowerCase().replace(/[^a-z0-9]/g, ''); if (c) c.value = code;
    const draw = () => {
      for (const g of $('dlgbody').querySelectorAll('.chips')) { for (const b of g.querySelectorAll('button')) b.setAttribute('aria-checked', +b.dataset.v === cfg[g.dataset.k]); if (g.dataset.k === 'side') g.hidden = !cfg.team; }
      const n = [cfg.team ? `Tim dengan total galeri paling bernilai menang. Curian boleh diantar ke galeri teman setim.` : 'Delapan pencuri, semua lawan semua.']; if (kind === 'solo' && cfg.diff !== 1) n.push(`Reputasi ${cfg.diff ? '1,5x lipat' : 'setengah'}.`); if (kind !== 'solo') n.push(`Selesai setelah ${D.NIGHTS} malam, ${D.LENGTHS[room ? cfg.len : 1].n} per malam. Kursi kosong diisi bot.`); if (room) n.push('Pengaturan mengikuti orang pertama yang masuk.'); $('note').textContent = n.join(' ');
    };
    $('dlgbody').querySelectorAll('.chips button').forEach(b => { b.onclick = () => { au.sfx('click'); cfg[b.parentNode.dataset.k] = +b.dataset.v; store.set('team', cfg.team); store.set('diff', cfg.diff); store.set('len', cfg.len); draw(); }; }); draw();
    $('join').onclick = () => { if (room && clean().length < 3) { c.focus(); return; } $('dlg').close(); start(kind, room ? clean() : ''); };
    if (room) $('copy').onclick = async () => { const u = new URL(location.href); u.hash = 'ruang-' + clean() + (cfg.team ? '-' + vs(cfg.team) : ''); try { await navigator.clipboard.writeText(u.href); $('copy').textContent = 'Tersalin'; } catch { $('copy').textContent = u.hash.slice(7).toUpperCase(); } };
  });
}
$('solo').onclick = () => { if (taught || store.get('skip', 0)) return setup('solo'); au.wake(); dialog('<h3>Baru pertama main?</h3><p>Latihan singkat mengajarkan cara membeli, mencuri, kabur, dan menjaga galerimu. Selesai latihan, kamu dapat 60 reputasi.</p><div class="opt"><button class="y" id="yes">Mulai latihan</button><button id="no">Langsung main</button></div>', () => { $('yes').onclick = () => { $('dlg').close(); start('latihan'); }; $('no').onclick = () => { store.set('skip', 1); $('dlg').close(); setup('solo'); }; }); };
$('train').onclick = () => start('latihan');
$('online').onclick = () => setup('online');
$('room').onclick = () => setup('room', Array.from({ length: 4 }, () => pick([...'ABCDEFGHJKMNPRSTUVWXYZ'])).join(''));
fetch('api/health', { cache: 'no-store' }).then(r => r.ok ? r.json() : null).then(j => { if (j && j.online) { enable(touch); $('online').hidden = $('room').hidden = false; const m = location.hash.match(/^#ruang-([a-z0-9]{3,8})(?:-([234])v\2)?$/i); if (m) setup('room', m[1].toUpperCase(), { team: +(m[2] || 0) }); } }).catch(() => {});

let over = null; // permainan online yang sudah selesai: { m, room }
function start(m, room, n = 1) {
  over = null; if (n === 1 && m !== 'latihan') track(`start:${m}:${cfg.team}`);
  au.wake(); au.sfx('click'); mode = m; roundRep = 0;
  // Di HP, bermain langsung layar penuh dan mendatar, kecuali pemain pernah mematikannya.
  if (touch && n === 1 && canFs && !inFs() && !installed() && store.get('fs', true)) enterFs();
  const cb = { open: enter, full: () => { if (m === 'online' && n < 6) start(m, room, n + 1); else fail('Ruang itu sudah penuh.'); }, idle: () => { au.sfx('alarm', .6); feed('Masih di sana? Bergeraklah, atau kamu dikeluarkan dalam 30 detik.'); }, close: r => r === 'selesai' ? (over = { m, room }, $('again').textContent = 'Main lagi', $('over').hidden = false) : fail({ diam: `Kamu dikeluarkan karena diam ${D.AFK / 60} menit.`, gagal: 'Tidak bisa tersambung ke server.', tab: 'Permainan ini dibuka di tab lain.' }[r] || 'Sambungan terputus terlalu lama.'), back: moved => { W.cam.on = 0; feed(moved ? 'Tersambung lagi di kursi baru.' : 'Tersambung lagi. Kursimu aman.', 'g'); } };
  if (m === 'latihan') { G = new Latihan(look, adj, touch, { step: i => { if (i < 8) track('train:' + i); if (i) au.sfx('buy'); }, done: trained }); enter(); step = 9; }
  else if (m === 'solo') { G = new Local(look, adj, { team: cfg.team, diff: cfg.diff, len: cfg.len }); enter(); } else { say('Menyambungkan...'); G = new Net(m === 'room' ? 'r-' + room : (cfg.team ? 'tim' + cfg.team : 'publik') + '-' + n, look, adj, cb, cfg); }
}
function trained() {
  track('train:done'); const first = !store.get('trained', 0); store.set('trained', 1); taught = 1; store.set('taught', 1); const was = rep; if (first) { rep += 60; store.set('rep', rep); } const got = D.LOOKS.filter(l => l.rep > was && l.rep <= rep).map(l => l.n);
  au.sfx('steal'); dialog(`<h3>Kamu siap mencuri!</h3><p>${first ? `Kamu dapat 60 reputasi${got.length ? `, dan ${got.join(', ')} terbuka` : ''}. ` : ''}Di permainan sungguhan ada juga lem dan bom tinta untuk menjaga galerimu, kejadian malam, dan buronan.</p><div class="opt"><button class="y" id="yes">Main lawan bot santai</button><button id="no">Ke menu</button></div>`, () => { $('yes').onclick = () => { cfg.team = 0; cfg.diff = 0; $('dlg').close(); start('solo'); }; $('no').onclick = () => $('dlg').close(); });
}
// Menutup dialog akhir latihan berarti kembali ke menu.
$('dlg').addEventListener('close', () => setTimeout(() => { if (G && G.finished) leave(); }));
function fail(t) { leave(); say(t); }
function enter() { play = true; W.cam.on = 0; W.fx = []; $('menu').hidden = $('over').hidden = true; $('hud').hidden = false; $('feed').replaceChildren(); $('cut').replaceChildren(); au.startMusic(); step = taught ? 9 : 0; if (touch) setTimeout(() => { if (play && innerHeight > innerWidth) feed('Putar HP ke posisi mendatar supaya pandangan lebih luas.', 'g'); }, 900); }
function quitStat() { if (play && G && !G.lesson && G.view && G.view.ph === 'main') track('quit:' + (G.view.t < 60 ? 'a' : G.view.t < 180 ? 'b' : 'c')); }
addEventListener('pagehide', () => { quitStat(); flush(); });
function leave() { quitStat(); play = false; if (G) G.close(); G = null; au.stopMusic(); $('hud').hidden = $('over').hidden = true; $('cut').replaceChildren(); $('count').replaceChildren(); $('menu').hidden = false; menu(); }
$('tomenu').onclick = leave;
$('quit').onclick = () => { dialog('<h3>Keluar dari kota?</h3><p>Reputasi yang sudah kamu dapat tetap tersimpan.</p><div class="opt"><button class="y" id="yes">Keluar</button></div>', () => { $('yes').onclick = () => { $('dlg').close(); leave(); }; }); };
$('again').onclick = () => { au.sfx('click'); if (over || (G && G.solo)) track('again'); if (over) { const { m, room } = over; if (G) G.close(); G = null; play = false; start(m, room); return; } if (!G || !G.solo) return; $('over').hidden = true; if (G && G.solo) { G.again(); track(`start:solo:${cfg.team}`); W.cam.on = 0; roundRep = 0; } };
const muteIcon = () => { $('mute').innerHTML = `<svg viewBox="0 0 24 24"><path d="M4 9.500v5h4l5 4v-13l-5 4z" fill="#fff"/>${sound ? '<path d="M16.500 9q2 3 0 6M19 6.500q4 5.500 0 11"/>' : '<path d="M17 9l5 6M22 9l-5 6"/>'}</svg>`; }; muteIcon(); au.setSound(sound);
$('mute').onclick = () => { sound = !sound; store.set('sound', sound); au.wake(); au.setSound(sound); muteIcon(); };

// ---------- Layar penuh ----------
const root = document.documentElement, touch = matchMedia('(pointer: coarse)').matches, goFs = root.requestFullscreen || root.webkitRequestFullscreen, canFs = !!goFs && (document.fullscreenEnabled ?? document.webkitFullscreenEnabled ?? false);
const inFs = () => !!(document.fullscreenElement || document.webkitFullscreenElement), installed = () => navigator.standalone === true || matchMedia('(display-mode: standalone)').matches || (matchMedia('(display-mode: fullscreen)').matches && !inFs());
async function enterFs() { try { await goFs.call(root, { navigationUI: 'hide' }); } catch { return false; } if (touch) try { await screen.orientation.lock('landscape'); } catch { /* perangkat ini tidak bisa mengunci arah layar */ } return true; }
async function toggleFs() {
  au.wake(); au.sfx('click');
  if (inFs()) { store.set('fs', false); (document.exitFullscreen || document.webkitExitFullscreen).call(document); return; }
  if (canFs && await enterFs()) { store.set('fs', true); return; }
  const ios = /iPhone|iPad|iPod/.test(navigator.userAgent); dialog(`<h3>Layar penuh</h3>${ios ? '<p>Safari di iPhone tidak mengizinkan tombol layar penuh. Caranya lewat Layar Utama:</p><ol><li>Tekan tombol <b>Bagikan</b> di Safari.</li><li>Pilih <b>Tambahkan ke Layar Utama</b>.</li><li>Buka Paper Thieves dari ikonnya, lalu putar HP ke posisi mendatar.</li></ol>' : '<p>Browser ini menolak layar penuh. Di laptop, coba tekan F11. Di HP, pilih <b>Tambahkan ke layar utama</b> dari menu browser, lalu buka dari ikonnya.</p>'}`);
}
const fsBtns = document.querySelectorAll('.fs');
function syncFs() { const on = inFs(); for (const b of fsBtns) { b.hidden = installed(); const p = b.querySelector('path'); if (p) { p.setAttribute('d', on ? 'M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5' : 'M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5'); b.setAttribute('aria-label', on ? 'Keluar dari layar penuh' : 'Layar penuh'); } else b.textContent = on ? 'Keluar layar penuh' : 'Layar penuh'; } }
for (const b of fsBtns) b.onclick = toggleFs; for (const n of ['fullscreenchange', 'webkitfullscreenchange']) document.addEventListener(n, syncFs); syncFs();
// Tombol yang baru diklik jangan ikut tertekan oleh Spasi atau Enter saat bermain.
document.querySelector('.tools').addEventListener('click', () => document.activeElement && document.activeElement.blur());

// ---------- Kontrol ----------
const keys = new Set(), stick = { id: null, x: 0, y: 0, ox: 0, oy: 0 }, KEY = { KeyE: 'a', Enter: 'a', KeyF: 'h', KeyJ: 'h', Space: 'd', ShiftLeft: 'd', KeyQ: 'c', KeyK: 'c', KeyR: 's', KeyL: 's', Digit1: 'g', Digit2: 'i', Digit3: 'u' };
addEventListener('keydown', e => { if (!play || $('dlg').open || !$('over').hidden || e.ctrlKey || e.metaKey || e.altKey) return; if (/^(Arrow|Key[WASD]|Space)/.test(e.code)) e.preventDefault(); if (e.repeat) return; keys.add(e.code); if (KEY[e.code]) { e.preventDefault(); act(KEY[e.code]); } });
addEventListener('keyup', e => keys.delete(e.code)); addEventListener('blur', () => { keys.clear(); endStick(); });
function act(c) { if (!G || !G.view || G.view.ph !== 'main') return; au.wake(); G.act(c); }
document.querySelectorAll('#pad button,#shop button').forEach(b => b.addEventListener('pointerdown', e => { e.preventDefault(); act(b.dataset.a); if (navigator.vibrate) navigator.vibrate(8); }));
const st = $('stick'), knob = st.firstElementChild;
$('cv').addEventListener('pointerdown', e => { if (!play) return; if (e.pointerType === 'mouse') { act('h'); return; } if (stick.id !== null) return; stick.id = e.pointerId; stick.ox = e.clientX; stick.oy = e.clientY; st.style.opacity = 1; st.style.transform = `translate(${e.clientX}px,${e.clientY}px)`; knob.style.transform = ''; try { $('cv').setPointerCapture(e.pointerId); } catch { /* sudah lepas */ } });
$('cv').addEventListener('pointermove', e => { if (e.pointerId !== stick.id) return; let x = e.clientX - stick.ox, y = e.clientY - stick.oy; const m = Math.hypot(x, y), R = 50; if (m > R * 1.7) { stick.ox += x * (1 - R * 1.7 / m); stick.oy += y * (1 - R * 1.7 / m); st.style.transform = `translate(${stick.ox}px,${stick.oy}px)`; } const k = m > R ? R / m : 1; x *= k; y *= k; knob.style.transform = `translate(${x}px,${y}px)`; const q = Math.hypot(x, y) / R; stick.x = q < .2 ? 0 : x / R; stick.y = q < .2 ? 0 : y / R; if (q > .75) { stick.x /= q; stick.y /= q; } });
function endStick(e) { if (e && e.pointerId !== stick.id) return; stick.id = null; stick.x = stick.y = 0; st.style.opacity = 0; }
for (const n of ['pointerup', 'pointercancel']) $('cv').addEventListener(n, endStick);
addEventListener('contextmenu', e => e.preventDefault()); addEventListener('gesturestart', e => e.preventDefault());
function readInput() { const k = (...a) => a.some(c => keys.has(c)) ? 1 : 0; let x = k('ArrowRight', 'KeyD') - k('ArrowLeft', 'KeyA') + stick.x, y = k('ArrowDown', 'KeyS') - k('ArrowUp', 'KeyW') + stick.y; const m = Math.hypot(x, y); if (m > 1) { x /= m; y /= m; } G.input(...stickToWorld(x, y)); }

// ---------- Cut-in dan kabar ----------
let cutT;
function cutin(l, big, small, o = {}) {
  const el = document.createElement('div'); el.className = 'cutin' + (o.sm ? ' sm' : '') + (o.gold ? ' gold' : ''); el.innerHTML = '<div class="w"></div><div class="k"></div>'; const cv = sticker(bustSprite(l, 620, { mood: o.mood }), 11), tx = document.createElement('div'); tx.className = 'tx'; const rs = ransom(big, l + 1); rs.style.setProperty('--n', [...big].length); tx.append(rs); const p = document.createElement('p'); p.textContent = small; tx.append(document.createElement('br'), p); el.append(cv, tx); $('cut').replaceChildren(el); clearTimeout(cutT); cutT = setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 210); }, o.ms || 1500);
}
function banner(big, small, gold) { const el = document.createElement('div'); el.className = 'cutin ev' + (gold ? ' gold' : ''); el.innerHTML = '<div class="w"></div><div class="k"></div>'; const tx = document.createElement('div'), rs = ransom(big, big.length), p = document.createElement('p'); tx.className = 'tx'; rs.style.setProperty('--n', big.length); p.textContent = small; tx.append(rs, document.createElement('br'), p); el.append(tx); $('cut').replaceChildren(el); clearTimeout(cutT); cutT = setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 210); }, 1900); }
function feed(t, c = '') { const p = document.createElement('p'); p.textContent = t; p.className = c; const f = $('feed'); f.append(p); while (f.children.length > 4) f.firstChild.remove(); setTimeout(() => p.remove(), 4200); }
const NO = { hands: 'Skill tiruannya tidak bisa dipakai sambil membawa karya.', hack: 'Tidak ada galeri lawan di dekat sini yang bisa diretas sekarang.', home: 'Kamu sudah di rumah, dan tidak ada pencuri yang kabur.', far: 'Tidak ada lawan yang cukup dekat untuk skill ini.', cash: 'Uangmu belum cukup.', full: 'Pajanganmu penuh dengan karya yang lebih mahal.', seal: 'Galeri ini sedang disegel.', prep: 'Tunggu hitungan kartumu selesai.', trap: 'Maksimal 3 perangkap sejenis.' };
function gain(r) { if (G && G.lesson) return; rep += r; roundRep += r; store.set('rep', rep); }
function onEvent(e, v, me) {
  const P = v.p, nm = i => i === me ? 'Kamu' : W.name(P[i]), at = i => i === me && G.self ? [G.self.x, G.self.y] : [P[i][F.x], P[i][F.y]], far = i => { const [x, y] = at(i), [a, b] = at(me); return Math.max(0, 1 - Math.hypot(x - a, y - b) / 900); }, ally = i => P[i][F.team] === P[me][F.team] && !P[i][F.off], night = v.x && v.x[0] === 0, art = k => D.ART[k].n, squad = () => { if (v.m) feed(`Mode tim ${vs(v.m)}. Timmu: ${P.map((p, i) => i).filter(ally).map(nm).join(', ')}.`, 'g'); };
  switch (e.e) {
    case 'night': W.cam.on = 0; roundRep = 0; $('over').hidden = true; if (!G.lesson) feed(`${e.n > 1 && v.nn ? `Malam ke-${e.n} dari ${v.nn}` : 'Malam'} dimulai. Semua galeri disegel sebentar.`, 'w'); if (e.n > 1) squad(); break;
    case 'join': if (e.p === me) squad(); else feed(nm(e.p) + ' masuk ke kota.', 'w'); break;
    case 'leave': feed(nm(e.p) + ' pergi, bot menggantikan.', 'w'); break;
    case 'away': feed(`${nm(e.p)} terputus. Bot menjaga kursinya.`, 'w'); break;
    case 'back': if (e.p !== me) feed(nm(e.p) + ' kembali.', 'w'); break;
    case 'event': { const E = D.EVENTS[e.k]; au.sfx(e.k === 1 ? 'steal' : 'alarm'); banner(E.n.toUpperCase(), E.d, e.k === 1); break; }
    case 'eventend': feed(['Listrik menyala lagi.', 'Lelang kilat selesai.', 'Truk seni sudah pergi.'][e.k], 'w'); break;
    case 'wanted': if (e.p === me) { au.sfx('alarm', .6); feed('Kamu buronan! Semua orang mengincar galerimu.'); } else feed(ally(e.p) ? `${nm(e.p)} dari timmu jadi buronan. Bantu jaga!` : `${nm(e.p)} buronan. Mencuri darinya dapat bonus.`, ally(e.p) ? '' : 'g'); break;
    case 'loot': if (e.p === me) { au.sfx('lift'); feed(`${art(e.k)} di tanganmu. Bawa pulang!`, 'g'); } else feed(`${nm(e.p)} mengambil ${art(e.k)} dari truk!`, ally(e.p) ? 'g' : ''); break;
    case 'lootdrop': feed('Karya dari truk jatuh. Rebut!', 'g'); break;
    case 'lootgone': feed('Karya dari truk tidak ada yang ambil.', 'w'); break;
    case 'lootwin': { const [x, y] = at(e.p); W.scrapsAt(x, y, 60, 26, [C.gold, '#fff', C.ink], 320); if (e.p === me) { gain(e.r); au.sfx('steal'); cutin(P[me][F.look], 'DAPAT!', `${art(e.k)} jadi milikmu. +${e.r} reputasi`, { gold: 1, mood: 'grin', sm: 1 }); } else feed(`${nm(e.p)} mengamankan ${art(e.k)} dari truk.`, ally(e.p) ? 'g' : ''); break; }
    case 'buy': { const [x, y] = D.lotPos(e.l, v.t), g = D.GALLERIES[e.p]; W.fly(e.k, x, y, g.x, g.y); if (e.p === me) { au.sfx('buy'); W.scrapsAt(x, y, 40, 10, [C.gold, '#fff']); feed(`${D.ART[e.k].n} dikirim ke galerimu. +${rp(D.incomeOf(e.k))}/dtk`, 'g'); } break; }
    case 'sold': if (e.p === me) feed(`${D.ART[e.k].n} dijual ${rp(D.priceOf(e.k) / 2)} untuk memberi tempat.`, 'w'); break;
    case 'no': if (e.p === me) { au.sfx('no'); feed(NO[e.m]); } break;
    case 'swing': au.sfx('swing', e.p === me ? 1 : far(e.p) * .5); break;
    case 'dash': au.sfx('dash', e.p === me ? 1 : far(e.p) * .4); break;
    case 'hit': { const [x, y] = at(e.p), n = far(e.p); W.boom(x, y, pick(['PLAK!', 'SOBEK!', 'BUK!', 'KREK!'])); W.scrapsAt(x, y, 50, 14, ['#fff', C.ink, C.red]); if (n > .3) au.sfx('hit', n); if (e.p === me || e.by === me) W.shake = 1; if (e.p === me && navigator.vibrate) navigator.vibrate(60); break; }
    case 'ink': W.boom(e.x, e.y, 'CPROT!', C.ink, '#fff'); W.scrapsAt(e.x, e.y, 20, 22, [C.ink], 300); au.sfx('ink', far(e.p)); if (e.g === me) feed(`${nm(e.p)} menginjak bom tintamu!`, 'g'); break;
    case 'bomb': W.boom(e.x, e.y, 'BOOM!', C.red, '#fff'); W.fx.push({ k: 'ring', x: e.x, y: e.y, r: D.BOMB_R + 14, c: C.gold, t: 0, T: .45 }); W.scrapsAt(e.x, e.y, 30, 24, [C.red, C.gold, C.ink], 340); { const [a, b] = at(me), n = Math.max(0, 1 - Math.hypot(e.x - a, e.y - b) / 900); au.sfx('hit', n); if (n > .6) W.shake = 1; } break;
    case 'slip': W.boom(e.x, e.y, 'SLIP!', C.gold); if (e.o === me) feed(`${nm(e.p)} terpeleset pisangmu!`, 'g'); break;
    case 'skill': {
      const n = e.p === me ? 1 : far(e.p), T = ['TUKAR!', 'SSST', 'WUSH!', 'NGENG!', 'AUUU!', 'POOF!', 'GRUDUK!', 'FWOOSH!', 'TING!', 'DIAM!', 'HAP!', 'GRAAA!', '', 'BIP BIP!', 'DUAR!', 'AWAS!', 'BZZZT!', 'CTAR!', 'HOP!', 'NAH!'][e.l];
      if (e.w && e.p === me) feed(`Kartu Liar meniru ${D.SKILLS[e.l].n}!`, 'g'); if (e.p === me || ![1, 5, 10].includes(e.l)) W.boom(e.x, e.y, T, e.l === 5 ? C.paper : C.rose, C.ink, 165); W.scrapsAt(e.x, e.y, 40, 14, [[C.red, '#fff'], [C.ink], [C.ink, C.mid], [C.rose, '#fff'], [C.grey], ['#fff'], [C.gold], [C.red, C.gold], ['#fff'], ['#8E2C6E', C.gold], [C.gold], ['#FF8A1F', C.ink], [C.ink], ['#2FC4B2', C.ink], [C.ink, C.red], [C.rose], [C.gold, '#fff'], ['#12857F', C.gold], ['#fff', C.red], ['#D9A05B', C.ink]][e.l]);
      if (e.l === 0) W.scrapsAt(e.x1, e.y1, 40, 14, [C.red, '#fff']); if (e.l === 4) W.fx.push({ k: 'ring', x: e.x, y: e.y, r: 250, c: C.paper, t: 0, T: .6 }); if (e.l === 9) W.fx.push({ k: 'ring', x: e.x1, y: e.y1, r: 80, c: '#8E2C6E', t: 0, T: .6 }); if (e.l === 14) { W.fx.push({ k: 'ring', x: e.x, y: e.y, r: 135, c: C.red, t: 0, T: .5 }); if (n > .5) W.shake = 1; }
      if (e.l === 13) { const g = D.GALLERIES[e.g]; W.fx.push({ k: 'ring', x: g.x, y: g.y, r: 260, c: '#2FC4B2', t: 0, T: .8 }); W.float(g.x, g.y, 'DIRETAS!', C.red); if (e.g === me) { au.sfx('alarm', .6); feed(`${nm(e.p)} meretas galerimu! Segel dan perangkapmu hilang.`); } else if (e.p === me) feed(`Galeri ${nm(e.g)} terbuka. Mencuri lebih cepat 8 detik.`, 'g'); }
      if (e.l === 16) { W.fx.push({ k: 'bolt', pts: e.pts, c: C.gold, zig: 1, t: 0, T: .5 }); if (e.hs.includes(me)) feed(`${nm(e.p)} menyetrummu!`); } if (e.l === 17) W.fx.push({ k: 'bolt', pts: [[e.x, e.y], [e.x1, e.y1]], c: '#2FC4B2', t: 0, T: .4 });
      if (e.l === 19) { W.scrapsAt(e.x1, e.y1, 40, 14, ['#D9A05B', C.ink]); W.boom(e.x1, e.y1, 'NAH!', C.gold, C.ink, 165); if (e.p === me) W.cam.on = 0; }
      if (e.l === 7) W.fx.push({ k: 'fire', x: e.x, y: e.y, dx: e.dx, dy: e.dy, t: 0, T: .6 });
      if (n > .1) au.sfx([4, 6, 7, 11, 14, 16].includes(e.l) ? 'roar' : 'magic', n); if (e.v === me) feed(e.l === 19 ? `${nm(e.p)} menyergapmu!` : e.l === 17 ? `${nm(e.p)} menarikmu dengan cambuk!` : e.l === 0 ? `${nm(e.p)} bertukar tempat denganmu!` : e.l === 9 ? `${nm(e.p)} menghipnotismu!` : `${nm(e.p)} menerkammu!`); break;
    }
    case 'trap': if (e.p === me) { au.sfx('lift'); feed(e.kind ? 'Bom tinta terpasang. Hanya kamu yang bisa melihatnya.' : 'Lem terpasang selama 70 detik.', 'w'); } break;
    case 'expand': if (e.p === me) { au.sfx('buy'); feed('Dua slot pajangan baru terbuka.', 'g'); } break;
    case 'card': if (e.g === me) { au.sfx('card'); W.shake = .8; cutin(P[e.p][F.look], 'KARTU!', `${D.CARDS[e.m]} — ${nm(e.p)}`, { ms: 1900, mood: 'grin' }); } else if (e.p === me) { au.sfx('card', .8); cutin(P[me][F.look], 'TERKIRIM', D.CARDS[e.m], { sm: 1, ms: 1200 }); } else feed(`${nm(e.p)} menantang ${nm(e.g)}.`); break;
    case 'show': if (e.p === me) { au.sfx('alarm', .7); feed('Pertunjukan dimulai. Ambil karyanya!', 'g'); } break;
    case 'cardfail': if (e.p === me) { au.sfx('no'); feed('Kartumu hangus.'); } else if (e.g === me) feed(`Kartu ${nm(e.p)} gagal.`, 'g'); break;
    case 'lift': if (night && ally(e.g)) { if (e.g === me) feed('Ada karya yang hilang dari galerimu...'); } else if (e.g !== me && ally(e.g)) { au.sfx('alarm', .5); feed(`${nm(e.p)} mencuri dari ${nm(e.g)}, teman setimmu!`); } else if (e.g === me) { au.sfx('alarm'); W.shake = .5; feed(`${nm(e.p)} mengambil ${D.ART[e.k].n}. Kejar!`); } else if (e.p === me) { au.sfx('lift'); feed(`${D.ART[e.k].n} di tanganmu. Bawa pulang!`, 'g'); } break;
    case 'save': if (e.p === me) { gain(e.r); au.sfx('buy'); W.float(e.x, e.y, `+${e.r} reputasi${e.cash ? ' +' + rp(e.cash) : ''}`); feed(e.g === me ? `${D.ART[e.k].n} selamat!` : `Kamu menghentikan ${nm(e.v)}.`, 'g'); } else if (e.v === me) feed(`Kena! ${D.ART[e.k].n} kembali ke pemiliknya.`); else if (e.g === me) feed(`${nm(e.p)} menyelamatkan ${D.ART[e.k].n} milikmu.`, 'g'); break;
    case 'steal': { const [x, y] = at(e.p); W.scrapsAt(x, y, 60, 26, [C.gold, '#fff', C.ink], 320); if (e.p === me) { gain(e.r); au.sfx('steal'); W.shake = .5; cutin(P[me][F.look], 'TERCURI!', `${D.ART[e.k].n} jadi milik${v.m ? ' timmu' : 'mu'}. +${e.r} reputasi${e.wt ? ' (buronan)' : ''}${e.cash ? ', +' + rp(e.cash) : ''}`, { gold: 1, mood: 'grin', sm: !e.card, ms: 1500 }); if (step < 9) { step = 9; taught = 1; store.set('taught', 1); } } else if (e.g === me) { au.sfx('no'); feed(`${nm(e.p)} lolos dengan ${D.ART[e.k].n}. Asuransi +${rp(e.ins)}, balas dia!`); } else feed(`${nm(e.p)} mencuri ${D.ART[e.k].n} dari ${nm(e.g)}.`, v.m && ally(e.p) ? 'g' : ''); break; }
    case 'end': au.sfx('end'); results(e.rank, v, me); break;
  }
}

// ---------- Bagikan hasil ----------
const SITE = 'paper-thieves.mainkartu.workers.dev'; let card = null;
$('share').onclick = async () => {
  if (!card) return; au.sfx('click'); track('share'); const { d, file } = card, url = 'https://' + SITE, text = `${d.win ? (d.team ? 'Timku menguasai kota' : 'Aku menguasai kota') : `Aku finis di peringkat ${d.pos} dari ${d.of}`} di Paper Thieves. Galeriku bernilai ${rp(d.worth)}. Berani curi? ${url}`;
  if (file && navigator.canShare && navigator.canShare({ files: [file] })) try { await navigator.share({ files: [file], text }); return; } catch (e) { if (e.name === 'AbortError') return; }
  const src = file ? URL.createObjectURL(file) : ''; dialog(`<h3>Bagikan hasilmu</h3>${src ? '<img class="pv" alt="Koran hasil permainanmu">' : ''}<div class="opt">${src ? '<a class="bt" id="save" download="paper-thieves.png">Simpan gambar</a>' : ''}<button id="copy">Salin teks</button><a class="bt" id="wa" target="_blank" rel="noopener">WhatsApp</a></div>`, () => { if (src) { $('dlgbody').querySelector('.pv').src = src; $('save').href = src; } $('wa').href = 'https://wa.me/?text=' + encodeURIComponent(text); $('copy').onclick = async () => { try { await navigator.clipboard.writeText(text); $('copy').textContent = 'Tersalin'; } catch { $('copy').textContent = 'Gagal menyalin'; } }; });
};

// ---------- Koran hasil ----------
function results(rank, v, me) {
  const n = i => nameOf(v.p[i][F.look], v.p[i][F.adj]), pos = rank.findIndex(r => r.i === me), mine = rank[pos], c = $('photo').getContext('2d');
  let top = rank[0]; $('cut').replaceChildren(); $('paperdate').textContent = 'Malam ke-' + v.night + (v.nn ? ' dari ' + v.nn : '');
  $('headline').textContent = pos === 0 ? pick(['Kamu menguasai kota!', 'Seluruh kota jadi galerimu!']) : `${n(top.i)} menguasai kota`;
  $('story').textContent = pos === 0 ? `Galerimu bernilai ${rp(mine.w)}. Polisi mengaku tidak melihat apa-apa.` : `Galerimu bernilai ${rp(mine.w)} dan berakhir di peringkat ${pos + 1} dari ${rank.length}.`;
  if (v.m) {
    const ta = i => v.p[i][F.team] === v.p[me][F.team], sum = f => rank.reduce((s, r) => s + (ta(r.i) === f ? r.w : 0), 0), us = sum(true), them = sum(false);
    $('headline').textContent = us === them ? 'Kota terbagi dua!' : us > them ? pick(['Timmu menguasai kota!', 'Kota jatuh ke tangan timmu!']) : 'Tim lawan menguasai kota'; $('story').textContent = `Timmu ${rp(us)}, lawan ${rp(them)}. Kamu menyumbang ${rp(mine.w)}.`; const w = rank.find(r => ta(r.i) === us >= them); if (w) top = w;
  }
  const win = v.m ? v.p[top.i][F.team] === v.p[me][F.team] : pos === 0; card = null; $('share').hidden = false;
  track(`finish:${mode}:${v.m}`); track(`look:${v.p[me][F.look]}:n`); if (win) track(`look:${v.p[me][F.look]}:win`); if (!v.m) { track(`look:${v.p[me][F.look]}:fn`); track(`look:${v.p[me][F.look]}:rank`, pos + 1); } if (G.solo) { track(`diff:${v.d}:n`); if (win) track(`diff:${v.d}:win`); }
  const pd = { name: n(me), look: v.p[me][F.look], pos: pos + 1, of: rank.length, worth: mine.w, steals: mine.st, stops: mine.sv, rep: roundRep, team: v.m, win, diff: v.d, solo: !!G.solo, best: rank.slice(0, 3).map(r => [n(r.i), r.w, r.i === me]), site: SITE }; card = { d: pd }; setTimeout(() => { try { poster(pd).toBlob(b => { if (b && card && card.d === pd) card.file = new File([b], 'paper-thieves.png', { type: 'image/png' }); }, 'image/png'); } catch { /* tombol tetap memakai teks */ } }, 900);
  $('earn').textContent = `${mine.st} karya dicuri, ${mine.sv} pencurian digagalkan, +${roundRep} reputasi.`;
  c.fillStyle = C.red; c.fillRect(0, 0, 520, 430); c.fillStyle = '#C41236'; for (let i = 0; i < 14; i++) { c.beginPath(); c.moveTo(260, 240); c.arc(260, 240, 600, i * .4488, i * .4488 + .2244); c.fill(); } dots(c, 0, 200, 520, 430, 18, 7, C.deep, 1); c.save(); c.translate(260, 240); c.rotate(-.05); const b = sticker(bustSprite(v.p[top.i][F.look], 560, { mood: 'grin' }), 10); c.drawImage(b, -b.width / 2, -b.height / 2 + 6); c.restore();
  $('ranks').replaceChildren(...rank.map((r, i) => { const li = document.createElement('li'); li.className = r.i === me ? 'me' : v.m && v.p[r.i][F.team] === v.p[me][F.team] ? 'mate' : ''; for (const [t, x] of [['b', i + 1], ['span', r.i === me ? 'Kamu, ' + n(r.i) : n(r.i)], ['span', rp(r.w)], ['span', r.st + ' curian']]) { const s = document.createElement(t); s.textContent = x; li.append(s); } return li; }));
  $('again').textContent = G.solo ? 'Main lagi' : v.night >= v.nn ? 'Permainan selesai' : 'Tunggu malam berikutnya'; setTimeout(() => { if (play && G.view.ph === 'end') { $('over').hidden = false; $('over').scrollTop = 0; } }, 700);
}

// ---------- HUD ----------
let step = 0, hudT = 0, lastTick = -1, shown = 0; const set = (el, t) => { if (el.textContent !== t) el.textContent = t; };
const cd = (b, s) => { let e = b.querySelector('.cd'); if (s > 0) { if (!e) { e = document.createElement('div'); e.className = 'cd'; b.append(e); } set(e, String(Math.ceil(s))); } else if (e) e.remove(); };
function hud(v, me, dt) {
  const p = v.p[me], [x, y] = G.self ? [G.self.x, G.self.y] : [p[F.x], p[F.y]], cash = p[F.cash], GA = v.g[me], carry = p[F.ck] >= 0, ally = i => v.p[i][F.team] === p[F.team] && !v.p[i][F.off], ev = v.x ? v.x[0] : -1, cost = k => D.priceOf(k) * (ev === 1 ? .5 : 1), loot = !carry && v.o && v.o[3] < 0 && Math.hypot(v.o[1] - x, v.o[2] - y) < D.REACH; W.hot = null; W.hint = null;
  let bl = -1, bd = D.BUY_REACH, hs = null, hd = D.REACH; v.l.forEach((l, i) => { if (l[0] < 0) return; const [a, b] = D.lotPos(i, v.t), d = Math.hypot(a - x, b - y); if (d < bd) { bd = d; bl = i; } });
  const gi = D.inGallery(x, y); if (gi >= 0 && !ally(gi)) v.g[gi].s.forEach((a, s) => { if (!a || a[1] >= 0) return; const [q, r] = D.slotPos(gi, s), d = Math.hypot(q - x, r + 14 - y); if (d < hd) { hd = d; hs = s; } });
  const near = D.inGallery(x, y, 150), canCard = p[F.card] < 0 && !carry && p[F.cardCd] <= 0 && near >= 0 && !ally(near) && !(v.sh[near] > 0) && v.g[near].c < 0 && v.g[near].s.some(a => a && a[1] < 0);
  if (loot) W.hot = { o: 1 }; else if (!carry && bl >= 0) W.hot = { l: bl }; else if (!carry && hs !== null) W.hot = { g: gi, s: hs };
  // Misi pengantar untuk pemain baru
  const own = GA.s.filter(Boolean).length; if (step === 0 && own >= 2) step = 1; if (step === 1 && v.t > D.OPENING && carry) step = 2; if (step === 2 && !carry) step = 1;
  let goal = ''; if (step === 0) { goal = 'Pergi ke balai lelang dan beli dua karya. Karya yang dipajang menghasilkan uang.'; if (Math.hypot(x, y) > 320) W.hint = [0, 0]; }
  else if (step === 1) { if (v.t < D.OPENING + 1) goal = 'Kumpulkan karya dulu. Segel semua galeri sebentar lagi lepas.'; else { goal = near >= 0 && !ally(near) ? (p[F.card] >= 0 ? 'Bersiap di dekat karya incaranmu, lalu tekan Curi.' : 'Tekan Kartu untuk hadiah 3x lipat, atau langsung Curi.') : 'Sekarang datangi galeri lawan yang ada karyanya.'; if (gi < 0 && p[F.card] < 0) { let b = 1e9; D.GALLERIES.forEach(g => { if (ally(g.i) || v.sh[g.i] > 0 || !v.g[g.i].s.some(Boolean)) return; const d = Math.hypot(g.x - x, g.y - y); if (d < b) { b = d; W.hint = [g.x + (g.door.s === 'E' ? 300 : g.door.s === 'W' ? -300 : g.door.o), g.y + (g.door.s === 'S' ? 230 : g.door.s === 'N' ? -230 : g.door.o)]; } }); } } }
  else if (step === 2) goal = 'Bawa pulang ke galerimu. Jangan sampai kena pukul!';
  const LS = G.lesson; $('hud').classList.toggle('train', !!LS); if (LS) { goal = LS.text; W.hint = LS.hint; $('goal').dataset.n = `Langkah ${LS.i + 1} dari ${LS.n}`; } for (const b of $('pad').children) b.classList.toggle('pulse', !!LS && b.id === LS.focus);
  hudT -= dt; if (hudT > 0) return; hudT = .08;
  shown += (cash - shown) * .45; if (Math.abs(cash - shown) < 2) shown = cash; set($('money'), rp(shown));
  let inc = D.TICKET; GA.s.forEach(a => { if (a && a[1] < 0) inc += D.incomeOf(a[0]); }); set($('inc'), '+' + rp(inc) + '/dtk'); if (v.m) { let us = 0, them = 0; v.p.forEach((q, i) => { if (q[F.off]) return; if (ally(i)) us += q[F.worth]; else them += q[F.worth]; }); const d = us - them; set($('pos'), Math.abs(d) < 1 ? 'Seri' : (d > 0 ? 'Unggul ' : 'Tertinggal ') + rp(Math.abs(d))); $('duel').firstElementChild.style.width = Math.round(us / (us + them || 1) * 100) + '%'; } else set($('pos'), 'Peringkat ' + (1 + v.p.filter(q => q[F.worth] > p[F.worth]).length)); $('duel').hidden = !v.m;
  $('ev').hidden = ev < 0; if (ev >= 0) set($('ev'), `${D.EVENTS[ev].n} ${v.x[1]}`);
  const left = Math.max(0, Math.ceil(v.left)); set($('time'), LS ? 'Latihan' : v.ph === 'main' ? `${left / 60 | 0}:${String(left % 60).padStart(2, '0')}` : 'Selesai'); $('clock').className = left <= 30 ? 'hot' : ''; if (left !== lastTick && v.ph === 'main') { if (left === 60) { au.sfx('alarm', .6); banner('1 MENIT LAGI', 'Amankan curianmu sebelum waktu habis.'); } if (left <= 10 && left > 0) { au.sfx('tick'); $('count').replaceChildren(ransom(String(left), left)); } } if (v.ph !== 'main' || left > 10) $('count').replaceChildren(); lastTick = left;
  const a = $('ba'); let t = 'Beli', s = '', off = true; if (carry) { t = 'Lari!'; } else if (loot) { t = 'Ambil'; s = D.RARITY[D.ART[v.o[0]].r].n; off = false; } else if (bl >= 0) { const pr = cost(v.l[bl][0]); t = 'Beli'; s = rp(pr); off = cash < pr; } else if (hs !== null) { t = 'Curi'; s = v.sh[gi] > 0 ? 'disegel' : D.RARITY[D.ART[v.g[gi].s[hs][0]].r].n; off = v.sh[gi] > 0 || p[F.prep] > 0; } else if (gi >= 0 && !ally(gi) && !v.p[gi][F.off]) t = 'Curi';
  set($('bat'), t); set($('bas'), s); a.classList.toggle('off', off); $('bc').classList.toggle('off', !canCard); $('bh').classList.toggle('off', carry); cd($('bc'), p[F.card] < 0 ? p[F.cardCd] : 0); cd($('bd'), p[F.dashCd]); const sk = D.SKILLS[p[F.look]], bs = $('bs'); if (bs.dataset.l !== String(p[F.look])) { bs.dataset.l = p[F.look]; set(bs.querySelector('em'), sk.n); const q = bs.querySelector('canvas').getContext('2d'); q.clearRect(0, 0, 110, 110); q.drawImage(headIcon(p[F.look], 110), 0, 0); } bs.classList.toggle('off', !!(sk.hit && carry)); cd(bs, p[F.skCd]);
  const home = gi === me; $('shop').hidden = !home || v.ph !== 'main'; if (home) { const c = [Math.max(100, inc * 9), Math.max(160, inc * 14)].map(n => Math.round(n / 10) * 10), ex = D.EXPAND[GA.o]; [...$('shop').children].forEach((b, i) => { const pr = i < 2 ? c[i] : ex; b.hidden = !pr; if (pr) { set(b.children[1], rp(pr)); b.classList.toggle('off', cash < pr); } }); }
  const S = $('status'); let m = '', bad = false; const th = v.p.findIndex(q => q[F.cg] === me), tt = v.p.findIndex(q => q[F.cg] >= 0 && q[F.cg] !== me && ally(q[F.cg]));
  if (G.off) { m = 'Sambungan putus. Menyambung lagi...'; bad = true; } else if (p[F.stun] > 0) { m = 'Kamu tersungkur!'; bad = true; } else if (p[F.eff] & 16) { m = 'Kamu terhipnotis!'; bad = true; } else if (th >= 0) { m = ev === 0 ? 'Karyamu dicuri dalam gelap!' : `${W.name(v.p[th])} membawa kabur karyamu!`; bad = true; } else if (GA.c >= 0) { const q = v.p[GA.c]; m = q[F.prep] > 0 ? `${W.name(q)} datang dalam ${Math.ceil(q[F.prep])}` : `Jaga galerimu! ${Math.ceil(q[F.win])}`; bad = true; } else if (p[F.card] >= 0) m = p[F.prep] > 0 ? `Pertunjukan dimulai dalam ${Math.ceil(p[F.prep])}` : carry ? 'Bawa pulang untuk hadiah 3x!' : `Curi sekarang! ${Math.ceil(p[F.win])}`; else if (carry) m = 'Bawa pulang!'; else if (tt >= 0 && ev !== 0) { m = `${W.name(v.p[tt])} mencuri dari timmu!`; bad = true; }
  S.hidden = !m; if (m) { set(S, m); S.className = bad ? 'bad' : ''; } $('goal').hidden = !goal; set($('goal'), goal); W.inset.t = W.H < 520 ? (m ? 104 : 64) : m || goal ? 150 : 110; W.inset.b = 40; au.setHeat(carry || th >= 0 || p[F.card] >= 0 || GA.c >= 0 ? 1 : 0);
}

let last = performance.now();
function loop(now) {
  requestAnimationFrame(loop); const dt = Math.min(.1, (now - last) / 1000); last = now; if (!play || !G) return;
  if (!($('dlg').open && G.solo)) { readInput(); G.frame(dt); } if (!play || !G.view) return; const v = G.view, me = G.me; for (const e of G.events()) onEvent(e, v, me); if (!play) return; hud(v, me, dt); W.frame(v, me, dt, G.self);
}
new ResizeObserver(() => W.resize()).observe($('cv'));
document.fonts.load('20px "Bowlby One"'); document.fonts.load('italic 900 20px "Barlow Condensed"');
menu(); requestAnimationFrame(loop);
if (location.hostname === 'localhost') window.__pt = { get G() { return G; }, W, F, D };

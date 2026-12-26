// Statistik anonim: hanya menambah angka penghitung. Tidak mengirim nama, ID, atau data pribadi.
let q = {}, on = false, timer; const off = navigator.webdriver || navigator.doNotTrack === '1' || navigator.globalPrivacyControl;
const mem = (k, v) => { try { if (v === undefined) return localStorage.getItem('pt.' + k); localStorage.setItem('pt.' + k, v); } catch { /* mode privat */ } return null; };
export function track(key, by = 1) { if (off) return; q[key] = (q[key] || 0) + by; clearTimeout(timer); timer = setTimeout(flush, 1500); }
export function flush() {
  const items = Object.entries(q); if (!on || !items.length) return; q = {};
  for (let i = 0; i < items.length; i += 12) { const body = JSON.stringify(items.slice(i, i + 12)); if (!(navigator.sendBeacon && navigator.sendBeacon('api/stat', body))) fetch('api/stat', { method: 'POST', body, keepalive: true }).catch(() => {}); }
}
// Dipanggil setelah server terbukti ada. Kunjungan dihitung sekali sehari per browser.
export function enable(touch) { on = true; const d = new Date().toDateString(), last = mem('seen'); if (last !== d) { mem('seen', d); track('visit'); if (!last) track('new'); track(touch ? 'dev:touch' : 'dev:desk'); } flush(); }

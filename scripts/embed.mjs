// Menanam isi public/ ke dalam Worker. Dijalankan otomatis oleh wrangler dev dan deploy.
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { extname, join, relative, sep } from 'node:path';
const root = new URL('../public', import.meta.url).pathname, TYPE = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.woff2': 'font/woff2', '.png': 'image/png', '.webmanifest': 'application/manifest+json; charset=utf-8' };
const files = readdirSync(root, { recursive: true, withFileTypes: true }).filter(f => f.isFile() && TYPE[extname(f.name)]).map(f => join(f.parentPath, f.name)).sort();
const hash = createHash('sha256'); for (const f of files) hash.update(relative(root, f)).update(readFileSync(f)); const version = hash.digest('hex').slice(0, 10), out = {};
for (const f of files) {
  const name = relative(root, f).split(sep).join('/'), type = TYPE[extname(f)];
  if (/^(font|image)/.test(type)) { out[name] = { type, b64: readFileSync(f).toString('base64') }; continue; }
  let text = readFileSync(f, 'utf8');
  // Alamat berversi: browser boleh menyimpannya selamanya, versi baru memakai alamat baru.
  if (name === 'index.html') text = text.replace('href="style.css"', `href="v/${version}/style.css"`).replace('src="js/main.js"', `src="v/${version}/js/main.js"`);
  out[name] = { type, text };
}
writeFileSync(new URL('../src/files.gen.js', import.meta.url), `// Dibuat oleh scripts/embed.mjs. Jangan diubah langsung.\nexport const VERSION = ${JSON.stringify(version)};\nexport const FILES = ${JSON.stringify(out)};\n`);
console.log(`${files.length} berkas ditanam, versi ${version}`);

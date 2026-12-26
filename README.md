# Paper Thieves

Game pencurian galeri seni bergaya potongan kertas. Main solo lawan bot, atau online sampai 8 pemain, dalam mode bebas atau tim 2v2, 3v3, dan 4v4.

**Main sekarang:** https://paper-thieves.mainkartu.workers.dev

## Fitur
- **Mode:** bebas (8 pemain) atau tim 2v2, 3v3, 4v4. Teman setim aman dari pukulan dan curian, dan curian boleh diantar ke galeri mereka.
- **20 karakter**, masing-masing dengan satu skill. Sepuluh terbuka dari awal, sisanya lewat reputasi.
- **Kejadian malam:** dua kali per ronde, dipilih dari listrik padam, lelang kilat, dan truk mogok.
- **Buronan:** pemimpin peringkat ditandai. Mencuri darinya memberi bonus.
- **Bot:** Santai, Normal, Ganas. Di mode solo dan ruang teman.
- **Sambung ulang:** kalau putus, bot menjaga kursi selama 45 detik.
- **Tautan ruang:** `/#ruang-kode` atau `/#ruang-kode-3v3`.

## Kontrol
| | Laptop | HP (mendatar) |
|---|---|---|
| Bergerak | WASD atau panah | Geser di sisi kiri layar |
| Beli / curi | E | Tombol besar kanan bawah |
| Pukul, kartu, lesat, skill | F, Q, Spasi, R | Tombol di kanan |
| Layar penuh | Tombol di kanan atas | Otomatis di Android. Di iPhone: Bagikan, lalu Tambahkan ke Layar Utama |

## Perintah
```
npm install
npm run dev      # coba di http://localhost:8787
npm test         # tes aturan permainan
npm run deploy   # kirim ke Cloudflare (butuh akun Cloudflare)
```
Deploy pertama dari komputer sendiri: jalankan `npx wrangler login`, lalu `npm run deploy`.

## Isi
| Berkas | Fungsi |
|---|---|
| `public/js/data.js` | Karakter, skill, harga, waktu, kecepatan, peta, dan daftar karya. Ubah keseimbangan game di sini. |
| `public/js/sim.js` | Mesin permainan dan bot. Dipakai browser (solo) dan server (online). |
| `public/js/draw.js` | Gambar karakter dan karya seni, semuanya dari kode. |
| `public/js/world.js` | Menggambar kota. |
| `public/js/main.js` | Menu, kontrol, dan HUD. |
| `public/js/net.js` | Mode solo dan sambungan online. |
| `scripts/embed.mjs` | Menanam isi `public/` ke dalam Worker saat dev dan deploy. |
| `src/worker.js` | Server Cloudflare: satu Durable Object per ruangan. |

## Versi Roblox
Ada di folder [`roblox/`](roblox/README.md): aturan yang sama, dengan dunia 3D, lobby, dan sesi berwaktu. Buka `roblox/PaperThieves.rbxl` di Roblox Studio.

Font berlisensi SIL OFL: Barlow Condensed, Bowlby One, Abril Fatface, Rubik Mono One. Teks lisensinya ada di `licenses/`.

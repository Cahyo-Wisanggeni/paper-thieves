# Paper Thieves

**Kirim kartunya. Curi lukisannya. Kabur.**

Game pencurian galeri seni bergaya potongan kertas untuk laptop dan HP. Main solo lawan bot, atau online sampai 8 orang, langsung di browser.

### [▶ Main sekarang](https://paper-thieves.mainkartu.workers.dev)

[![Demo Paper Thieves](docs/demo.gif)](docs/demo.mp4)

*Klik gambar untuk menonton video lengkapnya (45 detik, dengan suara). Direkam dari game aslinya, dengan adegan yang diatur supaya ringkas.*

## Cara main

1. **Beli** karya di balai lelang. Karya yang dipajang menghasilkan uang tiap detik.
2. **Kirim kartu** ke galeri lawan. Ia punya 8 detik untuk bersiap, dan hadiahmu jadi 3x lipat.
3. **Curi** karyanya, lalu bawa pulang sebelum ada yang memukulmu.
4. **Jaga** galerimu dengan lem, bom tinta, dan pukulan.
5. Saat waktu habis, galeri paling berharga menang.

| | Laptop | HP (mendatar) |
|---|---|---|
| Bergerak | WASD atau panah | Geser di sisi kiri layar |
| Beli / curi | E | Tombol besar kanan bawah |
| Pukul, kartu, lesat, skill | F, Q, Spasi, R | Tombol di kanan |
| Layar penuh | Tombol di kanan atas | Otomatis di Android. Di iPhone: Bagikan, lalu Tambahkan ke Layar Utama |

## Fitur

- **Mode bebas dan tim** 2v2, 3v3, atau 4v4. Curian boleh diantar ke galeri teman setim.
- **Batas waktu:** pilih ronde 3, 6, atau 10 menit. Permainan online selesai setelah 3 malam, dan pemain yang diam 2 menit dikeluarkan.
- **Kejadian malam:** listrik padam, lelang kilat, dan truk mogok berisi karya mahal.
- **Buronan:** pemimpin peringkat ditandai, dan mencuri darinya memberi bonus.
- **Bot tiga tingkat:** Santai, Normal, dan Ganas.
- **Ruang teman** dengan tautan, misalnya `/#ruang-geng-3v3`.
- **Latihan** interaktif untuk pemain baru, dan koran hasil yang bisa dibagikan sebagai gambar.
- **Sambung ulang:** kalau internet putus, bot menjaga kursimu selama 45 detik.

| Listrik padam | Kabur membawa curian | Rebutan di truk |
|---|---|---|
| ![Listrik padam](docs/gelap.jpg) | ![Kabur membawa curian](docs/curi.jpg) | ![Truk mogok](docs/truk.jpg) |

## 20 karakter, 20 skill

![Daftar karakter](docs/karakter.png)

<details>
<summary>Lihat semua skill</summary>

| Karakter | Skill | Efek | Jeda | Reputasi |
|---|---|---|---|---|
| Rubah | **Tukar** | Bertukar tempat dengan lawan terdekat. | 13 dtk | Awal |
| Kucing | **Senyap** | 5 detik mencuri lebih cepat dan kebal lem serta tinta. | 15 dtk | Awal |
| Gagak | **Terbang** | Melompati dinding ke arah depan. | 14 dtk | Awal |
| Kelinci | **Ngebut** | Lari jauh lebih cepat selama 2,5 detik. | 13 dtk | Awal |
| Serigala | **Auman** | Memperlambat semua lawan di sekitar selama 3 detik. | 15 dtk | Awal |
| Panda | **Perisai** | Kebal pukulan dan perangkap selama 2,5 detik. | 18 dtk | Awal |
| Monyet | **Pisang** | Menaruh kulit pisang di mana saja. Yang menginjak terpeleset. | 11 dtk | Awal |
| Tikus | **Retas** | Membobol segel dan perangkap galeri lawan terdekat. | 18 dtk | Awal |
| Hiu | **Setrum** | Menyambar hingga 3 lawan berdekatan sampai kaku. | 16 dtk | Awal |
| Angsa | **Salto** | 4 detik bisa Lesat berkali-kali hampir tanpa jeda. | 16 dtk | Awal |
| Anjing | **Sergap** | Muncul di dekat pencuri karyamu, atau langsung pulang. | 17 dtk | 60 |
| Banteng | **Hantam** | Menjatuhkan semua lawan di sekeliling. | 11 dtk | 150 |
| Kobra | **Hipnotis** | Membuat lawan terdekat diam di tempat selama 1,8 detik. | 15 dtk | 220 |
| Hantu | **Hilang** | Tidak terlihat lawan selama 3 detik. | 21 dtk | 300 |
| Kancil | **Seruduk** | Menerjang lurus dan menjatuhkan siapa pun di jalur. | 12 dtk | 400 |
| Domba | **Bom** | Melempar bom ke depan yang meledak setelah sesaat. | 13 dtk | 520 |
| Harimau | **Terkam** | Melompat ke lawan terdekat dan menjatuhkannya. | 11 dtk | 650 |
| Merak | **Cambuk** | Menarik lawan terdekat ke depanmu. | 13 dtk | 800 |
| Rakun | **Kartu Liar** | Meniru skill lawan terdekat. | 14 dtk | 1.000 |
| Naga | **Api** | Semburan api yang menjatuhkan lawan di depan. | 15 dtk | 1.200 |

</details>

## Menjalankan sendiri

Butuh Node.js 22 atau lebih baru.

```
npm install
npm run dev      # http://localhost:8787
npm test         # tes aturan permainan
npm run deploy   # kirim ke Cloudflare
```

Untuk deploy pertama, masuk dulu dengan `npx wrangler login`.

## Statistik anonim

Game menghitung jumlah kunjungan, ronde, dan karakter yang dipakai, sebagai angka per hari. Tidak ada nama, alamat IP, atau ID pemain yang disimpan. Browser yang mengaktifkan Do Not Track tidak dihitung.

Hasilnya ada di `/statistik` dan hanya bisa dibuka dengan kunci. Untuk memasang kuncinya di Cloudflare: `npx wrangler secret put STATS_KEY`. Untuk mencoba di komputer sendiri, tulis `STATS_KEY=apa-saja` di berkas `.dev.vars`.

## Cara kerjanya

Satu mesin permainan (`sim.js`) dipakai di dua tempat. Di mode solo, mesin itu berjalan di browser. Di mode online, mesin yang sama berjalan di server, satu Cloudflare Durable Object per ruangan. Pemain hanya mengirim arah gerak dan tombol, sedangkan uang, curian, dan kepemilikan dihitung server. Karakter, lukisan, efek suara, dan musiknya dibuat dari kode. Selain ikon aplikasi, tidak ada berkas gambar atau audio.

| Berkas | Fungsi |
|---|---|
| `public/js/data.js` | Karakter, skill, harga, waktu, dan peta. Ubah keseimbangan game di sini. |
| `public/js/sim.js` | Aturan permainan dan bot |
| `public/js/draw.js` | Gambar karakter dan karya seni |
| `public/js/world.js` | Menggambar kota dan efek |
| `public/js/main.js` | Menu, kontrol, dan HUD |
| `public/js/net.js` | Mode solo dan sambungan online |
| `public/js/latihan.js` | Latihan langkah demi langkah |
| `public/js/poster.js` | Gambar hasil untuk dibagikan |
| `public/js/stat.js`, `statistik.js` | Penghitung anonim dan halaman statistik |
| `public/js/audio.js` | Musik dan efek suara |
| `src/worker.js` | Server Cloudflare |
| `scripts/embed.mjs` | Menanam isi `public/` ke dalam Worker |
| `test/` | Tes aturan permainan |

## Kredit

Dibuat oleh **Cahyo Wisanggeni**.

Font berlisensi SIL OFL: Barlow Condensed, Bowlby One, Abril Fatface, dan Rubik Mono One. Teks lisensinya ada di folder `licenses/`.

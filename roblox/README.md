# Paper Thieves versi Roblox

Port langsung dari versi web: aturan, harga, 20 topeng, 20 skill, dan 12 karya sama. Yang baru: dunia 3D, lobby, dan sesi berwaktu.

## Coba sekarang
1. Buka `PaperThieves.rbxl` di Roblox Studio. Kota dan lobby langsung terlihat.
2. Tekan **Play** (F5). Untuk mencoba beberapa pemain: tab **Test**, pilih jumlah pemain, lalu **Start**.
3. Supaya reputasi tersimpan saat dicoba di Studio: terbitkan dulu, lalu **Game Settings > Security > Enable Studio Access to API Services**.

## Terbitkan
1. **File > Publish to Roblox As**, lalu buat experience baru.
2. Di Creator Hub, atur jumlah pemain server. Satu ronde memuat 8 pemain, sisanya menonton dan didahulukan di ronde berikutnya. Saran: 8 sampai 12.
3. Untuk main dengan teman saja, aktifkan **Private Servers**.

## Alur sesi
| Fase | Lama | Isi |
|---|---|---|
| Lobby | 30 detik, jadi 5 detik bila semua menekan Siap | Pilih topeng, suara mode dan bot, lompat di menara kertas, lihat papan reputasi |
| Pembukaan | 18 detik | Semua galeri disegel, waktunya belanja |
| Ronde | 6 menit (termasuk pembukaan) | Beli, curi, pulang. Dua kejadian malam per ronde |
| Koran | 16 detik | Peringkat, lalu semua kembali ke lobby |

Pemain yang datang di tengah ronde bisa langsung masuk menggantikan bot, atau menonton. Pemain yang terputus punya waktu 45 detik untuk kembali ke kursinya, selama masuk ke server yang sama.

## Ubah setelan
| Yang diubah | Tempat |
|---|---|
| Lama ronde, harga, kecepatan, skill, bot | `ReplicatedStorage/PaperThieves/Data` |
| Lama lobby, jumlah pemain minimum, nama penyimpanan | `ReplicatedStorage/PaperThieves/Config` |
| Suara dan musik | `StarterPlayerScripts/PaperThieves/Suara` |
| Peta | Langsung di `Workspace/Arena` dan `Workspace/Lobby`. Letak dinding galeri juga dipakai mesin, jadi ubah lewat `Data` |

Di `Data`, lama ronde adalah `D.ROUND` (detik).

## Isi
| Folder | Fungsi |
|---|---|
| `src/shared` | Data, mesin permainan (`Sim`), pencari jalan bot (`Nav`), protokol (`Kode`), dan gambar kertas (`Paper`, `Kepala`, `Karya`, `Badan`) |
| `src/server` | Sesi dan lobby (`Sesi`), pemeriksa gerak (`Penjaga`), penyimpanan (`Profil`), peta (`Peta`) |
| `src/client` | Dunia, kendali, HUD (`Layar`), lobby (`Lobi`), efek, dan suara |
| `tests` | Tes aturan, ronde penuh, dan uji main di Roblox tiruan |
| `tools` | Perakit berkas `.rbxl` |

Semua uang, curian, dan reputasi dihitung di server. Klien hanya mengirim tombol dan arah, dan posisi karakter diperiksa sebelum dipakai.

## Perintah
Butuh [Lune](https://github.com/lune-org/lune).
```
lune run tests/run      # semua tes
lune run tools/build    # rakit ulang PaperThieves.rbxl dari src/
```
Pengguna Rojo bisa memakai `default.project.json`. Peta dirakit otomatis oleh server saat permainan mulai.

## Catatan
- Tidak ada aset unggahan. Topeng, karya, dan kota dirakit dari part, dan suara memakai bawaan Roblox (`rbxasset://sounds`).
- Setelah mengubah skrip di Studio, salin perubahannya ke `src/`. Kalau tidak, build berikutnya akan menimpanya.

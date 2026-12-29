# Arah desain: Terong dan kunyit

Aplikasi layanan pijat untuk terapis tunanetra (mitra) dan pelanggannya.
Hangat dan taktil, mudah dibaca, mudah dipakai dengan pembaca layar.

Dial: ENERGY 3 / RHYTHM 2 / MOTION 2

## Warna

Token ada di `lib/theme.dart`. Jangan menulis kode warna langsung di layar.

| Token | Hex | Dipakai untuk |
|---|---|---|
| `header` | `#5A2149` | Bidang header, isinya selalu terang |
| `plum` / `onPlum` | `#5A2149` / putih | Tombol utama, tab aktif, dan teks di atasnya |
| `kunyit` | `#E3A008` | Aksen, hanya di atas `header` |
| `plum50` | `#F3E6EE` | Panel lembut dan pesan info |
| `ink` / `inkMuted` | `#2B1428` / `#6B5267` | Teks utama / pendukung |
| `line` | `#9A6D8C` | Border kontrol (minimal 3:1) |
| `divider` | `#E3D3DD` | Pemisah saja, bukan batas kontrol |
| `error` | `#A3211C` | Kesalahan, selalu disertai ikon dan teks |

- Terong dipilih karena hangat dan tidak mirip aplikasi layanan lain.
- Kunyit hanya muncul di atas terong (kecuali motif di foto onboarding). Di latar terang kontrasnya kurang, dan
  aksen yang muncul di mana-mana berhenti menjadi aksen.
- Tema bawaan terang. Mitra bisa menyalakan kontras tinggi: latar hitam, teks
  putih, tombol merah muda `#FFD1E6` dengan teks hitam. Nilainya ada di
  `AppColors`, jadi layar cukup memakai token dan tidak perlu tahu modenya.
- Terima dan tolak pesanan dibedakan lewat gaya tombol, teks dan getaran, bukan
  hijau dan merah. Merah hanya untuk kesalahan.

## Motif: titik tekan

Lingkaran yang menebal ke tengah, seperti jempol menekan satu titik lalu
tekanannya melemah ke luar (`PressureRings`). Di foto onboarding, motif berada
tepat di tangan atau meja pijat, dan hilang bila titik itu terpotong. Motif tidak pernah lewat di belakang teks dan
tidak dibacakan pembaca layar.

## Tipografi

Plus Jakarta Sans: huruf lokal Jakarta, bentuknya terbuka dan jelas di ukuran
besar. Judul 24 sampai 56 tebal dan rapat (`DisplayTitle`), isi 16 sampai 18.
Label navigasi 13.

## Bentuk

Radius: input 14, tombol 16, kartu 20, foto 28. Tidak ada tombol pil dan tidak
ada bayangan. Kedalaman datang dari bidang warna.

## Layout

- HP: satu kolom. Tombol mengikuti form, tidak menempel di layar.
- Tablet: kolom yang sama, dibatasi 560 dan ditengahkan.
- Lebar 840 ke atas, atau HP landscape: dua panel (`isTwoPane`).

## Aturan aksesibilitas

- Target sentuh minimal 48, tombol utama 60.
- Teks 200% di layar 320 tidak boleh memotong isi.
- Status dibedakan lewat teks dan ikon, tidak hanya warna.
- Pesan tampil di halaman (`Notice`), bukan snackbar yang hilang sendiri.
- Fokus keyboard memakai garis 4 piksel.
- Pesan error menyebut nama isiannya, dan fokus pindah ke isian itu.
- Judul layar memakai `DisplayTitle(screenTitle: true)` supaya dibacakan saat
  layar dibuka.
- Ukuran teks aplikasi (100% sampai 160%) dikalikan dengan ukuran teks HP dan
  dibatasi 200%.
- Animasi berhenti bila sistem meminta gerakan dikurangi.

`test/responsive_test.dart` menjaga ukuran layar, target sentuh, dan kontras.

## Gerak

- Splash: motif menyebar satu kali, tanda aplikasi mulai.
- Onboarding: geser antar halaman.
- Selain itu diam.

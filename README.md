<div align="center">
  <img src="assets/readme-banner.jpg" alt="Banner SecondHand dengan ilustrasi mobil dan sepeda motor dalam suasana showroom bernuansa gelap dan emas" width="100%" />

  <h1>SECONDHAND</h1>
  <p><strong>Temukan kendaraan pilihan. Berkendara dengan lebih percaya diri.</strong></p>
  <p><em>Drive Better, Buy Smarter.</em></p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.47.2-02569B?logo=flutter&logoColor=white" alt="Flutter 3.47.2" />
    <img src="https://img.shields.io/badge/Dart-3.13.2-0175C2?logo=dart&logoColor=white" alt="Dart 3.13.2" />
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20Web-557128" alt="Platform Android dan Web" />
    <img src="https://img.shields.io/badge/Database-MySQL-4479A1?logo=mysql&logoColor=white" alt="Basis data MySQL" />
    <img src="https://img.shields.io/badge/Status-Pengembangan-C5A15B" alt="Status dalam pengembangan" />
  </p>
</div>

---

## Tentang SecondHand

**SecondHand** adalah aplikasi marketplace kendaraan bekas yang dikembangkan menggunakan Flutter. Aplikasi ini membantu pengguna menjelajahi pilihan **mobil dan sepeda motor**, melihat informasi kendaraan, serta mengelola aktivitas akun dalam satu tempat.


> **Drive Better, Buy Smarter.**

## Fitur Utama

| Fitur | Keterangan |
|---|---|
| **Katalog kendaraan** | Menjelajahi pilihan mobil dan sepeda motor bekas. |
| **Kategori dan penyaringan** | Menampilkan kendaraan berdasarkan kategori dan status, serta mengurutkan daftar sesuai pilihan yang tersedia. |
| **Informasi kendaraan** | Melihat harga, tahun, transmisi, jarak tempuh, bahan bakar, dan deskripsi kendaraan. |
| **Galeri foto** | Melihat foto kendaraan dan memperbesar gambar untuk memeriksa detailnya. |
| **Akun pengguna** | Membuat akun, masuk, dan mengatur ulang kata sandi menggunakan email. |
| **Favorit** | Menyimpan kendaraan pilihan agar lebih mudah ditemukan kembali. |
| **Profil** | Mengakses halaman profil pengguna. |
| **Komunikasi** | Menyediakan halaman percakapan, kotak masuk, dan notifikasi. |
| **Pengelolaan kendaraan** | Menyediakan halaman formulir kendaraan untuk kebutuhan pengelolaan oleh staf. |
| **Tema tampilan** | Mendukung pilihan tampilan terang dan gelap. |

**Catatan autentikasi:** fitur masuk dengan Google memerlukan konfigurasi Firebase dan OAuth yang sesuai untuk setiap platform. Ketersediaannya bergantung pada konfigurasi project.

## Teknologi yang Digunakan

| Kebutuhan | Teknologi |
|---|---|
| Kerangka kerja aplikasi | Flutter |
| Bahasa pemrograman | Dart |
| Autentikasi | Firebase Core, Firebase Authentication |
| Pengelolaan state | Provider |
| Komunikasi dengan API | Dio |
| Basis data | MySQL (pada sisi backend) |
| Pemilihan dan tampilan foto | Image Picker, PhotoView |
| Navigasi ke aplikasi atau tautan luar | `url_launcher` |
| Tampilan dan animasi | Material, Google Fonts, Lottie |
| Komponen halaman | Expandable Page View, Smooth Page Indicator |
| Percakapan dan berbagi | ChatView, `share_plus` |
| Penilaian | `flutter_rating_bar` |
| Otomatisasi build APK | GitHub Actions |

## Struktur Proyek

```text
flutter-secondhand/
├── .github/
│   └── workflows/
│       ├── dart.yml
│       ├── deploy.yml
│       └── release-apk.yml
├── android/
├── assets/
│   ├── animations/
│   ├── images/
│   ├── team/
│   └── readme-banner.jpg
├── lib/
│   ├── services/
│   ├── theme/
│   ├── widgets/
│   ├── auth_gate.dart
│   ├── home_page.dart
│   ├── detail_page.dart
│   ├── favorite_page.dart
│   ├── profile_page.dart
│   ├── login_page.dart
│   └── main.dart
├── test/
├── web/
├── pubspec.yaml
└── README.md
```

---

## 👥 Tim Pengembang

SecondHand dikembangkan oleh tim yang terdiri dari tujuh mahasiswa.

| No. | NIM | Nama Anggota |
|:---:|:---:|---|
| 1 | 429 | Andhika Annas |
| 2 | 391 | Eka Fajar Deny I |
| 3 | 396 | Bahtiar Abdulah K |
| 4 | 409 | Revaliza Aura N |
| 5 | 412 | Mutiara Nur H |
| 6 | 423 | Yesica Candra Ca |
| 7 | 432 | Dhea Sarrah A |

---

<div align="center">
  <strong>SECONDHAND</strong>
  <p><em>Drive Better, Buy Smarter.</em></p>
  <sub>Dikembangkan dengan Flutter.</sub>
</div>

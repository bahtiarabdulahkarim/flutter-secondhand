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

SecondHand mengusung tampilan showroom modern dengan perpaduan warna gelap, olive, dan emas. Fokus desainnya adalah menghadirkan pengalaman yang rapi, nyaman, dan berkesan premium tanpa terasa berlebihan.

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

**Alur data:** aplikasi Flutter berkomunikasi dengan layanan backend melalui API menggunakan Dio. MySQL digunakan sebagai basis data pada sisi backend. Aplikasi tidak sebaiknya terhubung langsung ke server MySQL menggunakan kredensial database yang ditanam di dalam aplikasi.

## Tampilan dan Identitas

SecondHand menggunakan identitas visual yang terinspirasi dari suasana showroom kendaraan modern.

- **Warna utama:** Olive — `#557128`
- **Warna aksen:** Lime — `#B6D477`
- **Aksen identitas:** Emas
- **Karakter desain:** modern, elegan, dan minimalis

> Tangkapan layar aplikasi dapat ditambahkan pada bagian ini setelah gambar final tersedia di repositori. README ini sengaja tidak menggunakan gambar contoh yang seolah-olah merupakan tampilan asli aplikasi.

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

## Persiapan Menjalankan Aplikasi

### Kebutuhan

- Flutter SDK **3.47.2** atau versi stabil yang sesuai dengan project.
- Dart SDK yang kompatibel dengan batasan versi pada `pubspec.yaml`.
- Konfigurasi Firebase dari pengelola project untuk fitur yang menggunakan Firebase.
- Perangkat atau browser untuk menjalankan aplikasi sesuai target platform.

**Tidak ingin memasang Android Studio?** APK rilis dapat dibuat melalui GitHub Actions. Android SDK diperlukan apabila ingin menjalankan atau membangun aplikasi Android secara langsung di komputer.

### 1. Unduh kode project

```bash
git clone https://github.com/bahtiarabdulhakim/flutter-secondhand.git
cd flutter-secondhand
```

### 2. Pasang dependensi

```bash
flutter pub get
```

### 3. Siapkan konfigurasi Firebase

Pastikan konfigurasi Firebase yang digunakan sesuai dengan project milik tim dan platform yang akan dijalankan. Mintalah berkas konfigurasi terbaru kepada pengelola Firebase project apabila diperlukan.

Jangan memasukkan private key, service account, kata sandi keystore, atau kredensial rahasia ke repositori publik.

### 4. Jalankan versi Web

```bash
flutter run -d chrome
```

Untuk menjalankan versi Android secara lokal, komputer perlu memiliki Android SDK yang sudah dikonfigurasi.

## Membuat APK Rilis melalui GitHub Actions

Repositori ini menyediakan workflow **Build SecondHand APK** untuk membuat APK rilis tanpa menjalankan proses build Android di komputer lokal.

1. Buka repositori SecondHand di GitHub.
2. Masuk ke tab **Actions**.
3. Pilih workflow **Build SecondHand APK**.
4. Tekan **Run workflow** dan pilih branch `main`.
5. Buka proses yang selesai dijalankan.
6. Pada bagian **Artifacts**, unduh berkas `SecondHand-Release-APK`.
7. Ekstrak berkas ZIP untuk mendapatkan `app-release.apk`.

Workflow menjalankan perintah `flutter build apk --release`, lalu mengunggah hasilnya sebagai artefak build. Artefak tersedia sesuai masa penyimpanan yang ditetapkan pada workflow.

## Pengembangan Selanjutnya

README ini akan diperbarui mengikuti perkembangan aplikasi, termasuk penambahan tangkapan layar final dan dokumentasi fitur yang sudah tersedia.

---

<div align="center">
  <strong>SECONDHAND</strong>
  <p><em>Drive Better, Buy Smarter.</em></p>
  <sub>Dikembangkan dengan Flutter.</sub>
</div>

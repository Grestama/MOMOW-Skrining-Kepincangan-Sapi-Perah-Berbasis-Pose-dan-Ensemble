# MOMOW — Every Step Matters.

MOMOW adalah aplikasi mobile **Android-native** berbasis **Flutter & Dart** untuk membantu peternak sapi perah rakyat, koperasi peternakan, dan petugas kesehatan hewan di Indonesia melakukan skrining awal potensi kepincangan (*lameness*) melalui analisis pola langkah sapi.

> **Penting:** Hasil MOMOW merupakan skrining awal, bukan diagnosis dokter hewan.

---

## Ringkasan Fitur Utama

- **Ramah Peternak (Bahasa Indonesia Alami):** Antarmuka bebas istilah teknis mesin pembelajaran di pengalaman utama pengguna, dilengkapi ikon + teks status yang jelas dan target sentuh minimal `48 dp`.
- **Maskot Asli "Momo":** Sapi perah Holstein ekspresif dengan 7 ekspresi (*welcoming*, *walkingHappily*, *thinking*, *providingGuidance*, *encouraging*, *celebrating*, *gentleConcern*) dan ilustrasi peternakan pastel.
- **Manajemen Ternak Lokal (`SQLite`):** Tambah, cari, saring, ubah, hapus profil sapi lengkap dengan foto lokal dan profil riwayat kesehatan per sapi.
- **Alur Pemeriksaan Terpandu:**
  1. Pemilihan sapi atau pendaftaran sapi baru.
  2. Panduan perekaman posisi samping dengan ilustrasi **Benar** vs **Kurang Tepat**.
  3. Antarmuka kamera dengan panduan bingkai tubuh sapi, pengatur waktu, unggah galeri, pratinjau video, dan **Mode Demonstrasi**.
  4. Pemrosesan jujur dengan progres langkah nyata (*Memeriksa kualitas rekaman...*, *Mengamati langkah sapi...*, *Menyusun hasil pemeriksaan...*).
  5. Halaman hasil yang menampilkan status yang mudah dipahami, diagram bagian gerak yang diamati (hanya jika didukung analisis nyata), langkah tindak lanjut, simpan riwayat, dan bagikan laporan.
- **MooCare Education (Offline):** 5 artikel ringkas mengenai tanda kepincangan, perawatan kuku, kebersihan kandang, lantai kandang aman, dan kapan menghubungi dokter hewan.
- **Privasi & Penyimpanan Lokal:** Seluruh data ternak, media lokal, dan riwayat pemeriksaan tersimpan secara lokal di perangkat dengan opsi **Reset data lokal**.

---

## Arsitektur Teknis & Integrasi Model ML

```text
lib/
├── core/
│   ├── database/          # SQLite schema & lifecycle (MomowDatabase)
│   ├── providers/         # Riverpod state management & screening session state
│   ├── router/            # GoRouter navigation & bottom nav shell
│   ├── storage/           # Local app-scoped media management
│   ├── theme/             # Palette, Plus Jakarta Sans typography, Material 3 theme
│   └── widgets/           # MomoMascot, MomowLogo, farm/anatomy illustrations, UI kit
└── features/
    ├── onboarding/        # Screen 01 Splash & Screen 02 Onboarding (3 slides)
    ├── home/              # Screen 03 Home & compact herd summary
    ├── cattle/            # Screen 04 Livestock CRUD & Screen 11 Cattle Health Profile
    ├── screening/         # Screens 05–09 + preprocessing, ONNX inference & video pipeline
    ├── history/           # Screen 10 Timeline & filters
    ├── education/         # Screen 12 MooCare offline articles
    └── profile/           # Screen 13 Farmer settings, privacy & research demo config
```

### Aset Model (`assets/models/`)

Diekstrak dari `MOMOW_Deployment.zip` dan diverifikasi SHA-256 saat runtime oleh `ModelConfigLoader`:

- `assets/models/random_forest.onnx`
- `assets/models/xgboost.onnx`
- `assets/models/lightgbm.onnx`
- `assets/models/feature_schema.json`
- `assets/models/model_config.json`

Data uji riset (`assets/demo/`):
- `assets/demo/sample_trajectories.json`
- `assets/demo/reference_predictions.json`
- `assets/demo/onnx_parity.csv`

### Pipeline Pemrosesan & Inferensi (`BovineFeatureExtractor` + `FlutterOnnxInferenceEngine`)

1. **Preprocessing (`preprocessing.py` parity):**
   - Interpolasi linear nilai hilang/non-finit per kolom (`limit_direction="both"`).
   - Pengurangan centroid per frame terhadap 9 titik anatomi sapi.
   - Normalisasi skala menggunakan median jarak radial (`max(median, 1e-6)`).
   - Resampling linear menjadi `90` frame × `18` kanal koordinat (`float32`).
2. **Ekstraksi 144 Fitur:**
   - Menggabungkan 18 kanal pose + 18 kanal delta temporal (delta frame pertama bernilai `0`).
   - Menghitung statistik `[mean, std (ddof=0), p10 (linear), p90 (linear)]` dalam urutan *statistic-major* (`36 × 4 = 144 float32`).
3. **Inferensi ONNX Runtime (`flutter_onnxruntime`):**
   - Memvalidasi integritas SHA-256, nama input (`features`), nama output (`probabilities`), serta uji awal tensor sebelum mengaktifkan inferensi.
   - Membaca tensor `probabilities` pada `positive_class_index` (`1`) — bukan output `label` mentah — dan menerapkan soft voting + aturan `threshold` / `label_rule` dari `model_config.json`.
   - Mendukung pilihan mode ensemble maupun model individual melalui sheet **Mode Demonstrasi & Validasi** di layar Profil (khusus keperluan uji riset).

### Catatan Pipeline Video & Pose Sapi

`model_config.json` menetapkan `"raw_video_supported": false`. Aplikasi **tidak** mengganti deteksi pose sapi dengan pose manusia dan **tidak** memalsukan hasil inferensi pada video kamera mentah. Untuk mengaktifkan analisis video mentah di masa depan:

1. Implementasikan kelas turunan `BovinePoseEstimator` (`lib/features/screening/domain/bovine_video_pipeline.dart`) yang mengekstrak 9 titik anatomi sapi berurutan (`LFHoof`, `RFHoof`, `LHHoof`, `RHHoof`, `Nose`, `HeadTop`, `Spine1`, `Spine2`, `Spine3`) menjadi matriks `[T, 18]`.
2. Daftarkan implementasi tersebut di `screeningOrchestratorProvider` dan set `raw_video_supported: true` pada `model_config.json` setelah teruji.

---

## Cara Build & Pengujian

### 1. Pasang Dependensi

```bash
flutter pub get
```

*(Catatan jaringan dengan proxy TLS korporat/sandbox: jika `pub get` menemui error sertifikat lokal, gunakan sertifikat root proxy melalui VM runtime atau `flutter pub get --offline` setelah cache tersedia.)*

### 2. Analisis Kode & Pengujian Otomatis

```bash
flutter analyze
flutter test
python tool/verify_onnx_parity.py
```

Pengujian paritas ONNX (`tool/verify_onnx_parity.py` dan `integration_test/onnx_parity_test.dart`) memverifikasi bahwa ekstraksi fitur Dart dan eksekusi model `.onnx` cocok dengan `demo/reference_predictions.json` (error fitur maks `3.58e-07`, error probabilitas ketat maks `2.38e-07`, dan `0` ketidakcocokan label pada 6 sampel demonstrasi).

### 3. Build Release APK Android

```bash
flutter build apk --release
python tool/verify_apk.py
```

APK rilis dihasilkan di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Atribusi Dataset & Penafian

- Sampel lintasan gerak demonstrasi berasal dari repositori riset `https://github.com/hrussel/lstm-lameness-detection` (harap patuhi ketentuan redistribusi dataset aslinya sebelum publikasi luas). Sampel demo berasal dari set pelatihan untuk demonstrasi alur kerja, bukan uji validasi eksternal.
- **Penafian:** MOMOW adalah alat bantu skrining awal dan pencatatan kesehatan ternak, bukan alat diagnosis medis maupun pengganti pemeriksaan langsung oleh dokter hewan.

# AI Challenge Pertemuan 11 — Local Storage (Offline Notes)

## 1. Identitas & Prompt Awal

- **Nama:** Shinta Nur Widya Wati
- **NIM:** 24.52.0001
- **Project:** Offline Notes (`store_data_nama` / `pml`)

**Prompt evaluasi penyimpanan lokal:**
> "Aplikasi Flutter Offline Notes: CRUD catatan + preferensi tema. Bandingkan SharedPreferences, Hive, sqflite, dan Drift. Kriteria: query, relasi, reaktivitas (stream), type-safety, boilerplate, testing. Beri rekomendasi final dalam 1 tabel, skema untuk 1000+ catatan, dan trade-off tiap pilihan."

---

## 2. Tabel Perbandingan Storage Lokal

| Kriteria | SharedPreferences | Hive | sqflite | Drift |
| :--- | :--- | :--- | :--- | :--- |
| **Query** | Tidak ada; hanya baca/tulis berbasis `key-value`. | Terbatas; filter/sort dilakukan di memori Dart atas isi *box*. | Penuh via SQL (`WHERE`, `ORDER BY`, `COUNT`, `LIMIT`, indeks). | Penuh via Dart query builder maupun SQL kustom yang terverifikasi. |
| **Relasi** | Tidak mendukung relasi antar data. | Tidak mendukung relasi SQL; referensi manual antar *box*. | Mendukung relasi penuh (`FOREIGN KEY`, `JOIN`, constraint). | Mendukung relasi penuh + *type-safe joins* di level kompilasi. |
| **Reaktivitas (Stream)** | Tidak ada stream bawaan. | Mendukung `box.watch()` untuk perubahan key/box. | Tidak ada stream bawaan; dikelola via state management (`AsyncNotifier`). | Mendukung `.watch()` / `.watchSingle()` reaktif langsung dari query SQL. |
| **Type-Safety** | Primitif terbatas (`bool`, `int`, `double`, `String`, `List<String>`). | Baik bila memakai `TypeAdapter` (butuh `build_runner`), atau `Map` dinamis. | Berbasis `Map<String, dynamic>`; perlu konversi & validasi di model (`Note.fromMap`). | Sangat tinggi; tabel dan hasil query diketik kuat via code generation. |
| **Boilerplate** | Sangat rendah. | Rendah untuk tipe dasar; sedang jika memakai `TypeAdapter`. | Sedang; butuh DDL SQL, `DatabaseHelper`, dan mapper model. | Tinggi di awal; butuh `drift_dev` dan `build_runner` untuk generate kode. |
| **Testing** | Mudah dengan `SharedPreferences.setMockInitialValues`. | Mudah dengan direktori sementara (`Hive.init` di path test). | Mudah dengan `FakeNoteRepository` (abstraksi repository) atau `sqflite_common_ffi`. | Sangat baik; mendukung in-memory `NativeDatabase.memory()` untuk pengujian query. |
| **Rekomendasi Peran** | **Dipilih** untuk preferensi ringan (`dark_mode`, `last_opened_at`). | **Ditolak** untuk catatan terindeks; cocok untuk cache objek sederhana. | **Dipilih** untuk penyimpanan catatan lokal (`notes` di `app_database.db`). | **Alternatif lanjutan** jika aplikasi berkembang menjadi banyak tabel & relasi kompleks. |

---

## 3. Verifikasi & Keputusan Final

### Penolakan SharedPreferences untuk Koleksi Catatan
Menyimpan daftar catatan ke dalam `SharedPreferences` (misalnya dalam bentuk string JSON tunggal) **ditolak** karena:
1. **Rapuh pada data yang tumbuh:** setiap kali menambah, mengubah, atau menghapus 1 catatan, seluruh string JSON harus di-*encode* ulang dan ditulis ulang secara penuh.
2. **Tidak ada query & sorting native:** pengurutan berdasarkan `updated_at` maupun penghitungan catatan belum tersinkron (`dirty = 1`) harus membongkar seluruh list di memori.
3. **Tidak mendukung update parsial:** operasi seperti menandai seluruh baris kotor menjadi tersinkron (`markAllSync`) rawan inkonsistensi dan bottleneck I/O.

### Keputusan Final Arsitektur Penyimpanan
Project ini memisahkan penyimpanan sesuai karakteristik datanya:
1. **SharedPreferences (`lib/data/prefs.dart` — `PrefsRepository`)**
   Digunakan khusus untuk preferensi ringan berbasis key-value: `dark_mode` (`bool`) dan `last_opened_at` (`String` ISO-8601).
2. **sqflite (`lib/data/local/db.dart` — `DatabaseHelper.instance` & `lib/data/repository/note.dart` — `NoteRepository`)**
   Digunakan untuk menyimpan data terstruktur pada tabel `notes` di file `app_database.db`.
   - **Alasan memilih `sqflite` dibanding `Drift`:** untuk aplikasi skala 1 tabel (`notes`), `sqflite` jauh lebih ringkas karena tidak memerlukan `build_runner` maupun pipeline code generation yang memperlambat iterasi pengembangan.
   - **Alasan memilih `sqflite` dibanding `Hive`:** kebutuhan aplikasi meliputi pengurutan `ORDER BY updated_at DESC, id DESC`, penghitungan `SELECT COUNT(*) FROM notes WHERE dirty = 1`, dan update parsial `UPDATE notes SET dirty = 0 WHERE dirty = 1` saat sinkronisasi. Dengan SQLite/`sqflite`, seluruh operasi tersebut dieksekusi langsung di engine database tanpa memuat seluruh objek catatan ke memori Dart.
3. **Reaktivitas melalui Riverpod (`AsyncNotifier`)**
   Karena `sqflite` tidak menyediakan stream reaktif bawaan dari tabel SQLite, reaktivitas pada project ini ditangani di lapisan state melalui `noteAsyncProvider` (`lib/state/note.dart` dengan helper `_persist`) dan `darkModeProvider` (`lib/state/dark_mode.dart`). Setiap mutasi lokal (`create`, `updateNote`, `delete`, `markAllSync`) memperbarui state UI secara konsisten setelah operasi database selesai, sementara logika simulasi koneksi & sinkronisasi dipisahkan di `lib/data/sync.dart`.

---

## 4. Skema Database untuk 1.000+ Catatan

Skema berikut selaras dengan struktur tabel `notes` pada `lib/data/local/db.dart`, dilengkapi indeks pada kolom `updated_at` dan `dirty` untuk menjaga performa pembacaan dan antrean sinkronisasi saat jumlah catatan melebihi 1.000 baris:

```sql
CREATE TABLE notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  dirty INTEGER NOT NULL DEFAULT 1
);

-- Mempercepat pengurutan daftar catatan terbaru (ORDER BY updated_at DESC)
-- serta mendukung resolusi konflik last-write-wins berdasarkan timestamp terbaru.
CREATE INDEX idx_notes_updated_at ON notes (updated_at DESC);

-- Mempercepat pencarian antrean catatan yang belum tersinkron (WHERE dirty = 1)
-- pada operasi countDirty() dan markAllSync().
CREATE INDEX idx_notes_dirty ON notes (dirty);
```

> **Catatan implementasi:** Pada versi awal (`databaseVersion = 1` di `lib/data/local/db.dart`), tabel `notes` sudah aktif dengan kolom `id`, `title`, `body`, `updated_at`, dan `dirty`. Penambahan `CREATE INDEX` di atas dapat langsung disisipkan pada `onCreate` maupun migrasi `onUpgrade` ke versi 2 saat kapasitas data meningkat ke 1.000+ baris:
> - `idx_notes_updated_at` menghindari *full table sort* saat memuat daftar catatan terurut (`ORDER BY updated_at DESC, id DESC`) serta mempercepat perbandingan timestamp pada strategi resolusi konflik *last-write-wins*.
> - `idx_notes_dirty` membatasi pemindaian hanya pada baris dengan `dirty = 1` saat menghitung indikator belum tersinkron (`countDirty()`) maupun menjalankan sinkronisasi batch (`markAllSync()`).

---

## 5. Trade-off Tiap Pilihan

- **SharedPreferences**
  - *Kelebihan:* API sangat sederhana, hampir tanpa setup, ideal untuk flag dan metadata kecil (`dark_mode`, `last_opened_at`).
  - *Kekurangan:* Tidak mendukung query, relasi, indeks, maupun transaksi; performa menurun drastis jika dipakai untuk koleksi data besar.
- **Hive**
  - *Kelebihan:* Akses baca/tulis objek lokal sangat cepat (NoSQL key-value/box), mendukung `watch()`, dan bekerja lintas platform termasuk web.
  - *Kekurangan:* Tidak ada query SQL/agregasi/JOIN; penyaringan dan pengurutan ratusan/ribuan catatan tetap memuat data ke memori Dart, dan model kustom butuh `TypeAdapter` + `build_runner`.
- **sqflite**
  - *Kelebihan:* Menggunakan SQLite standar dengan dukungan penuh SQL, indeks, transaksi ACID, migrasi versi terstruktur, serta tanpa *build step* `build_runner`.
  - *Kekurangan:* Query ditulis sebagai string SQL atau map (`Map<String, dynamic>`) sehingga kesalahan nama kolom baru terdeteksi saat runtime/testing, dan tidak memiliki reactive stream bawaan.
- **Drift**
  - *Kelebihan:* *Compile-time type-safety* untuk query SQL, dukungan `.watch()` reaktif bawaan, migrasi skema terstruktur, dan sangat kuat untuk aplikasi kompleks multi-tabel.
  - *Kekurangan:* Konfigurasi awal lebih berat, bergantung pada `build_runner` setiap ada perubahan skema/tabel, serta menambah kompleksitas yang kurang efisien untuk kebutuhan 1 tabel sederhana.

---

## 6. Hasil Verifikasi & Testing Aktual

Verifikasi statis dan unit testing dijalankan pada workspace setelah seluruh implementasi selesai (menggunakan `FakeNoteRepository` di `test/note_repository_test.dart` tanpa menyentuh database SQLite asli):

### Output `flutter analyze`

```text
Analyzing store_data_nama...                                    
No issues found! (ran in 5.5s)
```

### Output `flutter test`

```text
00:00 +0: loading C:/Users/USER/Documents/JOKI/Pemrograman Mobile Lanjut/store_data_nama/test/note_repository_test.dart
00:00 +0: Note model & FakeNoteRepository parsing Note.fromMap aman terhadap nilai null
00:00 +1: Note model & FakeNoteRepository flag dirty bertahan (true) saat dibuat, diparsing, dan diubah lokal
00:00 +2: Note model & FakeNoteRepository noteAsyncProvider mengembalikan AsyncData saat sukses
00:00 +3: Note model & FakeNoteRepository noteAsyncProvider mengembalikan AsyncError saat repository gagal
00:00 +4: All tests passed!
```

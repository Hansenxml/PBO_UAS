# Quizify Hub

Gabungan tiga aplikasi Flutter dalam satu proyek dengan **satu halaman login**.

| Tab | Asal | Database |
|---|---|---|
| **Kuis** | `flutter_quiz_pbo` | SQLite (lokal) |
| **Elektro** | `firebase1` | Firebase Auth + Cloud Firestore |
| **Deteksi** | `8.zip` (YOLOv11 TFLite) | tidak ada (model di `assets/`) |

Proyek dasarnya adalah `firebase1`, sehingga `applicationId` tetap `com.example.firebase1`
dan cocok dengan `android/app/google-services.json` (project Firebase `pbopertemuan9`).

## Menjalankan

```bash
flutter pub get
flutter run          # Android (emulator/perangkat)
```

Target utama: **Android**. `sqflite` dan `tflite_flutter` tidak berjalan di web.

## Alur login & session

Satu form login (dari aplikasi Kuis) menghubungkan dua database sekaligus:

1. Pengguna mengisi **username atau email** + password.
2. Password dicek ke **SQLite**; lalu akun yang sama masuk ke **Firebase Auth**.
   - Jika akun Firebase belum ada, dibuat otomatis (email + password yang sama).
   - Akun lama tanpa email memakai email turunan `username@quizify.app`.
   - Admin bawaan: `admin` / `admin123` (email `admin@quizify.app`).
3. Jika yang dimasukkan adalah email yang **hanya ada di Firebase** (mis. akun dari
   dosen yang dulu dipakai di Elektro), profil pengguna kuis dibuat otomatis di SQLite.
4. Id user disimpan di `SharedPreferences` sebagai **session**; sesi Firebase dipertahankan
   oleh SDK-nya. Saat aplikasi dibuka lagi, `AuthService.restoreSession()` memeriksa
   keduanya dan langsung membuka tab utama tanpa login ulang.
5. **Logout** (tombol di tab Kuis > Profil, atau ikon logout di Elektro) menutup
   SQLite-session dan Firebase sekaligus.

Pendaftaran akun baru (tombol *Buat Akun Pengguna*) kini meminta email dan membuat akun
di Firebase **dan** SQLite.

## Struktur

```
lib/
├── main.dart            # init Firebase + SQLite
├── app.dart             # restore session -> Login atau MainShell
├── screens/main_shell.dart   # 3 tab utama
├── services/auth_service.dart # login terpadu + session
├── core/ models/ services/ screens/ widgets/   # modul Kuis
├── elektro/             # modul Elektro (home_screen, crud/, tema)
├── deteksi/             # modul YOLO (detection_screen.dart)
└── api/                 # contoh REST API bawaan firebase1 (belum dipasang di tab)
```

## Perubahan penting pada kode asli

- SQLite naik ke **versi 2**: kolom `users.email` + unique index (migrasi otomatis dari v1).
- Navigasi internal Kuis dipindah dari bottom bar ke **tab atas**, agar tidak ada dua bottom bar.
- Tiap tab memakai tema aslinya (Kuis ungu, Elektro amber, Deteksi teal).
- Halaman login & `auth_service.dart` milik Elektro dihapus (diganti login terpadu).
- YOLO: `MaterialApp` dibuang, label dimuat via `rootBundle`, interpreter di-`close()` saat dispose.
- `AndroidManifest.xml`: ditambah izin `INTERNET` (dibutuhkan Firebase pada build release).
- Paket `ultralytics_yolo` dan `camera` dari 8.zip tidak ikut karena tidak diimpor kode.

## Syarat di Firebase Console

- Authentication > Sign-in method: **Email/Password** aktif.
- Authentication > Settings: **User sign-up** tidak dinonaktifkan (dibutuhkan pembuatan akun otomatis).
- Query Elektro (`userId` + urut `tanggal`) membutuhkan composite index Firestore, sama seperti sebelumnya.

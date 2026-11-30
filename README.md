# DayFlow

DayFlow adalah aplikasi produktivitas dan kolaborasi berbasis Flutter untuk Android.

## Status implementasi

Tahap 1–2 (fondasi Firebase dan autentikasi):
- Firebase Core initialization.
- Firebase Authentication: register, login, logout, dan reset password.
- Pembuatan profil pengguna pada Cloud Firestore.
- Auth gate untuk menjaga halaman aplikasi berdasarkan status login.
- Profil membaca identitas dari akun Firebase.

Modul task, kalender, FileVault, workspace, chat, dan notifikasi masih dalam tahap berikutnya. Beberapa layar lama masih berisi data contoh dan belum boleh dianggap tersimpan ke cloud.

## Persiapan Windows + VS Code

Pastikan Flutter, Android SDK, dan Android toolchain sudah terpasang:

```powershell
flutter doctor
```

Buka terminal pada folder project, kemudian jalankan:

```powershell
flutter create --org com.sonysuhadi --project-name dayflow .
flutter pub get
```

Jika folder `android/` sudah ada dan kamu tidak ingin membuat ulang konfigurasi platform, jangan jalankan `flutter create .` lagi. Lanjutkan ke langkah Firebase.

## Konfigurasi Firebase (wajib sebelum run)

1. Buka https://console.firebase.google.com/ dan buat project bernama DayFlow.
2. Tambahkan aplikasi Android dengan package name `com.sonysuhadi.dayflow`.
3. Pada Firebase Console → Authentication → Sign-in method, aktifkan **Email/Password**.
4. Pada Firestore Database, buat database (mulai dengan production mode).
5. Install Firebase CLI dan login:

```powershell
npm install -g firebase-tools
firebase login
```

6. Aktifkan FlutterFire CLI:

```powershell
dart pub global activate flutterfire_cli
```

7. Dari root project jalankan:

```powershell
flutterfire configure --project=ID_PROJECT_FIREBASE
```

Pilih Android dan project Firebase yang baru dibuat. Perintah ini akan mengganti `lib/firebase_options.dart` sementara dengan konfigurasi project yang benar.

8. Deploy Firestore Rules dari root project (pastikan Firebase CLI sedang memakai project yang benar):

```powershell
firebase use ID_PROJECT_FIREBASE
firebase deploy --only firestore:rules
```

File rules ada di `firebase/firestore.rules`. Untuk deployment CLI, buat `firebase.json` dengan konfigurasi Firestore atau gunakan Firebase Console → Firestore → Rules dan salin rules tersebut. Jangan membuka akses database untuk semua pengguna.

9. Jalankan aplikasi:

```powershell
flutter clean
flutter pub get
flutter run
```

## Pengujian tahap 1–2

1. Buat akun baru dari halaman Daftar.
2. Periksa Firebase Console → Authentication → Users, pastikan akun tercatat.
3. Periksa Firestore → `users/{uid}`, pastikan profil dibuat.
4. Tutup dan buka kembali aplikasi; akun harus tetap login.
5. Buka Profile dan lakukan Sign out.
6. Login kembali menggunakan akun yang sama.
7. Uji Lupa password dengan alamat email yang valid.

## Struktur penting

```text
lib/
  main.dart
  app.dart
  firebase_options.dart
  core/
    auth/auth_gate.dart
    theme/app_theme.dart
    widgets/
  features/
    auth/data/auth_service.dart
    auth/presentation/auth_page.dart
    dashboard/
    tasks/
    calendar/
    files/
    chat/
    workspace/
    profile/
firebase/
  firestore.rules
  storage.rules
```

## Keamanan

- Jangan menaruh service-account private key di aplikasi Flutter.
- `firebase_options.dart` berisi konfigurasi client Firebase, bukan service-account private key. Jangan pernah memasukkan credential Admin SDK ke aplikasi.
- Rules saat ini hanya fondasi profil pengguna. Rules untuk task, file, workspace, dan chat akan ditambahkan dan diuji per modul.
- Sebelum APK dibagikan, uji rules dengan Firebase Emulator Suite dan dua akun berbeda.

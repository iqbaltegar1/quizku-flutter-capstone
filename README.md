# QuizKu - Quiz & Assessment Platform

Aplikasi Android Flutter (Dart) untuk platform Quiz & Assessment dengan arsitektur HYBRID: SQLite sebagai database utama (offline-first) dan Supabase sebagai backend tambahan (leaderboard & backup skor).

## Project Submission

- **Nama**: Iqbal Tegar Pratama
- **NIM**: A11.2023.14969
- **Kelas**: Pemrograman Perangkat Bergerak Kamis Malam

## Demo Screenshots

![Home Screen](assets/screenshots/Home_Screen.png.jpeg)
![Quiz List](assets/screenshots/QuizList.png.jpeg)
![Quiz Management](assets/screenshots/QuizManagement.png.jpeg)
![Create Quiz](assets/screenshots/CreateQuiz.png.jpeg)
![Create Question](assets/screenshots/CreateQuestion.png.jpeg)
![Edit Question](assets/screenshots/EditQuestion.jpeg)
![History](assets/screenshots/History.png.jpeg)
![Quiz Analytics History](assets/screenshots/QuizAnalyticsHistory.png.jpeg)
![Quiz Analytics Leaderboard](assets/screenshots/QuizAnalyticsLeaderboard.png.jpeg)
![Quiz Analytics Performance](assets/screenshots/QuizAnalyticsPerformace.png.jpeg)
![Quiz Analytics Badges](assets/screenshots/QuizAnalyticsBadges.png.jpeg)
![Profil Pengguna](assets/screenshots/ProfilPengguna.jpeg)
![Supabase](assets/screenshots/supabase.png.jpeg)


## Download APK/AAB

Jika sudah membuild release, upload file APK/AAB (mis. Google Drive / Dropbox) dan taruh link di bawah:

- APK (release): <https://drive.google.com/drive/folders/1RQlgL3xqQIPQsn0jBfTFjDGY5PeAyeJ0?usp=sharing>
- AAB (release): <link_download_aab>

Cantumkan checksum (sha256) jika ingin verifikasi integritas.

## Video Presentasi

Tambahkan link video presentasi (YouTube / Google Drive) atau catat lokasi upload di KULINO:

- Video Presentasi: <https://youtu.be/ZTFz6x9_uD0?si=beWBY7DaSUSFqiWG>

## API Documentation

Jika aplikasi menggunakan Supabase atau REST API, tambahkan ringkasan endpoint / contoh request-response atau file `API.md` / `openapi.yaml` di repo. Contoh minimal:

- Endpoint: `POST /leaderboard` — body: `{ "user": "name", "score": 123 }`
- Table (Supabase): `leaderboard(id, user_name, score, created_at)`

Tambahkan file `API.md` jika ada dokumentasi lebih lengkap.

## Pre-Submission Checklist

- [ ] README mengandung 5+ screenshot
- [ ] Link APK/AAB tersedia
- [ ] Link Video Presentasi tersedia
- [ ] Database schema didokumentasikan
- [ ] API docs tersedia (jika menggunakan backend)
- [ ] Instruksi build & install release tercantum

## Fitur Utama

### Quiz Management

- ✅ CRUD Quiz & Soal (Create, Read, Update, Delete)
- ✅ Kategori Quiz
- ✅ Tingkat Kesulitan (Easy, Medium, Hard)
- ✅ Time Limit (batas waktu)
- ✅ Soal berbasis foto (menggunakan kamera atau gallery)

### Quiz Session

- ✅ Kuis pilihan ganda (A, B, C, D)
- ✅ Timer countdown
- ✅ Resume session (dapat dilanjutkan)
- ✅ Instant score (skor langsung)
- ✅ Review jawaban setelah selesai
- ✅ Detail hasil kuis

### Analytics & Leaderboard

- ✅ Riwayat kuis lengkap
- ✅ Grafik performa (menggunakan fl_chart)
- ✅ Badge system (achievement)
- ✅ Leaderboard lokal (SQLite)
- ✅ Leaderboard global (Supabase - optional)
- ✅ Export CSV/PDF

### Teknologi

- ✅ Material 3 Design
- ✅ UI Modern & Responsif
- ✅ State Management (Provider)
- ✅ Offline-first architecture
- ✅ SQLite untuk database lokal
- ✅ Supabase untuk leaderboard global (opsional)

## Database Schema

### Quizzes

- id (INTEGER PRIMARY KEY)
- title (TEXT)
- category (TEXT)
- difficulty (TEXT)
- time_limit (INTEGER)
- photo_url (TEXT, nullable)

### Questions

- id (INTEGER PRIMARY KEY)
- quiz_id (INTEGER, FOREIGN KEY)
- question_text (TEXT)
- question_photo (TEXT, nullable)
- option_a (TEXT)
- option_b (TEXT)
- option_c (TEXT)
- option_d (TEXT)
- correct_answer (TEXT)

### Quiz_Sessions

- id (INTEGER PRIMARY KEY)
- quiz_id (INTEGER, FOREIGN KEY)
- user_name (TEXT)
- score (REAL)
- completed_at (TEXT)
- duration (INTEGER)
- photo_profile (TEXT, nullable)

### Question_Results

- id (INTEGER PRIMARY KEY)
- session_id (INTEGER, FOREIGN KEY)
- question_id (INTEGER, FOREIGN KEY)
- user_answer (TEXT)
- is_correct (INTEGER)

## Instalasi

1. Clone repository ini
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. (Optional) Konfigurasi Supabase:

   - Buka `lib/config/supabase_config.dart`
   - Masukkan Supabase URL dan Anon Key
   - Set `enabled = true`
   - Buat table `leaderboard` di Supabase sesuai schema

4. Jalankan aplikasi:
   ```bash
   flutter run
   ```

## Dependencies

- `sqflite`: SQLite database
- `path_provider`: File system access
- `image_picker`: Camera & gallery access
- `fl_chart`: Charts & graphs
- `provider`: State management
- `supabase_flutter`: Supabase integration (optional)
- `pdf`: PDF generation
- `csv`: CSV export
- `permission_handler`: Permissions handling
- `share_plus`: File sharing
- `intl`: Internationalization & date formatting
- `shared_preferences`: Local preferences storage

## Struktur Project

```
lib/
├── config/
│   └── supabase_config.dart    # Supabase configuration
├── models/
│   ├── quiz.dart                # Quiz model
│   ├── question.dart            # Question model
│   ├── quiz_session.dart        # Quiz Session model
│   └── question_result.dart     # Question Result model
├── screens/
│   ├── home_screen.dart         # Home screen
│   ├── quiz_management_screen.dart
│   ├── create_edit_quiz_screen.dart
│   ├── question_list_screen.dart
│   ├── create_edit_question_screen.dart
│   ├── quiz_selection_screen.dart
│   ├── quiz_session_screen.dart
│   ├── quiz_result_screen.dart
│   └── analytics_screen.dart
└── services/
    ├── database_service.dart    # SQLite service
    └── supabase_service.dart    # Supabase service
```

## Catatan Penting

- Aplikasi bekerja **offline-first** - tidak memerlukan internet untuk berfungsi
- Supabase hanya digunakan untuk leaderboard global dan backup skor (opsional)
- Semua data disimpan lokal di SQLite
- Foto soal disimpan sebagai path file lokal

## Lisensi

MIT License

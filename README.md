# Lovers Style — MVP

Couple tracker **dengan izin berdua**. 3 fitur inti:

1. **Pairing kode 6 huruf** — jarak jauh, tanpa kontak, tanpa QR
2. **Lihat pasangan** — peta, baterai, kecepatan, status manual
3. **Notif custom** — "WOY TIDUR DAH MALEM" → HP pasangan bunyi + getar + popup

UI dark iOS-style, gradient merah-ungu, 6 preset wallpaper.

## Fitur yang sengaja ditunda (update berikutnya)
- Kamera check-in VIP
- Background service (notif masuk saat app benar-benar ditutup)
- Geofence, SOS, TTS suara
- Fitur-fitur ini butuh plugin berat yang bentrok di Gradle — dipisah supaya MVP stabil dulu.

## Cara Build
1. Pastikan `lib/config.dart` sudah diisi URL + anon key Supabase.
2. Jalankan `supabase_schema.sql` di **SQL Editor**.
3. Aktifkan **Authentication → Providers → Anonymous Sign-Ins**.
4. Push ke `main`. Actions otomatis build.
5. Download `app-arm64-v8a-release.apk` dari tab **Actions → Artifacts**.
6. Install di dua HP. Login → pairing → jalan.

## Izin yang perlu di-allow di HP
- Lokasi (Saat digunakan)
- Notifikasi (Android 13+)

## Catatan
- Baterai & lokasi di-update tiap 10 detik **selagi aplikasi terbuka** (di foreground). Kalau aplikasi ditutup total, tracking berhenti. Background service penuh masuk update berikutnya.
- Notif "Ting": pakai bunyi notifikasi default sistem Android + getar + popup full-screen saat app terbuka.

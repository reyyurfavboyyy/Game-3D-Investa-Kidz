# Tingkat kesulitan Game Investa Kidz

## Memulai
Pilih **Mulai Petualangan**, lalu salah satu level:
- **Easy (mudah):** materi dasar dan petunjuk strategi sebelum menjawab.
- **Normal (sedang):** materi menengah, misalnya pecahan dan geometri.
- **Hard (sulit):** soal penalaran yang lebih menantang, misalnya perbandingan, persen dan skala.

Ketiga level tetap berisi dua sesi sekolah, dua praktik kota, quest sampingan serta pergantian hari. Waktu tidak membatasi jawaban. Semua penjelasan sesudah menjawab dan kesempatan mengulang pelajaran sekolah tetap ada.

## Teknis dan kompatibilitas
- scripts/difficulty.gd merupakan satu sumber label, kunci level, dan petunjuk Easy.
- Bank soal di data/questions.json, data/daily_city_questions.json, dan data/scheduled_school_questions.json telah memiliki tiga kelompok materi. Kunci internal "4", "5", "6" tetap dipetakan ke Easy, Normal, Hard agar ID soal dan save lama tidak berubah. Pilihan level memilih kelompok berbeda, bukan hanya mengganti tulisan.
- Praktik IPA, pasar, keselamatan jalan, dan festival menggunakan kelompok materi yang sama sesuai level. Bank soal asli dan kunci jawaban tidak diacak ulang selain mekanisme kuis yang telah ada.
- Save versi 1 tetap memuat grade (ID kelompok materi) dan save baru menambahkan difficulty: easy/normal/hard. Save lama tanpa difficulty diterima dan nama level ditampilkan otomatis; jika difficulty ada tetapi tidak cocok, validasi menolak data yang tidak konsisten. Tidak ada penghapusan slot atau reset progres akibat migrasi level.
- HUD, papan kelas, jurnal, dialog kuis, praktik, rapor, sertifikat dan kartu Lanjutkan menggunakan nama level.
- Format catatan belajar lama dan perhitungan skor tetap kompatibel. Peningkatan soal Normal setelah hari keempat menggunakan soal dua langkah.

## Pengujian
tests/difficulty_test.gd memeriksa ketiga tombol menu, kelompok soal, petunjuk Easy, jurnal/rapor, praktik dan pemuatan save lama dengan profil terisolasi.

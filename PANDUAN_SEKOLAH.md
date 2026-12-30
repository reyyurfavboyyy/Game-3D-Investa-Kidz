# Game Investa v16 — Bab 1: Hari Sekolah

Konsep kehidupan sekolah dan eksplorasi kota, dengan fokus pembelajaran, tanggung jawab, dan kerja sama. Inspirasi struktur permainan sekolah/open-world, bukan menyalin cerita, karakter, atau aset game lain.

## Alur bermain saat ini (diperbarui v20)
1. Menu utama > Mulai Petualangan > pilih Easy, Normal, atau Hard. Karakter mulai di ruang kelas SD Investa.
2. Temui Bu Mirna dengan F. Jawab 3 soal sesuai kelas. Jika salah, penjelasan diberikan dan soal dapat dicoba lagi sampai benar.
3. Temui Raka di halaman. Terima tugas mengambil buku, temui Pak Deni di perpustakaan, lalu serahkan buku kepada Raka.
4. Temui Siti di lapangan, terima tugas piket, ambil 3 kertas sampah dengan F, lalu laporkan kepada Siti.
5. Total 5 tugas selesai (3 latihan + 2 kegiatan sosial). Bel pulang otomatis berbunyi dan cutscene dimulai. Tidak diperlukan izin Pak Arif.
6. Gerbang membuka otomatis saat cutscene; sebelum itu collision fisik menghalangi pemain. Berjalan keluar gerbang memicu Bab 2: Kota Ilmu.
7. Pilih Jelajahi Kota Ilmu; 12 quest utama dan 8 side quest lama tersedia dengan skor/XP terpisah.

J = jurnal tugas, M = denah tekstual sekolah, F = bicara/ambil, Esc = pause & save. Saat sekolah, minimap kota disembunyikan. Enam NPC sekolah, ruang kelas, perpustakaan, lapangan, bangku, penjaga, gerbang, dan lingkungan luar dibuat sebagai scene kampus terpisah. Perpindahan lewat gerbang mengaktifkan kota lama, bukan sambungan peta bebas tanpa perpindahan.

## Penyimpanan
Slot lokal lama (v15 atau sebelumnya) masih dapat dimuat dan melanjutkan open world. Untuk mencoba prolog, pilih Mulai Petualangan, bukan Lanjutkan. Save lama tidak diganti hingga pemain menyimpan sesi baru. Saat di sekolah, JSON menyimpan tiga status latihan, status buku, piket, daftar kertas, status gerbang, dan posisi relatif sekolah. Save saat di kota tetap kompatibel dengan format lama.

## Implementasi
- scenes/school.tscn dan scripts/school_campus.gd: geometri, NPC, collider, gerbang, status tugas, alur bel pulang.
- data/school_questions.json: 9 soal baru, 3 per kelas; soal Matematika, IPA, karakter/pengetahuan umum.
- scripts/main.gd: mengatur chapter, percakapan/kuis sekolah, perpindahan kamera, save/load dan transisi kota.
- ui_manager.gd, map_manager.gd, home_screen.gd: HUD sekolah, jurnal, denah, pilihan dialog, layar Bab 2 dan ringkasan save.
- save_manager.gd: validasi data sekolah opsional, mempertahankan save lama.
- tests/school_test.gd: menu, collision gerbang, percakapan F, jawaban salah/benar, buku, 3 kertas, laporan, save/load, dan transisi. Tes regresi kota menguji chapter kota secara terpisah; slot asli tidak disentuh.

Buka project.godot menggunakan Godot 4.8. F8 lalu F5. Pilih Mulai Petualangan untuk alur baru.
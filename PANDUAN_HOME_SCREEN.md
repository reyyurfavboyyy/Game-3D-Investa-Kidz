# Game Investa v14 — Home Screen

Menu awal tidak lagi langsung menampilkan soal/pemilihan kelas. Home menampilkan model karakter asli, lingkungan kota 3D yang aktif, dan kamera sinematik khusus. Karakter/NPС tidak dipindah dan kontrol pemain terkunci selama menu. Kamera gameplay kembali aktif ketika mulai level baru atau memuat save.

- LANJUTKAN: membaca save lokal jika valid. Kartu SAVE TERAKHIR memperlihatkan empat baris: hari/jam, level/skor/XP, misi utama/sampingan, serta tanggal Indonesia tanpa detik. Nilai berasal dari save yang tervalidasi, bukan contoh tetap.
- Judul kartu tetap SAVE TERAKHIR; jika semua misi selesai penghitung menampilkan totalnya. Tidak ada reset save otomatis.
- MAIN BARU: submenu EASY, NORMAL, HARD. Jika ada save, konfirmasi diperlukan sesudah memilih level. BATAL kembali ke pilihan level tanpa mengubah slot lama. Slot dapat diperbarui setelah peristiwa autosave saat bermain atau lewat simpan manual.
- Pengaturan: slider musik/efek suara tersinkron dengan pause dan tetap memakai audio_settings.cfg terpisah.
- CARA MAIN: daftar kontrol. Keluar: konfirmasi. Kembali/Esc menutup submenu.
- UI memakai Control/CanvasLayer dengan gradien, tombol fokus/hover, lebar judul dan tombol yang menyesuaikan jendela, serta kartu progres dengan jarak aman dari tepi bawah. Nama proyek tampil sebagai Petualangan Kota Ilmu - Investa Kidz. Pengaturan custom_user_dir_name mempertahankan folder user:// sebelumnya agar save dan pengaturan audio lama tetap terbaca.
- scripts/home_screen.gd: elemen UI, navigasi, status save, interaksi. scripts/home_camera.gd: kamera sinematik, ayunan halus dan fill light yang mati selama gameplay.
- scripts/ui_manager.gd: menghubungkan home ke dialog/pause. main.gd: mengaktifkan kamera yang benar. audio_manager.gd: musik menu dan ambience game.
- tests/home_screen_test.gd: uji menu baru, tidak ada save, pengaturan, panduan, konfirmasi, pilihan level, kamera, HUD dan ketahanan save.

Buka project.godot di Godot 4.8 lalu F8/F5. File save pengguna tidak dicantumkan dalam ZIP. Semua aset v13 tetap tersedia.

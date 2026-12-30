# Game Investa v14 — Home Screen

Menu awal tidak lagi langsung menampilkan soal/pemilihan kelas. Home menampilkan model karakter asli, lingkungan kota 3D yang aktif, dan kamera sinematik khusus. Karakter/NPС tidak dipindah dan kontrol pemain terkunci selama menu. Kamera gameplay kembali aktif ketika mulai level baru atau memuat save.

- Lanjutkan: membaca save lokal jika valid, memperlihatkan level, skor, progres utama dan sampingan, XP, waktu save, serta indikator progres.
- Jika semua misi utama dan sampingan selesai, kartu menampilkan SEMUA MISI SELESAI. Tidak ada reset save otomatis.
- Mulai Petualangan: submenu Easy, Normal, Hard. Membuka menu atau memilih level tidak langsung menghapus save lama. Slot dapat diperbarui setelah peristiwa autosave saat bermain atau lewat simpan manual.
- Pengaturan: slider musik/efek suara tersinkron dengan pause dan tetap memakai audio_settings.cfg terpisah.
- Cara Bermain: daftar kontrol. Keluar: konfirmasi. Kembali/Esc menutup submenu.
- UI memakai Control/CanvasLayer dengan gradien, tombol fokus/hover, lebar judul dan tombol yang menyesuaikan jendela, serta kartu progres dengan jarak aman dari tepi bawah. Nama aplikasi internal tetap sama agar lokasi save lama tidak berubah.
- scripts/home_screen.gd: elemen UI, navigasi, status save, interaksi. scripts/home_camera.gd: kamera sinematik, ayunan halus dan fill light yang mati selama gameplay.
- scripts/ui_manager.gd: menghubungkan home ke dialog/pause. main.gd: mengaktifkan kamera yang benar. audio_manager.gd: musik menu dan ambience game.
- tests/home_screen_test.gd: uji menu baru, tidak ada save, pengaturan, panduan, konfirmasi, pilihan level, kamera, HUD dan ketahanan save.

Buka project.godot di Godot 4.8 lalu F8/F5. File save pengguna tidak dicantumkan dalam ZIP. Semua aset v13 tetap tersedia.

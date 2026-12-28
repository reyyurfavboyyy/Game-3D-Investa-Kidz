# Kegiatan istirahat dan kantin sekolah

Saat bel istirahat pukul 09.00, 10 murid kelas yang sebelumnya hanya berdiri di halaman dibagi menjadi kelompok aktivitas. Empat murid berlari, menerima, dan mengoper bola di lapangan; tiga murid berjalan mengantre ke kantin, membeli camilan dan memakannya di area aman; tiga murid lain mengobrol atau berjalan santai. Murid yang sudah mempunyai tugas bantuan/piket tetap bisa ditemui. Tas mereka tetap berada di meja/rak.

Aktivitas berulang mengikuti waktu simulasi, bukan perubahan angka jam. Jadi walaupun waktu sekolah berhenti sementara di pukul 10.00 untuk memberi kesempatan pemain menuntaskan aktivitas opsional, murid terus bergerak. Bel masuk mengakhiri aktivitas dan mengembalikan siswa ke tempat duduk.

## Kantin Bu Rini
- Hanya buka pada fase istirahat. Dekati bagian depan konter di sebelah kiri halaman dan tekan F.
- Pemain memperoleh uang saku simulasi Rp10.000 per hari. Pilih roti Rp3.000, susu Rp4.000, air Rp2.000 atau pisang Rp2.500.
- Menu memverifikasi saldo, menunjukkan struk, menolak pembelian jika uang kurang, dan memakai uang virtual saja. Pembelian tidak wajib serta tidak menaikkan atau mengurangi nilai akademik/XP.
- Saldo serta jumlah pembelian disimpan di savegame JSON. Save lama tanpa catatan kantin memperoleh uang saku default; hari berikutnya uang saku diperbarui.
- Penjual melayani murid yang mengantre, tanpa mengurangi saldo pemain. Saat bel masuk, kantin ditutup.

Kode baru: scripts/school_recess_life.gd, scripts/school_canteen.gd. Integrasi: classroom_seating.gd, school_campus.gd, main.gd, save_manager.gd. Jalankan tests/school_recess_life_test.gd dan tests/canteen_integration_test.gd pada profil uji terisolasi untuk verifikasi.

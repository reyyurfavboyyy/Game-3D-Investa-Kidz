# Kegiatan istirahat dan kantin sekolah

Saat bel istirahat pukul 09.00, 10 murid kelas yang sebelumnya hanya berdiri di halaman dibagi menjadi kelompok aktivitas. Empat murid berlari, menerima, dan mengoper bola di lapangan; tiga murid berjalan mengantre ke kantin, membeli camilan dan memakannya di area aman; tiga murid lain mengobrol atau berjalan santai. Murid yang sudah mempunyai tugas bantuan/piket tetap bisa ditemui. Tas mereka tetap berada di meja/rak.

Setelah adegan bel, HUD menghitung mundur 02:00 waktu bermain aktif. Setiap dua detik, jam sekolah maju satu menit dari 09:00 sampai 10:00. Pause, denah, jurnal, dialog, soal dan transaksi kantin tidak menghabiskan waktu. Pemain tetap boleh menekan F di bangku untuk mengakhiri istirahat lebih awal.

Saat tersisa 00:30, pesan “Sebentar lagi masuk kelas!” muncul. Sepuluh murid kelas berjalan kembali; teman yang memberi tugas dan kantin tetap tersedia. Pada 00:00, bel masuk dan transisi layar mengantar pemain dari mana pun di sekolah ke kursinya untuk latihan kelima. Bantuan yang belum selesai tidak mengurangi nilai.

Save saat istirahat menyimpan sisa waktu di school.recess_left. Save lama tanpa data ini mendapat dua menit penuh. Bel dipicu oleh hitung mundur, bukan oleh perubahan angka jam. Uji: tests/recess_timer_test.gd.

## Kantin Bu Rini
- Hanya buka pada fase istirahat. Dekati bagian depan konter di sebelah kiri halaman dan tekan F.
- Pemain memperoleh uang saku simulasi Rp10.000 per hari. Pilih roti Rp3.000, susu Rp4.000, air Rp2.000 atau pisang Rp2.500.
- Menu memverifikasi saldo, menunjukkan struk, menolak pembelian jika uang kurang, dan memakai uang virtual saja. Pembelian tidak wajib serta tidak menaikkan atau mengurangi nilai akademik/XP.
- Saldo serta jumlah pembelian disimpan di savegame JSON. Save lama tanpa catatan kantin memperoleh uang saku default; hari berikutnya uang saku diperbarui.
- Penjual melayani murid yang mengantre, tanpa mengurangi saldo pemain. Saat bel masuk, kantin ditutup.

Kode baru: scripts/school_recess_life.gd, scripts/school_canteen.gd. Integrasi: classroom_seating.gd, school_campus.gd, main.gd, save_manager.gd. Jalankan tests/school_recess_life_test.gd dan tests/canteen_integration_test.gd pada profil uji terisolasi untuk verifikasi.

## Bekal pemain
- Begitu panel kantin ditutup, barang terakhir ada di tangan. Tekan F mengikuti petunjuk untuk makan/minum. Jika berada di dekat kursi, barang tugas atau NPC, tindakan di situ tetap diprioritaskan. Untuk membeli lagi, gunakan B lalu SIMPAN BEKAL sebelum menekan F di konter.
- Tekan B atau klik tombol bekal saat berdiri untuk memilih porsi lain. Pilih nama makanan/minuman untuk langsung mengonsumsinya. B, Esc atau SIMPAN BEKAL menyimpan barang tanpa memakannya. Membaca isi kotak dan animasi konsumsi tidak menghabiskan waktu istirahat.
- Roti mengurangi lapar 45 poin, pisang 30; air putih mengurangi haus 50 poin, susu 35. Persentase 0 berarti kenyang atau tidak haus. Persentase bertambah mengikuti waktu permainan dan dibatasi 100. Tidak ada hukuman, perubahan kecepatan, nilai atau XP.
- Bel masuk menyimpan sisa porsi secara otomatis. Setelah bel pulang, kotak bisa dibuka lagi di sekolah, kota dan rumah. Bekal berlaku hingga akhir hari. Pagi berikutnya kebutuhan dan porsi kembali nol, uang saku diperbarui.
- Jumlah pembelian tetap dipakai untuk memeriksa pengeluaran. Data opsional canteen.lunchbox mencatat jumlah yang sudah dimakan/diminum, persentase lapar dan haus, serta barang di tangan. Pembelian hari ini pada save lama dianggap belum dikonsumsi. Game menyimpan otomatis saat menutup kantin setelah membeli dan setelah animasi konsumsi selesai.
- Implementasi: scripts/lunchbox.gd dan scripts/snack_visual.gd. Tes: tests/lunchbox_test.gd, tests/canteen_integration_test.gd, tests/recess_timer_test.gd.

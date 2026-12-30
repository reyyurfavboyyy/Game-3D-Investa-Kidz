# Game Investa v21 — Siklus hari dan waktu

## Alur
- Hari 1 pukul 07.00 dimulai di sekolah. Jam maju 1 menit game per 1 detik gameplay aktif, berhenti saat dialog, kuis, cutscene, peta, menu dan pause. Sebelum tugas selesai, jam sekolah berhenti di 11.45 agar anak tidak tertekan oleh waktu.
- Bel pulang menetapkan pukul 12.00. Setelah keluar gerbang, pemain bebas menjelajahi Kota Ilmu. Langit, arah matahari, warna cahaya, bayangan dan lampu berubah dari siang ke senja hingga malam. Jam berhenti di 23.30 jika pemain belum ingin tidur; tidak ada hukuman atau reset paksa.
- Tekan H untuk menandai rumah di Permukiman Ceria atau cari ikon H pada peta M. Dekati pintu dan tekan F. Interior rumah memiliki ranjang, meja belajar, rak buku, sofa, rug, dan collider.
- Dekati ranjang, F. Jika sebelum pukul 17.00, tersedia istirahat hingga 17.30. Pilih Tidur sampai besok setelah sore; layar transisi lalu mulai hari berikutnya di sekolah pukul 07.00. Untuk kembali ke kota, dekati pintu keluar dan tekan F.
- Hari 2–4 memiliki 27 contoh soal berbeda untuk kelas 4–6 (3 per kelas/hari), variasi buku Raka dan lokasi piket. Empat modul berputar setelah hari keempat; soal matematika diperbarui deterministik per hari. Progres sekolah harian kembali kosong, tetapi skor, quest kota utama/sampingan, XP, dan riwayat dialog tetap dipertahankan.
- Save manual melalui Esc > Simpan game. Menyimpan hari, menit dan lokasi (sekolah/kota/rumah), termasuk posisi interior rumah jika di dalam. Save v20 atau lebih lama dimuat kompatibel sebagai Hari 1 tanpa kehilangan misi. Setelah tidur terkonfirmasi dan animasi bangun selesai, hari baru tersimpan otomatis; save tetap bisa dilakukan secara manual. Rapor sebelum konfirmasi tidak mengganti hari.

## Implementasi
scripts/day_cycle.gd: waktu, fase cahaya, rumah, istirahat, snapshot.
scripts/main.gd: integrasi input, transisi, save/load.
scripts/school_campus.gd dan data/daily_school_questions.json: modul latihan harian.
scripts/map_manager.gd dan map_canvas.gd: H dan penanda rumah.
scripts/ui_manager.gd: HUD hari/jam/fase, level, skor, XP, nilai kota kumulatif dan misi. Petunjuk WASD/Panah, Shift, J, ESC dipindah ke kiri bawah; aksi F hanya melalui prompt kontekstual. Minimap menampilkan petunjuk M/H/G dan jarak dengan pemisah bullet.
shaders/sky_daylight.gdshader: langit malam, bintang dan bulan.

## Hasil pengujian fungsional
day_cycle_test.gd: sekolah hari 1, jam, pause, bel, siang/sore/malam, waypoint H, rumah, tidur, hari 2, progres kota, save/load dan format lama — 0 kegagalan.
day_home_test.gd: pintu masuk/keluar, latihan baru sesudah modul hari keempat — 0 kegagalan.
save_pause_test.gd, school_dismissal_order_test.gd, open_world_test.gd, shader_test.gd — lulus. Uji tidak mengubah save asli.

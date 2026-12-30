# Petualangan Kota Ilmu - Save Game dan Pause

## Cara bermain
- Saat menjelajah, tekan Esc untuk membuka menu pause. Seluruh SceneTree gameplay dijeda: pemain, NPC, mobil, animasi, dan waktu lampu lalu lintas berhenti. UI masih dapat digunakan.
- Pilih LANJUTKAN atau Esc untuk kembali.
- Pilih SIMPAN untuk menyimpan progres secara manual dalam satu slot lokal. Save otomatis juga tersedia setelah percakapan, pergantian hari, saat aplikasi ke latar belakang, dan saat jendela permainan ditutup secara normal.
- Pilih MUAT SAVE jika ingin kembali ke data yang sudah disimpan. Konfirmasi diperlukan karena perubahan yang belum disimpan akan diganti.
- MENU UTAMA menyediakan Simpan dan kembali, Kembali tanpa menyimpan, atau Batal.
- Di menu utama, pilih Lanjutkan game tersimpan untuk memulihkan sesi, atau pilih level untuk game baru. Menu utama dan pilihan level tidak menimpa slot lama. Sesi baru mulai menulis melalui simpan manual atau peristiwa autosave saat sudah bermain.
- Jika Esc ditekan ketika berbicara, membuka jurnal, atau peta, Esc tetap menutup layar tersebut dahulu.

## Data yang disimpan
Level kesulitan (ID bank lama 4/5/6 dan kunci difficulty), skor akademik, ID quest utama yang selesai, status 8 side quest (termasuk XP yang dihitung dari reward selesai), pilihan dialog per NPC, posisi dan arah karakter, yaw/pitch kamera, waypoint dinamis, dan status tamat quest utama. Jika disimpan saat melompat, posisi berpijak terakhir dipakai agar load aman. Jika lokasi ditempati mobil/NPC ketika load, posisi kosong terdekat dipilih. Pergerakan sementara kendaraan/NPC tidak disimpan; dunia kembali melakukan aktivitas normal saat dilanjutkan.

## Teknis
scripts/save_manager.gd: JSON versi 1, validasi tipe/rentang, file sementara dan backup. Slot lokal berada di user://savegame.json, backup di user://savegame.json.bak (bukan di dalam paket proyek). Save manual dan otomatis memakai format serta slot yang sama. Autosave ditunda selama percakapan, pelajaran, praktik, transaksi, pergantian pakaian dan transisi tidur/bel hingga aman. Saat tutup jendela normal, interaksi belum selesai dibatalkan tanpa menghapus hasil yang sudah dinilai; transisi yang sudah mulai diberi waktu hingga 18 detik. Rapor sebelum tidur yang belum dikonfirmasi tidak otomatis mengganti hari. Jika file gagal ditulis atau aplikasi dihentikan paksa, gunakan save valid terakhir. Jika save utama rusak dan backup valid, backup digunakan.
scripts/main.gd: Esc untuk pause, snapshot game, restore progress, validasi posisi melalui physics query, konfirmasi menu.
scripts/ui_manager.gd: menu PAUSE dengan lima baris SAVE TERAKHIR (format yang sama dengan lobi), slider Musik/SFX, konfirmasi load dan menu utama; process_mode ALWAYS agar menerima input saat SceneTree.paused=true.
- tests/autosave_test.gd: uji autosave dialog benar/keliru, side quest dan praktik, notifikasi latar belakang, pergantian hari, perlindungan menu, dan penutupan proses saat aman/percakapan/rapor belum dikonfirmasi.
- tests/save_pause_test.gd: uji save dengan slot uji terpisah; pause membekukan dunia, save, resume, pembatalan load, load progres, backup rusak, kembali ke menu dan memuat setelah scene baru. Semua lulus. Regresi kontrol, collision, 12 quest utama, 8 side quest, animasi juga lulus.

Buka project.godot dengan Godot 4.8. Tekan F8, lalu F5 untuk menjalankan versi ini.

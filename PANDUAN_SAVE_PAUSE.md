# Game Investa - Save Game dan Pause (Versi 11)

## Cara bermain
- Saat menjelajah, tekan Esc untuk membuka menu pause. Seluruh SceneTree gameplay dijeda: pemain, NPC, mobil, animasi, dan waktu lampu lalu lintas berhenti. UI masih dapat digunakan.
- Pilih Lanjutkan permainan atau Esc untuk kembali.
- Pilih Simpan game untuk menyimpan progres secara manual dalam satu slot lokal. Simpan sebelum keluar/menutup Godot.
- Pilih Muat save terakhir jika ingin kembali ke data yang sudah disimpan. Konfirmasi diperlukan karena perubahan yang belum disimpan akan diganti.
- Kembali ke menu utama menyediakan Simpan dan kembali, Kembali tanpa menyimpan, atau Batal.
- Di menu utama, pilih Lanjutkan game tersimpan untuk memulihkan sesi, atau pilih kelas untuk game baru. Game baru tidak menghapus slot lama sampai pemain menekan Simpan game.
- Jika Esc ditekan ketika berbicara, membuka jurnal, atau peta, Esc tetap menutup layar tersebut dahulu.

## Data yang disimpan
Kelas, skor akademik, ID quest utama yang selesai, status 8 side quest (termasuk XP yang dihitung dari reward selesai), pilihan dialog per NPC, posisi dan arah karakter, yaw/pitch kamera, waypoint dinamis, dan status tamat quest utama. Jika disimpan saat melompat, posisi berpijak terakhir dipakai agar load aman. Jika lokasi ditempati mobil/NPC ketika load, posisi kosong terdekat dipilih. Pergerakan sementara kendaraan/NPC tidak disimpan; dunia kembali melakukan aktivitas normal saat dilanjutkan.

## Teknis
scripts/save_manager.gd: JSON versi 1, validasi tipe/rentang, file sementara dan backup. Slot lokal berada di user://savegame.json, backup di user://savegame.json.bak (bukan di dalam paket proyek). Save hanya dilakukan saat tombol simpan dipilih. Jika save utama rusak dan backup valid, backup digunakan.
scripts/main.gd: Esc untuk pause, snapshot game, restore progress, validasi posisi melalui physics query, konfirmasi menu.
scripts/ui_manager.gd: menu pause, ringkasan save, konfirmasi load dan menu utama; process_mode ALWAYS agar menerima input saat SceneTree.paused=true.
tests/save_pause_test.gd: uji save dengan slot uji terpisah; pause membekukan dunia, save, resume, pembatalan load, load progres, backup rusak, kembali ke menu dan memuat setelah scene baru. Semua lulus. Regresi kontrol, collision, 12 quest utama, 8 side quest, animasi juga lulus.

Buka project.godot dengan Godot 4.8. Tekan F8, lalu F5 untuk menjalankan versi ini.

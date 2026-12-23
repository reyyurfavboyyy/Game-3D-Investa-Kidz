# Game Investa - Lalu Lintas dan Rambu (Versi 10)

Versi ini mempertahankan seluruh 20 quest, karakter, 9 distrik, bangunan, NPC, collision, dan perilaku dialog v9. Kendaraan masih merupakan NPC otomatis, bukan kendaraan yang dapat dikendarai pemain.

## Rambu dan lampu
- 24 simpang dalam dengan lampu lalu lintas, 24 simpang tepi menggunakan STOP. Total 96 kepala lampu, 68 rambu STOP, 65 rambu batas kecepatan (10 dan 20 km/j), dan 41 rambu penyeberangan.
- Rambu dibuat pada tepi trotoar di sisi kiri pendekatan, sesuai jaringan lajur kendaraan. Tiang memiliki collision dan tidak menempati ruas kendaraan.
- Lampu memakai fase horizontal hijau 6 detik, kuning 1,2 detik, seluruh merah 0,8 detik, lalu vertikal hijau/kuning/merah. Offset waktu tiap simpang berbeda. Tampilan lampu dan aturan AI memakai fase yang sama.
- Batas kecepatan simulasi adalah 20 km/j di ruas biasa dan 10 km/j di sekitar simpang. Skala game mengikuti unit Godot; ini simulasi edukasi sederhana, bukan simulasi regulasi jalan resmi yang lengkap.

## Perilaku mobil
- Pengereman halus sebelum garis henti saat merah/kuning. Kendaraan yang sudah masuk simpang diberi kesempatan untuk menyelesaikan gerakannya.
- STOP: mobil benar-benar berhenti sekitar satu detik di garis henti, lalu berjalan jika aman.
- Satu mobil memperoleh reservasi kotak persimpangan pada suatu waktu untuk mengurangi benturan dan antrean silang.
- Pejalan kaki pada zebra diberi prioritas meski lampu hijau. Sweep collision dan pemeriksaan jarak di depan juga menahan kendaraan ketika ada pemain, NPC, kendaraan atau objek lain.
- Lampu rem menyala lebih terang ketika melambat/berhenti. Semua 11 mobil tetap pada lajur kiri dengan rute lama.

## Struktur kode
scripts/traffic_control.gd: geometri simpang dan marka, model rambu, fase sinyal, deteksi penyeberangan, reservasi simpang.
scripts/traffic.gd: akselerasi/pengereman, batas kecepatan, garis henti, STOP, reservasi, rute, jarak aman dan collision.
scripts/main.gd: menginstansiasi TrafficControl setelah seluruh kota dan warga siap.
tests/traffic_rules_test.gd: uji fisik kendaraan merah/kuning/hijau, kecepatan, STOP, pemain di zebra dan ruas.
tests/traffic_flow_test.gd: uji posisi tiang dan 80 detik simulasi pada 11 mobil.
Pengujian lalu lintas terkontrol dan simulasi 80 detik lulus; seluruh 11 kendaraan bergerak sekitar 198–245 unit dengan fase dan pemberhentian yang benar. Regresi jalan, open-world collision, dan 8 side quest juga lulus. Tes ini tidak menjamin seluruh skenario lalu lintas ekstrem. Demo video memperlihatkan skenario uji fase yang diatur, bukan perubahan permanen pada siklus lampu gameplay.

Jalankan project.godot dengan Godot 4.8. Tekan F8 lalu F5 untuk memulai versi ini.

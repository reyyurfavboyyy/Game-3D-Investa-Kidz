# Game Investa - Tata Jalan Kota (Versi 4)

Pembaruan dari Open World versi 3; ukuran dunia, model karakter, jumlah bangunan dan sistem kuis dipertahankan.

## Tata kota
- Jaringan jalan grid tunggal menggunakan tujuh garis koordinat X dan Z: -118, -84, -42, 0, 42, 84, 118.
- 84 ruas jalan terhubung, 48 persimpangan, 168 zebra cross. Titik (0,0) tetap plaza bebas kendaraan.
- Arteri 8 unit dan kolektor/lingkar 6,8 unit; dua lajur kendaraan, marka tengah putus-putus, garis tepi dan garis henti. Trotoar 2,2 unit, tersambung pada sudut dan batas luar.
- Perempatan tidak memiliki marka silang/tumpukan permukaan; jalan bukan lagi lingkar terpisah tiap distrik. Jalan di minimap berasal langsung dari geometri ini.
- Sebelas mobil berjalan di lajur kiri pada sirkuit batas distrik. Collision mobil, pemain, NPC, bangunan dan perabot tetap aktif. Belum ada simulasi lampu lalu lintas atau sistem navigasi AI penuh. Marka dan trotoar datar visual berada di atas lantai solid 252 x 252.
- Delapan peti luar dipindah sedikit ke sisi trotoar agar tidak menghalangi jalan. Plaza, 118 bangunan, 24 NPC, 12 peti dan seluruh 36 soal dipertahankan.

## Struktur file
- scripts/road_network.gd: membentuk ruas, simpang, trotoar, marka, dan rute mobil dari satu grid. Permukaan dirender menggunakan 5 MultiMesh material.
- scripts/world_builder.gd: membangun distrik dan menambahkan RoadNetwork ke WorldExpansion saat F5.
- scenes/city.tscn dan scripts/city.gd: jalan lama disembunyikan ketika game berjalan; rute mobil kota pusat diperbarui.
- scripts/map_manager.gd dan map_canvas.gd: menggunakan footprint jaringan terbaru.
- tests/road_network_test.gd: menguji jumlah ruas/simpang, ketiadaan tumpukan jalan dan bangunan, marka, sinkronisasi peta, dan pergerakan 11 mobil.
- tests/open_world_test.gd dan smoke_test.gd: uji regresi kontrol, collision dan kuis.

Buka project.godot dengan Godot 4.8 lalu F5. Jalan dan distrik prosedural dapat dilihat pada Remote Scene Tree. M untuk peta besar. Petunjuk lainnya ada di PANDUAN_OPEN_WORLD.md; bagian konfigurasi jalan versi 3 digantikan oleh panduan ini.

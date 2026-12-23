# Game Investa - Perbaikan tata letak versi 6

Perbaikan berdasarkan laporan pengguna: tulisan papan Pusat Bisnis terpotong karena Label3D billboard berada di tengah mesh papan; pohon bertumpuk dengan gedung; perabot terlalu dekat trotoar.

- scripts/layout_guard.gd mengukur footprint dari AABB seluruh mesh visual dan mencari tempat bebas, dengan margin dari jalur kendaraan, trotoar, bangunan, jalur masuk, peti dan perabot lain.
- Papan distrik diperkecil, teks dua sisi ditempatkan di luar permukaan papan dan font disesuaikan panjang teks. Jendela gedung tinggi tidak ditumpuk di belakang papan nama; jumlah lantai jendela mengikuti tinggi gedung.
- Bangku, pohon dan lampu dikelompokkan/dipindah sebagai node visual sekaligus collider. Pagar, tanaman taman, dermaga dan stadion disesuaikan agar tidak memotong trotoar. Ditambah akses masuk ke gedung tinggi (101 jalur masuk pada versi ini). Tidak ada perubahan ukuran map, 118 bangunan dan model utama.
- Area Kota Ilmu pusat turut dirapikan; jalur warga dan akses peti disisakan. Teks NPC tentang empat peti diperbaiki menjadi dua belas.

## Pengujian
tests/layout_clearance_test.gd memeriksa 169 objek perabot terhadap footprint visual 118 bangunan, antarperabot dan ruas/trotoar, serta delapan papan distrik: 0 kegagalan. Kenney assets, road network, open-world, dan smoke test kuis juga lulus. Tangkapan asli dari Godot menunjukkan tulisan PUSAT BISNIS lengkap, pohon terpisah dari fasad, trotoar tidak terhalang perabot. Uji ini mencakup tata letak dan regresi yang disebutkan, bukan jaminan seluruh kemungkinan bug runtime.
Jalankan kembali scene utama (F8 hentikan sesi lama, F5 mulai ulang).

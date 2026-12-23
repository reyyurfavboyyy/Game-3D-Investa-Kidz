# Game Investa - Aset Kota Kenney (Versi 5)

Map mempertahankan jaringan jalan versi 4, 252 x 252 unit, 9 distrik, 118 bangunan, 24 NPC, 11 mobil, 12 peti dan 36 soal. Model utama Investa tetap sama.

## Aset asli yang digunakan
Sumber lokal: Downloads/kenney_city-kit-suburban_20, disalin ke assets/kenney-suburban. Paket berisi 40 model GLB, colormap, tiga palet variasi dan License.txt. City Kit Suburban 2.0 oleh Kenney (www.kenney.nl), CC0. Kredit diberikan untuk dokumentasi PKL.

26 model berbeda digunakan secara langsung dalam 277 instans:
- 94 bangunan (87 distrik luar, 7 pusat) memakai seluruh 21 tipe bangunan Kenney, dengan tekstur asli atau variasi A/B/C.
- 87 pohon, 84 jalan masuk, 8 pagar, 4 planter.
- Sekolah, perpustakaan, aula, pasar pusat, gedung tinggi dan landmark yang tidak tersedia dalam paket tetap memakai model yang sudah ada. Aset ini paket suburban, bukan paket gedung pencakar langit atau kendaraan.

## Implementasi Godot
scripts/asset_kit.gd adalah adaptor reusable untuk aset GLB: instansiasi PackedScene, pengukuran AABB, penempatan kaki pada tanah, skala seragam untuk rumah, variasi material, serta collider concave statis berdasarkan segitiga visual. Pohon dan pagar disesuaikan skala per sumbu. Jalan masuk adalah permukaan visual tipis di atas lantai solid.
scripts/world_builder.gd menggunakan aset di distrik luar, memberi jalur masuk ke trotoar, serta mempertahankan bangunan tinggi.
scripts/city.gd mengganti visual dan collider lama pada rumah, pohon, serta planter yang diganti. Tidak ada collider lama yang tertinggal pada rumah pengganti.
scripts/map_manager.gd memakai footprint model yang telah diskalakan.
tests/kenney_assets_test.gd memverifikasi tekstur, jumlah/tipologi rumah, collider, raycast rumah/pohon/pagar/planter, dan peta.

## Cara menjalankan
Buka project.godot dengan Godot 4.8. Tunggu impor aset, lalu F5. Aset prosedural terlihat melalui Remote Scene Tree. M untuk membuka peta. Pengujian tidak menjamin seluruh skenario benturan ekstrem, tetapi collider baru diuji serta regresi jalan, gerakan dan kuis dijalankan.

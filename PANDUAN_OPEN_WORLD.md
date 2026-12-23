# Game Investa – Kota Ilmu Open World (Versi 3)
Pembaruan ini menggantikan konfigurasi kota pada PANDUAN_KOTA.md dan panduan taman pada PANDUAN_PKL.md. Keduanya tetap tersedia untuk riwayat pengembangan PKL.

## Cara menjalankan
Impor project.godot dengan Godot 4.8, biarkan aset GLB diimpor, lalu F5. Pilih kelas 4/5/6. Tidak membutuhkan Blender atau internet untuk bermain.
- WASD/panah: jalan; Shift: lari; Space: lompat.
- Q/E dan klik kanan drag: kamera. E di dekat peti: membuka kuis.
- F: bicara dengan NPC yang paling dekat.
- M: buka/tutup peta besar (Esc juga menutup peta).
- Klik peta besar untuk menetapkan waypoint. Ikuti garis arah, penanda biru dan jarak. Garis adalah arah langsung, bukan sistem GPS yang sepenuhnya menghitung rute jalan. Waypoint hilang ketika pemain mendekati tujuan.
- Minimap kanan atas menunjuk utara; peti emas belum selesai, hijau selesai. Panah putih menunjukkan arah kamera/pemain.

## Dunia 3D
Map luas 252 × 252 unit (63.504 unit²; 12,25 kali luas 72 × 72 versi sebelumnya). Sembilan distrik memiliki jalan utama dan jalan lingkar terhubung; setiap distrik luar memiliki landmark, bangunan, pohon, lampu, warga dan mobil. Kota pusat tetap mempertahankan 12 bangunan lama. Total 118 bangunan (106 baru), 24 NPC (16 baru), 11 mobil (8 baru), 12 peti dan 36 soal (12 per kelas). Skor maksimum per sesi 120. Bangunan belum memiliki interior yang dapat dimasuki.
| Distrik | Landmark |
|---|---|
| Bukit Hijau | Taman, kolam, pepohonan |
| Kampus Ilmu | Gedung kampus |
| Pusat Bisnis | Menara dan gedung tinggi |
| Taman Raya | Kolam dan taman |
| Kota Ilmu | Plaza, SD, perpustakaan, museum |
| Arena Olahraga | Lapangan dan tribun |
| Permukiman Ceria | Perumahan |
| Pasar & Terminal | Gedung pasar |
| Danau Kreatif | Dermaga dan kolam berpagar |

WorldExpansion dibuat menggunakan scripts/world_builder.gd. Geometri dibuat deterministik saat game berjalan, menggunakan BoxMesh, CylinderMesh dan SphereMesh. Node terlihat dalam Remote Scene Tree saat F5. Pada editor lokal scenes/city.tscn berisi distrik pusat. Kamera preview atas dipakai untuk dokumentasi keseluruhan dunia. Material dan mesh di-cache agar lebih hemat. Detail kecil disembunyikan pada jarak jauh; collider tetap aktif. Platform target laptop/PC, prototipe edukasi low-poly; bukan produksi grafis/ukuran GTA 6 AAA.

## Karakter
Model asli Model-Character-Investa-Kidz.fbx tidak memiliki file tekstur yang dapat dimuat, skeleton, atau clip animasi. Aset asli dipertahankan. Di Blender dibuat salinan InvestaKidz-Rigged.glb memakai geometri yang sama, palet warna sementara untuk rambut, kulit, baju, celana, sepatu, tas; 15 bone, bobot vertex sederhana, klip Idle, Walk, Run, Jump. Script aset build_character_rig.py dapat dipakai untuk mereproduksi hasil di Blender 4.4. Animasi dan pewarnaan lokal merupakan hasil rig sederhana, bukan warna/animasi asli yang tidak tersedia dari FBX. Model tinggi 1,6 unit dan kaki berada di y=0. ModelPivot tidak lagi memiliki skalasi ganda. GDScript player.gd memilih klip berdasarkan velocity aktual, status lari dan berada di lantai. CapsuleCollision tetap terpisah dari mesh visual.

## Fisika dan collision
- Layer World=1, Player=2, NPC=4, Traffic=8. Player mask=13 (World + NPC + Traffic). CapsuleShape radius 0.56, tinggi 1.6.
- NPC kini CharacterBody3D dengan capsule, mask 15. Bergerak menggunakan move_and_slide, berhenti jika jalan tertutup; dialog menghentikan NPC sementara.
- Mobil kini CharacterBody3D dengan BoxShape3D, mask 15. Bergerak melalui move_and_collide (sweep), berhenti jika ada collider pada lintasannya. Mobil dekoratif tidak bisa dikemudikan pemain.
- Semua bangunan memiliki StaticBody3D dan shape. Pohon, lampu, bangku, papan, pot, pagar, kolam, atap dan perabot kota diberi collider. Marka jalan/ubin tipis hanya visual di atas lantai solid. Shape sederhana mendekati bentuk visual; detail kecil atau animasi art bukan collision per poligon. Kamera spring arm turut menghindari objek solid.
- Pagar dan collision tinggi pada x/z ±126 membuat batas dunia tidak dapat dilewati.
- Debug → Visible Collision Shapes membantu memeriksa bentuk collision. Jangan ubah collision layer/mask tanpa mengecek semua objek.

## Berkas baru dan perubahan
scenes/open_world.tscn: root WorldExpansion, generator wilayah. 
scenes/map_ui.tscn: MapManager CanvasLayer.
scripts/world_builder.gd: landmark, grid jalan, bangunan, prop solid, NPC, mobil.
scripts/map_manager.gd: overlay peta, kendali M, waypoint 3D.
scripts/map_canvas.gd: proyeksi X/Z ke peta, jalan dan footprint, marker skor, pemain.
scripts/player.gd: gerak dan animasi rig, sprint.
scripts/npc.gd, traffic.gd, city.gd: fisika warga/kendaraan dan interaksi.
data/questions.json: 36 soal.
assets/models/InvestaKidz-Rigged.glb: salinan karakter berwarna dan rig.
tests/open_world_test.gd dan tests/smoke_test.gd: tes versi terbaru.

## Hasil pengujian
Godot 4.8 berhasil mengimpor GLB (empat klip, 15 bone), menjalankan scene utama, dan menghasilkan tangkapan layar aktual gameplay, peta, tampak depan, distrik bisnis serta overview dunia. Tes open-world: 0 kegagalan (distrik, jumlah entitas, animasi Run, tombol Shift, M/waypoint, collision NPC, mobil, dinding, batas, gedung baru, lampu). Tes regresi: konfirmasi bank 36 soal valid, skor, gerakan kamera, lompat, seluruh 12 peti, jawaban tidak ganda, layar selesai, restart: 0 kegagalan. Tidak berarti semua kombinasi collision, kinerja pada setiap PC, atau penggunaan bersama siswa telah diuji. Lakukan tes manual untuk memastikan tidak ada clipping ekstrem saat berlari, belok kendaraan, atau lompat melewati dekorasi.

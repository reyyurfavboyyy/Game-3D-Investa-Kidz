# Kota Ilmu — pembaruan game edukasi 3D
Versi kota menggantikan map taman awal. Gunakan PANDUAN_PKL.md untuk dasar GDScript dan sistem kuis; bagian map/visual dalam panduan awal telah diperbarui oleh dokumen ini.

## Cara bermain
Buka project.godot di Godot 4.8 dan tekan F5. Pilih kelas. WASD/panah untuk jalan, Space lompat, Q/E putar kamera, tahan klik kanan dan geser untuk orbit. E di dekat peti membuka kuis, sedangkan E saat jauh memutar kamera. **F di dekat NPC menampilkan dialog.** Kumpulkan empat peti, lalu lihat skor akhir. Tidak ada kendaraan yang memberikan damage.

## Map
Ukuran tanah 72 × 1 × 72. Batas tak terlihat di x/z ±36. Plaza 15 × 15 berada di pusat, jalan utama menuju utara/selatan/timur/barat, jalan lingkar luar membawa mobil. Trotoar, zebra cross, marka jalan, lampu, pohon, bangku, papan nama, air mancur, pot tanaman. Dua belas bangunan termasuk sekolah, perpustakaan, museum IPA, toko buku, klinik, rumah, kafe, balai kota, rumah kreatif, toko roti. Bangunan memiliki collision dinding dan detail façade; belum ada interior.

| Peti | Lokasi (X,Y,Z) |
|---|---|
| 1 | 0, .1, -4 (plaza) |
| 2 | 13, .1, -6 (sisi sekolah) |
| 3 | -13, .1, 6 (sisi museum) |
| 4 | 6, .1, 22 (trotoar selatan) |

Peti memiliki marker bernomor saat belum dibuka. Saat berada dalam jangkauan, marker diganti dengan prompt E. Setelah terbuka, lid berubah hijau, marker hilang, dan kuis tetap mengikuti logika versi awal.

## Struktur tambahan
```
scenes/
  city.tscn    # seluruh map kota, bisa diedit secara visual
  npc.tscn     # karakter warga low-poly dengan nama dan label dialog
  car.tscn     # mobil dekoratif
scripts/
  city.gd      # mencari NPC terdekat dan memproses tombol F
  npc.gd       # waypoint, jeda, ayunan lengan/kaki, dialog
  traffic.gd   # mobil pelan mengikuti titik jalan lingkar
assets/models/
  Model-Character-Investa-Kidz.fbx # model asli yang diberikan
tests/
  smoke_test.gd
  city_test.gd
```

Node tree inti:
```
Main
├── Floor (StaticBody3D)
├── City (Node3D) [city.gd]
│   ├── Roads
│   ├── Buildings (12 × StaticBody3D + mesh + collision)
│   ├── StreetFurniture
│   ├── Plaza
│   ├── Trees (14 × StaticBody3D)
│   ├── NPCs (8 × instance npc.tscn)
│   └── Traffic (3 × instance car.tscn)
├── Boundary
├── Chests (4)
├── Player (CharacterBody3D)
│   ├── Visual
│   │   ├── Capsule (disembunyikan)
│   │   ├── FacingMarker (disembunyikan)
│   │   └── ModelPivot
│   │       └── InvestaKidz (instance FBX)
│   ├── CollisionShape3D
│   └── CameraRig/SpringArm3D/Camera3D
├── QuizManager
└── UIManager
```

## Model karakter
FBX pengguna diimpor dan digunakan sebagai visual. Tinggi model sekitar 0.995 unit saat impor; ModelPivot scale 1.6075 dan posisi Y 0.797 menghasilkan tinggi sekitar 1.6 unit dan kaki di permukaan tanah. CapsuleShape3D tetap terpisah. Arah muka model sudah sesuai -Z (diperiksa dengan tangkapan gambar dari depan dan belakang). Import menghasilkan mesh, tetapi tidak menemukan tekstur eksternal, Skeleton3D atau AnimationPlayer. Warna biru sementara dibuat hanya saat material tidak membawa tekstur/warna vertex. Model asli tidak diubah. Player.gd menambahkan bob dan sway ketika berjalan, bukan animasi rangka. Untuk warna asli atau animasi jalan yang sesungguhnya, diperlukan file tekstur yang sesuai dan model yang memiliki rig/animation clip.

## NPC dan lalu lintas
NPC adalah Node3D level visual, tidak menghalangi pemain; dia berjalan melalui PackedVector3Array waypoint, berhenti sebentar di titik tujuan, mengayunkan lengan/kaki dan menghadapkan Visual ke arah gerak. City memilih satu NPC dalam radius 2.6 unit. F menampilkan dialog selama 5 detik dan menghentikan warga sementara. Ubah Citizen Name, Dialogue, Waypoints, Speed, Shirt Color pada Inspector tiap instans NPC. NPC tidak menggunakan navmesh dinamis. Mobil mengikuti waypoint di ruas luar map dan bersifat dekoratif (tidak mencederai atau menghalangi pemain).

Untuk menambahkan warga: instance npc.tscn ke City/NPCs, letakkan di trotoar, isi waypoint lokal yang bebas hambatan dan dialog edukatif. Tambah action talk pada Project Settings → Input Map → F, sudah tersedia dalam proyek.

## Pengujian
Godot 4.8 menjalankan main.tscn. Smoke test awal dan tes kota memeriksa kelas, kuis, pergerakan, collision dinding sekolah, jumlah objek, dialog NPC dengan F, pergerakan mobil, penggunaan FBX, dan penyembunyian placeholder. Pengujian grafis juga menghasilkan preview kota dari kamera bermain dan kamera atas; model terlihat dalam game. Belum ada pengujian langsung bersama siswa. Gunakan Debugger dan checklist uji manual dari panduan dasar.

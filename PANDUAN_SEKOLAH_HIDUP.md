# Game Investa v17 — Sekolah lebih hidup

Pembaruan berdasarkan tangkapan layar pengguna: fasad kelas lama terlalu terbuka, ruangan kosong, dan penanda ruangan tertutup tiang.

- Gedung kini memiliki dua ruang tertutup yang terpisah: kelas dan perpustakaan. Masing-masing mempunyai pintu terbuka yang dapat dilalui, kusen, jendela transparan dengan collision nyata, dinding pemisah, lorong beratap dan atap miring. Papan nama statis terpasang pada fasad; bendera dipindahkan agar tidak menghalangi nama sekolah.
- Ruang kelas berisi 12 meja dan kursi, 10 murid duduk membaca, guru, papan tulis dan poster. Dua murid membaca di perpustakaan dengan rak dan meja buku.
- 12 NPC yang dapat diajak berbicara (6 karakter sebelumnya + 6 murid patroli) dan 12 murid duduk dekoratif. Total 24 warga/figur sekolah. Murid mengenakan seragam putih-merah dengan tas dan animasi berbasis rig turunan dari karakter yang diberikan pengguna; pemain asli tidak diubah.
- Kantin, bangku, papan jadwal, lapangan, pohon, pot dan tempat sampah memberi detail keseharian.
- Kamera lebih dekat saat masuk ruang kelas/perpustakaan dan kembali normal saat keluar. Spawn baru berada di lorong tengah kelas.
- Bel saat masuk sekolah baru dan gerbang dibuka, serta gumam suasana murid sintetis. Efek mengikuti pengaturan volume dan berhenti ketika pause.
- Catatan v20: 3 latihan, buku Raka, piket Siti tetap ada. Izin Pak Arif diganti bel pulang otomatis, cutscene beres buku dan murid berjalan keluar. Semua data save tetap kompatibel.

File utama: scripts/school_campus.gd, scripts/npc.gd, scripts/main.gd; model assets/models/InvestaStudent-Rigged.glb dengan Idle, Walk, Run, Talk, SitRead. build_student_rig.py menghasilkan model turunan terpisah menggunakan Blender 4.4; model utama InvestaKidz-Rigged.glb tetap.
Tes school_life_test.gd memeriksa 12 animasi duduk, 6 patroli bergerak, bel/ambience, kamera, pintu dan collision jendela. school_test.gd memeriksa semua tugas dan save, serta pembukaan gerbang.
Jalankan F8 lalu F5. Pilih Mulai Petualangan untuk melihat posisi awal baru atau Lanjutkan untuk save yang ada.
## Fasad dan halaman SD Investa

- scripts/school_exterior.gd: pelana bertekstur geometri genteng dan kanopi, lisplang, bingkai tiga papan, mading Karya Siswa dan papan jadwal. Warna genteng mengikuti konstanta TILE. Balok lis, bingkai, garis lapangan dan perabot dibagi dalam MultiMesh per warna. Tanpa lampu atau bayangan tambahan pada dekorasi baru.
- scripts/school_campus.gd: titik pintu, tabrakan utama, kursi, meja, spawn, rak dan posisi para tokoh tetap. Dua bidang jendela dibuat menjadi dinding untuk mading dan jadwal dengan bentuk collider yang sama. Papan tulis kelas mengikuti sesi pagi, istirahat, pelajaran kedua dan pulang. Jarak tampil tetap 13,25 unit. Informasi level tetap di HUD, bukan di fasad.
- SD INVESTA hanya ada di gerbang, sedangkan lisplang bertuliskan SEKOLAH CERIA. Jadwal di tengah selasar mengikuti jam permainan: 07:00 pelajaran pertama, 09:00 istirahat, 10:00 pelajaran kedua, 12:00 pulang. Label SCHEDULE tidak mengatur bel.
- shaders/school_flag.gdshader: tiang dan Merah Putih dipindah dari antrean kantin ke tepi halaman. Kain memakai phase dari node yang berhenti saat pause, bukan TIME global.
- scripts/school_canteen.gd: harga dari ITEMS berada di lis atap, status toko tetap di muka konter. scripts/ui_manager.gd: hanya label kontrol kiri bawah mendapat latar berujung bulat mengikuti panjang teks.
- tests/school_exterior_test.gd: pemeriksaan koridor, pintu, kantin, jalur gerbang dan bola, posisi belajar, label, pause dan resume. Jalankan pada profil user:// terpisah dari save pribadi.

# Batas visual Kota Ilmu

## Lingkungan dan batas permainan
- Area bermain tetap 252 x 252 unit, dengan boundary X/Z sekitar ±126. Bukaan sekolah di utara dan batas kampus tetap seperti sebelumnya. Seluruh shape pagar dan boundary lama dipertahankan; hanya mesh pagar luar disembunyikan setelah diberi tag agar nama node otomatis Godot tidak menghalangi penggantian visual.
- Sisi selatan (di belakang Permukiman Ceria sampai Danau Kreatif): sungai berkelok, material air kasar-gloss ringan, riak visual statis, dua tanggul, batu, alang-alang, semak dan pagar pengaman. Sungai membelok ke selatan di ujung dan tertutup bukit. Tidak ada collider atau shader animasi baru.
- Sisi barat, utara dan timur: pagar kayu rapat dan semak. Bukaan utara menuju sekolah tetap bebas. Hutan dua-tiga baris memakai tree-small.glb dan tree-large.glb Kenney; bukit low-poly berlapis mengitari seluruh kota. Pohon dijauhkan dari sungai, akses sekolah, jalan keluar dan kaki bukit.
- Ujung arteri timur (X=125,5, Z=0): portal, palang merah-putih, cone dan tulisan "KOTA SEBELAH - 12 KM" / "JALAN DITUTUP". Ruas visual dari simpang x=118 menuju siluet gedung tetangga; tidak dapat dimasuki karena collider pagar dan boundary tetap ada. Tidak mengubah grid jalan aktif, 11 rute mobil, 6 pejalan ambient, 24 warga maupun misi.
- Minimap north-up menggunakan outline sungai yang sama dan menampilkan ruas visual timur. Peta besar menjaga skala, pusat, batas klik dan fungsi waypoint yang lama agar navigasi tidak bergeser; dekorasi luar tidak menjadi tujuan baru.
- Fog jarak (non-volumetrik) mulai 105 hingga 355 unit, densitas 0,34 siang sampai 0,46 malam; warna mengikuti langit yang sudah ada. Tidak menambah lampu atau mengubah perhitungan siklus waktu.

## Implementasi ringan
- scripts/world_backdrop.gd membangun node WorldBackdrop di luar distrik, menggunakan seed sendiri supaya generator bangunan asli tidak berubah. 477 pohon, 380 semak, 83 bukit, 20 siluet gedung; 59 MultiMeshInstance3D dengan 2.671 instans berulang (termasuk pagar, marka, rumput, batu, alang-alang, dan riak). Lima strip mesh sungai/bank dan dua Label3D. Seluruhnya visual murni, tanpa collision, shadow caster, lampu atau proses per-frame.
- Pohon asli Kenney dipakai ulang melalui mesh hasil impor, material salinan khusus latar memakai vertex lighting untuk mengurangi beban pixel. Material bangunan/pohon di kota tidak diubah. Material backdrop tidak menerima shadow dinamis; air menggunakan material terpisah dengan gloss ringan.
- scripts/world_builder.gd: satu panggilan generator, tag mesh pagar lama tanpa perubahan fisika.
- scripts/map_canvas.gd: menggambar sungai dan akses visual, batas waypoint tetap.
- scripts/visual_style.gd dan scripts/day_cycle.gd: mode dan warna fog di WorldEnvironment; tidak mengubah waktu atau lampu.
- tests/world_backdrop_test.gd memeriksa jumlah lama, boundary dan raycast, rute mobil, tidak ada collider/shadow/light baru, jumlah batch, jarak pohon dari bukit, dan fog siang/malam.

## Cara menguji sendiri
F8 lalu F5 jika masih bermain di Godot. Lanjutkan save kota dan menuju tepi selatan Permukiman Ceria atau jalan timur Arena Olahraga. Buka M untuk melihat akses visual di peta; di minimap dekat selatan sungai terlihat. Coba berjalan dan melompat menuju palang, batas fisika tetap menahan. Cek sore dan malam.

Pengujian dilakukan di profil user:// terisolasi agar save asli tidak tersentuh. Perbandingan desktop RTX 3050, Forward+, 1152x648, sampel singkat di posisi kamera sama: sebelum 134/136/136/135/99 FPS (selatan, sungai, timur, barat, utara); sesudah optimasi 123/131/135/139/136 FPS. Satu pengambilan gambar udara eksternal 80 vs 88 FPS. Sampel singkat, bukan benchmark menyeluruh; hasil HP/tablet belum diukur.

## Hasil regresi
- Awal: 51/51 skrip headless lulus. Akhir: 52/52 skrip headless lulus, termasuk city_test.gd dan world_backdrop_test.gd (19 pemeriksaan).
- Satu warning cleanup ObjectDB/resource pada akhir night_readability_test.gd muncul saat suite paralel; ketika diulang terisolasi dengan --verbose seluruh 7 pemeriksaan lulus tanpa warning itu. Tidak muncul error parse atau kegagalan pemeriksaan.
- Pemeriksaan visual aktual Forward+ memastikan rail, portal, sungai, hutan, bukit, pemandangan malam dan minimap dekat batas tampil. Tidak mengklaim performa HP/tablet; tes perangkat diperlukan.

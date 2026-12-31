# Game Investa v19 — Identitas NPC sekolah

- Bu Mirna memakai model guru perempuan dewasa terpisah (blus, celana panjang, rambut bob dan kacamata), bukan mesh warga laki-laki.
- 21 siswa: 12 duduk, 6 berjalan, 3 karakter tugas/teman. Profil visual tetap berdasarkan ID, sehingga tidak acak saat reload.
- Model siswa merupakan variasi aset tekstur asli: mesh baru dengan bentuk kepala, pipi, jarak mata, hidung, rambut, warna kulit, aksesori, tinggi dan seragam rok/celana. UV dan skin rig 15 tulang tetap digunakan. Karakter utama tidak dimodifikasi.
- scripts/school_characters.gd: fungsi pembentuk mesh/perlengkapan, profil, dan model guru. scripts/npc.gd: integrasi model serta animasi. scripts/school_campus.gd: pemetaan profil ke siswa.
- tests/school_character_test.gd: pengujian profil, model guru, rig, save dan screenshot; pengujian school_test.gd dan school_life_test.gd untuk regresi.
- Bu Tia dan Bu Mirna sebelumnya berupa rakitan geometris. Tidak ada GLB dewasa siap pakai. Kini 26 orang dewasa bernama dan 6 pejalan memakai model hibrida: wajah, tangan dan sepatu diambil dari InvestaKidz-Casual-NoBag.glb dengan UV asli. Pakaian berupa permukaan ArrayMesh berprofil. Pivot tangan, kaki dan kepala tetap dipakai untuk gerak dan aksesori.
- scripts/adult_avatar.gd membaca tinggi acuan dari mesh pemain, membangun busana dan menempatkan telapak di permukaan. scripts/ambient_pedestrians.gd memakai pembuat visual yang sama tanpa membuat NPC, collider atau data misi. scripts/city_life.gd menyelaraskan sublabel dan barang aktivitas. scripts/school_canteen.gd menempatkan label Bu Rini di samping kepala supaya tidak bertabrakan dengan KANTIN.
- Tinggi diukur dari bentang Y AABB pose netral, termasuk rambut, tanpa teks dan properti aktivitas. Pemain 1,600 unit. Rasio siswa 0,966-1,029; wanita 1,355-1,391; pria 1,429-1,479. Sapaan Kak bukan penanda siswa: profil pekerjaan mereka diperlakukan sebagai orang dewasa. Tidak ada NPC orang tua pemain atau remaja yang dinyatakan khusus.
- tests/population_test.gd memeriksa 32 profil dewasa, 23 penampilan siswa (termasuk Raka dan Dina di kota), 36 dialog dengan F dan pembukaan konter Bu Rini. Siswa duduk dan figuran bukan pemberi dialog tambahan. Jalankan di profil terpisah.

## Identitas siswa di sekolah dan kota

- Model utama tidak diganti. Rambut hitam runcing dan kombinasi kaus biru dengan celana navy tetap milik pemain.
- Profil NPC mengikuti nama, bukan urutan tugas. Raka selalu memakai kacamata bulat dan rambut ikal cokelat, dengan kaus jingga bergaris krem dan celana hijau tua di kota. Dina memiliki dua sanggul dan jepit kuning, dengan baju ungu saat di kota. Identitas Raka dan Nisa tidak tertukar saat giliran membantu teman berubah.
- Untuk 21 siswa, delapan bentuk rambut dikombinasikan dengan bentuk wajah, warna rambut, proporsi mata dan aksesori. Semua bagian rambut sewarna disatukan dalam satu mesh per siswa dan ikut tulang Head. Seragam, tas, rig dan animasi lama tetap dipakai. Perubahan bersifat visual, tanpa tambahan collider atau data save.
- tests/student_identity_test.gd memeriksa profil bernama pada dua hari, pergantian tas, perbedaan pakaian serta identitas saat bertemu di kota. Untuk suite lengkap gunakan profil user:// terisolasi, bukan slot permainan pribadi.

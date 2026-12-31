# Game Investa v19 — Identitas NPC sekolah

- Bu Mirna memakai model guru perempuan dewasa terpisah (blus, rok panjang, sanggul dan kacamata), bukan mesh warga laki-laki.
- 21 siswa: 12 duduk, 6 berjalan, 3 karakter tugas/teman. Profil visual tetap berdasarkan ID, sehingga tidak acak saat reload.
- Model siswa merupakan variasi aset tekstur asli: mesh baru dengan bentuk kepala, pipi, jarak mata, hidung, rambut, warna kulit, aksesori, tinggi dan seragam rok/celana. UV dan skin rig 15 tulang tetap digunakan. Karakter utama tidak dimodifikasi.
- scripts/school_characters.gd: fungsi pembentuk mesh/perlengkapan, profil, dan model guru. scripts/npc.gd: integrasi model serta animasi. scripts/school_campus.gd: pemetaan profil ke siswa.
- tests/school_character_test.gd: pengujian profil, model guru, rig, save dan screenshot; pengujian school_test.gd dan school_life_test.gd untuk regresi.
- Model NPC masih bergaya stylized low-poly; karakter guru dibuat dari mesh parametrik, bukan model bertekstur eksternal.
## Identitas siswa di sekolah dan kota

- Model utama tidak diganti. Rambut hitam runcing dan kombinasi kaus biru dengan celana navy tetap milik pemain.
- Profil NPC mengikuti nama, bukan urutan tugas. Raka selalu memakai kacamata bulat dan rambut ikal cokelat, dengan kaus jingga bergaris krem dan celana hijau tua di kota. Dina memiliki dua sanggul dan jepit kuning, dengan baju ungu saat di kota. Identitas Raka dan Nisa tidak tertukar saat giliran membantu teman berubah.
- Untuk 21 siswa, delapan bentuk rambut dikombinasikan dengan bentuk wajah, warna rambut, proporsi mata dan aksesori. Semua bagian rambut sewarna disatukan dalam satu mesh per siswa dan ikut tulang Head. Seragam, tas, rig dan animasi lama tetap dipakai. Perubahan bersifat visual, tanpa tambahan collider atau data save.
- tests/student_identity_test.gd memeriksa profil bernama pada dua hari, pergantian tas, perbedaan pakaian serta identitas saat bertemu di kota. Untuk suite lengkap gunakan profil user:// terisolasi, bukan slot permainan pribadi.

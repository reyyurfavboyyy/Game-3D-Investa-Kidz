# Game Investa v19 — Identitas NPC sekolah

- Bu Mirna memakai model guru perempuan dewasa terpisah (blus, rok panjang, sanggul dan kacamata), bukan mesh warga laki-laki.
- 21 siswa: 12 duduk, 6 berjalan, 3 karakter tugas/teman. Profil visual tetap berdasarkan ID, sehingga tidak acak saat reload.
- Model siswa merupakan variasi aset tekstur asli: mesh baru dengan bentuk kepala, pipi, jarak mata, hidung, rambut, warna kulit, aksesori, tinggi dan seragam rok/celana. UV dan skin rig 15 tulang tetap digunakan. Karakter utama tidak dimodifikasi.
- scripts/school_characters.gd: fungsi pembentuk mesh/perlengkapan, profil, dan model guru. scripts/npc.gd: integrasi model serta animasi. scripts/school_campus.gd: pemetaan profil ke siswa.
- tests/school_character_test.gd: pengujian profil, model guru, rig, save dan screenshot; pengujian school_test.gd dan school_life_test.gd untuk regresi.
- Model NPC masih bergaya stylized low-poly; karakter guru dibuat dari mesh parametrik, bukan model bertekstur eksternal.
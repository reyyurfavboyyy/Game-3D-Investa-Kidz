# Suasana kota ambient - Petualangan Kota Ilmu

## Figuran visual
- Enam pejalan kaki pada tiga lingkar trotoar di Kota Ilmu, Taman Raya dan Permukiman Ceria. Hanya mengambil node Visual dari scene NPC sebelum masuk scene tree, dengan material pakaian/rambut bervariasi, ayunan anggota tubuh dan arah hadap sesuai gerak. Jalur dipilih sekali dari ruas trotoar, diuji dengan grid/collider statis, menjauhi pintu rumah, anchor dan titik aktivitas NPC. Tidak ada NavigationAgent3D, collider, marker, grup NPC, dialog, kuis, atau entri save.
- Tiga kucing low-poly dengan variasi bulu di dekat bangku Bukit Hijau, Taman Raya dan Permukiman Ceria. Mesh dibagi, kucing berjalan pendek 1–2 meter di rute sekitar bangku yang divalidasi sekali; kaki mengayun bergantian, tubuh berputar menghadap tujuan, kemudian duduk beberapa detik dengan idle napas/kepala/ekor. Pada malam kucing tetap berjalan sesekali dengan laju lebih pelan dan waktu duduk lebih lama, tanpa teleport. Tanpa collider dan bayangan dinamis. Bayangan kontak hanya mesh datar transparan. Hewan tetap berada di area aman pada malam dan hanya dianimasikan ketika cukup dekat. Tidak ada model hewan yang cocok di aset lama.
- Dua kawanan burung yang sudah ada (tiga ekor per kawanan, total enam), tetap terbang melingkar dan mengepakkan sayap; cast_shadow dimatikan. Burung lama beristirahat mulai 19:00.
- Figuran baru tidak terlihat saat lobi, di sekolah atau dalam rumah. Mulai pukul 21:00 pejalan kaki hilang, lalu kembali saat pagi; menggunakan kondisi curfew yang sudah ada. Tidak mengubah NPC, aktivitas, misi atau posisi bangunan.

## Kendaraan
- Sebelas kendaraan sudah ada, termasuk tiga di City/Traffic dan delapan distrik luar. Jumlah ini lebih tinggi dari permintaan 4–6; tidak dikurangi atau ditambah karena tes lama memeriksa 3 mobil pusat, 8 mobil distrik serta simulasi 11 mobil. Rute dan variasi cat bawaan dipertahankan, termasuk STOP, sinyal lampu, prioritas pejalan, sweep fisika, dan reservasi simpang.
- Setiap mobil punya material emission depan bersama untuk kedua lampu, aktif pada fase Malam (18:00 ke atas) dan padam saat pagi, tanpa SpotLight3D atau OmniLight3D baru. Lampu rem lama tetap berfungsi. 

## Audio
- `assets/audio/ambience_park.wav` dipakai ulang untuk ambience siang. Pemutar day/night melalui bus SFX yang mengikuti slider yang sama; musik dan gain efek lama tidak diubah. Transisi silang 2,5 detik mulai fase Malam (18:00), dan kembali siang saat pagi.
- Belum ada rekaman alami malam di aset. Opsional tambahkan file yang dimiliki/berlisensi `assets/audio/ambience_night.ogg` (disarankan) atau `assets/audio/ambience_night.wav`, lalu impor ulang di Godot. Jika keduanya tidak ada, suara siang meredup menuju senyap tanpa error. Tidak memakai suara sintetis tambahan atau mengambil musik eksternal.
- Semua pergerakan ambient dan kedua pemutar berhenti pada pause. Musik menu lama tetap berjalan pelan sesuai perilaku semula.

## Pengujian
`tests/ambient_life_test.gd` menguji 6 figuran, 3 kucing, 6 burung, 11 kendaraan, rute, grup misi, shadow, lampu malam, curfew, pause, audio dan save. Tes lama tidak diubah. Semua tes menggunakan direktori user:// terisolasi; jangan menjalankan tes penuh pada slot pribadi. 

Desain ditujukan ringan (mesh sederhana, tanpa collider figuran dan tanpa pencarian jalur tiap frame). Performa target HP/tablet belum diukur.
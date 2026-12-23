# Game Investa - Lompatan Natural (Versi 12)

Pembaruan ini memperbaiki gerakan lompat yang terlalu tinggi/melayang di versi sebelumnya. Geometri dan rig karakter pengguna, dunia, 20 quest, aturan lalu lintas dan save game tetap dipertahankan.

## Fisika aktual dan kontrol
- Space memicu ancang-ancang singkat (0,15 detik saat diam atau 0,11 detik saat bergerak), tolakan, fase naik, turun dan pendaratan.
- Kecepatan vertikal awal 2,65 m/s saat diam dan 2,95 m/s saat bergerak, menggunakan gravitasi Godot. Hasil ukur: tinggi 0,381 m saat diam dan 0,469 m saat lari; waktu terbang 0,55 dan 0,617 detik.
- Lompatan bergerak membawa momentum horizontal sampai 5,2 unit/detik; koreksi arah di udara terbatas, sehingga tidak berhenti/berbalik mendadak. Tidak ada double jump.
- Saat mendarat lutut menekuk dan tubuh meredam benturan. Recovery pendek (0,24/0,21 detik), lalu kembali ke idle/walk/run sesuai input.
- Kamera mengikuti naik turun tubuh dengan redaman. Pemuatan save mengatur ulang state gerakan dengan aman.

## Animasi
assets/models/build_character_rig.py meregenerasi GLB dari FBX asli dengan 12 klip:
Idle, Walk, Run, Talk, JumpPrep, Jump, Fall, Land, JumpPrepRun, JumpRun, FallRun, LandRun. Pose lompat diam dan lari dipisah, bukan pose simetris yang diulang. Rotasi lokal kaki, kepala, torso dan lengan ditentukan fase. Pelvis disesuaikan dengan panjang kaki dan mesh telapak aktual; tinggi terbang tetap ditentukan CharacterBody3D. Fall tidak di-loop. Kontak telapak pada klip grounded dari GLB diukur sekitar -1,6 hingga +0,3 cm. Ini animasi keyframe procedural buatan tangan, bukan motion capture.

scripts/player.gd: status persiapan, gravitasi, momentum, transisi klip, pendaratan dan kamera.
scripts/main.gd: reset state saat load.
tests/animation_state_test.gd: ukur ketinggian/durasi, tahapan animasi, momentum, tanpa double jump, kamera, kembali idle. Tes regresi open_world_test.gd, save_pause_test.gd, smoke_test.gd: seluruh lulus.

Dengan ketinggian realistis yang lebih rendah, lompat tidak dirancang untuk menembus atau melompati pagar tinggi seperti sebelumnya. Jalankan F8 lalu F5 untuk mencoba versi ini.

# Game Investa - Petualangan Ilmu (Versi 7)

Versi ini menggantikan sistem Peti Ilmu dalam panduan lama dengan quest percakapan warga. Tidak ada peti aktif di map. Dunia v6 (252 x 252 unit, 9 distrik, 118 bangunan, 24 NPC, 11 mobil, aset Kenney dan collision) dipertahankan.

## Alur bermain
1. Pilih kelas 4/5/6. Jelajahi kota dengan WASD/panah, Shift untuk lari, Space lompat, Q/E atau klik kanan-geser untuk kamera.
2. Peta M menampilkan NPC quest dengan tanda ! emas; NPC selesai hijau. Semua 24 NPC dapat diajak berbicara, 12 membawa tantangan kuis.
3. Dekati NPC, tekan F. Kamera berpindah dan mendekat dengan tween, karakter saling menghadap dan berjalan dihentikan sementara.
4. Kartu dialog menampilkan nama, peran, teks, pilihan topik "Siapa kamu?", "Ceritakan tempat ini", mulai tantangan atau akhiri percakapan. Warga tanpa quest memberikan petunjuk.
5. Jawab empat pilihan. Jawaban benar +10, salah ada penjelasan, quest selesai sekali. Jika memilih Esc sebelum menjawab, quest belum selesai dan soal tetap tersedia. NPC yang selesai masih bisa ditanya, tetapi tidak memberi poin kedua kali.
6. Selesaikan 12 NPC; skor maksimum 120. M membuka peta ketika tidak sedang berdialog.

## Implementasi
- data/npc_dialogues.json: 12 profil NPC, peran, sapaan, topik diri dan wilayah. data/questions.json: 36 soal (12 per kelas), indeks quest tetap.
- scripts/main.gd: deteksi NPC dekat dan garis pandang, orkestrasi dialog, jawaban, penutupan, hasil.
- scripts/dialogue_camera.gd: kamera terpisah dengan pilihan sudut yang bebas dinding melalui raycast, interpolasi transform dan FOV 70 ke 49, kembali ke kamera player.
- scripts/ui_manager.gd: HUD quest, panel dialog RPG, pilihan, kuis, hasil dan restart.
- scripts/npc.gd: pivot bahu, kaki, kepala; gestur, berhenti patroli dan menghadap pemain; marker quest.
- scripts/quiz_manager.gd: soal tetap mengikuti quest dan kelas, status selesai, skor, mencegah duplikasi.
- scripts/map_manager.gd/map_canvas.gd: ikon quest pada posisi NPC bergerak.
- scenes/main.tscn: peti tidak lagi diinstansiasi. File chest lama hanya arsip implementasi.
- assets/models/build_character_rig.py: regenerasi rig/GLB asli Investa dengan Blender. Model dan geometri sumber FBX tetap; palet sementara tetap.
- scripts/player.gd: akselerasi/deselerasi, transisi klip dengan blend, animasi ditentukan fisika; Idle breathing, Walk, Run dengan condong badan dan ayunan siku/lutut, Jump naik, Fall turun, Land tekuk lutut, Talk gestur. Bukan motion capture; masih rig manual berbasis model asli.

## Pengujian
tests/smoke_test.gd: seluruh 12 quest melalui F, pilihan topik, kuis, pembatalan, kamera, marker, pencegahan skor ganda, salah satu jawaban salah menghasilkan 110/120, layar selesai serta restart.
tests/animation_state_test.gd: Idle bergerak lembut, Walk, Run, Jump, Fall, Land, kembali Idle.
tests/open_world_test.gd, layout_clearance_test.gd, road_network_test.gd, kenney_assets_test.gd: regresi collision, map, jalan, model dan tekstur. Semua uji tersebut lulus pada komputer pengguna. Tidak menjamin seluruh kombinasi gameplay ekstrem.

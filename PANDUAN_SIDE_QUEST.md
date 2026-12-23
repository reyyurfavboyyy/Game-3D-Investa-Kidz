# Game Investa - Quest Eksplorasi dan Side Quest (Versi 8)

## Pembaruan
12 quest utama tidak lagi berkumpul di plaza. Posisi kini mendistribusikan pemberi quest ke 9 distrik. Jarak terdekat antarpemberi quest utama sekitar 41,3 unit dan antara seluruh 20 pemberi quest sekitar 32,5 unit pada saat pemeriksaan. NPC patroli pendek di trotoar, sehingga lokasi relatif tetap dan mudah ditemukan. Empat NPC lain tetap bisa diajak berdialog.

## Side quest
Misi sampingan opsional, tidak mengubah nilai akademik. Semua memberi 15 XP sesudah diterima, tujuan diselesaikan, dan kembali melapor kepada pemberi. Maksimum 120 XP terpisah dari skor kuis 120.

| Misi | Pemberi | Jenis | Tujuan |
|---|---|---|---|
| Catatan Bukit | Kak Bayu | Antar pesan | Bu Sari, Kampus Ilmu |
| Jelajah Kolam | Kak Wulan | Kunjungi lokasi | Trotoar sisi kolam Taman Raya |
| Ajakan Olahraga | Kak Dimas | Antar pesan | Kak Nanda, Arena Olahraga |
| Daftar Belanja | Bu Nining | Antar pesan | Pak Joko, Pasar & Terminal |
| Air Bersih | Kak Rini | Kunjungi lokasi | Trotoar dekat dermaga Danau |
| Tur Sekolah | Pak Rio | Kunjungi lokasi | Trotoar depan sekolah Kota Ilmu |
| Pesan Buku | Kak Rafi | Antar pesan | Pak Budi, Kampus Ilmu |
| Kenali Terminal | Kak Sinta | Kunjungi lokasi | Trotoar utara Pasar & Terminal |

## Cara bermain
- F dekat NPC lalu pilih terima misi. Quest kunjungan otomatis diperbarui ketika pemain mendekati tujuan; quest pesan diperbarui ketika berbicara pada penerima.
- M membuka peta: seru emas = utama, tanya biru = side quest, ungu = sudah memenuhi tujuan dan perlu lapor, hijau = selesai. Waypoint mengikuti NPC bergerak/tujuan side quest, berpindah ke pemberi setelah tujuan terpenuhi. Klik titik NPC untuk memilih waypoint manual.
- J membuka jurnal seluruh 8 misi dan status; J atau Esc menutup. HUD menunjukkan progres utama, sampingan dan XP.
- Setelah 12 quest utama selesai, pilih Lanjut eksplorasi untuk menyelesaikan side quest atau Main lagi untuk mulai sesi baru. Progres saat ini berlaku untuk satu sesi game.

## Struktur implementasi
- data/quest_layout.json: 12 anchor utama, 8 anchor side, 4 anchor warga biasa. X/Z adalah koordinat dunia dalam unit Godot.
- data/side_quests.json: definisi misi, pemberi, tujuan, hadiah, dan dialog.
- scripts/side_quest_manager.gd: state tersedia → aktif → siap lapor → selesai. Reward hanya dapat diklaim sekali, tidak memengaruhi quiz_manager.
- scripts/main.gd: relokasi NPC, orkestrasi misi dan dialog, jurnal serta free roam.
- scripts/npc.gd: marker berwarna dan patroli singkat; scripts/map_manager.gd dan map_canvas.gd: posisi NPC, objective dan waypoint dinamis.
- scripts/ui_manager.gd: pilihan side quest, status, XP, jurnal dan pilihan lanjut setelah tamat.

## Uji
tests/side_quest_test.gd: 12 utama/8 sampingan, 9 distrik, jarak, trotoar, jurnal, semua 4 misi antar pesan, 4 misi kunjungan, lapor, hadiah tunggal, XP terpisah. Lulus tanpa kegagalan.
tests/smoke_test.gd: 12 kuis utama, kamera, pembatalan, skor 110/120, dan lanjut eksplorasi. tests/open_world_test.gd: gerakan, collision NPC/mobil/gedung, peta. Semua lulus.
Aset Kenney, karakter, dan ukuran kota versi sebelumnya dipertahankan. Jalankan project.godot dengan Godot 4.8, F8 lalu F5 agar scene terbaru digunakan.

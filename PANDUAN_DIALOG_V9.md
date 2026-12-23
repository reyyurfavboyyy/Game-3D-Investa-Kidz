# Game Investa - Perbaikan dialog v9

Setiap NPC memiliki riwayat topik sendiri (read_topics). Sesudah memilih "Siapa kamu?", "Ceritakan tempat ini", atau petunjuk quest warga biasa, pilihan itu langsung hilang dan tetap tidak muncul saat NPC ditemui lagi dalam sesi yang sama.

- Quest utama yang sudah dijawab (benar maupun salah) tidak lagi menampilkan pilihan tantangan. Jika kuis dibatalkan sebelum menjawab, pilihan tetap tersedia.
- Side quest yang baru diterima menyembunyikan tombol terima. Progres tetap tersedia pada jurnal J. Setelah tujuan terpenuhi, muncul pilihan lapor; setelah reward diklaim, pilihan itu juga hilang.
- Topik belum dibaca tetap tersedia walaupun misi NPC sudah selesai. Saat semua topik dan misi selesai, tinggal "Akhiri percakapan". NPC tidak mengulang sapaan minta bantuan untuk misi yang sudah selesai.
- scripts/npc.gd menyimpan status topik per NPC. scripts/main.gd memeriksa status sebelum aksi. scripts/ui_manager.gd menyembunyikan tombol yang tidak tersedia. scripts/side_quest_manager.gd menentukan opsi terima/lapor hanya pada status sesuai.
- Riwayat mengikuti satu sesi permainan; Main lagi mengatur ulang riwayat dan seluruh quest.

Pengujian smoke_test.gd dan side_quest_test.gd memverifikasi 12 quest utama, 8 side quest, opsi tersembunyi, pertemuan ulang, kuis batal, topik NPC lain independen, pelaporan dan duplikasi reward. 0 kegagalan.

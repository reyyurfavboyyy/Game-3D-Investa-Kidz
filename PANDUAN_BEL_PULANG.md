# Game Investa v20 — Bel pulang otomatis

Setelah lima tugas sekolah selesai, metode pada main.gd memberi jeda untuk feedback terakhir, menutup dialog otomatis, lalu memanggil SchoolDismissal.begin. Urutan kelima tugas bebas: kuis yang benar, buku Raka, atau piket Siti bisa menjadi tugas terakhir. Jawaban salah tidak memicu bel.

## Urutan cutscene
- 0–2,2 detik: kamera menyorot bel kuningan 3D yang berayun dengan audio school_bell.wav (2,4 detik). Volume mengikuti pengaturan efek.
- 2,2–6,8 detik: Bu Mirna memberi gestur; 12 murid duduk serentak merapikan buku dan berdiri dengan peralihan animasi SitRead/Idle, lalu memakai Walk melalui lorong dan pintu. Sembilan murid di halaman mulai berjalan pulang.
- 6,8–12,8 detik: kamera menghadap gerbang. Gerbang bergeser otomatis pada detik 7,0; collision baru dinonaktifkan setelah animasi selesai. Murid melewati gerbang dengan jarak antrean.
- Setelah sekitar 13 detik, kontrol pemain kembali. Siswa yang belum sampai tetap mengikuti rute; seluruh 21 murid benar-benar keluar pada pengujian sekitar 29 detik. Pemain dapat langsung ikut keluar untuk Bab 2 Kota Ilmu.

Gerbang terkunci sebelum tugas selesai. Pak Arif tidak lagi memberi opsi izin pulang. Jurnal dan HUD diperbarui. Save setelah gerbang terbuka memulihkan kampus yang sudah bubar tanpa memutar cutscene lagi. Save lama 5/5 dengan gerbang terkunci otomatis memicu urutan pulang. Save kota tetap kompatibel.

## File
scripts/school_dismissal.gd: bel, kamera, subtitle, animasi buku dan rute murid.
scripts/school_campus.gd: kondisi tugas, gate, buku siswa, save/load.
scripts/main.gd: pemicu otomatis setelah dialog/feedback dan transisi kota.
scripts/ui_manager.gd: jurnal dan petunjuk.
tests/school_test.gd: skenario piket terakhir, bel, 21 murid keluar, collision gate, kontrol, save/load, Bab 2.
tests/school_dismissal_order_test.gd: kuis dan buku sebagai tugas terakhir, jawaban salah, kompatibilitas save lama.

Pengujian fungsional di Godot 4.8 berhasil; bukan pengukuran dampak pembelajaran.

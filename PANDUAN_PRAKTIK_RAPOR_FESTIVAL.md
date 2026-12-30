# Aktivitas belajar, rapor, dan Festival Ilmu

## Cara mencoba
- Bu Mirna (sekolah): latihan kedua adalah pengelompokan IPA. Latihan tetap tiga, tugas sekolah tetap lima.
- Bu Intan (Permukiman Ceria): minigame simulasi menyeberang, memperhatikan zebra cross, sinyal pejalan kaki, dan kendaraan.
- Pak Joko (Pasar dan Terminal): pilih jumlah barang di keranjang, hitung total harga, lalu ketik kembalian.
- Mulai hari keempat, latihan ketiga Bu Mirna menjadi Festival Ilmu jika sertifikat belum diraih. Tiga praktik diselesaikan berturut-turut. Pemain tetap dapat bermain setelah festival.
- Jika jawaban praktik keliru, petunjuk muncul dan pemain dapat mencoba lagi. Keluar dari praktik sebelum selesai tidak menuntaskan quest.
- Pukul 21.00 aktivitas kota ditutup seperti biasa. Di rumah, tekan J untuk melihat rapor; F dekat ranjang membuka pilihan istirahat. Pilih tidur, baca rapor harian, tekan TIDUR untuk lanjut ke animasi tidur dan pagi hari berikutnya.

## Penyimpanan
learning_minigames.gd menyajikan aktivitas interaktif dengan waktu dunia dijeda.
learning_record.gd mencatat percobaan, koreksi, hasil praktik, rapor (14 hari terakhir), dan sertifikat. main.gd menyimpan catatan ini sebagai bagian opsional learning di save JSON. Save lama tetap dapat dimuat. Nilai kota harian dan XP sampingan tetap terpisah. Rapor menampilkan Ringkasan, Kegiatan, Catatan, dan tombol TIDUR; kegiatan yang dibatalkan tidak dicatat sebagai selesai. Sertifikat adalah penghargaan di dalam game, bukan dokumen resmi sekolah.

sleep_sequence.gd menggerakkan visual karakter ke tempat tidur tanpa memindahkan collider ke atas ranjang; kamera menyorot, layar menggelap, hari berganti dan animasi serta kontrol kembali. Quest kota tetap dimulai ulang sesuai hari.

## Pengujian
Gunakan salinan proyek dengan nama aplikasi berbeda atau slot uji terpisah. tests/learning_integration_test.gd menguji alur dialog, praktik, penutupan jam malam, rapor, sleep, festival, dan save/load. tests/sleep_sequence_test.gd memeriksa pose dan transisi.

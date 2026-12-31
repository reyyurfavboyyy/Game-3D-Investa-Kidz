# Aktivitas belajar dan akhir cerita

## Empat hari pertama
- Mulai pelajaran dengan F di bangku. Ada dua sesi, masing-masing empat latihan. Latihan kedua berupa praktik IPA. Saat istirahat pemain boleh membantu teman. Setelah latihan kedelapan, bel pulang berbunyi.
- Hari keempat, latihan terakhir adalah Festival Ilmu bila sertifikat belum diraih. Selesaikan praktik IPA, belanja dan menyeberang. Membatalkan kegiatan tidak memberikan sertifikat. Setelah berhasil, pemain tetap dapat pulang, berganti pakaian dan menjelajah sampai jam malam pukul 21:00.
- Di kota, Bu Intan menawarkan simulasi menyeberang dan Pak Joko menawarkan praktik belanja. Praktik yang belum benar boleh diulang.
- Di rumah, J hanya membuka rapor untuk dibaca. F di ranjang dan memilih tidur setelah pukul 17:00 membuka Rapor Harian. Tekan TIDUR untuk melihat Rapor 4 Hari jika sertifikat sudah diperoleh. Sebelum itu, tidur tetap melanjutkan hari sekolah berikutnya.

## Dua pilihan di akhir cerita
- LANJUT MAIN: bangun di rumah pukul 07:00 dalam mode bebas. Tidak wajib sekolah. Baju santai, pintu keluar, misi, jam malam dan tidur tetap berfungsi. Sertifikat, XP dan status misi sampingan tetap ada. Seperti biasa, nilai kota diakumulasi dan 12 slot utama dibuka lagi dengan latihan hari baru. Skor utama harian kembali nol.
- MAIN BARU: pilih level lalu konfirmasi. BATAL kembali ke rapor akhir. Memilih level saja tidak mereset apa pun. Setelah konfirmasi, permainan mulai lagi di sekolah pada Hari 1. Slot diganti saat penyimpanan berikutnya, termasuk autosave. Konfirmasi juga berlaku jika memilih level baru lewat lobi dengan save valid.
- Rapor akhir memakai maksimal empat rapor harian berbeda, termasuk hari ini. Jumlah bantuan adalah banyaknya kegiatan membantu, bukan jumlah teman unik. XP dan misi sampingan bersifat kumulatif, bukan penjumlahan berulang. Jika data lama kurang lengkap, judul Rapor Akhir menyebut jumlah hari yang tercatat di bagian pencapaian. Save lama yang melewati Hari 4 tanpa penanda akhir bisa melihat penutup saat tidur setelah meraih sertifikat.
- Saran latihan mengikuti jumlah kesalahan terbesar dalam empat rapor terakhir. Tanpa kesalahan, pemain bebas memilih. Ketika keluar rumah tanpa tujuan atau misi sampingan terpilih, penunjuk arah mengutamakan NPC yang sesuai saran. Kuis tetap boleh dikerjakan dalam urutan apa pun.
- Hari 5 dan 6 memakai 36 soal tambahan (6 soal IPA/umum per level per hari) dari data/free_city_questions.json. Mulai Hari 7, enam paket berputar kembali. Angka matematika terus berganti. Sistem tidak menjanjikan soal unik tanpa batas.

## Teknis dan pengujian
- learning_record.gd menyimpan maksimal 14 rapor, sertifikat dan penanda opsional free_play dalam learning. Festival adalah penghargaan di dalam game, bukan sertifikat resmi. main.gd dan day_cycle.gd memastikan satu kali pergantian hari dan penyimpanan setelah bangun. Menutup permainan sebelum mengonfirmasi rapor tidak memajukan hari.
- Gunakan profil uji terisolasi dengan nama dan direktori user berbeda. tests/learning_integration_test.gd memeriksa Festival dari bangku sekolah sampai bel pulang. tests/story_end_test.gd memeriksa rangkuman, konfirmasi di rumah dan lobi, transisi mode bebas, soal baru serta kompatibilitas save. tests/sleep_sequence_test.gd memeriksa animasi tidur.

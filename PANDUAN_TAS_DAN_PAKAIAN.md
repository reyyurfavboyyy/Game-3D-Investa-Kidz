# Tas dan perubahan pakaian pemain

- Pagi di luar rumah: seragam merah-putih dan tas sekolah.
- Saat F di bangku KURSIMU untuk belajar: tas dipindahkan ke meja kelas. Seragam tetap dipakai. Saat istirahat atau berdiri sementara, tas tetap di meja.
- Menjelang bel pulang: pemain otomatis membawa tas lagi.
- Keluar gerbang setelah pelajaran: waypoint otomatis menuju rumah. NPC tetap beraktivitas, tetapi misi kota serta penanda tujuan quest tidak tersedia sampai pemain mengganti pakaian. Pemain tetap dapat berjalan ke rumah tanpa dinding tambahan.
- Masuk rumah (F): tas disimpan di rak lemari. Dekati LEMARI BAJU dan tekan F, pilih Ganti baju santai. Transisi tertutup menjaga perubahan pakaian sederhana. Setelah berpakaian santai, misi siang kembali tersedia. Jika jam sudah 21.00, misi tetap tutup sesuai jadwal warga.
- Tidur memakai pakaian santai. Saat pagi, pilih seragam di lemari atau cukup keluar rumah untuk otomatis memakai seragam dan tas.
- Data wardrobe (attire, school_bag_left, change_pending) disimpan di savegame JSON yang sama; save lama tetap dapat dibuka. Hari yang sudah berada dalam eksplorasi kota tidak dipaksa mengulang pergantian baju.

Model pemain asli tidak diubah: dua mesh turunan memakai rig, skeleton, skin, dan animasi lama. Tas di meja/lemari dibuat dari bentuk tas model asli. wardrobe_manager.gd mengatur status, player_wardrobe_visual.gd menukar mesh, wardrobe_furniture.gd menyediakan lemari dan prop tas.

Tes utama: tests/wardrobe_flow_test.gd (dari sekolah sampai rumah dan berangkat esok hari, termasuk save/load). Jalankan tes dengan profil salinan terisolasi.

## Teman sekolah
- Semua 21 siswa selain pemain menyimpan tas selama kegiatan sekolah. 12 siswa duduk memiliki tas di meja masing-masing; sembilan siswa halaman menyimpan tas pada rak di depan perpustakaan. Tas bukan collider tersendiri; meja dan rak tetap solid.
- Pada bel pulang, tas dipakai kembali sebelum murid meninggalkan sekolah. Ketika save setelah pulang dimuat, rak dan meja kosong.
- Model siswi tetap punya rok dan profil wajah/rambut yang berbeda. Dua teman belajar yang juga hadir sebagai NPC kota (Dina dan Raka) menggunakan outfit santai berbeda tanpa tas.
- tests/classmate_backpacks_test.gd memeriksa 21 model, 21 prop, pergantian saat bel, save/load, serta dua model kasual di kota.

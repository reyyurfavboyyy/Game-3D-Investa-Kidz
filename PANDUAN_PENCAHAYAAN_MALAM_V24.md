# Perbaikan pencahayaan malam v24
- Pencahayaan malam sebelumnya terlalu redup dan biru, terutama pada model pemain.
- Ambient malam 0.53 menjadi 0.90 dengan warna lebih netral; cahaya bulan dan fill global diperkuat. Brightness dan contrast berubah halus sesuai waktu. Langit tetap biru gelap berbintang dan 212 lampu jalan tetap memakai jadwal yang sama.
- Satu OmniLight3D lembut tanpa shadow mengikuti sudut kamera pada malam hari, menggunakan layer render tambahan khusus visual karakter. Saat dialog, pusat cahaya berada di antara pemain dan NPC; siang hari dinonaktifkan.
- Tidak mengubah collision, model, quest, skor, waktu save, maupun format save.
- Tes tests/night_readability_test.gd membandingkan adegan 23:30 sebelum dan sesudah, memeriksa rotasi kamera, lampu siang, dan load di malam hari.

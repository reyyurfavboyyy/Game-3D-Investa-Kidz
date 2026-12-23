# Game Investa v15 — Shader & Pencahayaan

Pembaruan visual bergaya low-poly yang lebih nyaman dilihat dan tetap cocok untuk game SD.

- Langit kustom: gradien atmosfer, matahari, awan prosedural (sky_daylight.gdshader).
- Permukaan rumput, aspal, trotoar, dan plaza memakai noise halus dalam koordinat dunia, detail berkurang pada jarak jauh (city_surface.gdshader).
- Kolam, danau dan air mancur memakai normal riak yang bergerak, respons cahaya dan Fresnel ringan (stylized_water.gdshader). Tidak menggeser vertex sehingga collision tidak berubah.
- Matahari kini mengarah ke wajah karakter ketika berada di home screen; cahaya hangat dengan fill dingin, directional shadow dan kabut jarak ringan.
- scripts/visual_style.gd mengatur tiga tipe material jaringan jalan, floor, taman, plaza, serta empat permukaan air tanpa mengubah data quest atau save.
- GL Compatibility tetap menjadi default, supaya tampilan warna model karakter dan kompatibilitas PC lama dipertahankan. Ada cabang alias preset AO untuk Forward+ jika renderer tersebut dipilih, tetapi tampilan final dibuat dan diuji di Compatibility.
- Pada RTX 3050 Laptop, sampel dua detik kamera danau 1152 × 648 sebelum perubahan sekitar 145 FPS dan sesudah sekitar 128 FPS. Bukan benchmark menyeluruh; performa berbeda menurut perangkat, adegan dan driver.
- tests/shader_test.gd mengecek konfigurasi shader/material dan collision. tests/visual_style_test.gd menyediakan sudut kamera pembanding (tangkapan layar di folder Documents pada komputer pengembang).
- Save game, quest, NPC, layout jalan, model karakter, animasi, audio, dan home screen versi sebelumnya tetap tersedia.

Tekan F8 lalu F5 setelah perubahan file terdeteksi Godot.
# Lampu jalan otomatis v23
- 168 lampu jalan (dua tiap ruas, dipasang selang-seling di tepi trotoar) dan empat lampu area SD Investa; 40 lampu lama ikut menyala. Total 212 titik cahaya.
- Pukul 17.00 mulai menyala bertahap, penuh pada pukul 18.30, padam pagi hari. Warna cahaya kuning hangat, lensa emissive, cahaya nyata pada karakter dan permukaan jalan.
- Mesh lampu dibatch menggunakan MultiMesh, collider tiang dipisah. Maksimal 18 OmniLight3D aktif dekat pemain; cahaya tanpa shadow dinamis agar ringan di renderer Compatibility. Sorot lembut tambahan diproyeksikan pada bidang datar jalan memakai shader.
- Tidak mengubah jaringan jalan, rambu lalu lintas, misi, atau format save.
- Script: scripts/street_lighting.gd, scripts/day_cycle.gd, shaders/street_light_pool.gdshader. Tes: tests/street_lighting_test.gd.

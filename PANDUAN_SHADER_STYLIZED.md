# Shader stylized anime - Petualangan Kota Ilmu

## Renderer dan material
Godot 4.8: konfigurasi desktop tetap Forward+; mobile tetap Compatibility (renderer/rendering_method.mobile="gl_compatibility"). Tidak mengubah project.godot, UI, gameplay, posisi, collider atau save.

- stylized_toon.gdshader: soft cel-shading pada material warna solid warga kota, guru, dan figuran. Bayangan kebiruan, rim tipis, specular lembut.
- stylized_toon_overlay.gdshader: next-pass ringan pada material asli model rigged. Tidak mengganti atlas albedo/normal, skin map roughness, SSS/rim, UV maupun rig. SkinStyle, pembuat pakaian pemain dan siswa meneruskan pass saat model/seragam/baju berganti. Mesh mata/mulut kecil tidak dipaksa dikonversi. Outline inverted-hull sengaja tidak ditambahkan karena mesh rigged kompleks dan prioritas kinerja.
- stylized_env.gdshader: material rumput, aspal, ubin, plaza serta bidang dinding/atap solid; tekstur Kenney 94 bangunan dipertahankan pada StandardMaterial3D salinan. Material kompleks dengan normal/roughness/atlas tidak dipaksa menjadi warna polos.
- stylized_foliage.gdshader: gradasi ketinggian dan angin kecil (sekitar 1,2% tinggi mesh maksimum), mempertahankan atlas pohon Kenney. Vertex lighting ringan; termasuk pohon kota/sekolah, MultiMesh hutan, semak, rumput dan alang-alang. Material dengan peta khusus yang tidak dapat disalin secara aman tetap menggunakan material asli. Collision tidak berubah.
- stylized_water.gdshader: diperbarui untuk empat perairan lama dan sungai selatan. Riak normal, Fresnel, warna tosca, kilau tipis, busa di tepi sungai berdasarkan UV. Tidak mengubah posisi vertex/collider atau menggunakan depth prepass berat.
- sky_daylight.gdshader: awan prosedural lebih halus, langit bergradasi, matahari/bulan dan bintang.

## Integrasi
- visual_style.gd: cache material bersama, preset pencahayaan, fog, tonemap ACES, SSAO ringan serta glow halus (Forward+ saja); Compatibility menggunakan tonemap Linear dan tanpa SSAO/glow. Tidak menambah Light3D. PCF stabil menggantikan PCSS yang meninggalkan noise visual pada karakter dan dinding.
- day_cycle.gd: warna matahari, ambient, fill, langit dan fog berubah halus dengan waktu; nilai waktu, curfew, lampu jalan dan fill karakter lama dipertahankan. Material jendela solid pada gedung prosedural berpendar malam (1.209 bidang kaca); atlas rumah Kenney tidak terkena emission. Tidak menambah shadow caster.
- skin_style.gd, player_wardrobe_visual.gd, school_characters.gd: next-pass material pada skin/seragam/kain; tekstur asli dan varian tetap menggunakan resource yang sama.
- main.gd dan ambient_pedestrians.gd: penerapan visual pada sekolah yang dibentuk ulang serta warga ambient saat dilahirkan.
- world_backdrop.gd: UV untuk riak/busa tepi sungai, tanpa perubahan geometri.
- Waktu shader diberikan oleh VisualStyle process pausable, bukan TIME. Angin dan air berhenti saat pause dan kembali bergerak saat resume.

## Tuning
- scripts/skin_style.gd: STYLIZED_GRAPHICS_ENABLED mematikan/mengaktifkan lapisan karakter, permukaan baru dan foliage. Langit/air baru tetap dipakai; flag ini bukan rollback seluruh proyek.
- scripts/visual_style.gd: SHADOW_STRENGTH=.14, RIM_STRENGTH=.13, WIND_AMPLITUDE=.012, GLOW_ENABLED=true. Forward+ menggunakan glow_intensity=.11, glow_hdr_threshold=1.75, SSAO radius=.78/intensity=.72. Jendela dikontrol oleh emission_energy_multiplier pada apply_phase().
- shaders/stylized_toon.gdshader: cel_amount=.68, roughness, soft_band; stylized_toon_overlay.gdshader: rim dan shadow tint.
- shaders/stylized_foliage.gdshader: flex/phase, gradien bawah-atas; stylized_water.gdshader: warna deep/shallow, kecepatan animasi, crest, edge_foam.
- scripts/day_cycle.gd: warna pagi/siang/sore/malam dan fog.

## Pengujian
Tes baru stylized_graphics_test.gd: 27 pemeriksaan (tekstur, seragam/baju, warga kota/ambient, sekolah, 94 bangunan bertekstur, permukaan, hutan/air, jendela, renderer, lampu, dan pause). Seluruh tes lama tetap utuh.
Render aktual desktop RTX 3050 Laptop GPU, 1152x648, Forward+ dan Compatibility: lobi, halaman sekolah, empat fase waktu, sungai, portal dan kota. Pada Forward+ sebelum pembaruan 140–144 FPS dan setelah next-pass 140–145 FPS pada sembilan sudut kamera yang sama (sampel 1,2 detik; kemungkinan dibatasi refresh/vsync, bukan benchmark menyeluruh). Tidak mengklaim FPS HP/tablet atau seluruh laptop.
Tes dijalankan dengan profil user:// terisolasi. Tangkapan layar aktual tersedia pada Downloads: Investa-Stylized-complete-*.png dan Investa-Stylized-Jendela-*.png. 

## Hasil regresi rilis
- Baseline 52/52 skrip headless lulus. Rilis akhir 53/53 skrip headless lulus, termasuk city_test.gd, skin_style_test.gd, shader_test.gd dan 27/27 pemeriksaan stylized_graphics_test.gd.
- Pengujian real Forward+ dan Compatibility tidak menunjukkan shader compile error. Pesan material null di dummy renderer pada implementasi awal diperbaiki dengan next-pass. Warning cleanup ObjectDB sesekali juga muncul pada baseline; pengulangan skin_style_test dengan --verbose lulus tanpa warning tersebut.

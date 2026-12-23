# Game Investa v18 — Model asli bertekstur

File sample.glb yang diberikan pengguna merupakan glTF 2.0 binary: mesh anak SD dengan UV dan gambar PNG 1024×1024 tertanam. Model mentah 7.192 vertex, tanpa skeleton/rig dan tanpa animasi. Tekstur menampilkan seragam putih-merah, dasi, badge, wajah, rambut, kaus kaki, sepatu, dan tas biru-kuning asli.

FBX lama memiliki geometri dengan jumlah vertex dan ukuran yang sepadan, tetapi gambar yang direferensikan (Image_0) tidak tertanam dan tidak dapat dimuat. Dengan GLB baru, pewarnaan perkiraan tidak lagi dipakai. Kedua model turunan mempertahankan gambar asli; pemeriksaan gambar RGBA menunjukkan seluruh piksel tekstur 1024×1024 identik dengan source GLB.

- assets/models/InvestaKidz-Original-Textured.glb: salinan source sample.glb, tidak dimodifikasi.
- assets/models/InvestaKidz-Uniform-Rigged.glb: karakter utama, material asli dan 15 bone, 12 klip (Idle, Walk, Run, Talk, persiapan/lompatan/jatuh/mendarat diam & lari).
- assets/models/InvestaStudent-Rigged.glb: murid sekolah, material asli dan 15 bone, 5 klip (Idle, Walk, Run, Talk, SitRead).
- build_uniform_rig.py dan build_student_rig.py: sumber Blender 4.4 untuk regenerasi rig berdasarkan GLB bertekstur. Rig dan animasi ditambahkan, bukan bawaan source.
- Model biru sebelumnya, FBX, serta data save lama tetap disimpan; tidak mengubah collider atau alur quest.
- tests/uniform_test.gd memeriksa model terpasang, skeleton, seluruh klip, collision, murid, dan save lama.

Buka game di Godot 4.8, F8 lalu F5. Model baru tampak juga di home screen dan pengguna save lama.
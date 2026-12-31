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

## Gerakan pemain dan siswa (Godot 4.8)

Model aktif memakai `KidzRig/Skeleton3D` dan `AnimationPlayer`, tanpa `AnimationTree`. Pemain ada di `Player/Visual/ModelPivot/InvestaKidz`. Siswa yang berjalan menggunakan `Visual/SchoolAvatar`; siswa di bangku menggunakan model yang sama di bawah penampung tempat duduk. Saat seragam berganti, mesh berganti tetapi kerangka tetap. Tas yang dipakai merupakan bagian mesh, bukan sendi terpisah. Tas di meja, rak dan lemari adalah properti terpisah.

### Sendi dan rencana pemetaan animasi luar

| Bagian | Bone model | Kandidat profil humanoid Godot |
| --- | --- | --- |
| Pinggul | Hip | Hips |
| Punggung dan dada | Spine | Spine |
| Kepala | Head | Head |
| Lengan atas | UpperArm_L, UpperArm_R | LeftUpperArm, RightUpperArm |
| Siku sampai pergelangan | Forearm_L, Forearm_R | LeftLowerArm, RightLowerArm |
| Tangan | Hand_L, Hand_R | LeftHand, RightHand |
| Paha | Thigh_L, Thigh_R | LeftUpperLeg, RightUpperLeg |
| Lutut sampai pergelangan | Shin_L, Shin_R | LeftLowerLeg, RightLowerLeg |
| Telapak | Foot_L, Foot_R | LeftFoot, RightFoot |

Ada 15 tulang. Tidak ada tulang Root terpisah, Chest, leher, selangka, jari, ujung sepatu, atau tas. Sumbu dan orientasi istirahat harus diperiksa terhadap sumber. Animasi Mixamo tidak dapat dianggap langsung cocok. Untuk eksperimen, gunakan salinan impor dengan BoneMap pada kedua rig dan SkeletonProfileHumanoid; cek sisi L/R secara visual, pose istirahat, tinggi pinggul, dan arah hadap. Sesuaikan tulang Root bila dibutuhkan pada salinan. Gerak dada dan bahu dari tulang sumber yang tidak punya pasangan perlu digabungkan atau disesuaikan saat retargeting. Gunakan klip di tempat agar perpindahan tidak ganda dengan CharacterBody3D. Coba dengan nama klip terpisah karena Idle, Walk, Run diisi saat permainan berjalan. Tidak ada animasi eksternal yang diimpor atau diuji.

Rujukan: [Retargeting 3D Skeletons](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html) dan [SkeletonProfileHumanoid](https://docs.godotengine.org/en/stable/classes/class_skeletonprofilehumanoid.html).

### Cara kerja dan pengecekan

- `scripts/character_motion.gd`: klip Idle, Walk, Run dibuat dari pose dasar rig dengan penyimpanan terpisah untuk pemain dan siswa. Arah lokal tiap sendi dikoreksi terhadap rest pose. Pinggul dan bahu berputar berlawanan; badan condong saat berlari. Setelah interpolasi, empat titik acuan per sepatu menyesuaikan ketinggian visual terhadap permukaan. Data ubin dan ruas jalan disimpan sementara per area, tanpa raycast, ragdoll atau collider baru.
- `scripts/player.gd`: tempo menurut kecepatan nyata dan fase langkah diteruskan ketika Shift berubah. `scripts/school_characters.gd`: pasang klip asli siswa dengan fase napas berbeda per identitas. `scripts/npc.gd`: gunakan kecepatan aktual serta tinggi model dan jangan gandakan pantulan dari pivot lama.
- `scripts/classroom_seating.gd`, `scripts/school_recess_life.gd`, `scripts/school_dismissal.gd`: sesuaikan tempo dengan langkah siswa saat berpindah kelas, bermain atau pulang. `scripts/ambient_pedestrians.gd`: figuran tetap memakai pivot bahu dan pinggul tanpa skeleton; napas, lengan, dan putaran torso mengikuti fase masing-masing.
- `tests/character_motion_test.gd`: ukur titik alas sepatu selama 48 fase untuk tiap kombinasi 3 karakter, 3 pakaian dan 3 klip pada ubin datar. Periksa tempo dan pause. Jalankan di profil uji terpisah dari save pemain. Pemeriksaan ini tidak menjamin semua permukaan, kontak kain, atau pergeseran horizontal nol; irama langkah dibatasi agar tidak tampak terlalu cepat saat sprint.
- Verifikasi visual: amati dari samping ketika diam, lalu jalan, tahan dan lepas Shift, berbelok serta berhenti. Ulangi saat istirahat, sepulang sekolah, dan setelah berganti pakaian. Tekan Esc saat berjalan untuk memeriksa pembekuan pose.

### Lari pemain: orientasi dan pemeriksaan dari belakang

Pada `scenes/player.tscn`, karakter menghadap −Z, atas +Y. Klip dibuat dalam GDScript saat model dimuat. Untuk menekuk sendi di bidang depan–belakang, vektor +X **model** diproyeksikan ke ruang lokal setiap bone melalui invers basis global pada pose istirahat. Angka berikut adalah komponen vektor arah dalam koordinat lokal (X, Y, Z), bukan sudut Euler.

| Bone | Kiri | Kanan |
| --- | --- | --- |
| UpperArm | (0.5857, 0.6671, 0.4604) | (0.5857, −0.6671, −0.4604) |
| Forearm | (0.6694, 0.5749, 0.4704) | (0.6694, −0.5749, −0.4704) |
| Thigh | (0.9999, 0.0088, 0.0088) | (0.9999, −0.0088, −0.0088) |
| Shin | (0.9997, −0.0174, −0.0174) | (0.9997, 0.0174, 0.0174) |
| Foot | (1, 0, 0) | (1, 0, 0) |

Spine dan Hip: (1, 0, 0). Uji +5° pada lengan dan kaki memindahkan sendi berikutnya ke arah −Z tanpa pergeseran X. Untuk mencondongkan badan ke depan digunakan sudut negatif pada Spine. Putaran badan memakai Y dan koreksi bukaan lengan memakai Z di ruang model. Rotasi siku dihitung relatif terhadap rotasi lengan atas agar tidak mewarisi bukaan samping dua kali.

- Pada Run, target ayunan lengan atas relatif ke dada adalah −58° sampai +38°. Siku menekuk ke depan sekitar 79–91° dari posisi lurus. Saat tangan maju, lengan bawah sedikit masuk ke depan dada. Karena rig tidak punya selangka, titik awal lengan diberi ruang di sisi bahu agar lipatan siku tidak memotong pinggang dan tas. Koreksi ini tidak memindahkan CharacterBody3D.
- Lean lari terukur 11,6–13,6°. Putaran panggul sekitar ±7,5° dan garis bahu sekitar ±8° dalam arah berlawanan. Paha memakai kunci −36° hingga +62°; lutut mencapai sekitar 120°. Ujung kaki turun saat lepas landas. Tinggi pinggul berubah sekitar 5 cm dua kali per putaran.
- Saat kecepatan stabil 3,9 dan 7,2 unit/detik, tempo visual sekitar 2,02 dan 2,62 putaran/detik. Pergantian Walk–Run meneruskan fase kaki; durasi blend yang diminta 0,19 detik dan kembali ke Idle 0,20 detik. Tidak ada pemindahan akar karakter melalui klip.
- `tests/player_run_test.gd` mengukur posisi sendi setelah klip dimainkan, termasuk dua puncak tumpuan, arah lengan terhadap paha, tekukan siku, angkatan tumit bergantian, serta pemisahan klip pemain dari siswa. Uji rotasi dan kontak merupakan sampel; bukan jaminan bahwa tidak akan ada pergeseran kecil saat berbelok atau melewati tepi permukaan.

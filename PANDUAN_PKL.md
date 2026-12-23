# Panduan Godot 4: Game Edukasi 3D – Petualangan Peti Ilmu
**Prototipe laporan PKL | Sasaran: siswa SD kelas 4, 5, dan 6**

## 1. Konsep, tujuan, dan cara menjalankan
Pemain memilih kelas, menjelajahi taman 3D, membuka empat Peti Ilmu, lalu menjawab soal Matematika, IPA, dan Pengetahuan Umum. Jawaban benar bernilai 10 poin; jawaban salah tidak mengurangi skor dan menampilkan jawaban serta penjelasan. Setelah empat peti selesai dijawab, hasil tampil (maksimal 40 poin). Permainan dapat diulang. Ini prototipe pembelajaran, bukan alat penilaian akademis formal; guru dapat menyesuaikan soal dengan materi yang sedang diajarkan.

### Membuka proyek
1. Buka Godot 4.8 (proyek memakai GDScript Godot 4 dan renderer Compatibility).
2. Project Manager → Import → pilih `project.godot` di folder `game-investa`. Jika proyek sudah terdaftar, klik Edit. Jika editor sedang terbuka, muat ulang bila diminta.
3. Buka `scenes/main.tscn` untuk melihat map. Tekan F5 (Run Project), bukan hanya F6 pada scene player.
4. Pilih Kelas 4, 5, atau 6. Tidak memerlukan jaringan maupun aset eksternal.
5. Mulai dari peti tepat di depan pemain. Dekati sampai petunjuk muncul lalu tekan E.

| Kontrol | Fungsi |
|---|---|
| W / ↑ | Maju mengikuti kamera |
| A / ← | Geser kiri |
| S / ↓ | Mundur |
| D / → | Geser kanan |
| Space | Lompat saat menyentuh tanah |
| Q / E | Putar kamera ketika tidak di dekat peti (Q tetap aktif saat dekat peti) |
| Tahan klik kanan + geser mouse | Orbit kamera secara horizontal dan vertikal |
| E dekat peti | Buka peti terdekat yang belum dibuka |
| Klik kiri | Pilih kelas, jawaban, Lanjutkan, dan Main lagi |

**Konflik E:** E terdaftar di dua action. Main memilih peti belum dibuka yang terdekat dalam Area3D; apabila ada, kamera menonaktifkan putaran E dan Main membuka hanya satu peti pada saat tombol baru ditekan. Jika tidak ada, E hanya mengorbit kamera. Kursor selalu terlihat; kontrol gerakan/kamera dinonaktifkan saat modal tampil. Tidak ada pengurangan skor karena salah agar anak tidak takut mencoba.

## 2. Struktur folder dan fungsi berkas
```
game-investa/
├── project.godot           # scene utama, Input Map, layer, renderer
├── icon.svg
├── scenes/
│   ├── main.tscn           # taman, pencahayaan, dekorasi, instans peti/player
│   ├── player.tscn         # karakter, mesh, collision, dan spring arm
│   ├── chest.tscn          # peti, collision, Area3D, petunjuk 3D
│   └── ui.tscn             # CanvasLayer, UI dibuat oleh UIManager saat _ready()
├── scripts/
│   ├── main.gd             # koordinator gameplay
│   ├── player.gd           # gerakan, gravitasi, lompat dan rotasi visual
│   ├── camera_rig.gd       # orbit Q/E dan drag mouse
│   ├── chest.gd            # peti, signal, animasi indikator
│   ├── quiz_manager.gd     # bank soal, pilihan kelas, validasi, skor
│   └── ui_manager.gd       # tampilan dan signal tombol
├── data/
│   └── questions.json      # 12 soal (empat untuk tiap kelas)
├── tests/
│   └── smoke_test.gd       # pengujian otomatis melalui main.tscn
└── PANDUAN_PKL.md
```
Berkas .tscn bisa dibuka dan diedit secara visual melalui Scene Tree dan Inspector. Semua kode GDScript lengkap ada di berkas scripts, dengan komentar bahasa Indonesia; tidak perlu menyalin potongan kode dari panduan ini. Folder .godot adalah cache otomatis Godot dan tidak perlu dikirim. Konfigurasi awal di komputer disimpan sebagai project.godot.before-peti-ilmu.bak.

## 3. Tahap pertama — Map dan lingkungan (main.tscn)
### Node tree
```
Main (Node3D) [main.gd]
├── WorldEnvironment
├── DirectionalLight3D
├── Floor (StaticBody3D)
│   ├── MeshInstance3D
│   └── CollisionShape3D
├── Decorations (Node3D)
│   ├── TreeA (StaticBody3D)
│   │   ├── MeshInstance3D
│   │   └── CollisionShape3D
│   ├── TreeB (StaticBody3D)
│   │   ├── MeshInstance3D
│   │   └── CollisionShape3D
│   ├── RockA (StaticBody3D)
│   │   ├── MeshInstance3D
│   │   └── CollisionShape3D
│   └── RockB (StaticBody3D)
│       ├── MeshInstance3D
│       └── CollisionShape3D
├── Boundary (StaticBody3D)
│   ├── West (CollisionShape3D)
│   ├── East (CollisionShape3D)
│   ├── North (CollisionShape3D)
│   └── South (CollisionShape3D)
├── Chests (Node3D)
│   ├── Chest1 (instance chest.tscn)
│   ├── Chest2 (instance chest.tscn)
│   ├── Chest3 (instance chest.tscn)
│   └── Chest4 (instance chest.tscn)
├── Player (instance player.tscn)
├── QuizManager (Node) [quiz_manager.gd]
└── UIManager (instance ui.tscn)
```

### Membuat dari awal di editor
1. Scene → New Scene → 3D Scene, ubah nama root Main. Simpan sebagai scenes/main.tscn.
2. Tambahkan StaticBody3D bernama Floor, transform position (0, -0.5, 0). Tambahkan MeshInstance3D dengan Mesh → New BoxMesh. Buka Size dan masukkan (30, 1, 30). Pada Material → New StandardMaterial3D, atur Albedo hijau lembut (0.48, 0.77, 0.43). Permukaan atas tepat y=0.
3. Buat CollisionShape3D sebagai anak Floor dan Shape → New BoxShape3D, Size (30, 1, 30). Mesh hanya terlihat; collision yang menahan pemain.
4. Tambah DirectionalLight3D; rotasi X sekitar -54,4°, Y -31,5°, Energy 1.15, Shadow → Enabled. Tambah WorldEnvironment; Environment → New Environment; Background Mode Sky, Sky → New Sky, Sky Material → New ProceduralSkyMaterial. Isi sky top biru dan horizon biru muda; Ambient Light memakai sky.
5. Decorations adalah Node3D. Buat TreeA & TreeB: StaticBody3D + CylinderMesh tinggi 2.5, radius atas 0.65, bawah 0.95; CylinderShape3D radius 0.95 tinggi 2.5. Buat RockA & RockB: StaticBody3D + BoxMesh dan BoxShape3D ukuran (1.8, 1.1, 1.6). Warna mint, merah muda, lavender. Letakkan seperti tabel.
6. Boundary berisi empat collision box tak terlihat di tepi tanah untuk mencegah jatuh. Bentuk ini menggunakan physics layer 1. Player juga punya pengaman respawn jika posisi Y < -8.
7. Simpan scene, tarik player.tscn, chest.tscn (4 kali), dan ui.tscn dari FileSystem ke Main. Susun sesuai tree. Hubungkan script main.gd pada Main.

| Node | Position X, Y, Z | Properti |
|---|---|---|
| Floor | 0, -0.5, 0 | StaticBody3D, layer 1; Mesh/Shape 30×1×30 |
| TreeA / TreeB | -8, 1.25, -4 / 9, 1.25, 5 | Cylinder 2.5, pastel mint |
| RockA / RockB | 6, .55, -7 / -7, .55, 7 | Box 1.8×1.1×1.6, pastel |
| Player | 0, .05, 0 | permukaan map y=0 |
| Chest1–4 | (0,0,-4), (7,0,2), (-6,0,3), (0,0,10) | ID peti_1 s.d. peti_4 |
| Boundary | West/East x ±15; North/South z ±15; y=1.5 | shape X (.6,4,30) / shape Z (30,4,.6) |

## 4. Tahap kedua — Karakter (player.tscn, player.gd)
```
Player (CharacterBody3D) [player.gd]
├── Visual (Node3D)
│   ├── Capsule (MeshInstance3D)
│   └── FacingMarker (MeshInstance3D)
├── CollisionShape3D
└── CameraRig (Node3D) [camera_rig.gd]
    └── SpringArm3D
        └── Camera3D
```
1. Buat scene CharacterBody3D, nama Player, lampirkan scripts/player.gd.
2. Pada Collision → Layer, centang hanya layer 2 (Player); Mask hanya layer 1 (World).
3. Tambah Node3D bernama Visual. Tambahkan CapsuleMesh (radius 0.42, height 1.6, posisi Y=0.8). Buat material biru. FacingMarker berupa BoxMesh kuning ukuran (0.32, 0.23, 0.30), posisi (0, 1.15, -0.4). Penanda menunjukkan arah depan -Z.
4. Di root tambahkan CollisionShape3D (bukan anak Visual) dengan CapsuleShape3D radius .42, height 1.6, position (0,.8,0). Pemain dapat berputar secara visual tanpa mengubah collision atau kamera.
5. Pada Inspector script Player: Speed 4.2 m/s, Jump Velocity 5.0, Turn Speed 10.0. Gravitasi dibaca dari Project Settings (umumnya 9.8 m/s²).
6. Simpan player.tscn.

**Cara kerja player.gd:** `Input.get_vector()` menggabungkan arah keyboard dan menormalkan input diagonal. Vector3 lokal dikalikan basis CameraRig (yaw horizontal), sehingga W terus berarti maju relatif kamera. `velocity.y` dikurangi gravitasi tiap physics frame. Space hanya memberi kecepatan vertikal ketika `is_on_floor()`. `move_and_slide()` menangani tabrakan. `lerp_angle()` memutar Visual dengan halus ke tujuan jalan. Ketika UI terbuka, input horizontal dan lompat berhenti, tetapi gravitasi tetap berjalan.

## 5. Tahap ketiga — Kamera third-person
1. Tambah Node3D CameraRig sebagai anak Player, bukan Visual; posisi (0, 1.5, 0).
2. Pasang camera_rig.gd. Tambah SpringArm3D dengan Rotation X sekitar -17,2°, Spring Length 5.5, Margin 0.12, Collision Mask layer 1. Camera3D adalah anak langsung SpringArm3D, transform awal nol, Current aktif, FOV 68°.
3. Pada _ready player, `add_excluded_object(get_rid())` mengabaikan collision pemain sendiri; spring arm memendek saat ada penghalang.
4. Orbit Speed 1.5 rad/detik; mouse Sensitivity 0.006 rad/pixel. Pitch dibatasi -55° sampai -8° supaya kamera tidak melewati atas/bawah terlalu jauh.
5. CameraRig berputar horizontal dengan Q/E; gerakan pemain mengambil basis rig yang sama. Klik kanan hanya dibaca saat mouse bergerak dan tombol masih ditahan; tidak pernah memakai MOUSE_MODE_CAPTURED. Bila UI modal aktif, camera_rig.gd tidak merespons.
6. Tes F5: putar kamera 90°, tekan W, karakter harus bergerak menuju arah pandang baru, bukan arah dunia lama. Tes berjalan di dekat dekorasi.

## 6. Tahap keempat — Peti Ilmu (chest.tscn, chest.gd)
```
Chest (StaticBody3D) [chest.gd]
├── Visual (Node3D)
│   ├── Base (MeshInstance3D)
│   └── Lid (MeshInstance3D)
├── CollisionShape3D
├── Area3D
│   └── CollisionShape3D
└── Hint (Label3D)
```
1. Buat scene dengan root StaticBody3D bernama Chest, layer 1, mask 2. Attach chest.gd.
2. Visual/Base: BoxMesh cokelat (1.2,0.6,0.9), posisi (0,.3,0). Visual/Lid: BoxMesh emas (1.26,.25,.96), posisi (0,.725,0). Atur material terpisah.
3. CollisionShape3D pada root: BoxShape3D ukuran (1.26,.85,.96), posisi (0,.425,0). Collision tetap walaupun lid beranimasi.
4. Area3D posisi (0,.4,0): Layer semua off (0), Mask layer 2, Monitoring aktif. CollisionShape3D anak Area: SphereShape3D radius 2.1. Area mendeteksi badan Player, bukan hanya mesh.
5. Hint Label3D posisi (0,1.55,0), Text "Tekan E untuk membuka", Billboard Enabled, Font Size 48, Pixel Size .007; Visible awal off. Main juga menampilkan petunjuk di HUD bawah.
6. Di main.tscn, buat empat instance di bawah Chests. Berikan Chest ID berbeda melalui Inspector. Main mencari peti terdekat yang belum terbuka berdasarkan `area.overlaps_body(player)`; hanya peti tersebut menampilkan hint.
7. Saat E ditekan, `open_chest()` memeriksa flag opened. Jika false: set true, sembunyikan hint, buat material hijau baru pada lid, animasikan lid naik (Tween 0.25 s), emit signal `chest_opened(chest_id)`. Setelah itu peti tak bisa dibuka kembali. Main menghubungkan signal setiap peti ke _on_chest_opened() melalui kode.

### Input Map (sudah terpasang, jika ingin membuat manual)
Project → Project Settings → Input Map.
Ketik nama action di Add New Action → Add; klik ikon + di action → pilih Key/Physical Key → tekan tombol → OK. Untuk action dengan dua tombol, tambah dua event.
| Action | Tombol |
|---|---|
| move_left | A, Left |
| move_right | D, Right |
| move_forward | W, Up |
| move_back | S, Down |
| jump | Space |
| camera_left | Q |
| camera_right | E |
| interact | E |
Jangan hapus salah satu action E; logika konteks di Main dan CameraRig sengaja menangani tumpang tindih. Klik kanan dibaca langsung lewat Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT). Cek Project Settings → Layer Names → 3D Physics: layer 1 World, layer 2 Player.

## 7. Tahap kelima — Kuis dan UI
QuizManager (Node pada Main) memuat res://data/questions.json menggunakan FileAccess dan JSON.parse_string. Bentuk data Dictionary: kunci string "4", "5", "6", masing-masing Array berisi objek soal. Pada awal sesi bank divalidasi (ID unik, minimum empat soal, empat pilihan, indeks jawaban valid). Soal dipilih sesuai kelas dan urutan JSON; tidak ada pengulangan ID selama sesi. Skor awal 0; setiap soal benar +10. Jawaban salah mendapat penjelasan tanpa penalti. Collected dihitung setelah jawaban dikirim, bukan hanya saat tutup peti dibuka. Klik "Lanjutkan" mengembalikan eksplorasi atau menampilkan layar selesai. "Main lagi" me-reload scene sehingga semua peti kembali tertutup.

### Node tree UI
`scenes/ui.tscn` berisi CanvasLayer bernama UIManager, dengan scripts/ui_manager.gd. Untuk mempermudah tahap awal, seluruh Control dibangun saat _ready(), sehingga anak-anak berikut terlihat di tab Remote Scene Tree ketika F5. Mereka tidak muncul pada Local Scene Tree sebelum run. Nama label/VBox yang tidak eksplisit di kode dapat berupa nama otomatis Godot.
```
UIManager (CanvasLayer) [ui_manager.gd]
└── Root (Control, Full Rect)
    ├── HUD (PanelContainer)
    │   └── VBoxContainer
    │       ├── Label [kelas, skor, peti]
    │       └── Label [petunjuk kontrol]
    ├── Label [prompt E, tengah bawah]
    └── Overlay (ColorRect, Full Rect)
        └── Center (CenterContainer)
            └── Panel (PanelContainer)
                └── Content (VBoxContainer)
                    ├── Label [judul]
                    ├── Label [pertanyaan/pesan]
                    ├── Option1 (Button)
                    ├── Option2 (Button)
                    ├── Option3 (Button)
                    ├── Option4 (Button)
                    ├── Label [feedback]
                    └── Primary (Button: Lanjutkan/Main lagi)
```

Properti penting yang ditetapkan dalam ui_manager.gd (dapat diperiksa di Inspector Remote):
- Root dan Overlay Full Rect. Root mouse_filter Ignore; Overlay menutupi dunia selama modal. HUD kiri atas menampilkan kelas, skor, peti.
- Panel tengah minimum lebar 630 piksel, sudut bulat 20 px. VBoxContainer: pemisah 12 px.
- Heading 32 px, pertanyaan 23 px dengan autowrap, tiap tombol minimum tinggi 52 px, font 22 px dan focus none agar Space tidak memicu tombol UI setelah keluar modal.
- Grade mode: tiga tombol kelas, tanpa tombol keempat; Quiz mode: empat pilihan; Finish mode: tombol Main lagi.
- Feedback hijau untuk benar, kuning lembut untuk salah; teks menyebutkan jawaban benar. Tidak hanya mengandalkan warna.
- UI mengirim grade_selected, answer_selected, continue_pressed, restart_pressed; Main yang mengatur kapan player.controls_enabled bernilai true/false.

### Diagram alur untuk laporan
```
Mulai → Pilih kelas → Eksplorasi 3D → Dekati peti → E
                            ↑                        ↓
                            │                   Peti mengirim signal
                            │                        ↓
                            │                  Tampilkan soal sesuai kelas
                            │                        ↓
                            │                  Klik jawaban + feedback
                            │                        ↓
                            └──── Belum 4 ← Lanjutkan? → Sudah 4 → Hasil
                                                                   ↓
                                                               Main lagi
```
Main mengoordinasikan, Player menangani fisika, Chest menjaga status tiap peti, QuizManager memegang data/skor, UIManager hanya menampilkan dan mengirim event. Pemisahan ini mempermudah maintenance dan dokumentasi.

### Contoh soal JSON (lengkapnya di data/questions.json)
```json
{
  "4": [
    {
      "id": "4-1",
      "category": "Matematika",
      "question": "Berapakah 7 × 8?",
      "options": ["48", "54", "56", "64"],
      "answer": 2,
      "explanation": "7 × 8 = 56."
    }
  ]
}
```
Contoh di atas hanya menunjukkan bentuk, bukan seluruh bank. Indeks answer dimulai dari 0 (A=0, B=1, C=2, D=3). Untuk menambah soal, tambahkan objek ke Array kelas yang tepat, gunakan ID berbeda, pastikan tanda koma benar. Empat peti memerlukan minimal empat soal per kelas. Untuk penambahan peti di map, duplikat instance dengan ID unik dan tambahkan soal untuk semua kelas. Soal tambahan dipilih berdasarkan urutan dalam sesi; bila ingin pengacakan, kembangkan metode next_question agar memilih soal belum digunakan secara acak.

## 8. Mengganti placeholder dengan model .glb
Tidak ada aset eksternal yang diunduh atau dipasang. Saat sudah siap:
1. Buat folder assets/models/ dan letakkan .glb yang diperoleh dari situs resmi [Kenney](https://kenney.nl/assets) atau [Quaternius](https://quaternius.com/). Periksa lisensi paket yang dipilih dan catat nama pembuat, URL sumber, lisensi, serta tanggal unduh pada laporan. Jangan berasumsi lisensi semua paket sama.
2. Godot mengimpor file secara otomatis. Tambahkan instance dari FileSystem di bawah Player/Visual atau di bawah Chest/Visual. Pertahankan root CharacterBody3D/StaticBody3D, CollisionShape3D, Area3D, CameraRig, serta nama node yang diakses skrip.
3. Skala dan rotasikan model secara visual agar hadap -Z; sesuaikan origin dan tinggi kaki. Sembunyikan Capsule/FacingMarker setelah model baru benar, jangan hapus CollisionShape3D. Pada peti, pertahankan Visual/Lid atau ubah chest.gd agar animasi dan indikator diarahkan ke node model yang tepat. Untuk dekorasi, tetap gunakan StaticBody3D + collision sederhana yang sesuai besar model.
4. Jika ukuran visual berubah, edit CapsuleShape3D/BoxShape3D agar sesuai. Aktifkan Debug → Visible Collision Shapes saat menjalankan editor untuk melihat batas tabrakan. Hindari collision mesh kompleks jika bentuk primitif sudah cukup.
5. Jalankan kembali map dan pengujian. Simpan screenshot per tahap untuk dokumentasi PKL.

## 9. Pengujian dan debugging
Pengujian otomatis dilaksanakan di Godot 4.8 pada proyek ini. Import scene dan menjalankan main.tscn headless berhasil. tests/smoke_test.gd mencakup pengujian:
| Skenario | Hasil otomatis |
|---|---|
| Main berjalan, 4 peti, layar pilih kelas | Lulus |
| Bank soal seluruh kelas (12 soal valid, skor maksimal 40 tiap kelas) | Lulus |
| Pilih kelas melalui signal tombol | Lulus |
| E memutar kamera jauh dari peti | Lulus |
| Gerakan maju relatif terhadap yaw kamera | Lulus |
| Lompat dan gravitasi | Lulus |
| Semua peti terdeteksi, E membuka peti, modal mengunci movement | Lulus |
| Klik jawaban/peti berulang tidak memberi skor/koleksi ganda | Lulus |
| Simulasi 3 benar dan 1 salah: skor 30/40, selesai, restart | Lulus |
Total: 0 kegagalan. Pengujian memakai headless (tanpa layar); tampilan visual akhir, drag mouse fisik, tabrakan seluruh objek, dan kenyamanan siswa tetap perlu uji manual. Tidak mengklaim telah dilakukan pengujian bersama siswa.
  
Untuk menjalankan ulang dari PowerShell, ganti path executable sesuai lokasi Godot:
```powershell
& "C:\path\to\Godot_v4.8-stable_win64_console.exe" --headless --path "C:\Users\mhmmd\OneDrive\Documents\game-investa" --script res://tests/smoke_test.gd
```
Di editor: Output/Debugger → perhatikan error. Jika player jatuh, cek posisi floor dan collision; jika peti tidak mendeteksi, cek player layer 2 dan Area mask 2; jika kamera melihat arah salah, cek SpringArm dan CameraRig bukan child Visual; jika input tidak bekerja, cocokkan nama action; jika kuis tidak muncul, cek bank soal dan output error. Jika renderer tidak cocok dengan GPU, gunakan Compatibility (sudah disetel).

### Checklist uji manual untuk lampiran laporan
- [ ] Pilih masing-masing kelas; pastikan soal cocok.
- [ ] Coba WASD, semua tombol panah, diagonal, Space.
- [ ] Coba Q/E dan klik kanan drag pada berbagai sudut; jalan tetap mengikuti kamera.
- [ ] Coba mendekati 4 dekorasi dan batas map; pastikan collision bekerja.
- [ ] Tekan E pada jarak jauh dan dekat; pastikan hanya satu peti dibuka saat dekat.
- [ ] Klik jawaban benar dan salah; lihat feedback, skor, peti, dan layar selesai.
- [ ] Coba tekan WASD/Space/drag ketika soal tampil; input gameplay harus berhenti.
- [ ] Coba Main lagi, ubah kelas, pastikan skor dan peti reset.
- [ ] Uji keterbacaan, kontrol, kesesuaian materi dengan guru/siswa; dokumentasikan hasil tanpa mengarang data.
  
## 10. Saran susunan pembahasan laporan PKL
- Latar belakang: kebutuhan media belajar interaktif untuk siswa SD kelas 4–6.
- Tujuan: latihan soal dengan eksplorasi 3D dan umpan balik langsung.
- Analisis kebutuhan: Godot 4, GDScript, perangkat Windows, input keyboard/mouse, bank soal offline.
- Perancangan: struktur folder, node tree, diagram alur, desain placeholder dan collision.
- Implementasi: dokumentasikan enam script lengkap dan fungsi utama.
- Pengujian: gunakan tabel hasil uji otomatis dan isi checklist manual sesuai hasil aktual. Tambahkan screenshot editor, menu kelas, map, peti, kuis, skor selesai, dan Debugger.
- Kesimpulan: prototipe dasar berhasil diuji; pengembangan berikutnya adalah model 3D final, audio, variasi soal, pengacakan, dan evaluasi pengguna.

### Referensi pengembangan
- [Godot Engine: CharacterBody3D](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html)
- [Godot Engine: Third-person camera with spring arm](https://docs.godotengine.org/en/stable/tutorials/3d/spring_arm.html)
- [Godot Engine: InputMap](https://docs.godotengine.org/en/stable/classes/class_inputmap.html)

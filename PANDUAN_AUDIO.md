# Game Investa v13 - Audio dan Musik

- Dua musik instrumental orisinal: Kota Ceria (40 detik) dan Jelajah Sore (43,64 detik), bergantian terus tanpa internet.
- Musik diredam otomatis saat dialog, kuis, jurnal, dan pause, naik lagi saat eksplorasi.
- Empat variasi langkah berdasarkan jarak gerak aktual. Lari lebih cepat/kuat; diam, menabrak objek, atau melayang tidak memicu langkah.
- Efek dorong lompat dan pendaratan terpicu pada fase fisika, tidak saat menekan Space berulang di udara.
- Tiga efek gumam NPC pada dialog dan topik baru; bukan rekaman narasi atau sulih suara kalimat.
- Efek klik UI, jawaban benar/salah, misi siap dilaporkan, dan misi selesai. Ambience angin/burung berhenti saat pause.
- Menu awal dan Esc menyediakan slider Musik dan Efek suara (0 = senyap); setelan disimpan terpisah di user://audio_settings.cfg. Save game tidak berubah.
- assets/audio/ memuat 17 WAV dan generate_audio.py (NumPy). Sumber dibuat khusus untuk proyek, tanpa mengambil lagu komersial.
- scripts/audio_manager.gd mengelola playlist, volume, ambience dan efek. player.gd mengirim sinyal saat langkah/lompat/mendarat. main.gd mengirim cue NPC dan kuis/misi. ui_manager.gd menangani slider serta klik.
- tests/audio_test.gd menguji scene asli, input berjalan/lari/lompat, dialog, umpan balik kuis, musik, pause/resume, dan pergantian lagu.
- Preview WAV adalah contoh montase audio, bukan rekaman gameplay langsung.

Impor ulang proyek jika Godot belum mendeteksi WAV. Tekan F8 lalu F5 untuk versi baru.
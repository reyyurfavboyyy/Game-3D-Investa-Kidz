extends SceneTree
## Uji tata letak aktual pada dua ukuran viewport dan beberapa jenis ringkasan.
const HomeScreen=preload("res://scripts/home_screen.gd")
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func _run():
	var home:=HomeScreen.new()
	root.add_child(home)
	var profiles:=["Save terakhir | Hari 4 23:30: Level Easy | Skor 0 | Utama 1/12 | Side 8/8 | XP 120\n2026-12-30 11:25:49","Cadangan save | Hari 999 07:00: Level Normal | Sekolah 7/8\n2026-12-30 11:25:49","Save terakhir | Hari 10 21:00: Level Hard | Skor 99999 | Utama 12/12 | Side 8/8 | XP 1200\n2026-12-30 11:25:49", ""]
	for viewport in [Vector2(1152,648),Vector2(990,557)]:
		home.size=viewport
		for summary in profiles:
			home.update_save(not summary.is_empty(),summary)
			for page in ["home","grade","settings","help","exit"]:
				home.show_page(page,false)
				for i in range(3):await process_frame
				var deck_rect:=home.deck.get_rect()
				var card_rect:=home.saved_card.get_rect()
				var bounds:=Rect2(Vector2.ZERO,viewport)
				check(bounds.encloses(deck_rect) and bounds.encloses(card_rect) and not deck_rect.intersects(card_rect),"%s %s %s: panel aman"%[viewport,page,summary.get_slice(" | ",0)])
				check(home.wordmark.get_minimum_size().x<=home.deck.size.x+.1,"judul tidak meluber")
			if not summary.is_empty():
				check(home.saved_text.text.split("\n").size()==4 and not home.saved_text.text.contains("Level ") and not home.progress.visible,"empat baris tanpa prefix dan progress bar")
				check(home.saved_text.text.ends_with("30 Des 2026, 11:25"),"tanggal Indonesia tanpa detik")
				check(home.saved_card.get_global_rect().encloses(home.saved_text.get_global_rect()),"teks kartu utuh")
				if "Utama 1/12" in summary:
					check(home.saved_text.text=="Hari 4 • 23:30\nEasy • Skor 0 • 120 XP\nUtama 1/12 • Side 8/8\n30 Des 2026, 11:25","empat baris progres kota sesuai ringkasan")
				if "Sekolah 7/8" in summary:
					check(home.progress.value==7 and home.progress.max_value==8 and not home.progress.visible,"progres sekolah tetap valid, bar tersembunyi")
			else:check(not home.progress.visible and home.saved_text.text.begins_with("Belum ada save."),"tanpa save tidak menampilkan angka fiktif")
	check(home.wordmark.text=="Petualangan Kota Ilmu","judul sesuai permintaan")
	home.show_page("home",false)
	check(home.section_title.text=="INVESTA KIDZ","subjudul merek")
	check(not home.section_subtitle.visible and home.section_subtitle.text.is_empty(),"tagline lobi dihapus")
	check(not home.kicker.visible and not home.location_badge.visible,"header kecil dan badge disembunyikan")
	check(home.footer.text=="v1.0 • PKL 2026" and home.save_heading.text=="SAVE TERAKHIR","footer dan judul kartu")
	check(home.continue_button.text=="LANJUTKAN" and home.start_button.text=="MAIN BARU" and home.settings_button.text=="PENGATURAN" and home.help_button.text=="CARA MAIN" and home.exit_button.text=="KELUAR","label menu kapital dan tanpa panah")
	check(home._format_timestamp("2024-02-29T09:07:59")=="29 Feb 2024, 09:07" and home._format_timestamp("2026-08-02 17:45:00")=="02 Agu 2026, 17:45","format ISO dan bulan Indonesia")
	check(home._format_timestamp(0)=="01 Jan 1970, 00:00","timestamp numerik")
	check(home._format_timestamp("")=="Tanggal tidak tersedia" and home._format_timestamp("2026-02-30 11:20:01")=="Tanggal tidak tersedia" and home._format_timestamp("format lain")=="Tanggal tidak tersedia","fallback tanggal aman")
	check(home.grade_buttons[0].text=="EASY" and home.grade_buttons[1].text=="NORMAL" and home.grade_buttons[2].text=="HARD","nama level ringkas")
	print("HASIL LAYOUT: ",failures," kegagalan")
	quit(failures)
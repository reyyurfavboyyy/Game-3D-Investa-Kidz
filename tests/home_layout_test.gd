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
				check(home.saved_text.text.contains("Level ") and home.progress.visible and home.saved_card.get_global_rect().encloses(home.progress.get_global_rect()),"level dan progress terlihat lengkap")
			if "Sekolah 7/8" in summary:check(home.progress.value==7 and home.progress.max_value==8,"progres sekolah 7/8")
	check(home.wordmark.text=="Petualangan Kota Ilmu","judul sesuai permintaan")
	home.show_page("home",false)
	check(home.section_title.text=="INVESTA KIDZ","subjudul merek")
	check(home.section_subtitle.text.begins_with("Siap jadi penjelajah Kota Ilmu?"),"ajakan petualangan")
	check(home.grade_buttons[0].text=="EASY" and home.grade_buttons[1].text=="NORMAL" and home.grade_buttons[2].text=="HARD","nama level ringkas")
	print("HASIL LAYOUT: ",failures," kegagalan")
	quit(failures)
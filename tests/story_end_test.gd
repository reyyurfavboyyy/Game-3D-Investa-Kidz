extends SceneTree
## Simulasi dari rumah memakai slot unik. Festival dari kelas diuji di learning_integration_test.
var fails:=0
var count:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,detail:String) -> void:
	count+=1
	if ok:print("PASS: ",detail)
	else:
		fails+=1
		push_error("FAIL: "+detail)

func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8).timeout
	var m=current_scene
	var u=m.ui
	var d=m.daily
	var q=m.quiz
	var record=m.learning_record
	var slot:="user://festival-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	u.show_home(false)
	u.home.start_button.pressed.emit()
	u.home.grade_buttons[0].pressed.emit()
	m._start_city()
	for grade in [4,5,6]:
		var seen:Dictionary={}
		var unique:=true
		for day in range(1,7):
			var pool:Array=q.round_pool(grade,day)
			for i in [1,2,5,6,8,11]:
				var item:Dictionary=pool[i]
				if day>=5:
					if seen.has(item.question) or item.options.size()!=4 or not int(item.answer) in range(4) or item.explanation.is_empty():unique=false
					if item.options.any(func(opt):return item.options.count(opt)!=1):unique=false
				seen[item.question]=true
		check(unique,"IPA dan umum hari 5 dan 6 tidak menyalin empat hari pertama: "+str(grade))
	for day in range(1,4):
		record.next_day(day,0)
		record.school_done=8
		record.school_side_done=1
		record.record_answer("IPA",false)
		record.archive(record.report(4,10,2,12,0))
	d.day=4
	record.next_day(4,0)
	record.school_done=8
	record.school_side_done=2
	record.record_answer("Matematika",false)
	check(not record.can_finish(),"Tidak ada akhir tanpa sertifikat")
	record.record_activity({"kind":"festival","grade":4,"attempts":3,"score":3,"max_score":3,"mistakes":0})
	q.start_game(4,12,4)
	q.complete_practice(10)
	m.quest_npcs[10].complete_quest()
	m.side_manager.states[0]=3
	m.side_manager.completed=1
	m.side_manager.xp=int(m.side_manager.definitions[0].reward)
	m.side_manager.states[1]=1
	var xp:int=m.side_manager.xp
	d.set_time(1265)
	d.enter_home(d.BED_POINT)
	await create_timer(.3).timeout
	check(m._save_game(),"Simpan fixture Hari 4")
	var original:=FileAccess.get_file_as_string(slot)
	m._show_home_report()
	u.primary.pressed.emit()
	check(not d.sleeping and not record.free_play,"J hanya membaca rapor")
	d.show_rest()
	u.options[0].pressed.emit()
	check(u.mode=="daily_report" and u.primary.text=="TIDUR","Rapor harian lebih dahulu")
	u.primary.pressed.emit()
	await create_timer(.35).timeout
	check(u.mode=="story_end" and u.title.text=="Rapor 4 Hari" and u.story_new.is_visible_in_tree() and u.primary.text=="LANJUT MAIN","Dua pilihan di penutup")
	check(u.body.text.contains("32/32") and u.body.text.contains("5 kali") and u.body.text.contains("Nilai kota 40") and u.body.text.contains("Saran latihan: IPA"),"Rapor menjumlahkan data empat hari dan koreksi")
	check(u.panel.get_global_rect().encloses(u.primary.get_global_rect()) and not u.primary.get_global_rect().intersects(u.story_new.get_global_rect()),"Tombol muat dan tidak bertumpuk")
	u.story_new.pressed.emit()
	u.options[2].pressed.emit()
	check(u.mode=="story_confirm" and d.day==4 and q.grade==4,"Pilih level belum mereset")
	u.options[0].pressed.emit()
	check(u.mode=="story_end" and FileAccess.get_file_as_string(slot)==original,"Batal mempertahankan slot asli")
	d.cancel_sleep_report()
	check(not d.sleeping and d.day==4 and not record.free_play,"Tutup saat rapor akhir tidak melompati hari")
	d.show_rest()
	u.options[0].pressed.emit()
	u.primary.pressed.emit()
	u.primary.pressed.emit()
	await create_timer(2.6).timeout
	check(d.day==5 and not d.commute and d.home_active and record.free_play and not m.school_active,"Lanjut ke Hari 5 tanpa wajib sekolah")
	check(record.reports.size()==4 and not record.reports[-1].free_play and m.city_history.size()==1 and not record.certificate.is_empty(),"Hanya satu arsip baru, sertifikat bertahan")
	check(m.side_manager.xp==xp and m.side_manager.states[1]==1 and q.round_number==5,"XP dan tugas aktif tetap ada")
	check(m.save_manager.read().learning.free_play,"Mode bebas tersimpan otomatis")
	m._load_game()
	await create_timer(.3).timeout
	check(record.free_play and not record.can_finish() and d.day==5 and not d.commute,"Muat ulang tidak mengulang tamat")
	d.exit_home()
	check(m.map.tracked_npc==m.quest_npcs[1] and m.wardrobe.attire=="casual","Prioritas IPA ke Pak Budi, tetap baju santai")
	d.set_time(1260)
	check(d.quests_closed(),"Aturan malam tetap aktif")
	d.enter_home(d.BED_POINT)
	d.show_rest()
	u.options[0].pressed.emit()
	check(u.mode=="daily_report" and u.body.text.contains("Mode bebas") and not u.story_new.visible,"Tidak menampilkan beban sekolah fiktif")
	u.primary.pressed.emit()
	await create_timer(2.6).timeout
	check(d.day==6 and not d.commute and record.free_play,"Hari 6 tanpa akhir cerita kedua")
	var old:Dictionary=JSON.parse_string(original)
	old.learning.erase("free_play")
	check(m.save_manager.write(old),"Save lama tanpa penanda tamat diterima")
	m._load_game()
	await create_timer(.3).timeout
	d.show_rest()
	u.options[0].pressed.emit()
	u.primary.pressed.emit()
	u.story_new.pressed.emit()
	u.options[1].pressed.emit()
	u.options[1].pressed.emit()
	await create_timer(.25).timeout
	check(q.grade==5 and d.day==1 and m.school_active and not d.sleeping and not d.home_active,"Konfirmasi Main Baru mulai Normal di kelas")
	check(m.side_manager.xp==0 and not m.side_manager.states.has(1) and not m.side_manager.states.has(3) and record.reports.is_empty() and record.certificate.is_empty() and m.city_history.is_empty(),"Progres baru bersih tanpa sisa sesi sebelumnya")
	check(m._save_game() and int(m.save_manager.read().daily.day)==1,"Save baru valid setelah konfirmasi")
	# Simulasikan menu baru dari scene bersih dengan save yang sudah ada.
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8).timeout
	m=current_scene
	m.save_manager.path=slot
	u=m.ui
	u.show_home(true,m.save_manager.summary())
	var saved:=FileAccess.get_file_as_string(slot)
	u.home.start_button.pressed.emit()
	u.home.grade_buttons[2].pressed.emit()
	check(u.mode=="home_confirm" and not m._has_game_session(),"Lobi melindungi slot sebelum konfirmasi")
	u.options[0].pressed.emit()
	check(u.mode=="grade" and u.home.visible and FileAccess.get_file_as_string(slot)==saved,"Batal dari lobi tetap menyimpan data")
	u.home.grade_buttons[2].pressed.emit()
	u.options[1].pressed.emit()
	check(m.quiz.grade==6 and m.school_active and FileAccess.get_file_as_string(slot)==saved,"Konfirmasi Hard memulai sesi baru tanpa langsung menulis slot")
	print("HASIL PENUTUP ",count-fails,"/",count)
	quit(fails)

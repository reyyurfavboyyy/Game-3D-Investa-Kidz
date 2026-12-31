extends SceneTree
## Uji tiga tombol asli, materi, petunjuk, praktik, rapor, save baru dan save lama.
const Difficulty=preload("res://scripts/difficulty.gd")
const SaveStore=preload("res://scripts/save_manager.gd")
var failures:=0
var checks:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,info:String) -> void:
	checks+=1
	if ok:print("PASS: ",info)
	else:
		failures+=1
		push_error("FAIL: "+info)

func tick(t:float=.2) -> void:
	await create_timer(t,true).timeout

func key(code:Key) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await tick(.10)
	event=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=false
	Input.parse_input_event(event)
	await tick(.10)

func _run() -> void:
	print("TEST PROFILE: ",OS.get_user_data_dir())
	# Tolak eksekusi langsung dengan profil pemain asli.
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu" or ProjectSettings.get_setting("application/config/name") in ["Game Investa - Petualangan Ilmu","Petualangan Kota Ilmu - Investa Kidz"]:
		push_error("Jalankan tes pada salinan proyek dengan direktori user:// terisolasi.")
		quit(1)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var ui=m.ui
	var home=ui.home
	var school_questions:Dictionary={}
	var city_questions:Dictionary={}
	var nonce:=str(Time.get_ticks_usec())
	for i in range(3):
		var id:int=Difficulty.IDS[i]
		var label:String=Difficulty.LABELS[i]
		var slot:="user://level-test-"+nonce+"-"+str(i)+".json"
		m.save_manager.path=slot
		ui.show_home(false)
		home.start_button.pressed.emit()
		await tick(.3)
		check(home.section_title.text=="PILIH LEVEL" and home.grade_buttons[i].text.begins_with(label.to_upper()),label+": pemilihan level asli")
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(home.deck.get_global_rect()),label+": menu berada dalam viewport")
		home.grade_buttons[i].pressed.emit()
		await tick(.45)
		if not is_instance_valid(m.school):
			check(false,label+": sekolah gagal dibuat")
			quit(1)
			return
		var s=m.school
		check(m.quiz.grade==id and s.grade==id and m.player.controls_enabled and not home.visible,label+": tombol memilih kelompok materi")
		check(ui.hud_label.text.begins_with("SD Investa • "+label+" • ") and not ui.hud_label.text.contains("Kelas "),label+": HUD sekolah")
		var q:Dictionary=s.bank[str(id)][0]
		school_questions[q["question"]]=true
		var pool:Array=m.quiz.round_pool(id,1)
		city_questions[pool[0]["question"]]=true
		check(s.bank[str(id)].size()==8 and pool.size()==12,label+": bank sekolah dan kota lengkap")
		await key(KEY_F)
		await tick(1.0)
		if not m.class_session or ui.mode!="quiz":
			check(false,label+": F di bangku tidak membuka kuis")
			quit(1)
			return
		check(ui.badge.text.contains(label.to_upper()) and ui.body.text==q["question"],label+": kuis sekolah sesuai level")
		check(ui.feedback.text.begins_with("Petunjuk: ")==(id==4),label+": petunjuk tambahan hanya Easy")
		check(ui.options[int(q["answer"])].text.ends_with(str(q["options"][q["answer"]])),label+": kunci sekolah tidak berubah")
		ui.options[int(q["answer"])].pressed.emit()
		await tick(.15)
		check(s.correct.has(0) and ui.mode=="feedback" and ui.body.text.contains(str(q["explanation"])),label+": penilaian dan penjelasan benar")
		await key(KEY_ESCAPE)
		await tick(.25)
		check(not m.class_session and s.correct.size()==1,label+": progres satu latihan dipertahankan")
		await key(KEY_J)
		await tick(.2)
		check(ui.mode=="journal" and ui.badge.text.contains(label.to_upper()),label+": jurnal sekolah")
		ui.primary.pressed.emit()
		await tick(.15)
		var report:Dictionary=m._current_report()
		ui.show_learning_report(report,m.learning_record.report_text(report),false)
		check(ui.badge.text=="HARI %d • %s"%[int(report["day"]),label.to_upper()],label+": rapor")
		ui.close_modal()
		check(m.learning.open_activity("science",id,1),label+": praktik IPA terbuka")
		check(m.learning.status.text==label.to_upper()+" • Hari 1 • Langkah 1/"+str(m.learning.total_steps),label+": level pada praktik")
		m.learning.close_activity()
		await tick(.2)
		check(m._save_game(),label+": simpan baru")
		var data:Dictionary=m.save_manager.read()
		if data.is_empty():
			check(false,label+": save baru gagal dibaca")
			quit(1)
			return
		check(int(data["grade"])==id and data.get("difficulty","")==Difficulty.key(id) and int(data["version"])==1,label+": ID dan difficulty pada save")
		var mismatch:=data.duplicate(true)
		mismatch["difficulty"]="hard" if id==4 else "easy"
		check(not m.save_manager.validate(mismatch),label+": save inkonsisten ditolak")
		var legacy:=data.duplicate(true)
		legacy.erase("difficulty")
		var store:=SaveStore.new()
		store.path="user://legacy-level-test-"+nonce+"-"+str(i)+".json"
		check(store.write(legacy) and store.validate(legacy),label+": format save lama tanpa difficulty diterima")
		m.save_manager.path=store.path
		ui.show_home(true,m.save_manager.summary())
		await tick(.1)
		check(home.saved_text.text.contains(label+" • Skor 0 • 0 XP") and home.saved_text.text.contains("Utama 0/12 • Side 0/8") and home.saved_text.text.split("\n").size()==4 and not home.progress.visible and int(home.progress.max_value)==8 and int(home.progress.value)==1,label+": kartu lanjutkan dan progres lama")
		check(not m.save_manager.read().has("difficulty"),label+": buka menu tidak mengubah save lama")
		# Kartu harus mengambil angka dari slot sebenarnya, bukan teks contoh.
		var city_copy:=legacy.duplicate(true)
		city_copy.erase("school")
		city_copy["daily"]["location"]="city"
		city_copy["daily"]["minute"]=780
		city_copy["completed_main"]=[0,1]
		city_copy["score"]=10
		city_copy["side_states"][0]=3
		city_copy["saved_at"]="2026-08-02 17:45:59"
		var city_store:=SaveStore.new()
		city_store.path="user://lobby-city-test-"+nonce+"-"+str(i)+".json"
		check(city_store.write(city_copy),label+": fixture save kota valid")
		var city_before:=city_store.read()
		m.save_manager.path=city_store.path
		ui.show_home(true,m.save_manager.summary())
		await tick(.1)
		var reward:int=int(m.side_manager.definitions[0]["reward"])
		check(home.saved_text.text=="Hari 1 • 13:00\n%s • Skor 10 • %d XP\nUtama 2/12 • Side 1/8\n02 Agu 2026, 17:45"%[label,reward],label+": empat baris diambil dari save kota aktual")
		check(city_store.read()==city_before,label+": menampilkan kartu tidak menyimpan ulang")
		m.save_manager.path=store.path
		ui.show_home(true,m.save_manager.summary())
		await tick(.1)
		home.continue_button.pressed.emit()
		await tick(.55)
		s=m.school
		check(m.quiz.grade==id and s.correct.size()==1 and ui.hud_label.text.begins_with("SD Investa • "+label+" • "),label+": lanjutkan save lama memulihkan level dan progres")
		check(m._save_game() and m.save_manager.read().get("difficulty","")==Difficulty.key(id),label+": save berikutnya menyimpan kunci difficulty")
		# Kuis kota tetap mengambil bank yang sesuai dan mengacak opsi beserta kunci.
		m._start_city()
		await tick(.25)
		var city:Dictionary=m.quiz.question_for_quest(0)
		ui.show_question(city,"NPC")
		check(ui.badge.text==label.to_upper()+" • "+str(city["category"]).to_upper() and ui.body.text==pool[0]["question"] and ui.feedback.text.begins_with("Petunjuk: ")==(id==4),label+": kuis kota dan petunjuk")
		var result:Dictionary=m.quiz.submit_answer(int(city["answer"]))
		check(result.get("correct",false) and m.quiz.score==10,label+": kunci kota dan skor benar")
		ui.close_modal()
	# Materi nyata berbeda antarlevel, bukan label di layar saja.
	check(school_questions.size()==3 and city_questions.size()==3,"bank tiga level berbeda")
	check(Difficulty.key(0)=="" and Difficulty.label(0)=="-","ID kosong tidak menjadi level palsu")
	print("HASIL LEVEL: ",checks-failures,"/",checks," lulus; ",failures," gagal")
	quit(failures)

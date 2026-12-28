extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.25):await create_timer(t,true).timeout
func key(code:Key,down:bool=true):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Investa-v22-"+label+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(1.0)
	var m=current_scene
	var real:Dictionary=m.save_manager.read()
	var slot:="user://commute-replay-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.8)
	var d=m.daily
	var s=m.school
	check(m.school_active and s.global_position.z== -149,"kampus berada di dunia kota")
	check(s.gate_open==false and not s.gate.get_node("Collision").disabled,"awal sekolah gerbang solid")
	var female_names:Array=["Bu Rani","Dina","Bu Sari","Kak Maya","Bu Intan","Kak Lestari","Kak Wulan","Bu Nining","Kak Rini","Kak Sinta","Bu Tia","Kak Rere"]
	var count:=0
	for n in m.citizens:
		if n.citizen_name in female_names:
			check(n.visual.get_meta("city_gender","")=="female" or n.citizen_name=="Dina" and is_instance_valid(n.school_avatar),"avatar perempuan: "+n.citizen_name)
			count+=1
	check(count==female_names.size(),"12 warga perempuan dicek")
	for grade in [4,5,6]:
		var seen:Dictionary={}
		for round in range(1,5):
			var pool:Array=m.quiz.round_pool(grade,round)
			check(pool.size()==12,"kelas %d hari %d punya 12 soal"%[grade,round])
			for q in pool:
				check(not seen.has(q["question"]) and q["options"].size()==4 and int(q["answer"]) in [0,1,2,3],"soal unik "+q["id"])
				seen[q["question"]]=true
		check(seen.size()==48,"48 soal kota unik kelas %d"%grade)
	# Selesaikan seluruh tugas; bel dan keluar tanpa perpindahan koordinat.
	s.correct.assign([0,1,2,3,4,5,6,7]);s.period="dismissed";s.book_state=3;s.clean_state=2;s.collected_litter.assign([0,1,2])
	s.dismissal.begin()
	Engine.time_scale=4
	await tick(14.0)
	Engine.time_scale=1
	check(s.gate_open and not s.dismissal.cinematic,"bel pulang membuka gerbang")
	var exit:Vector3=s.to_global(Vector3(0,.05,21.9))
	m.player.global_position=exit
	m.player.reset_motion_state()
	await tick(.5)
	check(not m.school_active and m.school==s and m.player.global_position.distance_to(exit)<.5,"keluar sekolah langsung ke kota tanpa teleport")
	m.ui.primary.pressed.emit()
	await tick(.2)
	# Alur baru: pulang dan pakaian santai dulu sebelum quest kota.
	m.daily.enter_home()
	m.player.global_position=m.daily.interior.to_global(preload("res://scripts/wardrobe_furniture.gd").HOME_APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	m.wardrobe.show_menu()
	m.ui.options[0].pressed.emit()
	await tick(1.0)
	check(not m.wardrobe.change_pending and m.wardrobe.attire=="casual","ganti baju sebelum eksplorasi")
	m.daily.exit_home()
	await tick(.25)
	m.player.global_position=Vector3(0,.05,-123.6)
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=0
	m.player.reset_motion_state()
	await tick(.3)
	await snap("GerbangKota")
	# Warga perempuan dewasa di kota.
	var bu:CharacterBody3D=m.quest_npcs[0]
	m.player.global_position=bu.global_position+Vector3(0,.05,2.0)
	m.player.reset_motion_state()
	m._begin_dialogue(bu)
	await tick(.8)
	await snap("BuRani")
	m._end_dialogue()
	await tick(.6)
	var q1:Dictionary=m.quiz.question_for_quest(0)
	check(not q1.is_empty(),"soal hari pertama dapat dimulai")
	m.quiz.submit_answer(int(q1["answer"]))
	m.quest_npcs[0].complete_quest()
	d.set_time(1100)
	m.player.global_position=d.home_entrance
	m.player.reset_motion_state()
	await tick(.25)
	key(KEY_F);await tick(.2);key(KEY_F,false)
	check(d.home_active,"masuk rumah lewat F")
	m.player.global_position=d.interior.to_global(d.BED_POINT);m.player.reset_motion_state()
	await tick(.15)
	key(KEY_F);await tick(.2);key(KEY_F,false)
	check(m.ui.mode=="daily_rest","interaksi ranjang")
	m.ui.options[0].pressed.emit()
	await tick(.15)
	m.ui.primary.pressed.emit()
	await tick(2.4)
	check(d.day==2 and d.home_active and d.commute and not m.school_active,"bangun Hari 2 di rumah bukan teleport ke sekolah")
	check(m.quiz.round_number==2 and m.quiz.score==0 and m.city_history[0]["score"]==10,"nilai kemarin diarsipkan, tantangan baru terbuka")
	check(m.quest_npcs[0].quest_completed==false,"NPC kuis menerima misi baru")
	await snap("Bangun")
	check(m._save_game(),"simpan saat masih pagi di rumah")
	m._load_game();await tick(.7)
	d=m.daily;s=m.school
	check(d.home_active and d.commute and d.day==2 and m.quiz.round_number==2,"load misi berangkat dari rumah")
	m.player.global_position=d.interior.to_global(d.EXIT_POINT);m.player.reset_motion_state()
	await tick(.25)
	key(KEY_F);await tick(.3);key(KEY_F,false)
	check(not d.home_active and m.map.waypoint.distance_to(Vector3(0,.05,-130.2))<.2,"keluar rumah dan waypoint sekolah otomatis")
	# Pintu gerbang benar-benar bisa dilewati menggunakan gerakan W.
	m.player.global_position=Vector3(0,.05,-124.5)
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=0
	m.player.reset_motion_state()
	await tick(.3)
	check(s.gate_open and s.gate.get_node("Collision").disabled,"gerbang terbuka sebelum siswa masuk")
	await snap("Berangkat")
	key(KEY_W);await tick(1.55);key(KEY_W,false);await tick(.35)
	check(m.school_active and not d.commute and not s.gate_open and not s.gate.get_node("Collision").disabled,"W berjalan masuk dan gerbang mengunci")
	await snap("MasukSekolah")
	# Day 2 errand & collection different, test all four routines through actual task API.
	check(s.book_title=="atlas Indonesia" and s.item_name=="pensil yang hilang","misi kedua berbeda")
	for day in [2,3,4]:
		d.day=day
		if day!=2:m._create_school(4);s=m.school
		s.period="recess"
		s.correct.assign([0,1,2,3])
		var friend:CharacterBody3D
		var helper:CharacterBody3D
		var cleaner:CharacterBody3D
		for npc in s.npcs:
			var id:String=s.npc_ids[npc]
			if id=="friend":friend=npc
			if id==("librarian" if s.routine<2 else "guard"):helper=npc
			if id=="clean":cleaner=npc
		s.interact(friend,0);s.interact(helper,0);s.interact(friend,0)
		check(s.book_state==3,"misi bantuan hari %d selesai"%day)
		s.interact(cleaner,0)
		for i in range(3):check(s.collect_litter(i),"objek hari %d dapat diambil"%day)
		s.interact(cleaner,0)
		check(s.clean_state==2 and s.side_done()==2,"misi koleksi hari %d selesai"%day)
		check(s.bank["4"].size()==8,"delapan soal guru hari %d"%day)
	m.save_manager.path="user://savegame.json"
	check(m.save_manager.read()==real,"save asli pengguna tetap utuh")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL V22: ",failures," kegagalan")
	quit(failures)

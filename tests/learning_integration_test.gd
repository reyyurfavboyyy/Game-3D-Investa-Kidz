extends SceneTree
const Helper=preload("res://tests/learning_test_helper.gd")
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.15):await create_timer(t,true).timeout
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Learning-"+label+".png"))
func _teacher(m:Node)->CharacterBody3D:
	for n in m.school.npcs:
		if m.school.npc_ids[n]=="teacher":return n
	return null
func _talk(m:Node,n:CharacterBody3D):
	m.player.global_position=n.global_position+Vector3(0,.05,1.8)
	m.player.reset_motion_state()
	m._begin_dialogue(n)
	await tick(.25)
func _close(m:Node):
	if m.active_npc!=null:m._end_dialogue()
	await tick(.6)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	print("TEST SAVE DIR: ",OS.get_user_data_dir())
	var m=current_scene
	var ui=m.ui
	var slot:="user://learning-integration-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	await tick(.3)
	m._start_class_session()
	await tick(.9)
	ui.options[int(m.school.bank["4"][0]["answer"])].pressed.emit()
	ui.primary.pressed.emit()
	var a=m.learning
	check(a.active and a.kind=="science" and paused,"praktik IPA menjeda dunia")
	a._science_answer(1-int(a.science_order[0][1]))
	check(a.task_index==0 and m.school.correct==[0],"keliru tidak menuntaskan tugas")
	a.close_activity()
	check(not paused and not m.class_session and m.school.correct==[0],"batal praktik berdiri tanpa kehilangan progres")
	m._start_class_session()
	await tick(.9)
	a._science_answer(1-int(a.science_order[0][1]))
	await Helper.solve(a,self)
	check(not paused and m.school.correct.has(1) and ui.mode=="feedback","praktik selesai melalui validasi")
	check(m.learning_record.activities.has("science") and int(m.learning_record.activities["science"]["mistakes"])==1,"koreksi tercatat")
	m._leave_class_session()
	m.school.correct.assign([0,1,2,3,4,5,6,7])
	m.school.period="dismissed"
	m.school.book_state=3
	m.school.clean_state=2
	m.school.collected_litter.assign([0,1,2])
	m._refresh_hud()
	check(m.school.all_done() and m.learning_record.school_done==8,"delapan latihan dan dua bantuan tercatat")
	m._start_city()
	await tick(.4)
	await _talk(m,m.quest_npcs[10])
	check(ui.options[2].text.contains("belanja"),"Pak Joko menawarkan praktik pasar")
	ui.options[2].pressed.emit()
	check(a.kind=="market" and a.active,"keranjang belanja membuka")
	a._check_cart()
	check(a.market_stage==0 and a.mistakes==1 and m.quiz.score==0,"keranjang salah tidak memperoleh poin")
	await snap("Pasar")
	await Helper.solve(a,self)
	check(m.quiz.score==10 and m.quiz.collected==1 and m.quest_npcs[10].quest_completed,"belanja dan kembalian memberi 10 poin tepat sekali")
	ui.primary.pressed.emit()
	check(not ui.options[2].visible,"misi pasar selesai tidak ditawarkan kembali")
	await _close(m)
	await _talk(m,m.quest_npcs[9])
	ui.options[2].pressed.emit()
	check(a.active and a.kind=="crossing","Bu Intan menawarkan simulasi menyeberang")
	await snap("Zebra")
	await Helper.solve(a,self)
	check(m.quiz.score==20 and m.quiz.collected==2 and m.quest_npcs[9].quest_completed,"simulasi jalan memberi poin")
	ui.primary.pressed.emit()
	await _close(m)
	m.daily.set_time(1260)
	check(m.daily.quests_closed() and not m._open_learning("market"),"praktik kota tetap terikat jam malam")
	m.daily.enter_home()
	m.player.global_position=m.daily.interior.to_global(m.daily.BED_POINT)
	m.player.reset_motion_state()
	await tick(.2)
	check(m._save_game(),"simpan data belajar")
	var data:Dictionary=m.save_manager.read()
	check(data.has("learning") and data["learning"]["activities"].size()==3,"save menyimpan hasil tiga praktik")
	m._load_game()
	await tick(.35)
	check(m.learning_record.activities.size()==3 and m.daily.home_active,"load memulihkan hasil belajar dan rumah")
	m.daily.show_rest()
	ui.options[0].pressed.emit()
	await tick(.25)
	check(ui.mode=="daily_report" and ui.body.text.contains("Nilai kota hari ini: 20/120") and ui.primary.text=="TIDUR" and ui.report_footer.visible and not ui.feedback.visible and ui.body.text.contains("Praktik IPA") and ui.body.text.contains("Ulangi besok"),"rapor nyata ditampilkan sebelum tidur")
	await snap("Rapor")
	ui.primary.pressed.emit()
	await tick(2.25)
	check(m.daily.day==2 and m.daily.commute and m.learning_record.reports.size()==1 and m.learning_record.activities.is_empty(),"tidur mengarsipkan rapor dan membuka hari baru")
	check(m.learning_record.reports[0]["city_score"]==20 and m.learning_record.reports[0]["school_done"]==8,"arsip nilai dan delapan latihan benar")
	# Fixture hari keempat, uji festival dari menu guru (bukan pemberian sertifikat langsung).
	m.daily.exit_home()
	m.daily.day=4
	m.learning_record.next_day(4,m.side_manager.xp)
	m.quiz.start_game(4,m.quest_npcs.size(),4)
	m._start_school(4)
	m.school.correct.assign([0,1,2,3,4,5,6])
	m.school.period="afternoon"
	m.school.book_state=3
	m.school.clean_state=2
	m.school.collected_litter.assign([0,1,2])
	m.school._refresh()
	await tick(.25)
	m._start_class_session()
	await tick(.9)
	check(m.learning.active and m.learning.kind=="festival","hari 4 Bu Mirna mengadakan festival di sesi kedua")
	check(a.kind=="festival" and a.phase_kind=="science","festival menggabungkan tiga praktik")
	await Helper.solve(a,self)
	check(m.school.all_done() and not m.learning_record.certificate.is_empty() and ui.title.text=="Sertifikat Festival Ilmu","festival selesai dan sertifikat diberikan")
	await snap("Sertifikat")
	ui.primary.pressed.emit()
	await tick(.8)
	check(m.school.dismissal.cinematic,"festival akhir tetap memicu bel pulang")
	Engine.time_scale=3.0
	await tick(14.0)
	Engine.time_scale=1.0
	check(m.school.gate_open and not m.school.dismissal.cinematic,"gerbang terbuka setelah festival")
	m.player.global_position=m.school.to_global(Vector3(0,.05,21.9))
	m.player.reset_motion_state()
	await tick(.45)
	check(not m.school_active and ui.mode=="city_intro","open world masih tersedia setelah festival")
	ui.primary.pressed.emit()
	await tick(.15)
	check(m._save_game(),"save setelah festival")
	m._load_game()
	await tick(.4)
	check(not m.learning_record.certificate.is_empty() and m._school_activity_kind(7)=="","sertifikat bertahan setelah load, festival tidak berulang")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL INTEGRASI BELAJAR: ",failures," kegagalan")
	quit(failures)

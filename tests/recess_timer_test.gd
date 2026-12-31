extends SceneTree
## Hitung mundur berdasarkan waktu bebas, bukan angka jam atau waktu sistem.
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:fails+=1;push_error("FAIL: "+msg)
func tick(t:float):await create_timer(t,true).timeout
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e)
		await tick(.08)

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.9)
	var m=current_scene
	m.save_manager.path="user://recess-timer-test-"+str(Time.get_ticks_usec())+".json"
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.4)
	var s=m.school
	s.correct.assign([0,1,2,3])
	m.class_session=true
	m._finish_class_period()
	await tick(2.0)
	check(s.recess_left==120.0 and m.class_transition,"adegan awal tidak memakan jatah istirahat")
	await tick(1.8)
	check(m.player.controls_enabled and m.ui.hud_label.text.contains("02:00"),"dua menit setelah kontrol kembali")
	await key(KEY_ESCAPE)
	var left:float=s.recess_left
	await tick(.4)
	check(paused and left==s.recess_left,"Esc membekukan timer")
	await key(KEY_ESCAPE)
	for code in [KEY_J,KEY_M]:
		await key(code)
		left=s.recess_left
		await tick(.4)
		check(m.ui.mode=="journal" and left==s.recess_left,"jurnal/denah tidak mengurangi waktu")
		await key(KEY_ESCAPE)
	m.player.global_position=s.to_global(Vector3(-15.25,.05,7.3))
	m.player.reset_motion_state()
	await tick(.3)
	await key(KEY_F)
	left=s.recess_left
	await tick(.5)
	check(s.canteen.shop_active and left==s.recess_left,"kantin menjeda waktu")
	await key(KEY_ESCAPE)
	var friend:CharacterBody3D
	for npc in s.npcs:
		if s.npc_ids[npc]=="friend":friend=npc
	m.player.global_position=friend.global_position+Vector3(0,.05,1.8)
	m.player.reset_motion_state()
	await tick(.2)
	m._begin_dialogue(friend)
	left=s.recess_left
	await tick(.6)
	check(m.active_npc==friend and left==s.recess_left,"dialog tidak menghabiskan istirahat")
	m._end_dialogue()
	await tick(.8)
	m.player.global_position=s.to_global(Vector3(-1,.05,18))
	m.player.reset_motion_state()
	# Majukan hanya detik eksplorasi melalui jam game, tanpa menunggu dua menit nyata.
	m.daily._process(s.recess_left-30.5)
	check(not s.classroom.returning and m.ui.hud_label.text.contains("00:31"),"belum memanggil teman sebelum 30 detik")
	await tick(.8)
	check(m.ui.hud_label.text.contains("00:30") and m.ui.side_tracker.text.contains("Sebentar lagi masuk kelas!") and m.daily.clock_text()=="09:45","peringatan dan jam sinkron")
	check(s.classroom.returning and not s.classroom.recess_life.active and s.canteen.is_open,"murid kembali, kantin masih buka")
	var pos:Vector3=s.classroom.actors[0]["node"].position
	await tick(1.2)
	check(s.classroom.actors[0]["node"].position.distance_to(pos)>.25,"murid benar-benar mulai berjalan")
	left=s.recess_left
	check(m._save_game(),"simpan saat peringatan")
	var data:Dictionary=m.save_manager.read()
	m._load_game()
	await tick(.5)
	s=m.school
	check(s.classroom.returning and absf(s.recess_left-left+.5)<.15,"load melanjutkan sisa waktu, bukan mulai ulang")
	m.daily._process(s.recess_left-.4)
	check(not s.classroom.near_seat() and s.period=="recess","pemain masih di halaman menjelang bel")
	await tick(.7)
	check(s.period=="afternoon" and m.class_transition and not s.canteen.is_open and m.daily.minutes==600,"bel otomatis pukul 10:00")
	await tick(4.8)
	check(m.class_session and s.classroom.seated and s.question_index==4 and m.ui.mode=="quiz","otomatis duduk dan mulai soal kelima")
	check(s.tasks_done()==4 and s.side_done()==0 and s.classroom.actors.all(func(a):return a["done"]),"tanpa penalti, semua teman sudah duduk")
	await key(KEY_ESCAPE)
	await tick(.3)
	check(not m.ui.hud_label.text.contains("Istirahat") and not m.ui.side_tracker.text.contains("Sebentar lagi"),"timer dan peringatan hilang")
	data["school"].erase("recess_left")
	data["daily"]["minute"]=600.0
	check(m.save_manager.write(data),"save lama valid")
	m._load_game()
	await tick(.4)
	s=m.school
	check(s.period=="recess" and s.recess_left>119.0 and not s.classroom.returning,"save lama tetap punya dua menit meski jam sudah 10:00")
	m.daily._process(s.recess_left-25.0)
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(4.9)
	check(m.class_session and s.period=="afternoon" and s.classroom.seated and s.question_index==4,"F saat peringatan langsung memulai sesi kedua")
	print("HASIL TIMER: ",fails," kegagalan")
	quit(fails)

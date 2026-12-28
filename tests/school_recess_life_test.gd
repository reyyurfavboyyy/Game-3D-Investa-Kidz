extends SceneTree
var heading=preload("res://tests/heading_monitor.gd").new()
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float):await create_timer(t,true).timeout
func snap(name:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://"+name+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	heading.start(self)
	print("TEST PROFILE ",OS.get_user_data_dir())
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.3)
	var s=m.school
	var classroom=s.classroom
	var life=classroom.recess_life
	check(classroom.actors.size()==10 and s.seated_students.size()==12,"sepuluh murid kelas dan dua pembaca perpustakaan tetap")
	check(not life.active and not life.ball.visible,"bola tidak terlihat sebelum istirahat")
	s.correct.assign([0,1,2,3])
	s.period="recess"
	s._refresh()
	m._refresh_hud()
	m.daily.set_time(540)
	classroom.recess_bell()
	await tick(4.0)
	m.player.global_position=s.to_global(Vector3(-1,.05,18))
	m.player.reset_motion_state()
	m.player.controls_enabled=true
	Engine.time_scale=3.0
	await tick(32.0)
	Engine.time_scale=1.0
	var arrived:=0
	for i in range(10):
		if life.states[i]["ready"]:arrived+=1
		else:print("WAITING ",i," ",classroom.actors[i]["node"].position," route ",classroom.actors[i]["index"],"/",classroom.actors[i]["route"].size())
	check(arrived==10,"semua murid tiba di aktivitas dari kelas: "+str(arrived))
	print("AFTER 36s passes=",life.passes," purchases=",life.purchases," queue=",life.queue)
	m.daily.set_time(600)
	var initial_passes:int=life.passes
	var initial_purchases:int=life.purchases
	var initial_pos:Vector3=life.ball.position
	var cam:Camera3D
	if DisplayServer.get_name()!="headless":
		cam=Camera3D.new()
		m.add_child(cam)
		cam.make_current()
		cam.global_position=s.to_global(Vector3(2.4,3.8,10.7))
		cam.look_at(s.to_global(Vector3(8,1.0,7.0)))
		await tick(.9)
		await snap("Recess-Soccer")
	Engine.time_scale=3.0
	await tick(30.0)
	Engine.time_scale=1.0
	print("AFTER cap passes=",life.passes," purchases=",life.purchases," queue=",life.queue)
	for i in range(10):print(i," ",life.states[i]["stage"]," pos=",classroom.actors[i]["node"].position," moved=",life.states[i]["moved"])
	check(life.passes>=4 and life.passes>initial_passes and life.ball.position.distance_to(initial_pos)>.2,"bola beroper dengan penerima bergerak setelah jam 10")
	check(life.purchases>=3 and life.purchases>initial_purchases,"antrean jual beli berputar setelah jam 10")
	check(life.chats>3 and life.states[9]["moved"]>5,"teman mengobrol dan jalan santai")
	check(life.states.all(func(r):return float(r["moved"])>.6),"10 murid bergerak, tidak berhenti membeku")
	check(m.daily.minutes==600 and not s.gate_open,"jam tetap 10:00 dan gerbang terkunci")
	if DisplayServer.get_name()!="headless":
		cam.global_position=s.to_global(Vector3(-10.8,3.3,10.5))
		cam.look_at(s.to_global(Vector3(-15.2,1.0,7.1)))
		await tick(.6)
		await snap("Recess-Canteen")
		cam.queue_free()
	var slot:="user://recess-life-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	check(m._save_game(),"save fase istirahat")
	m._load_game()
	await tick(.6)
	s=m.school;classroom=s.classroom;life=classroom.recess_life
	check(life.active and life.states.all(func(r):return r["ready"]),"load di istirahat memulai aktivitas tanpa siswa hilang")
	m.player.global_position=s.to_global(Vector3(-1,.05,18))
	m.player.reset_motion_state()
	await tick(12.0)
	check(life.passes>0 and life.purchases>0,"kegiatan lanjut setelah load")
	s.period="afternoon"
	s._refresh()
	classroom.lesson_bell()
	await tick(4.5)
	check(not life.active and not life.ball.visible and not classroom.recess and classroom.actors.all(func(a):return a["node"].position.distance_to(a["home"])<.05),"bel masuk mengakhiri kegiatan dan mengembalikan 10 murid")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("RECESS LIFE FAILURES ",failures)
	check(heading.finish(),"semua perpindahan menghadap arah jalan")
	quit(failures)

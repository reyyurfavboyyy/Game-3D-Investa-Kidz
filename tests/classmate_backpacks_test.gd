extends SceneTree
const Helper=preload("res://tests/learning_test_helper.gd")
var failures:=0
func _initialize():call_deferred("_run")
func tick(t:float=.2):await create_timer(t,true).timeout
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.10)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.10)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await tick(.35)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Classmate-"+label+".png"))
func solve(m:Node,advance:bool=true):
	if m.learning.active:await Helper.solve(m.learning,self)
	else:
		var q:Dictionary=m.school.bank[str(m.quiz.grade)][m.school.question_index]
		m.ui.options[int(q["answer"])].pressed.emit()
	await tick(.12)
	if advance:m.ui.primary.pressed.emit()
	await tick(.2)
func count_stored(s:Node)->int:
	var count:=0
	for row in s.backpacks.records:
		if row["prop"].visible and row["model"].get_meta("student_outfit","")=="uniform":count+=1
	return count
func count_carried(s:Node)->int:
	var count:=0
	for row in s.backpacks.records:
		if not row["prop"].visible and row["model"].get_meta("student_outfit","")=="uniform_bag":count+=1
	return count
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.85)
	print("PROFILE: ",OS.get_user_data_dir())
	var m=current_scene
	var slot:="user://classmate-bags-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.6)
	var s=m.school
	var stored:int=count_stored(s)
	check(s.backpacks.records.size()==21 and stored==21,"21 teman sekolah melepas tas dan menyimpan 21 prop")
	var variants:Dictionary={}
	var girl_count:=0
	var real_props:=0
	for row in s.backpacks.records:
		var model:Node3D=row["model"]
		var part:MeshInstance3D=model.get_meta("student_mesh_instance")
		var variants_original:Mesh=model.get_meta("student_mesh_uniform_bag")
		check(part.mesh!=variants_original and part.skin!=null,"mesh tanpa tas tetap skinned "+str(model.get_meta("student_variant")))
		variants[model.get_meta("student_variant")]=true
		if model.get_meta("student_girl"):
			girl_count+=1
			check(part.mesh.get_surface_count()>=3,"rok dan profil perempuan tetap ada")
		if row["prop"].get_meta("original_backpack",false):real_props+=1
	check(variants.size()==21 and girl_count>=6 and real_props==21,"identitas berbeda, rok perempuan dan prop tas asli terjaga")
	var rack=s.backpacks.rack
	check(rack is StaticBody3D and rack.get_node_or_null("CollisionShape3D")!=null,"rak untuk murid halaman solid")
	var casual_city:=0
	for n in m.citizens:
		if n.citizen_name in ["Dina","Raka"]:
			if is_instance_valid(n.school_avatar) and n.school_avatar.get_meta("student_outfit","")=="casual":casual_city+=1
	check(casual_city==2,"Dina dan Raka di kota berpakaian santai tanpa tas")
	await key(KEY_F)
	await tick(.95)
	check(m.class_session and count_stored(s)==21,"pemain duduk; semua teman tetap tanpa tas")
	await snap("Kelas")
	await solve(m);await solve(m);await solve(m);await solve(m,false)
	await tick(6.2)
	check(s.period=="recess" and count_stored(s)==21,"istirahat: tas teman tetap di meja/rak sekolah")
	await snap("Istirahat")
	if DisplayServer.get_name()!="headless":
		var old:=root.get_camera_3d()
		var camera:=Camera3D.new()
		m.add_child(camera)
		camera.global_position=s.to_global(Vector3(13.5,2.3,-.9))
		camera.look_at(rack.global_position+Vector3(0,.9,0),Vector3.UP)
		camera.make_current()
		await snap("Rak")
		old.make_current()
		camera.queue_free()
	check(m._save_game(),"save sekolah saat istirahat")
	m._load_game()
	await tick(.65)
	s=m.school
	check(s.period=="recess" and count_stored(s)==21,"load istirahat: tas muncul di tempat semula")
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(5.1)
	check(s.period=="afternoon" and m.class_session and count_stored(s)==21,"pelajaran kedua: tas tidak ikut murid")
	await solve(m);await solve(m);await solve(m);await solve(m,false)
	await tick(2.3)
	check(s.dismissal.cinematic,"bel pulang mulai otomatis")
	await tick(3.5)
	check(count_carried(s)==21,"21 teman mengambil tas sebelum pulang")
	await snap("BelPulang")
	Engine.time_scale=3.0
	for i in range(55):
		if s.dismissal.departed==21:break
		await tick(.8)
	Engine.time_scale=1.0
	check(s.dismissal.departed==21 and s.gate_open,"seluruh teman sampai luar gerbang")
	check(s.backpacks.records.all(func(row):return not row["prop"].visible),"meja dan rak tidak memiliki tas tertinggal")
	m.player.global_position=s.to_global(Vector3(-15,.05,6))
	m.player.reset_motion_state()
	await tick(.3)
	check(m._save_game(),"save setelah bel pulang")
	m._load_game()
	await tick(.65)
	s=m.school
	check(s.gate_open and s.backpacks.records.all(func(row):return not row["prop"].visible),"load setelah pulang tidak memunculkan tas tertinggal")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL TAS TEMAN SEKOLAH: ",failures," kegagalan")
	quit(failures)

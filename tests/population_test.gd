extends SceneTree
## Uji daftar warga aktif tanpa mengubah posisi NPC. Hanya pemain dipindah
## untuk mendekati tiap tokoh. Jangan gunakan profil simpan produksi.
var fail:=0
var talks:=0
var adults:=0
var students:=0
var main
var identities:Dictionary={}

func _initialize() -> void:call_deferred("_run")
func tick(t:float) -> void:await create_timer(t,true).timeout
func check(ok:bool,msg:String) -> void:
	if ok:print("PASS: ",msg)
	else:
		fail+=1
		push_error("FAIL: "+msg)

func press_f() -> void:
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_F
		key.physical_keycode=KEY_F
		key.pressed=down
		Input.parse_input_event(key)
		await tick(.06)

func approach(npc:Node3D) -> void:
	var school:bool=main.school_active
	var prefix:="sekolah" if school else "kota"
	for i in range(12):
		var delta:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/12.0)
		main.player.global_position=npc.global_position+delta*(1.64 if i<8 else 2.12)+Vector3.UP*.05
		main.player.reset_motion_state()
		await tick(.20)
		if main.nearest!=npc:continue
		if school and (main.school.classroom.near_seat() or main.school.canteen.near_counter(main.player)):continue
		if not school and main.daily.near_house():continue
		await press_f()
		if main.active_npc==npc and npc.talking:
			talks+=1
			check(true,"F "+prefix+" "+npc.citizen_name)
			main._end_dialogue()
			await tick(.43)
			return
	check(false,"F "+prefix+" "+npc.citizen_name)

func verify(visual:Node3D,student:bool,female:bool) -> void:
	var h:=float(visual.get_meta("actor_height",0.0))
	var ratio:=h/1.6
	var scaled:=visual.scale
	var ok:=is_equal_approx(scaled.x,scaled.y) and is_equal_approx(scaled.z,scaled.y)
	if student:
		students+=1
		ok=ok and ratio>=.95 and ratio<=1.05
	else:
		adults+=1
		var id:=int(visual.get_meta("adult_style",-1))
		identities[id]=true
		ok=ok and id>=0 and (ratio>=1.35 and ratio<=1.42 if female else ratio>=1.42 and ratio<=1.52)
		var face:=visual.find_child("Wajah",true,false) as MeshInstance3D
		ok=ok and face!=null and face.visible and face.get_active_material(0).albedo_texture!=null
		for mesh in visual.find_children("*","MeshInstance3D",true,false):
			if mesh.visible and mesh.mesh is CapsuleMesh:ok=false
	check(ok,"visual "+str(visual.get_parent().name)+" "+str(h))

func _run() -> void:
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu":quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.75)
	main=current_scene
	main.save_manager.path="user://check-npc-"+str(Time.get_ticks_usec())+".json"
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	await tick(.4)
	var s=main.school
	s.correct.assign([0,1,2,3])
	s.period="recess"
	s.classroom.restore_recess()
	s._refresh()
	main.daily.set_time(573)
	await tick(.4)
	for holder in s.seated_students:verify(holder.get_child(0),true,false)
	for n in s.npcs:
		verify(n.visual,is_instance_valid(n.school_avatar),n.citizen_name=="Bu Mirna")
		await approach(n)
	verify(s.canteen.vendor.visual,false,true)
	main.player.global_position=s.to_global(Vector3(-15.25,.05,7.3))
	main.player.reset_motion_state()
	await tick(.32)
	await press_f()
	check(s.canteen.shop_active,"F Bu Rini")
	s.canteen.close_shop()
	await tick(.25)
	main._start_city()
	await tick(.45)
	for n in main.citizens:
		verify(n.visual,is_instance_valid(n.school_avatar),n.visual.get_meta("city_gender","")=="female")
		await approach(n)
	var walkers=main.daily.city_schedule.life.ambient_pedestrians
	for info in walkers.walkers:
		var v:Node3D=info.visual
		verify(v,false,int(v.get_meta("adult_style"))%2==0)
		check(not info.node.is_in_group("npc_citizens"),"Figuran terpisah "+info.node.name)
	check(adults==32 and identities.size()==32 and students==23,"32 profil dewasa dan 23 penampilan siswa")
	check(talks==36,"36 percakapan dengan F")
	print("HASIL POPULASI ",fail," gagal")
	quit(fail)

extends SceneTree
## Uji jarak, lokasi aman, seluruh side quest, XP dan jurnal melalui gameplay.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.2):await create_timer(t).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code;e.keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.08)
	e=InputEventKey.new()
	e.physical_keycode=code;e.keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.08)

func approach(main:Node,npc:Node3D)->bool:
	var shape:=BoxShape3D.new();shape.size=Vector3(.96,1.52,.96)
	for angle in range(8):
		var pos:Vector3=npc.global_position+Vector3(cos(angle*TAU/8)*1.8,.05,sin(angle*TAU/8)*1.8)
		var q:=PhysicsShapeQueryParameters3D.new()
		q.shape=shape
		q.transform=Transform3D(Basis.IDENTITY,pos+Vector3(0,.8,0))
		q.collision_mask=13
		if not main.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
		main.player.global_position=pos
		main.player.velocity=Vector3.ZERO
		await tick(.2)
		if main.nearest==npc:return true
	return false

func close_dialogue(main:Node):
	main.ui.options[3].pressed.emit()
	await tick(.43)

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.65)
	var main=current_scene
	main.save_manager.path="user://side-quest-test-"+str(Time.get_ticks_usec())+".json"
	var side=main.side_manager
	var map=main.map
	var ui=main.ui
	check(main.quest_npcs.size()==12 and main.side_npcs.size()==8 and main.citizens.size()==24,"12 utama, 8 sampingan, 24 NPC")
	check(map.quest_npcs.size()==12 and map.side_npcs.size()==8,"20 penanda NPC di peta")
	var all:Array=main.quest_npcs+main.side_npcs
	var min_main:=INF
	var min_all:=INF
	var sidewalk:=true
	var district_names:Dictionary={}
	for i in range(all.size()):
		var a:Vector3=all[i].global_position
		if i<12:district_names[map.world.district_at(a)]=true
		var point:=Vector2(a.x,a.z)
		var adjacent:=false
		var in_road:=false
		for road in map.road_rects:
			if road.grow(2.2).has_point(point):adjacent=true
			if road.has_point(point):in_road=true
		if not adjacent or in_road:sidewalk=false;print("BAD SIDEWALK ",all[i].citizen_name," ",point)
		for j in range(i):
			var d:float=a.distance_to(all[j].global_position)
			min_all=minf(min_all,d)
			if i<12:min_main=minf(min_main,d)
	print("MIN MAIN DIST ",min_main," MIN ALL ",min_all)
	check(min_main>=36.0 and min_all>=28.0,"NPC quest tidak berdekatan")
	check(district_names.size()==9,"quest utama tersebar 9 distrik")
	check(sidewalk,"semua NPC quest berada pada trotoar")
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	await tick()
	for npc in main.citizens:npc.waypoints=PackedVector3Array()
	await key(KEY_J)
	check(ui.mode=="journal" and not main.player.controls_enabled,"J membuka jurnal, gerakan terkunci")
	await key(KEY_J)
	check(not ui.modal_active and main.player.controls_enabled,"J menutup jurnal")
	for i in range(8):
		var giver=main.side_npcs[i]
		var quest:Dictionary=side.definitions[i]
		check(await approach(main,giver),"giver %d dapat dijangkau"%i)
		await key(KEY_F)
		check(ui.mode=="dialogue" and main.active_npc==giver,"F membuka side quest "+str(quest["title"]))
		ui.options[2].pressed.emit()
		check(side.state(i)==1 and map.tracked_side==i and side.xp==i*15,"quest aktif dan waypoint mengikuti tujuan; XP belum diberikan")
		check(not ui.options[2].visible,"tombol terima hilang setelah side quest aktif")
		await close_dialogue(main)
		if quest["kind"]=="talk":
			var npc=main.quest_npcs[int(quest["target_quest"])]
			check(await approach(main,npc),"penerima pesan dapat dijangkau")
			await key(KEY_F)
			check(main.active_npc==npc and side.state(i)==2,"percakapan penerima memperbarui misi")
			check(not npc.quest_completed,"side quest tidak menjawab soal utama")
			await close_dialogue(main)
		else:
			var obj:Dictionary=side.objective(i)
			var pos:Vector3=obj["position"]
			main.player.global_position=pos+Vector3(0,.05,0)
			main.player.velocity=Vector3.ZERO
			await tick(.45)
			check(side.state(i)==2,"kunjungi lokasi memicu progres")
		check(map.tracked_side==i and side.objective(i)["ready"],"waypoint berpindah ke NPC pemberi")
		check(await approach(main,giver),"kembali ke pemberi quest")
		await key(KEY_F)
		check(ui.options[2].visible and ui.options[2].text.contains("Laporkan"),"opsi lapor tampil hanya saat tujuan terpenuhi")
		ui.options[2].pressed.emit()
		check(side.state(i)==3 and side.xp==(i+1)*15 and side.completed==i+1,"klaim XP satu kali")
		check(not ui.options[2].visible,"pilihan side quest selesai hilang")
		ui.options[2].pressed.emit()
		check(side.xp==(i+1)*15,"klaim ganda ditolak")
		await close_dialogue(main)
	check(main.quiz.score==0 and main.quiz.collected==0 and side.xp==120,"side XP terpisah dari skor akademik")
	await key(KEY_J)
	check(ui.mode=="journal" and ui.body.text.contains("Selesai"),"jurnal mencatat seluruh misi")
	await key(KEY_ESCAPE)
	check(main.player.controls_enabled,"Esc menutup jurnal")
	print("HASIL SIDE QUEST: ",failures," kegagalan")
	quit(failures)

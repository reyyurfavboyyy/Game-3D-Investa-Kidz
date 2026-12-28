extends SceneTree
var failures:=0
func _initialize():
	call_deferred("_run")
func check(v:bool,msg:String):
	if v: print("PASS: ",msg)
	else: failures+=1;push_error("FAIL: "+msg)
func tick(sec:float=.18):
	await create_timer(sec).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	Input.parse_input_event(e)
	await tick(.1)
	e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=false
	Input.parse_input_event(e)
	await tick(.1)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.5)
	var main=current_scene
	main.save_manager.path="user://open-world-test-"+str(Time.get_ticks_usec())+".json"
	var p=main.get_node("Player")
	var map=main.get_node("MapManager")
	var world=main.get_node("WorldExpansion")
	var ui=main.get_node("UIManager")
	var npc=main.get_node("City/NPCs/Guru")
	var car=main.get_node("City/Traffic/Car1")
	check(world.district_nodes.size()==8 and world.DISTRICTS.size()==9,"9 distrik terhubung")
	print("OUTER BUILDINGS: ",world.building_count," / NPC: ",world.npc_count," / Cars: ",world.car_count)
	check(world.building_count>=96 and world.npc_count==16 and world.car_count==8,"jumlah aset distrik")
	check(main.quest_npcs.size()==12,"12 NPC quest tersebar")
	check(p.animation!=null and p.animation.get_animation_list().size()==12,"dua belas klip animasi tersedia")
	check(p.animation.has_animation("Walk") and p.animation.has_animation("Run") and p.animation.has_animation("Jump"),"klip animasi rig")
	check(main.get_node("Floor/CollisionShape3D").shape.size.x==252.0,"map 252x252 solid")
	check(InputMap.action_get_events("sprint")[0].physical_keycode==KEY_SHIFT,"Shift terdaftar")
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	await tick(.3)
	var start:Vector3=p.global_position
	Input.action_press("move_right")
	Input.action_press("sprint")
	await tick(.35)
	check(p.current_clip=="Run","Shift menjalankan animasi Run")
	Input.action_release("move_right")
	Input.action_release("sprint")
	await tick()
	check(p.global_position.distance_to(start)>1.0,"gerak lari")
	await key(KEY_M)
	check(map.map_open and not p.controls_enabled and map.screen.visible,"M membuka peta, kontrol berhenti")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=Vector2(420,160)
	map.big._gui_input(click)
	check(map.waypoint_active and map.marker.visible,"klik peta menetapkan waypoint")
	await key(KEY_M)
	check(not map.map_open and p.controls_enabled,"M kembali ke gameplay")
	p.global_position=npc.global_position+Vector3(0,0,2)
	p.velocity=Vector3.ZERO
	await tick(.12)
	var dir:Vector3=(npc.global_position-p.global_position).normalized()
	var hit:=KinematicCollision3D.new()
	check(p.test_move(p.global_transform,dir*2.3,hit) and hit.get_collider()==npc,"player tertahan collision NPC")
	await key(KEY_F)
	check(npc.talking and ui.mode=="dialogue","dialog NPC tetap berfungsi")
	ui.options[3].pressed.emit()
	await tick(.5)
	p.global_position=car.global_position+Vector3(2.8,0,0)
	p.velocity=Vector3.ZERO
	await tick(.10)
	dir=(car.global_position-p.global_position).normalized()
	hit=KinematicCollision3D.new()
	check(p.test_move(p.global_transform,dir*3.4,hit) and hit.get_collider()==car,"player tidak menembus mobil")
	p.global_position=Vector3(13,.05,-8.7)
	await tick(.1)
	check(p.test_move(p.global_transform,Vector3(0,0,-3)),"collision dinding sekolah")
	p.global_position=Vector3(124,.05,40)
	await tick(.1)
	check(p.test_move(p.global_transform,Vector3(4,0,0)),"batas map tidak dapat ditembus")
	var rect:Rect2=world.building_rects[0]
	var center:=rect.get_center()
	p.global_position=Vector3(center.x,.05,rect.end.y+1.4)
	await tick()
	check(p.test_move(p.global_transform,Vector3(0,0,-3.2)),"gedung distrik baru solid")
	check(main.get_node("City/StreetFurniture/Lamp0/Pole").get_node_or_null("SolidDetail")!=null,"lampu kota memiliki collision")
	check(p.collision_mask==13,"player bertabrakan terhadap world, NPC dan traffic")
	print("HASIL OPEN-WORLD: ", failures, " kegagalan")
	quit(failures)

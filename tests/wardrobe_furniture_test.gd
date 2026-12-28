extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func tick(seconds:float=.1):await create_timer(seconds,true).timeout
func check(ok:bool,msg:String)->void:
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+label+".png"))
func _run():
	print("PROFILE ",OS.get_user_data_dir())
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.25)
	var furniture=load("res://scripts/wardrobe_furniture.gd")
	var s=m.school
	furniture.show_school_bag(s,true)
	var school_bag:Node3D=s.get_node_or_null(furniture.SCHOOL_BAG_NAME)
	check(is_instance_valid(school_bag) and school_bag.visible and school_bag.position.distance_to(furniture.SCHOOL_BAG_POS)<.01,"tas ditaruh di sudut meja pemain")
	furniture.show_school_bag(s,false)
	check(not school_bag.visible,"tas meja dapat diambil")
	furniture.show_school_bag(s,true)
	check(s.get_node(furniture.SCHOOL_BAG_NAME)==school_bag and school_bag.visible,"tas meja tidak digandakan")
	if DisplayServer.get_name()!="headless":
		var cam:=Camera3D.new()
		s.add_child(cam)
		cam.position=Vector3(-10.9,1.7,-8.1)
		cam.look_at(s.to_global(Vector3(-12.0,.98,-9.45)))
		cam.fov=56
		cam.make_current()
		m.ui.hud.hide()
		await tick(.2)
		await snap("Tas-Meja-Kelas")
		m.player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
		cam.queue_free()
	m._start_city()
	var d=m.daily
	d.set_time(1220)
	d.enter_home()
	await tick(.3)
	var interior=d.interior
	var cabinet:Node3D=furniture.build_home(interior)
	furniture.show_home_bag(interior,true)
	var bag:Node3D=cabinet.get_node(furniture.HOME_BAG_NAME)
	check(bag.visible and cabinet is StaticBody3D,"lemari solid dan tas di cubby terlihat")
	check(furniture.build_home(interior)==cabinet,"lemari tidak digandakan")
	m.player.global_position=interior.to_global(furniture.HOME_APPROACH)
	m.player.reset_motion_state()
	await tick(.3)
	check(furniture.near_wardrobe(m.player,interior),"area interaksi dari depan lemari")
	check(m.player.global_position.distance_to(interior.to_global(furniture.HOME_APPROACH))<.20,"titik pendekatan kosong dan aman")
	# Ray dari ruang tengah menabrak collider lemari sebelum dinding kanan.
	var query:=PhysicsRayQueryParameters3D.create(interior.to_global(Vector3(2,1,2.35)),interior.to_global(Vector3(4.6,1,2.35)),1,[m.player.get_rid()])
	var hit:Dictionary=m.get_world_3d().direct_space_state.intersect_ray(query)
	check(not hit.is_empty() and hit.get("collider")==cabinet,"collider kabinet mencegah menembus")
	if DisplayServer.get_name()!="headless":
		var cam2:=Camera3D.new()
		interior.add_child(cam2)
		cam2.position=Vector3(.3,1.82,2.3)
		cam2.look_at(interior.to_global(Vector3(4.04,1.2,2.35)))
		cam2.fov=53
		cam2.make_current()
		m.ui.hud.hide()
		await tick(.2)
		await snap("Lemari-Tas-Rumah")
		m.player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
		cam2.queue_free()
	furniture.show_home_bag(interior,false)
	check(not bag.visible,"tas lemari dapat diambil dan disembunyikan")
	m.player.global_position=interior.to_global(Vector3(0,.05,3.15))
	m.player.reset_motion_state()
	await tick(.2)
	check(not furniture.near_wardrobe(m.player,interior),"pintu keluar bukan zona lemari")
	print("HASIL FURNITUR: ",failures," kegagalan")
	quit(failures)

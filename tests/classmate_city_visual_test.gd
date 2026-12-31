extends SceneTree
func _initialize():call_deferred("_run")
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8,true).timeout
	var m=current_scene
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	await create_timer(.6,true).timeout
	var camera:=Camera3D.new()
	m.add_child(camera)
	camera.fov=43
	camera.make_current()
	m.player.controls_enabled=false
	m.ui.hud.hide()
	m.ui.prompt.hide()
	m.map.minimap.hide()
	m.map.location_label.hide()
	var checked:=0
	for n in m.citizens:
		if n.citizen_name not in ["Raka","Dina"]:continue
		n.set_physics_process(false)
		n.visual.rotation.y=0
		var target:Vector3=n.global_position+Vector3(0,.77,0)
		camera.global_position=target+Vector3(0,.18,-3.15)
		camera.look_at(target,Vector3.UP)
		n.marker.hide()
		n.get_node("NameLabel").hide()
		await create_timer(.25,true).timeout
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Classmate-Kota-"+n.citizen_name+".png"))
		if n.school_avatar.get_meta("student_outfit","")=="casual":checked+=1
	print("MODEL TEMAN KOTA KASUAL: ",checked,"/2")
	quit(0 if checked==2 else 1)

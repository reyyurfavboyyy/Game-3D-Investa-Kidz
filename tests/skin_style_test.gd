extends SceneTree
var failures := 0
func _initialize(): call_deferred("_run")
func check(ok:bool, label:String):
	if ok: print("PASS: ",label)
	else: failures+=1; push_error("FAIL: "+label)
func tick(t:float): await create_timer(t,true).timeout
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(1.2)
	var m=current_scene
	var renderer:=RenderingServer.get_current_rendering_method()
	print("RENDERER: ",renderer," DEVICE: ",RenderingServer.get_video_adapter_name()," USER: ",OS.get_user_data_dir())
	check(m.ui.mode=="home", "home menu")
	var meshes=m.player.model_pivot.find_children("*","MeshInstance3D",true,false)
	var mat:StandardMaterial3D=meshes[0].get_active_material(0)
	check(mat.rim_enabled and mat.rim_texture!=null and mat.roughness_texture!=null,"masked PBR and rim")
	check(mat.subsurf_scatter_skin_mode and is_equal_approx(mat.subsurf_scatter_strength,.35) and mat.subsurf_scatter_enabled==(renderer=="forward_plus"),"SSS profile matches renderer")
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(1.0)
	check(m.school_active and m.player.controls_enabled,"school start and player")
	m._start_city()
	m.player.global_position=Vector3(-89.1,.05,94.5)
	m.player.reset_motion_state()
	m.player.visual.rotation.y=PI
	m.player.controls_enabled=false
	m.ui.hud.hide();m.map.minimap.hide();m.map.location_label.hide()
	var cam:=Camera3D.new()
	m.add_child(cam);cam.fov=38;cam.current=true
	cam.global_position=m.player.global_position+Vector3(.2,1.35,2.6)
	cam.look_at(m.player.global_position+Vector3(0,1.05,0))
	m.daily.set_time(720)
	await tick(.5)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../skin-"+renderer+"-day.png"))
		var start:=Time.get_ticks_msec();var frames:=0
		while Time.get_ticks_msec()-start<2200:
			await process_frame;frames+=1
		print("FPS day ",float(frames)*1000.0/(Time.get_ticks_msec()-start))
	m.daily.set_time(1410)
	await tick(.45)
	check(m.daily.character_fill.visible and m.daily.env.ambient_light_energy>=.89,"night readability")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../skin-"+renderer+"-night.png"))
		var start:=Time.get_ticks_msec();var frames:=0
		while Time.get_ticks_msec()-start<2200:
			await process_frame;frames+=1
		print("FPS night ",float(frames)*1000.0/(Time.get_ticks_msec()-start))
	print("SKIN TEST FAILURES: ",failures);quit(failures)

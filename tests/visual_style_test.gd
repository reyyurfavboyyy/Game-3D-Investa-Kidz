extends SceneTree
## Tangkapan layar pembanding pada lokasi tetap; tidak menulis save.
var tag:="before"
func _initialize():
	if OS.get_cmdline_user_args().size()>0:tag=OS.get_cmdline_user_args()[0]
	call_deferred("_run")
func wait(t:float):await create_timer(t,true).timeout
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("res://../Shader-"+tag+"-"+label+".png"))
	print("CAPTURE ",tag," ",label)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await wait(1.2)
	var main=current_scene
	print("RENDERER: ",RenderingServer.get_current_rendering_method()," DEVICE: ",RenderingServer.get_video_adapter_name())
	for key in ["fog_enabled","fog_density","fog_light_color","fog_sky_affect","tonemap_mode","tonemap_exposure","ssao_enabled","ssao_radius","ssao_intensity","ssao_power","glow_enabled","adjustment_enabled","adjustment_saturation"]:
		print("ENV ",key,": ",main.get_node("WorldEnvironment").environment.get(key))
	await snap("Home")
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	main.player.global_position=Vector3(0,.05,30)
	main.player.reset_motion_state()
	main.player.rig.rotation.y=0
	await wait(.8)
	await snap("Jalan")
	var cam:=Camera3D.new()
	main.add_child(cam)
	cam.fov=66
	cam.position=Vector3(77,7,57)
	cam.look_at(Vector3(65.5,.8,65.5))
	cam.make_current()
	main.player.controls_enabled=false
	main.ui.hud.hide()
	main.ui.prompt.hide()
	main.map.minimap.hide()
	main.map.location_label.hide()
	main.ui.modal_active=true
	await wait(.6)
	await snap("Danau")
	# Catat FPS sampel kasar pada scene aktif; bukan benchmark menyeluruh.
	var start:=Time.get_ticks_msec()
	var frames:=0
	while Time.get_ticks_msec()-start<2000:
		await process_frame
		frames+=1
	print("FPS sample ",float(frames)/((Time.get_ticks_msec()-start)/1000.0))
	quit(0)

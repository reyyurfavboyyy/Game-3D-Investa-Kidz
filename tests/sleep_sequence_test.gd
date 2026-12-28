extends SceneTree
## Uji alur F -> tombol tidur -> pose -> fade -> bangun, tanpa slot save pemain.
var failed:=0
func _initialize():call_deferred("_run")
func check(value:bool,label:String) -> void:
	if value:print("PASS: ",label)
	else:failed+=1;push_error("FAIL: "+label)
func tick(seconds:float=.1):await create_timer(seconds,true).timeout
func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await tick(.06)
	event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=false
	Input.parse_input_event(event)
	await tick(.06)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+label+".png"))
func _run():
	print("Profile: ",OS.get_user_data_dir())
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.9)
	var m=current_scene
	m.save_manager.path="user://sleep-sequence-test-"+str(Time.get_ticks_usec())+".json"
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	var d=m.daily
	d.set_time(1210)
	var old_side:Array=m.side_manager.states.duplicate()
	m.player.global_position=d.home_entrance
	m.player.reset_motion_state()
	await tick(.2)
	await key(KEY_F)
	check(d.home_active,"F masuk rumah")
	m.player.global_position=d.interior.to_global(d.BED_POINT)
	m.player.reset_motion_state()
	await tick(.2)
	await key(KEY_F)
	check(m.ui.mode=="daily_rest" and m.ui.options[0].visible,"F membuka pilihan tidur")
	m.ui.options[0].pressed.emit()
	await tick(.15)
	check(m.ui.mode=="daily_report","rapor tampil sebelum tidur")
	m.ui.primary.pressed.emit()
	await tick(.66)
	var sequence:Node=d.get_node_or_null("SleepSequence")
	check(d.sleeping and not m.player.controls_enabled and not m.player.is_physics_processing(),"kontrol dan fisika terkunci ketika tidur")
	check(is_instance_valid(sequence) and sequence.pose_ready and sequence.camera.current,"kamera dan pose tidur aktif")
	var local_feet:Vector3=d.interior.to_local(m.player.visual.global_position)
	check(local_feet.distance_to(Vector3(-2.95,1.11,-1.17))<.05 and absf(m.player.visual.global_basis.y.y)<.05,"badan horizontal di atas ranjang")
	await snap("Tidur-Pose")
	await tick(.52)
	check(d.day==1 and is_instance_valid(sequence) and sequence.curtain.color.a>.90,"layar gelap sebelum waktu berganti")
	await snap("Tidur-Gelap")
	await tick(.75)
	check(d.day==2 and d.commute and d.home_active and d.minutes>=420.0 and d.minutes<425.0,"pagi hari berikutnya tepat satu hari")
	check(m.player.controls_enabled and m.player.is_physics_processing() and not d.sleeping and not m.ui.modal_active,"kontrol dan UI pulih")
	check(m.player.visual.position.length()<.01 and m.player.visual.rotation.length()<.01 and m.player.get_node("CameraRig/SpringArm3D/Camera3D").current,"pose berdiri dan kamera normal kembali")
	check(m.side_manager.states==old_side,"progres misi sampingan tetap aman")
	await snap("Tidur-Pagi")
	print("HASIL ANIMASI TIDUR: ",failed," kegagalan")
	quit(failed)

extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func tick(seconds:float=.1):await create_timer(seconds,true).timeout
func check(v:bool,message:String)->void:
	if v:print("PASS: ",message)
	else:failures+=1;push_error("FAIL: "+message)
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
	var s=m.school
	var helper:Node3D=s.classroom
	m.player.global_position=s.to_global(helper.APPROACH)
	m.player.reset_motion_state()
	await tick(.2)
	check(helper.near_seat(),"kursi terdeteksi dari lorong kosong")
	await helper.sit_player()
	check(helper.seated and helper.lesson_cam.current,"kamera belajar aktif")
	check(not m.player.controls_enabled and not m.player.is_physics_processing() and m.player.collision_layer==0,"fisika dan gerakan dibekukan saat duduk")
	check(m.player.animation.current_animation==helper.seat_clip,"klip duduk model pemain aktif")
	check(m.player.global_position.distance_to(s.to_global(helper.SEAT))<.02,"pemain berada tepat di kursinya")
	await snap("Sekolah-Duduk")
	helper.release_player()
	check(not helper.seated and m.player.is_physics_processing() and m.player.collision_layer==2,"pemain berdiri, collision kembali")
	check(m.player.get_node("CameraRig/SpringArm3D/Camera3D").current,"kamera permainan kembali")
	await helper.recess_bell()
	check(helper.recess and not helper.transitioning and not s.gate_open,"bel istirahat selesai, gerbang tetap terkunci")
	m.ui.close_modal()
	m.player.controls_enabled=true
	await tick(27.0)
	check(helper.actors.all(func(a):return a["done"]) and helper.recess_life.states.all(func(r):return r["ready"]),"10/10 murid keluar kelas dan mulai aktivitas halaman")
	print("Mulai aktivitas: ",helper.recess_life.states.filter(func(r):return r["ready"]).size(),"/",helper.actors.size())
	check(helper.recess_life.passes>0 and helper.recess_life.purchases>0,"operan bola dan transaksi kantin berlangsung")
	check(m.player.global_position.distance_to(s.to_global(helper.RECESS_PLAYER))<.5,"pemain aman di halaman, tidak terdorong antrean")
	await snap("Sekolah-Istirahat")
	await helper.lesson_bell()
	check(not helper.recess and not helper.transitioning and helper.actors.all(func(a):return a["node"].position.distance_to(a["home"])<.02),"pelajaran kedua, semua murid kembali duduk")
	await helper.sit_player()
	check(helper.seated and m.player.animation.current_animation==helper.seat_clip,"pemain duduk lagi sesi kedua")
	await snap("Sekolah-Duduk-Kedua")
	helper.release_player()
	check(not helper.seated and m.player.is_physics_processing(),"siap bel pulang")
	print("HASIL KURSI SEKOLAH: ",failures," kegagalan")
	quit(failures)

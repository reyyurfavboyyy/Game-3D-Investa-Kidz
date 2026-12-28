extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.3):await create_timer(t,true).timeout
func shot(name_:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Investa-v24-"+name_+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var real_save:Dictionary=m.save_manager.read()
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	await tick(.7)
	var d=m.daily
	# Ulangi suasana pukul 23.30 di permukiman, pemain menghadap kamera.
	var p:Vector3=Vector3(-89.1,.05,94.5)
	m.player.global_position=p
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=PI
	m.player.reset_motion_state()
	d.set_time(1410)
	await tick(.45)
	# Render referensi v23 pada adegan yang sama; tidak menyentuh save dan tidak mengubah file proyek.
	d.sun.light_energy=.13
	d.sun.light_color=Color("#809fda")
	d.fill.light_energy=.32
	d.fill.light_color=Color("#8aaef1")
	d.env.ambient_light_color=Color("#9db7eb")
	d.env.ambient_light_energy=.53
	d.env.adjustment_brightness=.99
	d.env.adjustment_contrast=1.04
	d.sky.set_shader_parameter("zenith",Color("#122643"))
	d.sky.set_shader_parameter("horizon",Color("#304a69"))
	d.sky.set_shader_parameter("cloud_tint",Color("#546b89"))
	d.env.fog_light_color=Color("#304a69")
	d.night_factor=0
	d.character_fill.hide()
	await tick(.3)
	await shot("Sebelum")
	d.set_time(1410)
	await tick(.35)
	await shot("Sesudah")
	check(d.env.ambient_light_energy>=.89 and d.character_fill.visible and d.character_fill.light_energy>=.90,"malam lebih terang dan karakter mendapat fill light")
	check(d.sky.get_shader_parameter("night_amount")>.99 and d.street_rig.level==1,"tetap langit malam dan lampu jalan menyala")
	# Putar kamera 180 derajat dan pastikan fill mengikuti kamera bukan arah tetap.
	var before:Vector3=d.character_fill.global_position
	m.player.rig.rotation.y=PI
	await tick(.45)
	check(d.character_fill.global_position.distance_to(before)>2.5,"fill mengikuti rotasi kamera")
	await shot("ArahLain")
	d.set_time(720)
	await tick(.4)
	check(not d.character_fill.visible and absf(d.env.ambient_light_energy-.44)<.01 and d.street_rig.level==0,"siang tetap sama dan lampu fill mati")
	await shot("Siang")
	d.set_time(1410)
	await tick(.3)
	var slot:="user://night-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	check(m._save_game(),"save waktu 23.30")
	m._load_game()
	await tick(.45)
	check(d.character_fill.visible and d.minutes==1410 and d.env.ambient_light_energy>=.89,"load save malam tetap terang")
	m.save_manager.path="user://savegame.json"
	check(m.save_manager.read()==real_save,"save asli pengguna tidak disentuh")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL MALAM: ",failures," kegagalan")
	quit(failures)

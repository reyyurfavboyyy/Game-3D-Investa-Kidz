extends SceneTree
## Uji alur menu baru melalui tombol sebenarnya. Tidak menyentuh save pemain.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,true).timeout
func screen(name:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	var path:="C:/Users/mhmmd/OneDrive/Documents/"+name+".png"
	im.save_png(path)
	print("CAPTURE ",path)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.85)
	var main=current_scene
	var ui=main.ui
	var home=ui.home
	var camera:Camera3D=main.home_camera
	var old_save:Dictionary=main.save_manager.read()
	check(ui.mode=="home" and home.visible and not main.player.controls_enabled,"F5 membuka home, bukan kelas langsung")
	check(camera.current and not main.player.get_node("CameraRig/SpringArm3D/Camera3D").current,"kamera menu aktif")
	check(not ui.hud.visible and not main.map.minimap.visible,"HUD gameplay tersembunyi")
	check(home.continue_button.disabled==old_save.is_empty(),"Lanjutkan aktif hanya jika ada save")
	await screen("Home-v14")
	# Pengujian kondisi tanpa save dilakukan hanya di tampilan, tidak menghapus data.
	ui.show_home(false)
	await tick(.1)
	check(home.continue_button.disabled,"tidak ada save, Lanjutkan nonaktif")
	var old_grade:int=main.quiz.grade
	home.continue_button.pressed.emit()
	check(main.quiz.grade==old_grade and ui.mode=="home","klik Lanjutkan tanpa save tidak memulai permainan")
	await screen("Home-v14-Tanpa-Save")
	home.settings_button.pressed.emit()
	await tick(.35)
	check(ui.mode=="settings" and home.home_music.is_visible_in_tree() and home.home_sfx.is_visible_in_tree(),"Pengaturan memuat dua pengatur suara")
	await screen("Home-v14-Pengaturan")
	home.show_page("home")
	home.help_button.pressed.emit()
	await tick(.3)
	check(ui.mode=="help" and home.help_page.is_visible_in_tree(),"Cara bermain membuka panduan")
	home.show_page("home")
	home.exit_button.pressed.emit()
	check(ui.mode=="exit","Keluar mempunyai konfirmasi")
	home.show_page("home")
	home.start_button.pressed.emit()
	await tick(.35)
	check(ui.mode=="grade" and home.grade_buttons.size()==3 and home.section_title.text=="PILIH LEVEL","Mulai membuka pilihan Easy, Normal, Hard")
	check(home.grade_buttons[0].text.begins_with("EASY") and home.grade_buttons[1].text.begins_with("NORMAL") and home.grade_buttons[2].text.begins_with("HARD"),"ketiga tombol menampilkan level, bukan kelas")
	var r:Rect2=home.deck.get_global_rect()
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(r),"panel pilihan kelas masuk viewport")
	await screen("Home-v14-Pilih-Kelas")
	home.back_button.pressed.emit()
	check(ui.mode=="home","tombol Kembali kembali ke home")
	home.start_button.pressed.emit()
	home.grade_buttons[2].pressed.emit()
	await tick(.45)
	check(main.quiz.grade==6 and main.player.controls_enabled and not home.visible,"pilih Hard memulai game")
	check(main.player.get_node("CameraRig/SpringArm3D/Camera3D").current and not camera.current,"kamera normal kembali aktif")
	check(main.save_manager.read()==old_save,"membuka sesi baru tidak menulis save lama")
	print("HASIL HOME: ",failures," kegagalan")
	quit(failures)

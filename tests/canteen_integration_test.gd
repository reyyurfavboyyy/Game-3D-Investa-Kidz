extends SceneTree
## Uji dompet simulasi yang dimiliki Main; menu, prop jualan dan warga diuji modul kantin.
var failures:=0
func _initialize():call_deferred("_run")
func tick(seconds:float=.2):await create_timer(seconds,true).timeout
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.10)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.10)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await tick(.35)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Canteen-"+label+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	print("PROFILE: ",OS.get_user_data_dir())
	var m=current_scene
	var slot:="user://canteen-integration-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.5)
	var s=m.school
	check(not s.canteen.is_open and not s.canteen.vendor.visible and s.canteen.shutter.visible and m.pocket_money==10000,"kantin tutup selama belajar dan uang saku ada")
	# Fixture: pemain sudah menyelesaikan empat latihan pagi, seperti saat load istirahat.
	s.correct.assign([0,1,2,3])
	s.period="recess"
	s.classroom.restore_recess()
	s._refresh()
	m.daily.set_time(600.0)
	m._refresh_hud()
	await tick(.3)
	check(s.canteen.is_open and s.canteen.vendor.visible and s.canteen.goods.visible and m.ui.hud_label.text.contains("Rp10.000"),"kantin buka saat istirahat, HUD uang saku")
	m.player.global_position=s.to_global(Vector3(-15.25,.05,7.3))
	m.player.reset_motion_state()
	m.player.rig.rotation.y=PI/2.0
	m.player.visual.rotation.y=PI/2.0
	await tick(.35)
	await snap("Konter")
	check(s.canteen.near_counter(m.player),"lokasi konter dapat diakses pemain")
	await key(KEY_F)
	await tick(.25)
	check(s.canteen.shop_active and paused and not m.player.controls_enabled and m.ui.mode=="canteen","F membuka kantin dan menjeda dunia")
	await snap("Menu")
	var c=s.canteen
	c.buy_buttons["roti"].pressed.emit()
	check(m.pocket_money==7000 and m.canteen_purchases.get("roti",0)==1,"membeli roti 3000, saldo tepat")
	check(c.attempt_purchase("susu") and c.attempt_purchase("air"),"jual beli menu nyata tervalidasi")
	check(m.pocket_money==1000 and m.canteen_purchases.size()==3,"tiga belanja total 9000, tersisa 1000")
	check(not c.attempt_purchase("pisang") and c.buy_buttons["pisang"].disabled,"tombol menu mahal dinonaktifkan saat saldo kurang")
	c.purchase.emit("roti",1)
	c.purchase.emit("invalid",0)
	check(m.pocket_money==1000 and not m.canteen_purchases.has("pisang") and c.session_items==3 and c.paid_session==9000,"saldo kurang dan harga/ID salah ditolak, total struk benar")
	check(m.quiz.score==0 and m.side_manager.xp==0 and s.side_done()==0,"jajan tidak mengubah nilai, XP atau tugas teman")
	await snap("Saldo")
	c.close_shop()
	await tick(.25)
	check(not paused and m.player.controls_enabled and not m.ui.modal_active,"menutup kantin mengembalikan kontrol")
	check(m._save_game(),"simpan uang saku dan fase istirahat")
	var data:Dictionary=m.save_manager.read()
	check(data["canteen"]["balance"]==1000 and data["canteen"]["purchases"].size()==3,"saldo dan pembelian tersimpan")
	m._load_game()
	await tick(.7)
	s=m.school
	check(s.period=="recess" and s.canteen.is_open and m.pocket_money==1000,"load istirahat memulihkan vendor, saldo dan riwayat")
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(5.1)
	check(s.period=="afternoon" and not s.canteen.is_open and m.class_session,"bel masuk menutup kantin dan kembali belajar")
	await key(KEY_ESCAPE)
	await tick(.3)
	check(not m.class_session and not s.canteen.near_counter(m.player),"kantin tidak dapat diakses selama pelajaran")
	m._start_city()
	m.daily.set_time(1210)
	m.daily.enter_home()
	m.daily._sleep()
	await tick(2.3)
	check(m.daily.day==2 and m.pocket_money==10000 and m.canteen_purchases.is_empty(),"hari berikutnya uang saku diperbarui")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL KANTIN DAN DOMPET: ",failures," kegagalan")
	quit(failures)

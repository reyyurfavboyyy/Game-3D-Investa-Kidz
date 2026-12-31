extends SceneTree
## Input asli, slot khusus uji. Riwayat transaksi terpisah dari sisa porsi.
var fails:=0
func _initialize():call_deferred("_run")
func tick(t:float):await create_timer(t,true).timeout
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:fails+=1;push_error("FAIL: "+msg)
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e)
		await tick(.08)

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	m.save_manager.path="user://lunchbox-test-"+str(Time.get_ticks_usec())+".json"
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.4)
	var s=m.school
	var b=m.lunchbox
	var p=m.player
	var base_clips:PackedStringArray=p.animation.get_animation_list()
	await key(KEY_B)
	check(not b.button.visible and not m.ui.modal_active,"bekal tidak mengganggu pelajaran pagi")
	s.correct.assign([0,1,2,3])
	s.period="recess"
	m.wardrobe.store_for_class()
	s.classroom.restore_recess()
	s._refresh()
	m.daily.set_time(560)
	m._refresh_hud()
	p.global_position=s.to_global(Vector3(-15.25,.05,7.3))
	p.reset_motion_state()
	await tick(.4)
	check(b.button.visible and b.hunger>0 and b.thirst>0,"kebutuhan aktif saat istirahat")
	await key(KEY_F)
	var c=s.canteen
	check(c.shop_active,"F membuka konter")
	for item in ["air","pisang","roti","air"]:
		check(c.attempt_purchase(item),"beli "+item)
	check(not c.attempt_purchase("susu") and b.total()==4 and m.pocket_money==500,"saldo kurang tidak memberi item")
	c.close_shop()
	await tick(.25)
	check(b.held=="air" and b.visual.shown=="air" and m.ui.prompt.text.contains("Minum"),"barang terakhir di tangan dan F sesuai")
	var old:Dictionary=m.save_manager.read()
	check(old.get("canteen",{}).has("lunchbox"),"tutup kantin menyimpan pembelian")
	var left:float=s.recess_left
	var hungry:float=b.hunger
	var thirsty:float=b.thirst
	await key(KEY_F)
	await key(KEY_F)
	check(b.eating and p.animation.current_animation=="bekal/Drink" and not m._can_save_game(),"klip minum aktif, input ganda aman")
	check(absf(s.recess_left-left)<.05,"timer berhenti selama animasi")
	await tick(1.5)
	check(b.count("air")==1 and b.total()==3 and b.thirst<thirsty-45 and absf(b.hunger-hungry)<1.0,"minum tepat sekali, lapar tetap")
	check(p.animation.get_animation_list()==base_clips and p.animation.current_animation=="Idle","klip kembali seperti semula setelah minum")
	check(b.held=="" and b.visual.shown=="" and p.controls_enabled and m.canteen_purchases["air"]==2,"riwayat dan kontrol kembali")
	await key(KEY_B)
	check(m.ui.mode=="lunchbox" and b.choices.size()==3,"B memilih isi kotak")
	left=s.recess_left
	await tick(.5)
	check(left==s.recess_left,"waktu tidak berkurang saat membaca")
	m.ui.options[b.choices.find("roti")].pressed.emit()
	await tick(.6)
	check(b.eating and p.animation.current_animation=="bekal/Eat" and b.visual.shown=="roti","animasi makan roti")
	await tick(1.2)
	check(p.animation.get_animation_list()==base_clips,"animasi makan tidak menambah klip permanen")
	check(b.count("roti")==0 and b.hunger<hungry-40 and b.total()==2,"makan mengurangi lapar")
	var saved:Dictionary=m.save_manager.read()
	var invalid:=saved.duplicate(true)
	invalid["canteen"]["lunchbox"]["eaten"]["roti"]=2
	check(not m.save_manager.validate(invalid),"tidak bisa mengonsumsi melebihi pembelian")
	m._load_game()
	await tick(.6)
	s=m.school
	check(b.total()==2 and b.count("air")==1 and b.count("roti")==0 and b.hunger<10,"load tidak menggandakan barang")
	m.daily._process(s.recess_left+.1)
	await tick(4.9)
	check(m.class_session and not b.button.visible and b.total()==2 and b.visual.shown=="","bel menyimpan bekal tanpa memakan sisa")
	await key(KEY_ESCAPE)
	m._start_city()
	await tick(.4)
	await key(KEY_B)
	check(m.ui.mode=="lunchbox" and b.choices.has("pisang"),"bekal dapat dipakai di kota")
	m.ui.options[b.choices.find("pisang")].pressed.emit()
	await tick(1.9)
	check(b.total()==1 and b.count("pisang")==0 and m.quiz.score==0 and m.side_manager.xp==0,"makan di kota tidak mengubah nilai")
	check(m.save_manager.write(old),"baca ulang save ketika makanan masih dipegang")
	m._load_game()
	await tick(.6)
	s=m.school
	check(b.held=="air" and b.total()==4 and b.visual.shown=="air","barang di tangan kembali setelah load")
	await key(KEY_B)
	m.ui.primary.pressed.emit()
	await tick(.2)
	check(b.held=="" and b.total()==4 and b.visual.shown=="" and m.ui.prompt.text.contains("kantin"),"simpan tanpa makan dan konter tersedia lagi")
	m._load_game()
	await tick(.6)
	s=m.school
	m.daily._process(s.recess_left+.1)
	await tick(.3)
	check(b.held=="" and b.total()==4 and s.period=="afternoon","bel otomatis membereskan barang di tangan")
	await tick(4.8)
	await key(KEY_ESCAPE)
	old["canteen"].erase("lunchbox")
	check(m.save_manager.write(old),"format kantin lama valid")
	m._load_game()
	await tick(.6)
	check(b.total()==4 and b.held=="" and b.hunger>0,"save lama memulihkan pembelian ke kotak")
	m._reset_canteen_day()
	check(b.total()==0 and b.eaten.is_empty() and b.held=="","porsi harian kembali kosong")
	print("HASIL BEKAL: ",fails," kegagalan")
	quit(fails)

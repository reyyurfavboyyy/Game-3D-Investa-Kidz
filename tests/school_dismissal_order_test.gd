extends SceneTree
var heading=preload("res://tests/heading_monitor.gd").new()
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,true).timeout
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	heading.start(self)
	var real:Dictionary=m.save_manager.read()
	var slot:="user://dismissal-order-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.5)
	var s=m.school
	s.correct.assign([0,1,2,3,4,5,6])
	s.period="afternoon"
	s._refresh()
	m._start_class_session()
	await tick(.9)
	var q:Dictionary=s.bank["4"][7]
	m.ui.options[(int(q["answer"])+1)%4].pressed.emit()
	await tick(.3)
	check(not s.all_done() and not s.dismissal.started,"jawaban salah terakhir tidak memicu bel")
	m.ui.primary.pressed.emit()
	m.ui.options[int(q["answer"])].pressed.emit()
	check(s.all_done() and m.ui.mode=="feedback","jawaban benar terakhir menampilkan feedback")
	await tick(2.6)
	check(s.dismissal.cinematic and s.dismissal.actors.size()==21,"bel pulang otomatis walau aktivitas opsional belum selesai")
	Engine.time_scale=3
	await tick(14.0)
	Engine.time_scale=1
	check(s.gate_open and not s.dismissal.cinematic,"gerbang terbuka dan kontrol kembali")
	m._start_school(4)
	await tick(.7)
	check(m._save_game(),"fixture sekolah tersimpan")
	var old:Dictionary=m.save_manager.read()
	for k in ["schedule_version","period","legacy_completed"]:old["school"].erase(k)
	old["school"]["correct"]=[0,1,2]
	old["school"]["book_state"]=3
	old["school"]["clean_state"]=2
	old["school"]["litter"]=[0,1,2]
	old["school"]["gate_open"]=false
	old.erase("learning")
	check(m.save_manager.write(old),"format sekolah lama valid")
	m._load_game()
	await tick(.8)
	check(m.school.legacy_completed and m.school.all_done() and m.school.dismissal.started,"save lama 5/5 tidak dipaksa mengulang latihan")
	m.save_manager.path="user://savegame.json"
	check(m.save_manager.read()==real,"save pengguna tidak berubah")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL URUTAN: ",failures," kegagalan")
	check(heading.finish(),"semua perpindahan menghadap arah jalan")
	quit(failures)

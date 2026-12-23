extends SceneTree
## Semua urutan quest memicu bel otomatis; fixture hanya menetapkan progres awal.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,false).timeout
func snap(nm:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../School-v20-"+nm+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var real:Dictionary=m.save_manager.read()
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.7)
	var s=m.school
	# Skenario jawaban kelas terakhir, setelah tugas buku dan piket selesai.
	s.book_state=3
	s.clean_state=2
	s.collected_litter.assign([0,1,2])
	s.correct.assign([0,1])
	s._refresh()
	var teacher:CharacterBody3D
	for n in s.npcs:
		if s.npc_ids[n]=="teacher":teacher=n
	m.player.global_position=s.to_global(Vector3(-10,.05,-13.2))
	m.player.reset_motion_state()
	m._begin_dialogue(teacher)
	m.ui.options[0].pressed.emit()
	var q:Dictionary=s.bank["4"][2]
	m.ui.options[(int(q["answer"])+1)%4].pressed.emit()
	await tick(.4)
	check(not s.all_done() and not s.dismissal.started,"jawaban salah terakhir tidak memicu bel")
	m.ui.primary.pressed.emit()
	m.ui.options[0].pressed.emit()
	m.ui.options[int(q["answer"])].pressed.emit()
	check(s.all_done() and m.ui.mode=="feedback","jawaban benar terakhir menampilkan hasil belajar")
	await tick(2.8)
	check(s.dismissal.cinematic and s.dismissal.actors.size()==21,"kuis terakhir memicu cutscene otomatis tanpa klik Lanjutkan")
	await tick(5.0)
	await snap("KeluarKelas")
	Engine.time_scale=3.0
	await tick(9.0)
	check(s.gate_open and not s.dismissal.cinematic and m.player.controls_enabled,"setelah bel, gerbang terbuka dan kontrol kembali")
	# Skenario buku terakhir; fixture progres awal, tindakan akhir lewat UI.
	m._start_school(4)
	await tick(.8)
	s=m.school
	s.correct.assign([0,1,2])
	s.clean_state=2
	s.collected_litter.assign([0,1,2])
	s.book_state=2
	s._refresh()
	var friend:CharacterBody3D
	for n in s.npcs:
		if s.npc_ids[n]=="friend":friend=n
	m.player.global_position=s.to_global(Vector3(-10,.05,3.2))
	m.player.reset_motion_state()
	m._begin_dialogue(friend)
	m.ui.options[0].pressed.emit()
	await tick(2.0)
	check(s.all_done() and s.dismissal.started,"penyerahan buku terakhir memicu bel otomatis")
	# Simulasi save lama yang sudah 5/5 namun gate_open masih false.
	m._start_school(4)
	await tick(.7)
	s=m.school
	s.correct.assign([0,1,2])
	s.book_state=3
	s.clean_state=2
	s.collected_litter.assign([0,1,2])
	var slot:="user://dismissal-order-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	check(m._save_game(),"fixture save lama tersimpan di slot uji")
	m._load_game()
	await tick(.8)
	s=m.school
	check(s.all_done() and s.dismissal.started,"save lama 5/5 dengan gerbang terkunci otomatis memicu bel")
	m.save_manager.path="user://savegame.json"
	check(m.save_manager.read()==real,"save pengguna tidak berubah")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Engine.time_scale=1.0
	print("HASIL URUTAN: ",failures," kegagalan")
	quit(failures)

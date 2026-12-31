extends SceneTree
## Tes siklus harian melalui menu, input F/H, save, dan tombol tidur.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,true).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.08)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.08)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Day-v21-"+label+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var u=m.ui
	var real_save:Dictionary=m.save_manager.read()
	var slot:="user://day-cycle-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	u.show_home(false)
	u.home.start_button.pressed.emit()
	u.home.grade_buttons[0].pressed.emit()
	await tick(.7)
	var d=m.daily
	var s=m.school
	check(s.day_number==1 and d.day==1 and d.minutes>=420 and d.minutes<425,"mulai Hari 1 pukul 07:00 di kelas")
	await snap("Pagi")
	var before:float=d.minutes
	await tick(1.1)
	check(d.minutes>before+.75,"jam berjalan saat kontrol aktif")
	await key(KEY_ESCAPE)
	var paused_min:float=d.minutes
	await tick(.7)
	check(paused and d.minutes==paused_min,"jam berhenti saat pause")
	await key(KEY_ESCAPE)
	s.period="afternoon"
	s.correct.assign([0,1,2,3,4,5,6])
	d.set_time(704.9)
	await tick(.5)
	check(is_equal_approx(d.minutes,705.0) and not s.all_done(),"tidak dipaksa pulang sebelum tugas selesai")
	# Fixture empat tugas selesai; soal terakhir melalui panel yang asli.
	s.correct.assign([0,1,2,3,4,5,6])
	s.book_state=3
	s.clean_state=2
	s.collected_litter.assign([0,1,2])
	s._refresh()
	var teach:CharacterBody3D
	for n in s.npcs:
		if s.npc_ids[n]=="teacher":teach=n
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	await tick(.2)
	await key(KEY_F)
	await tick(.9)
	u.options[int(s.bank["4"][7]["answer"])].pressed.emit()
	u.primary.pressed.emit()
	await tick(.7)
	check(d.minutes==720.0 and s.dismissal.cinematic,"bel pulang menetapkan jam 12:00 otomatis")
	Engine.time_scale=3.0
	await tick(14.0)
	Engine.time_scale=1.0
	check(s.gate_open and not s.dismissal.cinematic,"cutscene selesai dan gerbang terbuka")
	m.player.global_position=s.to_global(Vector3(0,.05,21.9))
	m.player.reset_motion_state()
	await tick(.45)
	check(not m.school_active and u.mode=="city_intro","berjalan melewati gerbang menuju kota")
	u.primary.pressed.emit()
	await tick(.3)
	check(d.day==1 and d.minutes>=720 and d.minutes<725,"siang Hari 1 di kota")
	# Alur baru: pulang dan pakaian santai dulu sebelum quest kota.
	m.daily.enter_home()
	m.player.global_position=m.daily.interior.to_global(preload("res://scripts/wardrobe_furniture.gd").HOME_APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	m.wardrobe.show_menu()
	u.options[0].pressed.emit()
	await tick(1.0)
	check(not m.wardrobe.change_pending and m.wardrobe.attire=="casual","ganti baju sebelum eksplorasi")
	m.daily.exit_home()
	await tick(.25)
	m.player.global_position=Vector3(0,.05,7)
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=0
	m.player.reset_motion_state()
	d.set_time(720)
	await tick(.4)
	await snap("Siang")
	d.set_time(1040)
	await tick(.4)
	await snap("Sore")
	d.set_time(1220)
	await tick(.4)
	await snap("Malam")
	var sky:ShaderMaterial=m.get_node("WorldEnvironment").environment.sky.sky_material
	check(float(sky.get_shader_parameter("night_amount"))>.95 and d.street_lights[0].visible,"langit malam dan lampu menyala")
	d.set_time(1410)
	await tick(.55)
	check(d.minutes==1410 and m.player.controls_enabled,"jam malam berhenti 23:30 tanpa memaksa tidur")
	# Progres kota yang sah sebagai fixture lintas hari.
	m.quiz.completed_quests.assign([0])
	m.quiz.collected=1
	m.quiz.score=10
	m.quest_npcs[0].quest_completed=true
	m.quest_npcs[0].read_topics.assign([0])
	m.quest_npcs[0]._refresh_marker()
	m.side_manager.states[0]=3
	m.side_manager.completed=1
	m.side_manager.xp=15
	m.side_npcs[0].set_side_state(3)
	await key(KEY_H)
	check(m.map.waypoint_active and m.map.waypoint.distance_to(d.home_entrance)<.1,"H menandai rumah di peta")
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=m.player.get_node("CollisionShape3D").shape
	query.transform=Transform3D(Basis.IDENTITY,d.home_entrance+m.player.get_node("CollisionShape3D").position)
	query.collision_mask=13
	query.exclude=[m.player.get_rid()]
	check(m.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"lokasi pintu rumah aman dari collider")
	m.player.global_position=d.home_entrance
	m.player.rig.rotation.y=d.home_facing+PI
	m.player.visual.rotation.y=d.home_facing+PI
	m.player.reset_motion_state()
	await tick(.3)
	await snap("RumahLuar")
	await key(KEY_F)
	await tick(.3)
	check(d.home_active and not m.school_active and d.interior!=null and not m.map.minimap.visible,"F masuk rumah tanpa tembus dinding")
	await snap("RumahDalam")
	var camera_pos:Vector3=d.interior.to_local(m.player.get_node("CameraRig/SpringArm3D/Camera3D").global_position)
	check(absf(camera_pos.x)<4.5 and absf(camera_pos.z)<3.6,"kamera interior tidak berada di balik dinding")
	var bed:Vector3=d.interior.to_global(d.BED_POINT)
	m.player.global_position=bed
	m.player.reset_motion_state()
	await tick(.25)
	d.set_time(900)
	await key(KEY_F)
	check(u.mode=="daily_rest" and u.options[0].text.contains("sore"),"istirahat sebelum sore menawarkan tunggu")
	u.options[0].pressed.emit()
	check(d.minutes==1050 and u.options[0].text.contains("Tidur"),"istirahat maju ke 17:30")
	u.options[1].pressed.emit()
	await tick(.2)
	check(m._save_game(),"save saat berada di rumah")
	var home_save:Dictionary=m.save_manager.read()
	check(home_save["daily"]["location"]=="home" and home_save["daily"]["day"]==1,"lokasi rumah dan hari tersimpan")
	d.set_time(1300)
	m._load_game()
	await tick(.5)
	d=m.daily
	check(d.home_active and absf(d.minutes-1050)<1.5 and m.quiz.score==10,"load memulihkan rumah, waktu, progres kota")
	m.player.global_position=d.interior.to_global(d.BED_POINT)
	m.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	check(u.mode=="daily_rest","ranjang bisa dipakai setelah load")
	await snap("Tidur")
	u.options[0].pressed.emit()
	await tick(.15)
	check(u.mode=="daily_report","rapor tampil sebelum tidur")
	u.primary.pressed.emit()
	await tick(2.6)
	s=m.school
	check(d.day==2 and d.minutes>=420 and d.minutes<425 and d.home_active and d.commute and not m.school_active,"tidur memulai Hari 2 di rumah")
	check(s.correct.is_empty() and s.tasks_done()==0 and s.book_title=="atlas Indonesia" and s.bank["4"][0]["id"].begins_with("schedule_2"),"soal, buku, misi Hari 2 baru")
	check(m.quiz.score==0 and m.quiz.collected==0 and m.city_history[0]["score"]==10 and m.side_manager.xp==15 and not m.quest_npcs[0].quest_completed and m.quest_npcs[0].read_topics.has(0),"riwayat nilai, XP dan dialog aman; kuis harian baru")
	d.exit_home()
	m.player.global_position=s.to_global(Vector3(0,.05,19.5))
	m.player.reset_motion_state()
	await tick(.35)
	check(m.school_active and not d.commute and not s.gate_open,"masuk gerbang mengunci sekolah")
	await snap("Hari2")
	check(m._save_game(),"save sekolah Hari 2 dengan riwayat kota valid")
	var day2:Dictionary=m.save_manager.read()
	check(int(day2["daily"]["day"])==2 and day2["city_history"][0]["completed"].size()==1 and day2.has("school"),"snapshot Hari 2 menyimpan riwayat")
	m._load_game()
	await tick(.55)
	check(m.daily.day==2 and m.school_active and m.school.bank["4"][0]["id"].begins_with("schedule_2") and m.quiz.score==0,"load sekolah hari berikutnya memulihkan bank soal dan progres")
	# Migrasi format v20: tanpa bagian daily, tetap valid dan masuk hari pertama siang.
	var old_city:Dictionary=home_save.duplicate(true)
	old_city.erase("daily")
	old_city.erase("city_round")
	old_city.erase("city_history")
	check(m.save_manager.validate(old_city),"save kota format lama valid")
	m.save_manager.write(old_city)
	m._load_game()
	await tick(.5)
	check(m.daily.day==1 and not m.school_active and not m.daily.home_active and m.daily.minutes>=720 and m.quiz.score==10,"save lama dimigrasikan ke Hari 1 tanpa kehilangan quest")
	m.save_manager.path="user://savegame.json"
	check(m.save_manager.read()==real_save,"save asli pengguna tidak diubah")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL HARI: ",failures," kegagalan")
	quit(failures)

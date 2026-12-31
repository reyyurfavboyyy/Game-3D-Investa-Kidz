extends SceneTree
## Uji HUD aktual; angka fixture hanya pada profil pengujian terisolasi.
var failures:=0
var checks:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.2):await create_timer(t,true).timeout
func key(code:Key):
	var event:=InputEventKey.new()
	event.physical_keycode=code;event.keycode=code;event.pressed=true
	Input.parse_input_event(event)
	await tick(.08)
	event=InputEventKey.new()
	event.physical_keycode=code;event.keycode=code;event.pressed=false
	Input.parse_input_event(event)
	await tick(.08)
func _run():
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu":quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var u=m.ui
	var d=m.daily
	var p=m.player
	m.save_manager.path="user://hud-test-"+str(Time.get_ticks_usec())+".json"
	u.show_home(false)
	await tick(.1)
	check(not u.help_label.visible,"lobi tidak menampilkan petunjuk gameplay")
	u.home.start_button.pressed.emit()
	u.home.grade_buttons[0].pressed.emit()
	await tick(.4)
	check(u.day_label.text=="Hari %d • %s • Pagi"%[d.day,d.clock_text()],"hari dan fase pagi sekolah")
	check(u.hud_label.text.begins_with("SD Investa • Easy • Pelajaran Pagi") and u.hud_label.text.contains("Pelajaran 0/8 • Bantuan teman 0/2"),"progres sekolah tetap berbeda dari nilai kota")
	check(u.help_label.visible and u.help_label.text=="WASD/Panah Jalan • Shift Lari • J Jurnal • ESC Pause" and not u.hud.is_ancestor_of(u.help_label),"petunjuk ringkas dipindah ke pojok kiri bawah")
	check(not u.side_tracker.text.contains("Tekan F") and not u.side_tracker.text.contains("(F)"),"status sekolah tidak menampilkan F dari kejauhan")
	p.global_position=m.school.to_global(m.school.classroom.APPROACH)
	p.reset_motion_state()
	await tick(.2)
	check(u.prompt.text.begins_with("F"),"prompt F muncul dekat bangku")
	m._start_city()
	await tick(.35)
	check(u.hud_label.text.contains("Nilai Kota %d"%m.quiz.score),"Nilai Kota terlihat sejak hari pertama")
	m.quiz.completed_quests.assign([0,1]);m.quiz.collected=2;m.quiz.score=20
	m.side_manager.states[0]=3;m.side_manager.states[1]=3;m.side_manager.completed=2
	m.side_manager.xp=int(m.side_manager.definitions[0]["reward"])+int(m.side_manager.definitions[1]["reward"])
	m.city_history.append({"round":1,"score":70,"completed":[0,1,2,3,4,5,6]})
	d.day=3
	m._refresh_hud()
	d.set_time(720)
	await tick(.15)
	check(u.hud_label.text=="Easy • Skor 20 • %d XP • Nilai Kota 90\nUtama 2/%d • Side 2/%d"%[m.side_manager.xp,m.quest_npcs.size(),m.side_npcs.size()],"skor, XP, nilai kumulatif dan progres berasal dari state")
	check(u.day_label.text=="Hari 3 • 12:00 • Siang","hari, jam dan fase siang dinamis")
	check(u.day_label.global_position.y<u.hud_label.global_position.y and not u.hud.get_global_rect().intersects(u.help_label.get_global_rect()),"waktu paling atas dan petunjuk terpisah")
	check(root.get_visible_rect().encloses(u.hud.get_global_rect()) and not u.hud.get_global_rect().intersects(m.map.minimap.get_global_rect()),"HUD dan minimap tidak tumpang tindih")
	d.set_time(1000)
	check(u.day_label.text=="Hari 3 • 16:40 • Sore","fase sore Title Case")
	m.map._set_waypoint(m.quest_npcs[0].global_position)
	await tick(.15)
	var delta:Vector2=Vector2(m.map.waypoint.x-p.global_position.x,m.map.waypoint.z-p.global_position.z)
	check(m.map.location_label.text.contains("Tujuan • %d m"%roundi(delta.length())) and m.map.location_label.text.contains("[M] Peta  •  [H] Rumah"),"jarak dan hint minimap dinamis")
	d.set_time(1259)
	check(not d.quests_closed(),"misi tetap terbuka sebelum batas waktu")
	d.set_time(1260)
	await tick(.15)
	check(u.day_label.text=="Hari 3 • 21:00 • Malam" and d.quests_closed(),"jam malam dan batas misi tidak berubah")
	check(u.side_tracker.text=="Misi tutup • Pulang ke rumah untuk istirahat","status jam malam ringkas")
	check(u.side_tracker.get_line_count()==1 and u.hud.get_global_rect().encloses(u.side_tracker.get_global_rect()),"status malam utuh satu baris")
	delta=Vector2(m.map.waypoint.x-p.global_position.x,m.map.waypoint.z-p.global_position.z)
	check(m.map.waypoint.is_equal_approx(d.home_entrance) and m.map.location_label.text.contains("Pulang • %d m"%roundi(delta.length())),"arah dan jarak pulang sesuai posisi pemain")
	p.global_position=Vector3(0,.05,0)
	p.reset_motion_state()
	await tick(.2)
	check(u.prompt.text.is_empty(),"prompt F tidak muncul jauh dari rumah")
	p.global_position=d.home_entrance
	p.reset_motion_state()
	await tick(.2)
	check(u.prompt.text.contains("Masuk rumah"),"prompt F muncul dekat rumah")
	await key(KEY_M)
	check(m.map.map_open and not u.help_label.visible,"petunjuk bawah tersembunyi saat peta besar")
	await key(KEY_M)
	check(not m.map.map_open and u.help_label.visible,"petunjuk kembali saat gameplay")
	await key(KEY_ESCAPE)
	check(paused and not u.help_label.visible,"petunjuk tersembunyi pada pause")
	await key(KEY_ESCAPE)
	check(not paused and u.help_label.visible,"petunjuk muncul saat resume")
	print("HASIL HUD: ",checks-failures,"/",checks," lulus; ",failures," gagal")
	quit(failures)
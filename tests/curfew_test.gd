extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float):await create_timer(t,true).timeout
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	print("PROFILE ",OS.get_user_data_dir())
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	var d=m.daily
	d.set_time(1259)
	check(not d.quests_closed() and not m.side_manager.suspended,"20.59 misi masih buka")
	m.side_manager.interact(0)
	var states:Array=m.side_manager.states.duplicate()
	var q_count:int=m.quiz.collected
	m.map._set_waypoint(m.quest_npcs[0].global_position)
	d.set_time(1260)
	check(d.quests_closed() and m.side_manager.suspended,"21.00 misi kota tutup")
	check(d.city_schedule.homes.size()>=24 and d.city_schedule.assigned.size()==24,"24 rumah berbeda terpilih dan memiliki rute")
	print("Homes ",d.city_schedule.homes.size()," assigned ",d.city_schedule.assigned.size())
	var used:Dictionary={}
	for npc in m.citizens:
		if d.city_schedule.assigned.has(npc):used[d.city_schedule.assigned[npc]["key"]]=true
	check(used.size()==24,"semua NPC memiliki rumah unik")
	check(m.map.waypoint_active and m.map.waypoint.is_equal_approx(d.home_entrance) and m.map.tracked_npc==null,"waypoint otomatis ke rumah pemain")
	check(m.citizens.all(func(n):return n.city_home_state==1 and not n.marker.visible),"warga mulai berjalan dan marker quest hilang")
	m._begin_dialogue(m.quest_npcs[0])
	m.side_manager.interact(1);m.side_manager.on_npc_talk(m.quest_npcs[0]);m.side_manager.check_visit(Vector3.ZERO)
	check(m.active_npc==null and states==m.side_manager.states and q_count==m.quiz.collected,"F dan side quest tidak memajukan misi malam")
	m.map._set_waypoint(Vector3(0,0,20));d.track_school();m.map.track_side(0)
	check(m.map.waypoint.is_equal_approx(d.home_entrance),"klik peta/G/J tidak mengganti arah pulang")
	var before:Vector3=m.citizens[0].global_position
	await tick(2.0)
	check(m.citizens[0].global_position.distance_to(before)>.3,"NPC benar-benar berjalan, bukan langsung hilang")
	# Simulasikan waktu secara lebih cepat pada profil uji tanpa menulis progress asli.
	Engine.time_scale=4.0
	await tick(85.0)
	Engine.time_scale=1.0
	var count:int=0
	for npc in m.citizens:
		if npc.city_home_state==2 and not npc.visible and npc.collision_layer==0:count+=1
		else:
			print("STALLED ",npc.citizen_name," pos=",npc.global_position," route=",npc.city_route_index,"/",npc.city_route.size()," blocked=",npc.city_blocked," door=",npc.city_door," next=",npc.city_route[npc.city_route_index] if npc.city_route_index<npc.city_route.size() else Vector3.ZERO)
			for i in range(npc.get_slide_collision_count()):
				var col:KinematicCollision3D=npc.get_slide_collision(i)
				var collider=col.get_collider()
				print("  HIT ",collider.get_path() if collider is Node else collider," normal=",col.get_normal())
	check(count==24,"semua warga sampai rumah dan collider nonaktif (%d/24)"%count)
	# Simpan/muat menggunakan aplikasi terisolasi dengan slot uji.
	var slot:="user://curfew-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	d.set_time(1380)
	check(m._save_game(),"save malam berhasil")
	m._load_game()
	await tick(.3)
	check(d.quests_closed() and m.map.waypoint_active and m.map.waypoint.is_equal_approx(d.home_entrance),"load malam tetap tutup dan waypoint rumah")
	check(m.citizens.all(func(n):return n.city_home_state==2 and not n.visible),"load pukul 23.00 warga sudah di rumah")
	check(m.side_manager.states==states,"progres side quest tidak hilang")
	d.enter_home();d._sleep();await tick(1.9)
	check(d.day==2 and d.commute and not d.quests_closed() and not m.side_manager.suspended,"tidur maju hari berikutnya dan membuka kembali jadwal")
	check(m.citizens.all(func(n):return n.city_home_state==0 and n.visible and n.collision_layer==4),"24 warga kembali ke patroli pagi")
	check(m.side_manager.states==states,"side quest bisa dilanjutkan pada hari berikutnya")
	for filename in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(filename):DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	print("CURFEW FAILURES ",failures);quit(failures)

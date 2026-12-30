extends SceneTree
## Figuran, cahaya material, siklus audio dan pause diuji dengan profil terisolasi.
var failures:=0
var checks:=0
func _initialize():call_deferred("_run")
func tick(t:float=.2):await create_timer(t,true).timeout
func check(ok:bool,msg:String):
	checks+=1
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func _run():
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu":quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var d=m.daily
	var life=d.city_schedule.life
	var walkers=life.ambient_pedestrians
	var animals=life.ambient_animals
	var cars:=get_nodes_in_group("traffic_vehicles")
	var audio=m.audio
	m.save_manager.path="user://ambient-integration-"+str(Time.get_ticks_usec())+".json"
	check(is_instance_valid(walkers) and walkers.walkers.size()==6 and walkers.routes.size()==3,"enam figuran pada tiga rute trotoar")
	check(is_instance_valid(animals) and animals.cats.size()==3 and life.birds.size()==6,"tiga kucing dan dua kawanan burung lama")
	check(not walkers.visible and not animals.visible and audio.ambience.stream_paused,"figuran dan audio baru tersembunyi saat lobi")
	check(m.citizens.size()==24 and life.records.size()==24 and m.quest_npcs.size()==12 and m.side_npcs.size()==8 and m.get_node("City/NPCs").get_child_count()==8,"jumlah NPC dan target quest lama tidak berubah")
	check(walkers.find_children("*","CollisionObject3D",true,false).is_empty() and animals.find_children("*","CollisionObject3D",true,false).is_empty() and walkers.find_children("*","NavigationAgent3D",true,false).is_empty(),"figuran tanpa collider dan nav agent")
	var separate:=true
	for item in walkers.walkers+animals.cats:
		var node:Node3D=item["node"]
		if node.is_in_group("npc_citizens") or node.is_in_group("traffic_vehicles") or node in m.citizens:separate=false
		print("AMBIENT ",node.name," ",node.global_position)
	check(separate,"figuran tidak terdaftar sebagai NPC interaksi")
	check(cars.size()==11 and m.get_node("City/Traffic").get_child_count()==3,"11 mobil lama, termasuk 3 di pusat")
	var clearance:=true
	var network=m.get_node("WorldExpansion/RoadNetwork")
	for route in walkers.routes:
		for point in route:
			var cell:=Vector2i(roundi(point.x),roundi(point.z))
			if d.city_schedule.grid.is_point_solid(cell):clearance=false
			for r in network.road_rects:
				if r.has_point(Vector2(point.x,point.z)):clearance=false
	check(clearance,"rute figuran tidak di bangunan atau lajur jalan")
	m.ui.show_home(false)
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.2)
	check(not walkers.visible and not animals.visible,"figuran dan hewan tidak mengganggu sekolah")
	m._start_city()
	await tick(.4)
	check(walkers.visible and animals.visible and not audio.ambience.stream_paused,"suasana aktif di kota siang")
	check(AudioServer.get_bus_index("SFX")>=0 and audio.ambience.bus=="SFX" and audio.night_ambience.bus=="SFX","dua ambience mengikuti bus SFX")
	check(cars.all(func(car):return not car.headlights.emission_enabled and car.find_children("*","Light3D",true,false).is_empty()),"siang: lampu depan mati, tanpa Light3D baru")
	var no_shadow:=true
	for rig in [walkers,animals]:
		for mesh in rig.find_children("*","MeshInstance3D",true,false):
			if mesh.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:no_shadow=false
	for bird in life.birds:
		for mesh in bird["node"].find_children("*","MeshInstance3D",true,false):
			if mesh.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:no_shadow=false
	check(no_shadow,"figuran, kucing, burung tanpa shadow baru")
	var initial:Array=walkers.walkers.map(func(item):return item["node"].global_position)
	await tick(1.0)
	check(walkers.walkers.map(func(item):return item["node"].global_position)!=initial,"pejalan kaki bergerak di rute")
	check(m._save_game(),"save game valid dengan ambient aktif")
	var saved:Dictionary=m.save_manager.read()
	check(not saved.is_empty() and saved["side_states"].size()==8 and not JSON.stringify(saved).to_lower().contains("ambient"),"save tidak menyimpan figuran/hewan/lampu")
	d.set_time(1080)
	await tick(.4)
	check(audio.night_mix>0.0 and audio.night_mix<1.0,"transisi audio malam berjalan halus")
	check(cars.all(func(car):return car.headlights_on and car.headlights.emission_enabled and car.headlights.emission_energy_multiplier>1.0),"malam: lampu depan emission menyala")
	check(walkers.visible,"pejalan kaki masih aktif sebelum 21:00")
	m._pause_game()
	await tick(.1)
	var walker_positions:Array=walkers.walkers.map(func(item):return item["node"].global_position)
	var car_positions:Array=cars.map(func(car):return car.global_position)
	var cat_time:float=animals.elapsed
	var bird_time:float=life.elapsed
	var fade:float=audio.night_mix
	await tick(.5)
	check(paused and walkers.walkers.map(func(item):return item["node"].global_position)==walker_positions and cars.map(func(car):return car.global_position)==car_positions and animals.elapsed==cat_time and life.elapsed==bird_time,"pause membekukan semua pergerakan")
	check(audio.ambience.stream_paused and (audio.night_ambience.stream==null or audio.night_ambience.stream_paused) and audio.night_mix==fade,"pause membekukan audio ambient dan transisi")
	m._resume_game()
	await tick(2.8)
	check(audio.night_mix>=.99 and audio.ambience.stream_paused,"malam: ambience siang selesai meredup")
	check(audio.night_ambience.stream==null or not audio.night_ambience.stream_paused,"slot malam opsional atau fallback senyap")
	d.set_time(1260)
	await tick(.3)
	check(d.quests_closed() and not walkers.visible,"21:00 pejalan kaki hilang tanpa mengubah aturan curfew")
	check(life.birds.all(func(item):return not item["node"].visible),"kawanan burung istirahat malam")
	var first_cat:Node3D=animals.cats[0]["node"]
	m.player.global_position=first_cat.global_position+Vector3(0,.05,2.8)
	m.player.reset_motion_state()
	await tick(.25)
	check(animals.visible and first_cat.is_visible_in_tree(),"kucing tetap idle dekat bangku pada malam")
	d.set_time(420)
	await tick(.2)
	check(walkers.visible and not d.quests_closed() and cars.all(func(car):return not car.headlights_on),"pagi: warga kembali dan lampu depan padam")
	check(m.save_manager.read()==saved,"suasana ambient tidak menimpa data save")
	print("HASIL AMBIENT: ",checks-failures,"/",checks," lulus; ",failures," gagal")
	quit(failures)
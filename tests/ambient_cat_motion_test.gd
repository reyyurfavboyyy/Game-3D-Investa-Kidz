extends SceneTree
## Uji jalan/duduk kucing pada tiga rute aktual. Profil uji terisolasi.
var failures:=0
var checks:=0
func _initialize():call_deferred("_run")
func tick(t:float=.2):await create_timer(t,true).timeout
func check(ok:bool,label:String):
	checks+=1
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func _run():
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu":quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var d=m.daily
	var animals=d.city_schedule.life.ambient_animals
	m.save_manager.path="user://cat-motion-"+str(Time.get_ticks_usec())+".json"
	m.ui.show_home(false)
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	await tick(.25)
	check(animals.cats.size()==3,"tiga kucing tetap ada")
	var probe:=SphereShape3D.new()
	probe.radius=.76
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=probe
	query.collision_mask=1
	for info in animals.cats:
		var node:Node3D=info["node"]
		var route:PackedVector3Array=info["route"]
		var clear:=route.size()>=2
		for i in range(route.size()):
			var a:=route[i]
			var b:=route[(i+1)%route.size()]
			for j in range(maxi(1,ceili(a.distance_to(b)/.10))+1):
				var point:=a.lerp(b,float(j)/float(maxi(1,ceili(a.distance_to(b)/.10))))
				query.transform=Transform3D(Basis.IDENTITY,point+Vector3(0,.80,0))
				if not node.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():clear=false
				for rect in m.map.road_rects:
					if rect.grow(2.8).has_point(Vector2(point.x,point.z)):clear=false
		print("CAT ROUTE ",info["district"]," ",route)
		check(clear,str(info["district"])+": jalur penuh bebas collider/jalan")
		m.player.global_position=info["location"]+Vector3(0,.05,3.0)
		m.player.reset_motion_state()
		var initial:float=info["walk_distance"]
		var initial_sits:int=info["sits"]
		var aligned:=true
		var grounded:=true
		var seen_sit:=false
		var seen_walk:=false
		for j in range(90):
			var before:=node.global_position
			await tick(.12)
			var move:=node.global_position-before
			if move.length()>.025:
				seen_walk=true
				if move.normalized().dot(-node.global_transform.basis.z)<.94:aligned=false
			for leg in info["legs"]:
				var paw:MeshInstance3D=leg["paw"]
				var bottom:float=(paw.global_transform*paw.get_aabb()).position.y-node.global_position.y
				if bottom<-.006 or bottom>.055:grounded=false
			if info["sits"]>initial_sits and float(info["sit_blend"])>.95:
				seen_sit=true
				break
		check(seen_walk and float(info["walk_distance"])-initial>.80,str(info["district"])+": berjalan nyata")
		check(seen_sit,str(info["district"])+": kembali duduk setelah berjalan")
		check(aligned and grounded,str(info["district"])+": menghadap arah jalan, kaki menapak")
	var cat_info:Dictionary=animals.cats[0]
	var cat:Node3D=cat_info["node"]
	m.player.global_position=cat_info["location"]+Vector3(0,.05,3.0)
	m.player.reset_motion_state()
	for i in range(60):
		if cat_info["state"]=="walk" and float(cat_info["walk_blend"])>.3:break
		await tick(.15)
	check(cat_info["state"]=="walk","kucing aktif berjalan sebelum pause")
	m._pause_game()
	var frozen:=cat.global_position
	var frozen_stride:float=cat_info["stride"]
	await tick(.5)
	check(paused and cat.global_position==frozen and cat_info["stride"]==frozen_stride,"pause membekukan posisi dan langkah")
	m._resume_game()
	d.set_time(1260)
	var night_distance:float=cat_info["walk_distance"]
	var night_sits:int=cat_info["sits"]
	var night_safe:=true
	for i in range(120):
		var before:=cat.global_position
		await tick(.12)
		if cat.global_position.distance_to(before)>float(cat_info["speed"])*.68*.15+.015:night_safe=false
		if cat_info["sits"]>night_sits and float(cat_info["sit_blend"])>.95 and float(cat_info["walk_distance"])>night_distance+.25:break
	check(night_safe and float(cat_info["walk_distance"])>night_distance+.25,"malam tetap berjalan pelan tanpa teleport")
	check(cat_info["sits"]>night_sits and float(cat_info["sit_blend"])>.95,"malam kembali duduk lebih lama")
	d.set_time(420)
	var morning:float=cat_info["walk_distance"]
	for i in range(80):
		await tick(.15)
		if float(cat_info["walk_distance"])>morning+.25:break
	check(float(cat_info["walk_distance"])>morning+.25,"pagi kembali jalan")
	check(m.citizens.size()==24 and animals.find_children("*","CollisionObject3D",true,false).is_empty(),"tetap figuran nonfisik, NPC lama tidak berubah")
	print("HASIL KUCING: ",checks-failures,"/",checks," lulus; ",failures," gagal")
	quit(failures)
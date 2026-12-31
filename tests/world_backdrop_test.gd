extends SceneTree
## Backdrop tidak ikut fisika, data NPC, rute, save atau jaringan jalan.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func _run():
	if OS.get_user_data_dir().contains("Game Investa - Petualangan Ilmu"):
		push_error("Jangan uji pada profil save pribadi")
		quit(1)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.5).timeout
	var main=current_scene
	main.save_manager.path="user://backdrop-test-"+str(Time.get_ticks_usec())+".json"
	var world=main.get_node("WorldExpansion")
	var border=world.get_node_or_null("WorldBackdrop")
	if border==null:quit(1);return
	check(world.road_rects.size()==132 and world.road_rects==main.map.road_rects,"132 ruas/simpang asli, tanpa jalan visual di daftar navigasi")
	check(main.map.building_rects.size()==118 and world.district_nodes.size()==8,"118 bangunan playable dan 9 distrik tetap")
	check(main.citizens.size()==24 and main.quest_npcs.size()==12 and main.side_npcs.size()==8,"seluruh warga misi dan hitungan quest tetap")
	check(border.find_children("*","CollisionObject3D",true,false).is_empty() and border.find_children("*","CollisionShape3D",true,false).is_empty(),"tidak ada collider backdrop")
	check(border.find_children("*","Light3D",true,false).is_empty(),"tidak ada lampu tambahan")
	var cast_free:=true
	for mesh in border.find_children("*","GeometryInstance3D",true,false):
		if mesh.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:cast_free=false
	check(cast_free,"semua visual backdrop tanpa bayangan dinamis")
	var batches:=border.find_children("*","MultiMeshInstance3D",true,false)
	var count:=0
	for item in batches:count+=item.multimesh.instance_count
	print("BACKDROP: ",border.tree_count," pohon, ",border.shrub_count," semak, ",border.hill_count," bukit, ",border.building_count," siluet gedung; ",batches.size()," batch, ",count," instance")
	check(batches.size()==border.batch_count and count==border.instance_count and batches.size()<100,"geometri berulang dibatch MultiMesh")
	check(border.tree_count>=280 and border.shrub_count>=300 and border.hill_count>=65 and border.building_count==20,"empat sisi hutan dan bukit, 20 siluet gedung")
	var forest_clear:=true
	for p in border.forest_positions:
		if border._hill_blocks(Vector2(p.x,p.z)):forest_clear=false
	check(forest_clear,"pohon tidak tertanam di lereng bukit")
	check(border.river_outline.size()==122 and border.river_center(-84)-border.river_half_width(-84)>126,"sungai di luar Permukiman Ceria")
	check(border.EXIT_ROAD.position.x>=121.4 and border.EXIT_ROAD.end.x>250,"jalan visual keluar di sisi timur")
	var old_count:=0
	var old_solid:=true
	for child in world.get_children():
		var label:=String(child.name)
		if child.get_meta("legacy_boundary_fence",false):
			old_count+=1
			old_solid=old_solid and not child.get_node("Mesh").visible and not child.find_children("*","CollisionShape3D",true,false)[0].disabled
	check(old_count>=80 and old_count==border.old_fence_visuals and old_solid,"visual pagar lama diganti, seluruh collider pagar tetap aktif")
	var bounds=main.get_node("Boundary")
	check(bounds.get_node("North").disabled and not bounds.get_node("South").disabled and not bounds.get_node("East").disabled and not bounds.get_node("West").disabled,"boundary asli dan bukaan sekolah tetap")
	var space=main.get_world_3d().direct_space_state
	for pair in [[Vector3(124,.9,0),Vector3(130,.9,0)],[Vector3(-124,.9,40),Vector3(-130,.9,40)],[Vector3(40,.9,124),Vector3(40,.9,130)],[Vector3(65,.9,-124),Vector3(65,.9,-130)]]:
		var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(pair[0],pair[1],1))
		check(not hit.is_empty(),"batas luar tetap menahan pemain "+str(pair[0]))
	var cars:Array[Node]=main.get_node("City/Traffic").get_children()
	for district in world.district_nodes.values():
		for child in district.get_children():
			if child is CharacterBody3D and child.get("route")!=null:cars.append(child)
	var safe:=cars.size()==11
	for car in cars:
		for point in car.route:
			var p:Vector3=car.get_parent().global_position+point
			if absf(p.x)>122 or absf(p.z)>122:safe=false
	check(safe,"11 kendaraan tetap berhenti sebelum batas visual")
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	main._start_city()
	await create_timer(.4).timeout
	var env:Environment=main.get_node("WorldEnvironment").environment
	main.daily.set_time(780)
	var day_color:=env.fog_light_color
	var day_density:=env.fog_density
	check(env.fog_enabled and env.fog_mode==Environment.FOG_MODE_DEPTH and env.fog_depth_begin>=100 and env.fog_depth_end>300 and day_density<.4,"kabut jarak jauh ringan")
	main.daily.set_time(1350)
	check(env.fog_light_color!=day_color and env.fog_density>day_density and env.fog_density<.5,"kabut mengikuti warna malam")
	main.daily.set_time(780)
	main.player.global_position=Vector3(-84,.05,120)
	await create_timer(.2).timeout
	main.map.minimap.queue_redraw()
	main.map.big.queue_redraw()
	await process_frame
	print("HASIL BATAS KOTA: ",failures," kegagalan")
	quit(failures)


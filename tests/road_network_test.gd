extends SceneTree
## Validasi geometris jaringan serta kendaraan menggunakan main.tscn.
var failures:=0
func _initialize():
	call_deferred("_run")
func check(value:bool,label:String):
	if value: print("PASS: ",label)
	else: failures+=1; push_error("FAIL: "+label)
func on_road(p:Vector2, roads:Array[Rect2])->bool:
	for r in roads:
		if r.grow(.001).has_point(p): return true
	return false
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.5).timeout
	var main=current_scene
	var world=main.get_node("WorldExpansion")
	var network=world.get_node("RoadNetwork")
	var roads:Array[Rect2]=network.road_rects
	var junctions:Array[Rect2]=network.junction_rects
	check(roads.size()==132 and junctions.size()==48,"84 ruas serta 48 simpang/grid (plaza tidak dilalui mobil)")
	var no_overlap:=true
	for i in range(roads.size()):
		for j in range(i+1,roads.size()):
			if roads[i].intersection(roads[j]).get_area()>.001: no_overlap=false
	check(no_overlap,"tidak ada permukaan jalan bertumpuk")
	var markings_clear:=true
	for r in network.markings:
		for j in junctions:
			if r.intersection(j).get_area()>.001: markings_clear=false
	check(markings_clear,"marka dan zebra tidak melintasi kotak simpang")
	check(network.crossings.size()==168,"168 zebra di kedua ujung ruas")
	check(not on_road(Vector2.ZERO,roads),"plaza pusat bebas jalan kendaraan")
	var map=main.get_node("MapManager")
	check(map.road_rects==roads and world.road_rects==roads,"peta dan minimap memakai geometri jalan yang sama")
	var clear_buildings:=true
	for b in map.building_rects:
		for r in roads:
			if b.intersection(r).get_area()>.001: clear_buildings=false
	check(clear_buildings,"tidak ada footprint gedung bertumpuk dengan jalan")
	var vehicles:Array[Node]=main.get_node("City/Traffic").get_children()
	for d in world.district_nodes.values():
		for node in d.get_children():
			if node is CharacterBody3D and node.get("route")!=null: vehicles.append(node)
	check(vehicles.size()==11,"11 kendaraan terdaftar")
	var routes_clear:=true
	for car in vehicles:
		var route:PackedVector3Array=car.route
		var offset:Vector3=car.get_parent().global_position
		for i in range(route.size()):
			var a:=route[i]+offset
			var b:=route[(i+1)%route.size()]+offset
			for j in range(ceil(a.distance_to(b))+1):
				var p:=a.lerp(b,float(j)/maxf(1,ceil(a.distance_to(b))))
				if not on_road(Vector2(p.x,p.z),roads): routes_clear=false
	check(routes_clear,"seluruh lintasan 11 kendaraan berada di ruas/junction")
	var starts:Array[Vector3]=[]
	for car in vehicles: starts.append(car.global_position)
	await create_timer(1.2).timeout
	var moving:=0
	for i in range(vehicles.size()):
		if starts[i].distance_to(vehicles[i].global_position)>1: moving+=1
	check(moving==11,"semua mobil benar-benar berjalan pada jaringan jalan")
	check(network.get_child_count()==5,"permukaan jalan dibatch menjadi 5 material")
	print("HASIL TATA JALAN: ",failures," kegagalan")
	quit(failures)

extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.6).timeout
	var main=current_scene
	var ctrl=main.traffic_control
	var road=main.get_node("WorldExpansion/RoadNetwork")
	var sign_ok:=true
	for pole in ctrl.get_children():
		if not pole is Node3D:continue
		var pos:Vector2=Vector2(pole.global_position.x,pole.global_position.z)
		var nearby:=false
		var in_road:=false
		for r in road.road_rects:
			if r.grow(2.2).has_point(pos):nearby=true
			if r.grow(.10).has_point(pos):in_road=true
		if not nearby or in_road:sign_ok=false;print("BAD SIGN ",pole.name," ",pos)
	check(sign_ok,"seluruh tiang rambu di tepi trotoar, tidak di lajur kendaraan")
	var vehicles:=get_nodes_in_group("traffic_vehicles")
	var total:Array[float]=[]
	var prev:Array[Vector3]=[]
	var reasons:Dictionary={}
	for car in vehicles:
		total.append(0);prev.append(car.global_position)
	Engine.time_scale=4.0
	var road_ok:=true
	for tick in range(80):
		await create_timer(1.0).timeout
		for i in range(vehicles.size()):
			var car=vehicles[i]
			var p:Vector3=car.global_position
			total[i]+=p.distance_to(prev[i])
			prev[i]=p
			reasons[car.stop_reason]=reasons.get(car.stop_reason,0)+1
			var on_road:=false
			for r in road.road_rects:
				if r.grow(.18).has_point(Vector2(p.x,p.z)):on_road=true;break
			if not on_road:road_ok=false
	Engine.time_scale=1
	var all_move:=true
	for i in range(vehicles.size()):
		print("CAR ",i," distance ",roundi(total[i])," state ",vehicles[i].stop_reason)
		if total[i]<25:all_move=false
	print("TRAFFIC STATES ",reasons)
	check(all_move,"seluruh 11 mobil tetap bergerak sepanjang simulasi 80 detik")
	check(road_ok,"kendaraan tetap di jaringan jalan")
	check(reasons.has("MERAH") and reasons.has("STOP") and reasons.has("JALAN"),"fase merah, STOP, dan berjalan benar-benar terjadi dalam permainan")
	print("HASIL SIMULASI: ",failures," kegagalan")
	quit(failures)

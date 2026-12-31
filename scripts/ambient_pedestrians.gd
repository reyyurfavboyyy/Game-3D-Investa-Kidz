extends Node3D
## Figuran murni: hanya Visual dari scene warga, tanpa NPC.gd/collider/dialog/save.
## Dua orang per lingkar trotoar tetap. Pemeriksaan clearance hanya saat dibuat.
const NPC_SCENE=preload("res://scenes/npc.tscn")
const RoadNetwork=preload("res://scripts/road_network.gd")
const ZONES:=[Vector2(0,23),Vector2(-84,0),Vector2(-84,84)]
const SHIRTS:=[Color("#6daab6"),Color("#d39b72"),Color("#9b91c7"),Color("#78a66b"),Color("#d47883"),Color("#7795c8")]
const HAIRS:=[Color("#3c3029"),Color("#2c2529"),Color("#634936"),Color("#373131"),Color("#573b28"),Color("#4c3b36")]
const WALK_HEIGHT:=.045
const STEP_SAMPLE:=.4
const LANE_OFFSET:=.45
const MIN_LENGTH:=10.0
var main:Node
var schedule:Node
var routes:Array[PackedVector3Array]=[]
var route_data:Array[Dictionary]=[]
var walkers:Array[Dictionary]=[]
var exclusions:Array[Vector2]=[]
var activity_exclusions:Array[Vector2]=[]
var door_exclusions:Array[Vector2]=[]
var probe:PhysicsShapeQueryParameters3D
var ready_to_walk:=false

func configure(game:Node,owner_schedule:Node) -> void:
	main=game
	schedule=owner_schedule
	process_mode=Node.PROCESS_MODE_PAUSABLE
	# Bentuk probanya sedikit lebih lebar dari badan figuran; lantai tidak dihitung.
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.52
	capsule.height=1.65
	probe=PhysicsShapeQueryParameters3D.new()
	probe.shape=capsule
	probe.collision_mask=1
	probe.collide_with_areas=false
	for npc in main.citizens:
		exclusions.append(Vector2(npc.city_day_anchor.x,npc.city_day_anchor.z))
	# Hindari titik singgah misi dan pintu rumah NPC yang sudah dihitung jadwal.
	for record in schedule.life.records.values():
		for slot in record["slots"]:activity_exclusions.append(Vector2(slot))
	for home in schedule.homes:
		var door:Vector3=home["door"]
		door_exclusions.append(Vector2(door.x,door.z))
	_create_routes()
	for i in range(routes.size()):
		for member in range(2):_create_walker(i,member)
	ready_to_walk=true
	hide()

func _point_safe(p:Vector2) -> bool:
	# Hindari pusat interaksi para warga, pintu rumah pemain dan collider dunia.
	var home:Vector3=main.daily.home_entrance
	if p.distance_to(Vector2(home.x,home.z))<4.0:return false
	for q in exclusions:
		if p.distance_to(q)<3.2:return false
	for slot in activity_exclusions:
		if p.distance_to(slot)<2.0:return false
	for door in door_exclusions:
		if p.distance_to(door)<2.5:return false
	var grid:AStarGrid2D=schedule.grid
	var cell:=Vector2i(roundi(p.x),roundi(p.y))
	if not grid.region.has_point(cell) or grid.is_point_solid(cell) or grid.get_point_weight_scale(cell)>1.2:return false
	# Jalan visuil pada .075, lantai solid pada 0; kaki probe mulai .13.
	probe.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.96,p.y))
	return get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()

func _at(candidate:Dictionary,along:float,lane:float) -> Vector2:
	var across:float=candidate["across"]+lane
	return Vector2(along,across) if candidate["horizontal"] else Vector2(across,along)

func _corridor_safe(candidate:Dictionary,along:float) -> bool:
	# Kedua lajur dan jalur putar di tengah harus bebas secara fisik.
	for lane in [-LANE_OFFSET,0.0,LANE_OFFSET]:
		if not _point_safe(_at(candidate,along,lane)):return false
	return true

func _route_for(candidate:Dictionary) -> PackedVector3Array:
	var best_start:=0.0
	var best_length:=0.0
	var run_start:=INF
	var a:float=candidate["a"]
	var b:float=candidate["b"]
	var samples:=floori((b-a)/STEP_SAMPLE)
	for i in range(samples+1):
		var along:=a+float(i)*STEP_SAMPLE
		if _corridor_safe(candidate,along):
			if not is_finite(run_start):run_start=along
			if along-run_start>best_length:
				best_length=along-run_start
				best_start=run_start
		else:run_start=INF
	if best_length<MIN_LENGTH:return PackedVector3Array()
	var end:=best_start+best_length
	var points:=PackedVector3Array()
	for item in [[best_start,-LANE_OFFSET],[end,-LANE_OFFSET],[end,LANE_OFFSET],[best_start,LANE_OFFSET]]:
		var p:=_at(candidate,float(item[0]),float(item[1]))
		points.append(Vector3(p.x,WALK_HEIGHT,p.y))
	return points

func _create_routes() -> void:
	var network:Node=main.get_node("WorldExpansion/RoadNetwork")
	var candidates:Array[Dictionary]=[]
	for horizontal in [true,false]:
		for axis in RoadNetwork.AXES:
			var w:float=network.width(axis)
			for i in range(RoadNetwork.AXES.size()-1):
				var first:float=RoadNetwork.AXES[i]
				var last:float=RoadNetwork.AXES[i+1]
				# Formula persis dengan RoadNetwork._segment; sisakan pintu zebra.
				var a:float=first+network.width(first)/2.0+RoadNetwork.WALK+1.0
				var b:float=last-network.width(last)/2.0-RoadNetwork.WALK-1.0
				if axis==0.0 and first==0.0:a=11.5
				if axis==0.0 and last==0.0:b=-11.5
				for side in [-1.0,1.0]:
					var across:float=axis+side*(w/2.0+RoadNetwork.WALK/2.0)
					var middle:=Vector2((a+b)*.5,across) if horizontal else Vector2(across,(a+b)*.5)
					candidates.append({"horizontal":horizontal,"axis":axis,"side":side,"a":a,"b":b,"across":across,"center":middle})
	for zone in ZONES:
		candidates.sort_custom(func(a,b):return a["center"].distance_squared_to(zone)<b["center"].distance_squared_to(zone))
		for c in candidates:
			var separated:=true
			for data in route_data:
				if c["center"].distance_to(data["center"])<25.0:separated=false;break
			if not separated:continue
			if c["center"].distance_to(zone)>38.0:break
			var points:=_route_for(c)
			if points.is_empty():continue
			routes.append(points)
			route_data.append(c.duplicate())
			break

func _material(color:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.85
	return m

func _create_walker(route_index:int,member:int) -> void:
	# Instansiasi tidak pernah masuk scene tree; NPC._ready maupun grupnya tidak aktif.
	var source:=NPC_SCENE.instantiate()
	var visual:=source.get_node("Visual") as Node3D
	source.remove_child(visual)
	# Hapus owner lama agar tidak mereferensikan NPC yang dibuang.
	for item in visual.find_children("*","",true,false):item.owner=null
	visual.owner=null
	source.free()
	var root:=Node3D.new()
	root.name="PejalanAmbient_%02d"%(walkers.size()+1)
	add_child(root)
	root.add_child(visual)
	var index:=walkers.size()
	var shirt:=_material(SHIRTS[index%SHIRTS.size()])
	var hair:=_material(HAIRS[index%HAIRS.size()])
	var trousers:=_material([Color("#40516c"),Color("#67564e"),Color("#465b51")][index%3])
	for part in ["Torso","ArmL","ArmR"]:visual.get_node(part).material_override=shirt
	visual.get_node("Hair").material_override=hair
	for part in ["LegL","LegR"]:visual.get_node(part).material_override=trousers
	visual.scale=Vector3.ONE*[.90,.97,1.0,.94,.92,.98][index%6]
	var arms:Array[Node3D]=[]
	var legs:Array[Node3D]=[]
	var shoes:Array[MeshInstance3D]=[]
	for side in ["L","R"]:
		var arm:Node3D=visual.get_node("Arm"+side)
		var shoulder:=Node3D.new()
		visual.add_child(shoulder)
		shoulder.position=arm.position+Vector3(0,.22,0)
		arm.reparent(shoulder,true)
		arms.append(shoulder)
		var leg:Node3D=visual.get_node("Leg"+side)
		var shoe:MeshInstance3D=visual.get_node("Shoe"+side)
		var hip:=Node3D.new()
		visual.add_child(hip)
		hip.position=leg.position+Vector3(0,.24,0)
		leg.reparent(hip,true)
		shoe.reparent(hip,true)
		legs.append(hip)
		shoes.append(shoe)
	for item in visual.find_children("*","MeshInstance3D",true,false):
		item.visibility_range_end=58.0
		# Bayangan dari matahari tidak diperlukan untuk figuran kecil di kejauhan.
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_instance_valid(main.visual_style):main.visual_style.apply_actor(visual)
	var points:=routes[route_index]
	var start_index:=member*2
	var target_index:=(start_index+1)%points.size()
	var direction:Vector3=(points[target_index]-points[start_index]).normalized()
	root.global_position=points[start_index].lerp(points[target_index],.16)
	root.rotation.y=atan2(-direction.x,-direction.z)
	# Kecepatan sama dalam satu lingkar agar dua orang tidak saling menyusul.
	walkers.append({"node":root,"visual":visual,"arms":arms,"legs":legs,"shoes":shoes,"route_index":route_index,"target":target_index,"speed":[1.02,1.19,1.10][route_index],"breath":TAU*float(posmod((index+1)*619,997))/997.0,"phase":float(index)*1.37,"walk_distance":0.0})

func _process(delta:float) -> void:
	if not ready_to_walk or not is_instance_valid(main):return
	# Seluruh proses ikut dibekukan oleh SceneTree.paused. Saat menu/rumah/sekolah,
	# figuran tak terlihat; pukul malam memakai aturan curfew asli DayCycle.
	visible=main.daily.active and not main.ui.home.visible and not main.school_active and not main.daily.home_active and not main.daily.quests_closed()
	if not visible:return
	for info in walkers:
		var root:Node3D=info["node"]
		var points:=routes[int(info["route_index"])]
		var target:int=info["target"]
		var direction:Vector3=points[target]-root.global_position
		if direction.length()<.015:
			target=(target+1)%points.size()
			info["target"]=target
			direction=points[target]-root.global_position
		var step:=direction.normalized()
		var yaw:=atan2(-step.x,-step.z)
		root.rotation.y=rotate_toward(root.rotation.y,yaw,9.0*delta)
		var moving:=absf(angle_difference(root.rotation.y,yaw))<.08
		if moving:
			root.rotation.y=yaw
			var distance:=minf(direction.length(),float(info["speed"])*delta)
			root.global_position+=step*distance
			info["walk_distance"]=float(info["walk_distance"])+distance
			info["phase"]=float(info["phase"])+distance*7.2
		info["breath"]=float(info["breath"])+delta*(1.55+.09*int(info["route_index"]))
		var breath:=sin(float(info["breath"]))
		var wave:=sin(float(info["phase"])) if moving else 0.0
		var blend:=1.0-exp(-11.0*delta)
		for i in range(2):
			var sign_value:=1.0 if i==0 else -1.0
			var arm:Node3D=info["arms"][i]
			var leg:Node3D=info["legs"][i]
			arm.rotation.x=lerpf(arm.rotation.x,.07+.025*breath-wave*.43*sign_value,blend)
			leg.rotation.x=lerpf(leg.rotation.x,wave*.42*sign_value,blend)
		var visual:Node3D=info["visual"]
		var torso:Node3D=visual.get_node("Torso")
		torso.scale.y=1.0+.009*breath
		torso.rotation.y=lerp_angle(torso.rotation.y,-.065*wave+.012*breath,blend)
		# Jaga telapak terendah tepat pada permukaan trotoar (.075) sepanjang ayunan.
		var bottom:=INF
		for shoe in info["shoes"]:
			bottom=minf(bottom,(shoe.global_transform*shoe.get_aabb()).position.y)
		if is_finite(bottom):visual.position.y+=.075-bottom
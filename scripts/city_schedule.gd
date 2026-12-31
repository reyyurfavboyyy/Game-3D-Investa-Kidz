extends Node
## Jadwal pulang warga, memakai rumah yang berbeda dan jalur bebas collider statis.
const CityLife=preload("res://scripts/city_life.gd")
var life:Node3D
var main:Node
var grid:AStarGrid2D
var homes:Array[Dictionary]=[]
var assigned:Dictionary={}
var returning:=false
var retry_clock:=0.0
var shape_cache:Dictionary={}
const REGION:=Rect2i(-124,-124,249,249)

func configure(game:Node) -> void:
	main=game
	life=CityLife.new()
	life.name="CityLife"
	add_child(life)
	life.configure(self)
	set_process(false)

func _cells(rect:Rect2) -> Rect2i:
	var a:=Vector2i(ceili(rect.position.x),ceili(rect.position.y))
	var b:=Vector2i(floori(rect.end.x),floori(rect.end.y))
	return Rect2i(a,Vector2i(maxi(0,b.x-a.x+1),maxi(0,b.y-a.y+1))).intersection(REGION)

func _paint(rect:Rect2,weight:float,solid:bool=false) -> void:
	var cells:=_cells(rect)
	for x in range(cells.position.x,cells.end.x):
		for z in range(cells.position.y,cells.end.y):
			var cell:=Vector2i(x,z)
			if solid:grid.set_point_solid(cell,true)
			else:grid.set_point_weight_scale(cell,weight)

func _build_grid() -> void:
	grid=AStarGrid2D.new()
	grid.region=REGION
	grid.cell_size=Vector2.ONE
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var network:Node=main.get_node("WorldExpansion/RoadNetwork")
	# Utamakan trotoar dan zebra cross; badan jalan tetap mahal untuk rute lintas.
	for rect in network.road_rects:_paint(rect,9.0)
	for rect in network.crossings:_paint(rect.grow(.70),1.10)
	for root in [main.get_node("WorldExpansion"),main.get_node("City"),main.get_node("TrafficControl"),main.get_node("DayCycle/StreetLighting")]:
		for item in root.find_children("*","CollisionShape3D",true,false):
			var c:=item as CollisionShape3D
			var body:=c.get_parent() as StaticBody3D
			if body==null or c.disabled or c.shape==null or not (body.collision_layer&1):continue
			var box:AABB
			var owner_node:=body.get_parent()
			if owner_node is Node3D and owner_node.has_meta("local_bounds"):
				box=owner_node.global_transform*owner_node.get_meta("local_bounds")
			else:
				var key:=c.shape.get_instance_id()
				if not shape_cache.has(key):
					var mesh:=c.shape.get_debug_mesh()
					if mesh==null:continue
					shape_cache[key]=mesh.get_aabb()
				box=c.global_transform*shape_cache[key]
			# Permukaan rendah seperti jalan atau pijakan bukan tembok.
			if box.end.y<.19 or box.position.y>1.70:continue
			_paint(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).grow(.60),1.0,true)
	var world:Node=main.get_node("WorldExpansion")
	for district_name in world.district_nodes:
		var district:Node3D=world.district_nodes[district_name]
		for building in district.get_children():
			if not building is Node3D or not str(building.name).begins_with("Gedung_"):continue
			if district_name!="Permukiman Ceria" and building.get_meta("building_purpose","")!="RUMAH":continue
			for asset in building.get_children():
				if not str(asset.get_meta("kenney_asset","")).begins_with("building"):continue
				var b:AABB=asset.get_meta("local_bounds")
				var door:Vector3=building.to_global(Vector3(b.get_center().x,.025,b.position.z-1.12))
				if door.distance_to(main.daily.home_entrance)<3.0:continue
				var cell:=_nearest(door,4)
				if cell==Vector2i(999,999):continue
				homes.append({"key":str(building.get_path()),"cell":cell,"door":Vector3(cell.x,.025,cell.y)})
				break

func _nearest(p:Vector3,radius:int=6) -> Vector2i:
	var center:=Vector2i(roundi(p.x),roundi(p.z))
	var best:=Vector2i(999,999)
	var dist:=INF
	for x in range(center.x-radius,center.x+radius+1):
		for z in range(center.y-radius,center.y+radius+1):
			var cell:=Vector2i(x,z)
			if not REGION.has_point(cell) or grid.is_point_solid(cell):continue
			var d:=Vector2(p.x-x,p.z-z).length_squared()
			if d<dist:dist=d;best=cell
	return best

func _nearest_start(npc:Node3D,avoid:Vector2i,dynamic:bool=false) -> Vector2i:
	var p:=npc.global_position
	# Titik grid awal harus dapat dicapai, bukan titik terdekat di balik tiang/tembok.
	var center:=Vector2i(roundi(p.x),roundi(p.z))
	var candidates:Array[Vector2i]=[]
	for x in range(center.x-4,center.x+5):
		for z in range(center.y-4,center.y+5):
			var cell:=Vector2i(x,z)
			if REGION.has_point(cell) and cell!=avoid and not grid.is_point_solid(cell):candidates.append(cell)
	candidates.sort_custom(func(a,b):return Vector2(p.x-a.x,p.z-a.y).length_squared()<Vector2(p.x-b.x,p.z-b.y).length_squared())
	var probe:=CapsuleShape3D.new()
	probe.radius=.38
	probe.height=1.45
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=probe
	query.collision_mask=15 if dynamic else 1
	query.exclude=[npc.get_rid()]
	query.transform=Transform3D(Basis.IDENTITY,Vector3(p.x,.79,p.z))
	var space:PhysicsDirectSpaceState3D=main.get_world_3d().direct_space_state
	for cell in candidates:
		query.motion=Vector3(cell.x-p.x,0,cell.y-p.z)
		if query.motion.length()<.15:return cell
		var motion:=space.cast_motion(query)
		if not motion.is_empty() and motion[0]>.98:return cell
	return _nearest(p)

func _route(npc:Node3D,target:Vector2i,avoid:Vector2i=Vector2i(999,999),dynamic:bool=false) -> PackedVector3Array:
	# Mobil yang berhenti atau pejalan kaki lain harus dikelilingi, bukan ditembus.
	var temporary:Array[Vector2i]=[]
	if dynamic:
		var nearby:Array[Node]=get_tree().get_nodes_in_group("traffic_vehicles")
		nearby.append_array(main.citizens)
		nearby.append(main.player)
		for other in nearby:
			if other==npc or not is_instance_valid(other) or not other is CharacterBody3D or other.collision_layer==0:continue
			if other.global_position.distance_to(npc.global_position)>6.0:continue
			var shape:CollisionShape3D=other.get_node_or_null("SolidCollision")
			if shape==null:shape=other.get_node_or_null("CollisionShape3D")
			if shape==null or shape.shape==null:continue
			var box:AABB=shape.global_transform*shape.shape.get_debug_mesh().get_aabb()
			var cells:=_cells(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).grow(.65))
			for x in range(cells.position.x,cells.end.x):
				for z in range(cells.position.y,cells.end.y):
					var cell:=Vector2i(x,z)
					if cell!=target and not grid.is_point_solid(cell):
						grid.set_point_solid(cell,true)
						temporary.append(cell)
	if REGION.has_point(avoid) and avoid!=target and not grid.is_point_solid(avoid):
		grid.set_point_solid(avoid,true)
		temporary.append(avoid)
	var start_cell:=_nearest_start(npc,avoid,dynamic)
	var path:Array[Vector2i]=[]
	if start_cell!=Vector2i(999,999):path=grid.get_id_path(start_cell,target)
	for cell in temporary:grid.set_point_solid(cell,false)
	var result:=PackedVector3Array()
	for cell in path:result.append(Vector3(cell.x,.025,cell.y))
	return result

func start(already_home:bool=false) -> void:
	if grid==null:_build_grid()
	assigned.clear()
	var used:Dictionary={}
	returning=true
	# Pilih rumah terdekat dengan rute yang dapat dilalui, tanpa memakai rumah pemain dua kali.
	for npc in main.citizens:
		var choices:=homes.duplicate()
		choices.sort_custom(func(a,b):return npc.city_day_anchor.distance_squared_to(a["door"])<npc.city_day_anchor.distance_squared_to(b["door"]))
		for home in choices:
			if used.has(home["key"]):continue
			var path:=_route(npc,home["cell"])
			if path.is_empty():continue
			assigned[npc]=home
			used[home["key"]]=true
			npc.begin_city_return(path,home["door"])
			if already_home:npc.enter_city_home()
			break
		# Jika belum ada jalur aman, jangan teleport atau beri misi saat jam tutup.
		if not assigned.has(npc):npc.begin_city_return(PackedVector3Array(),npc.global_position)
	set_process(not already_home)

func reopen() -> void:
	returning=false
	set_process(false)
	for npc in main.citizens:
		npc.reset_city_schedule()
		if is_instance_valid(life):life.reset_npc(npc)
	assigned.clear()

func _process(delta:float) -> void:
	if not returning:return
	retry_clock+=delta
	if retry_clock<.6:return
	retry_clock=0
	var walking:=false
	for npc in main.citizens:
		if npc.city_home_state!=1:continue
		walking=true
		if npc.city_blocked<2.0 or not assigned.has(npc):continue
		var home:Dictionary=assigned[npc]
		var avoid:=Vector2i(999,999)
		if npc.city_route_index<npc.city_route.size():
			var point:Vector3=npc.city_route[npc.city_route_index]
			avoid=Vector2i(roundi(point.x),roundi(point.z))
		var path:=_route(npc,home["cell"],avoid,true)
		if path.is_empty():path=_route(npc,home["cell"])
		if not path.is_empty():npc.begin_city_return(path,home["door"])
	if not walking:set_process(false)

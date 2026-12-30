extends Node3D
## Figuran kucing: visual saja, tanpa collider, grup NPC, interaksi atau save.
## Semua mesh dibagi antarkucing; berjalan, duduk dan idle mengikuti proses pausable kota.
const DISTRICTS := ["Bukit Hijau", "Taman Raya", "Permukiman Ceria"]
const COATS := [Color("#d58d4f"), Color("#899ba0"), Color("#5a5554")]
const PATCHES := [Color("#f5d8a5"), Color("#f3e8d7"), Color("#f0e8d8")]
const VIEW_RANGE_SQUARED := 3025.0 # 55 m; detail kecil tidak perlu dianimasikan dari jauh.
var main:Node
var schedule:Node
var cats:Array[Dictionary]=[]
var materials:Dictionary={}
var round_mesh:SphereMesh
var cone_mesh:CylinderMesh
var tube_mesh:CylinderMesh
var shadow_material:StandardMaterial3D
var elapsed:=0.0

func configure(game:Node, owner_schedule:Node) -> void:
	main=game
	schedule=owner_schedule
	process_mode=Node.PROCESS_MODE_PAUSABLE
	round_mesh=SphereMesh.new()
	round_mesh.radius=.5
	round_mesh.height=1.0
	round_mesh.radial_segments=10
	round_mesh.rings=5
	cone_mesh=CylinderMesh.new()
	cone_mesh.top_radius=0.0
	cone_mesh.bottom_radius=.5
	cone_mesh.height=1.0
	cone_mesh.radial_segments=3
	cone_mesh.rings=0
	tube_mesh=CylinderMesh.new()
	tube_mesh.top_radius=.5
	tube_mesh.bottom_radius=.5
	tube_mesh.height=1.0
	tube_mesh.radial_segments=6
	tube_mesh.rings=0
	# Bayang kontak statis agar kaki terlihat menapak, bukan lampu atau shadow GPU.
	shadow_material=StandardMaterial3D.new()
	shadow_material.albedo_color=Color(0.10,0.13,0.10,.27)
	shadow_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Cari hanya di samping bangku yang telah dibangun, bukan di teras/pintu.
	var world:Node=main.get_node("WorldExpansion")
	var probe:=SphereShape3D.new()
	probe.radius=.76
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=probe
	query.collision_mask=1
	for i in range(DISTRICTS.size()):
		var district:Node3D=world.district_nodes.get(DISTRICTS[i])
		if not is_instance_valid(district):continue
		var slot:=_near_bench(district,query)
		if not is_finite(slot.x):continue
		var route:=_make_route(slot,district,query,i)
		_make_cat(slot,i,route)
	hide()

func _near_bench(district:Node3D,query:PhysicsShapeQueryParameters3D) -> Vector3:
	var offsets:=[Vector2(2.1,.55),Vector2(-2.1,.55),Vector2(2.1,-.65),Vector2(-2.1,-.65),Vector2(2.8,1.3),Vector2(-2.8,1.3),Vector2(0,2.0),Vector2(0,-2.0),Vector2(3.3,0),Vector2(-3.3,0)]
	for bench in district.get_children():
		if not bench is Node3D or bench.get_node_or_null("Dudukan")==null or bench.get_node_or_null("Sandaran")==null:continue
		for offset in offsets:
			var point:Vector3=bench.to_global(Vector3(offset.x,0,offset.y))
			# Rumput taman berupa mesh dekoratif setebal .024, tanpa collider.
			point.y=.03 if district.get_node_or_null("Taman")!=null else .005
			if _safe_at(point,query):return point
	return Vector3(INF,0,INF)

func _safe_at(point:Vector3,query:PhysicsShapeQueryParameters3D) -> bool:
	var p:=Vector2(point.x,point.z)
	for rect in main.map.road_rects:
		if rect.grow(2.9).has_point(p):return false
	if p.distance_to(Vector2(main.daily.home_entrance.x,main.daily.home_entrance.z))<3.5:return false
	for home in schedule.homes:
		var door:Vector3=home["door"]
		if p.distance_to(Vector2(door.x,door.z))<3.0:return false
	# Gunakan grid yang sudah disiapkan CitySchedule; tidak membuat rute baru.
	var grid:AStarGrid2D=schedule.grid
	for offset in [Vector2.ZERO,Vector2(.65,0),Vector2(-.65,0),Vector2(0,.65),Vector2(0,-.65)]:
		var cell:=Vector2i(roundi(p.x+offset.x),roundi(p.y+offset.y))
		if not grid.region.has_point(cell) or grid.is_point_solid(cell) or grid.get_point_weight_scale(cell)>1.2:return false
	for npc in main.citizens:
		var anchor:Vector3=npc.city_day_anchor
		if p.distance_to(Vector2(anchor.x,anchor.z))<2.6:return false
		var record:Dictionary=schedule.life.records.get(npc,{})
		for cell in record.get("slots",[]):
			if p.distance_to(Vector2(cell))<1.25:return false
	# Pemeriksaan satu kali terhadap tembok, pagar, pohon, bangku dan kios aktual.
	query.transform=Transform3D(Basis.IDENTITY,Vector3(point.x,point.y+.80,point.z))
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

## Pilih rute sekali ketika kota dibangun; tidak ada query/pathfinding tiap frame.
func _segment_safe(a:Vector3,b:Vector3,query:PhysicsShapeQueryParameters3D,grass:Rect2) -> bool:
	var samples:=maxi(1,ceili(a.distance_to(b)/.20))
	for step in range(samples+1):
		var point:=a.lerp(b,float(step)/float(samples))
		if grass.has_area() and not grass.has_point(Vector2(point.x,point.z)):return false
		if not _safe_at(point,query):return false
	return true

func _make_route(at:Vector3,district:Node3D,query:PhysicsShapeQueryParameters3D,index:int) -> PackedVector3Array:
	var grass:=Rect2()
	var surface:=district.get_node_or_null("Taman/Mesh") as MeshInstance3D
	if is_instance_valid(surface):
		var bounds:AABB=surface.global_transform*surface.get_aabb()
		grass=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(-.70)
	var route:=PackedVector3Array([at])
	# Pilih dua tujuan pendek yang terpisah dan memiliki jalur balik aman.
	for radius in [2.0,1.6,1.15]:
		for step in range(12):
			var angle:=float(step+index*3)*TAU/12.0
			var target:=at+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if route.size()>1 and route[1].distance_to(target)<1.05:continue
			if not _segment_safe(route[-1],target,query,grass):continue
			if not _segment_safe(target,at,query,grass):continue
			route.append(target)
			if route.size()==3:return route
	return route

func _material(color:Color) -> StandardMaterial3D:
	if not materials.has(color):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.roughness=.9
		materials[color]=mat
	return materials[color]

func _piece(parent:Node3D,mesh:Mesh,at:Vector3,size:Vector3,color:Color) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=_material(color)
	part.position=at
	part.scale=size
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=55.0
	parent.add_child(part)
	return part

func _tail_segment(parent:Node3D,a:Vector3,b:Vector3,diameter:float,color:Color) -> void:
	var segment:=_piece(parent,tube_mesh,(a+b)*.5,Vector3(diameter,a.distance_to(b),diameter),color)
	segment.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _make_cat(at:Vector3,i:int,route:PackedVector3Array) -> void:
	var cat:=Node3D.new()
	cat.name="KucingAmbient%d"%(i+1)
	add_child(cat)
	cat.global_position=at
	cat.rotation.y=[-.6,2.45,1.2][i]
	var coat:Color=COATS[i]
	var patch:Color=PATCHES[i]
	var contact:=MeshInstance3D.new()
	contact.mesh=round_mesh
	contact.material_override=shadow_material
	contact.position=Vector3(0,.006,0)
	contact.scale=Vector3(.40,.004,.74)
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.visibility_range_end=55.0
	cat.add_child(contact)
	# Kepala menghadap -Z. Kaki tidak terpengaruh animasi napas.
	var belly:=Node3D.new()
	cat.add_child(belly)
	belly.position=Vector3(0,.25,.03)
	_piece(belly,round_mesh,Vector3.ZERO,Vector3(.31,.36,.65),coat)
	_piece(belly,round_mesh,Vector3(0,-.025,-.24),Vector3(.23,.25,.18),patch)
	var legs:Array[Dictionary]=[]
	for side in [-1.0,1.0]:
		for z in [-.18,.22]:
			var limb:=Node3D.new()
			cat.add_child(limb)
			limb.position=Vector3(side*.105,.19,z)
			_piece(limb,round_mesh,Vector3(0,-.085,0),Vector3(.095,.21,.10),coat)
			var paw:=_piece(limb,round_mesh,Vector3(0,-.152,-.025),Vector3(.105,.076,.14),patch)
			legs.append({"pivot":limb,"paw":paw,"rear":z>0.0})
	var head:=Node3D.new()
	cat.add_child(head)
	head.position=Vector3(0,.34,-.30)
	_piece(head,round_mesh,Vector3.ZERO,Vector3(.32,.30,.30),coat)
	for side in [-1.0,1.0]:
		var ear:=_piece(head,cone_mesh,Vector3(side*.105,.145,.015),Vector3(.16,.22,.15),coat)
		ear.rotation.z=-side*.30
		var inner:=_piece(head,cone_mesh,Vector3(side*.112,.137,-.035),Vector3(.085,.13,.035),Color("#da9a90"))
		inner.rotation.z=-side*.30
		_piece(head,round_mesh,Vector3(side*.082,.025,-.137),Vector3(.037,.051,.026),Color("#414438"))
		_piece(head,round_mesh,Vector3(side*.043,-.047,-.139),Vector3(.101,.085,.072),patch)
	_piece(head,round_mesh,Vector3(0,-.024,-.179),Vector3(.039,.027,.022),Color("#b77d77"))
	var tail:=Node3D.new()
	cat.add_child(tail)
	tail.position=Vector3(0,.27,.31)
	var a:=Vector3.ZERO
	var b:=Vector3(0,.10,.16)
	var c:=Vector3(.035,.25,.26)
	var d:=Vector3(.08,.40,.24)
	_tail_segment(tail,a,b,.072,coat)
	_tail_segment(tail,b,c,.061,coat)
	_tail_segment(tail,c,d,.049,patch)
	_piece(tail,round_mesh,d,Vector3.ONE*.054,patch)
	cats.append({"node":cat,"head":head,"tail":tail,"breath":belly,"location":at,"district":DISTRICTS[i],"phase":float(i)*2.13,"legs":legs,"route":route,"target":1,"state":"sit","wait":1.5+float(i)*.95,"sit_blend":1.0,"stride":float(i),"walk_distance":0.0,"sits":0,"walk_blend":0.0,"speed":[.68,.61,.73][i]})

func _process(delta:float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(main.daily):return
	var city_active:bool=main.daily.active and not main.school_active and not main.daily.home_active and not main.ui.home.visible
	visible=city_active
	if not city_active:return
	elapsed+=delta
	var resting:bool=main.daily.phase_name()=="MALAM"
	var observer:Vector3=main.player.global_position
	for info in cats:
		var cat:Node3D=info["node"]
		cat.visible=cat.global_position.distance_squared_to(observer)<VIEW_RANGE_SQUARED
		if not cat.visible:continue
		_update_cat(info,delta,resting,observer)

func _update_cat(info:Dictionary,delta:float,resting:bool,observer:Vector3) -> void:
	var cat:Node3D=info["node"]
	var route:PackedVector3Array=info["route"]
	var moving:=false
	# Jika rute tidak tersedia, kucing aman beristirahat. Malam tetap boleh berjalan pelan.
	if route.size()<2:
		info["state"]="sit"
		info["wait"]=2.5
	elif info["state"]=="sit":
		info["wait"]=float(info["wait"])-delta
		if float(info["wait"])<=0.0:info["state"]="walk"
	var sitting:bool=info["state"]=="sit"
	info["sit_blend"]=move_toward(float(info["sit_blend"]),1.0 if sitting else 0.0,delta*2.5)
	if not sitting and float(info["sit_blend"])<.05:
		var target:Vector3=route[int(info["target"])]
		var offset:=target-cat.global_position
		var distance:=offset.length()
		if distance<=.015:
			cat.global_position=target
			info["target"]=(int(info["target"])+1)%route.size()
			info["state"]="sit"
			info["sits"]=int(info["sits"])+1
			info["wait"]=(5.0 if resting else 2.8)+fposmod(float(info["phase"])+float(info["sits"])*1.27,2.3)
		else:
			var step:=offset/distance
			var yaw:=atan2(-step.x,-step.z)
			cat.rotation.y=rotate_toward(cat.rotation.y,yaw,delta*5.0)
			# Putar dahulu. Tunda langkah bila pemain tepat di depan; tidak mendorongnya.
			var to_player:=observer-cat.global_position
			to_player.y=0.0
			var player_ahead:bool=to_player.length_squared()<.85*.85 and step.dot(to_player)>.10
			if absf(angle_difference(cat.rotation.y,yaw))<.09 and not player_ahead:
				cat.rotation.y=yaw
				var travel:=minf(distance,float(info["speed"])*(.68 if resting else 1.0)*delta)
				cat.global_position+=step*travel
				info["walk_distance"]=float(info["walk_distance"])+travel
				info["stride"]=float(info["stride"])+travel*TAU/.42
				moving=true
	info["walk_blend"]=move_toward(float(info["walk_blend"]),1.0 if moving else 0.0,delta*7.0)
	var sit:float=info["sit_blend"]
	var walk:float=info["walk_blend"]
	var stride:float=info["stride"]
	var t:=elapsed*(.48 if resting else 1.0)+float(info["phase"])
	var body:Node3D=info["breath"]
	body.position.y=lerpf(.25,.205,sit)+absf(sin(stride))*.015*walk
	body.rotation.x=.22*sit
	body.scale.y=1.0+.025*sin(t*2.2)*(1.0-walk)
	var head:Node3D=info["head"]
	head.position.y=lerpf(.34,.325,sit)+absf(sin(stride))*.012*walk
	head.rotation.y=.18*sin(t*.82)*(1.0-walk)
	head.rotation.x=.035*sin(t*1.05)
	var tail:Node3D=info["tail"]
	tail.position.y=lerpf(.27,.19,sit)
	tail.rotation.y=.26*sin(t*1.75)
	tail.rotation.x=.08*sin(t*1.42)+.20*sit
	# Langkah kaki diagonal bergantian; kaki belakang menekuk saat duduk.
	for index in range(info["legs"].size()):
		var leg:Dictionary=info["legs"][index]
		var limb:Node3D=leg["pivot"]
		var wave:=sin(stride+(0.0 if index in [0,3] else PI))
		limb.rotation.x=wave*.30*walk+(.55*sit if leg["rear"] else 0.0)
		limb.position.y=.19
		# Kaki yang menapak tetap di permukaan; kaki yang mengayun sedikit terangkat.
		var paw:MeshInstance3D=leg["paw"]
		var bottom:float=(paw.global_transform*paw.get_aabb()).position.y
		var lift:=maxf(0.0,wave)*.035*walk
		limb.position.y+=cat.global_position.y+lift-bottom

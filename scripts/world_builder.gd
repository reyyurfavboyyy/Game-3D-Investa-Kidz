extends Node3D
## Kota open-world: delapan distrik baru dibangun deterministik di sekitar pusat.
## Collider ada pada semua bangunan dan perabot tinggi; jalan/rumput berbagi lantai solid.
const NPC = preload("res://scenes/npc.tscn")
const CAR = preload("res://scenes/car.tscn")
const AssetKit = preload("res://scripts/asset_kit.gd")
const LayoutGuard = preload("res://scripts/layout_guard.gd")
const RoadNetwork = preload("res://scripts/road_network.gd")
const WorldBackdrop = preload("res://scripts/world_backdrop.gd")
const DISTRICTS = [
	{"name":"Bukit Hijau","center":Vector2(-84,-84),"type":"park","color":Color(0.40,0.66,0.40)},
	{"name":"Kampus Ilmu","center":Vector2(0,-84),"type":"campus","color":Color(0.34,0.65,0.80)},
	{"name":"Pusat Bisnis","center":Vector2(84,-84),"type":"business","color":Color(0.40,0.50,0.74)},
	{"name":"Taman Raya","center":Vector2(-84,0),"type":"park","color":Color(0.36,0.69,0.45)},
	{"name":"Kota Ilmu","center":Vector2(0,0),"type":"center","color":Color(0.82,0.66,0.35)},
	{"name":"Arena Olahraga","center":Vector2(84,0),"type":"sport","color":Color(0.88,0.53,0.27)},
	{"name":"Permukiman Ceria","center":Vector2(-84,84),"type":"housing","color":Color(0.72,0.47,0.64)},
	{"name":"Pasar & Terminal","center":Vector2(0,84),"type":"market","color":Color(0.90,0.67,0.28)},
	{"name":"Danau Kreatif","center":Vector2(84,84),"type":"lake","color":Color(0.32,0.66,0.67)}
]
const ASPHALT = Color(0.20,0.25,0.30)
const PAVEMENT = Color(0.70,0.73,0.71)
const WHITE = Color(0.96,0.95,0.86)
const GOLD = Color(0.95,0.75,0.25)
const TRIM = Color(0.88,0.87,0.78)
const GLASS = Color(0.22,0.42,0.53)
const DARK = Color(0.15,0.21,0.25)
const ROOF = Color(0.26,0.37,0.39)
const WOOD = Color(0.43,0.26,0.12)
var rng := RandomNumberGenerator.new()
var mesh_cache: Dictionary = {}
var material_cache: Dictionary = {}
var shape_cache: Dictionary = {}
var road_rects: Array[Rect2] = []
var building_rects: Array[Rect2] = []
var district_nodes: Dictionary = {}
var building_count: int = 0
var asset_building_count: int = 0
var npc_count: int = 0
var car_count: int = 0
var next_quest_index:int=4

func _ready() -> void:
	rng.seed = 20261222
	# Landasan visual di luar batas membuat cakrawala terlihat menyatu.
	_box(self, "SurroundingLand", Vector3(0,-1.0,0), Vector3(690,0.3,690), Color(0.29,0.48,0.28), false, 450)
	# Pagar fisik memperjelas batas dunia; boundary tinggi tetap menjadi pengaman.
	for side in [-1.0,1.0]:
		if side<0:
			for x in [-75.25,75.25]:
				_box(self,"PagarUtaraSelatan",Vector3(x,.70,-125.5),Vector3(100.5,.26,.22),ROOF,true,220)
		else:_box(self,"PagarUtaraSelatan",Vector3(0,.70,side*125.5),Vector3(251,.26,.22),ROOF,true,220)
		_box(self,"PagarTimurBarat",Vector3(side*125.5,.70,0),Vector3(.22,.26,251),ROOF,true,220)
		for t in range(-120,121,12):
			if side>0 or abs(t)>=25:_box(self,"TiangBatas",Vector3(t,.65,side*125.5),Vector3(.28,1.3,.28),TRIM,true,145)
			_box(self,"TiangBatas",Vector3(side*125.5,.65,t),Vector3(.28,1.3,.28),TRIM,true,145)
	# Satu mesh jaringan jalan, dipakai juga oleh minimap.
	var network := RoadNetwork.new()
	network.name = "RoadNetwork"
	add_child(network)
	road_rects.assign(network.road_rects)
	for district in DISTRICTS:
		if district["type"] != "center":
			_make_district(district)
	# Generator visual terpisah, setelah semua distrik asli selesai dibuat.
	var backdrop:=WorldBackdrop.new()
	backdrop.name="WorldBackdrop"
	add_child(backdrop)
	backdrop.build(self)

func district_at(pos: Vector3) -> String:
	if pos.z< -125 and absf(pos.x)<25:return "SD Investa"
	var nearest_dist: float = INF
	var result := ""
	for d in DISTRICTS:
		var c: Vector2 = d["center"]
		var distance := c.distance_squared_to(Vector2(pos.x,pos.z))
		if distance < nearest_dist:
			nearest_dist = distance
			result = d["name"]
	return result

func _material(color: Color) -> StandardMaterial3D:
	if not material_cache.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.86
		material_cache[color] = m
	return material_cache[color]

func _box(parent:Node3D, label:String, p:Vector3, dimensions:Vector3, color:Color, solid:bool=false, visibility_distance:float=185.0) -> Node3D:
	var holder: Node3D
	if solid:
		holder = StaticBody3D.new()
	else:
		holder = Node3D.new()
	holder.name = label
	# Nama otomatis Godot dapat berubah untuk node duplikat; tag collider pagar tanpa mengubah fisikanya.
	if label in ["PagarUtaraSelatan","PagarTimurBarat","TiangBatas"]:holder.set_meta("legacy_boundary_fence",true)
	parent.add_child(holder)
	holder.position = p
	var key := str(dimensions) + str(color)
	if not mesh_cache.has(key):
		var bm := BoxMesh.new()
		bm.size = dimensions
		bm.material = _material(color)
		mesh_cache[key] = bm
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = mesh_cache[key]
	mesh.visibility_range_end = visibility_distance
	holder.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		if not shape_cache.has(dimensions):
			var shape := BoxShape3D.new()
			shape.size = dimensions
			shape_cache[dimensions] = shape
		collision.shape = shape_cache[dimensions]
		holder.add_child(collision)
	return holder

func _cylinder(parent:Node3D, label:String, p:Vector3, radius:float, height:float, color:Color, solid:bool) -> Node3D:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	holder.name = label
	parent.add_child(holder)
	holder.position = p
	var key := "cyl" + str(radius) + str(height) + str(color)
	if not mesh_cache.has(key):
		var m := CylinderMesh.new()
		m.top_radius = radius
		m.bottom_radius = radius
		m.height = height
		m.radial_segments = 16
		m.material = _material(color)
		mesh_cache[key] = m
	var mesh := MeshInstance3D.new()
	mesh.mesh = mesh_cache[key]
	mesh.visibility_range_end = 155
	holder.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		col.shape = shape
		holder.add_child(col)
	return holder

func _sphere(parent:Node3D,label:String,p:Vector3,r:float,color:Color,solid:bool) -> void:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	holder.name = label
	parent.add_child(holder)
	holder.position = p
	var key := "sphere" + str(r) + str(color)
	if not mesh_cache.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r*2
		m.radial_segments = 12
		m.rings = 6
		m.material = _material(color)
		mesh_cache[key] = m
	var mesh := MeshInstance3D.new()
	mesh.mesh = mesh_cache[key]
	mesh.visibility_range_end = 145
	holder.add_child(mesh)
	if solid:
		var shape := SphereShape3D.new()
		shape.radius = r
		var col := CollisionShape3D.new()
		col.shape = shape
		holder.add_child(col)

func _label(parent:Node3D, p:Vector3, text:String, width:float=0.015, billboard:bool=false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 58
	l.pixel_size = width
	l.outline_size = 10
	l.position = p
	if billboard: l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else: l.rotation.y = PI
	parent.add_child(l)

func _make_district(info:Dictionary) -> void:
	var c: Vector2 = info["center"]
	var kind: String = info["type"]
	var theme: Color = info["color"]
	var district := Node3D.new()
	district.name = str(info["name"]).replace(" ","_").replace("&","dan")
	add_child(district)
	district.position = Vector3(c.x,0,c.y)
	district_nodes[info["name"]] = district
	# Landmark masing-masing distrik (kuadran barat-laut).
	_landmark(district,kind,theme)
	# 12 bangunan dari tiga blok lain. Ukuran/warna berbeda per distrik.
	var palette: Array[Color] = [theme,theme.lightened(.20),Color(.78,.61,.42),Color(.70,.78,.72),Color(.68,.60,.76)]
	var n := 0
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			if sx<0 and sz<0: continue
			for xx in [13.0,24.5]:
				for zz in [13.0,24.5]:
					n+=1
					var h:float = rng.randf_range(3.8,6.6)
					if kind=="business": h=rng.randf_range(9.0,24.0)
					elif kind=="campus": h=rng.randf_range(5.0,11.0)
					elif kind=="market": h=rng.randf_range(3.2,5.4)
					elif kind=="lake": h=rng.randf_range(4.6,10.0)
					var tag: String = ["RUMAH","TOKO","KAFE","GALERI","KANTOR","RUMAH"][n%6]
					if kind=="business": tag=["KANTOR","BANK","GALERI","PUSAT USAHA","HOTEL","KANTOR"][n%6]
					_building(district,Vector3(sx*xx,0,sz*zz),Vector3(rng.randf_range(7.8,9.4),h,rng.randf_range(7.8,9.4)),palette[n%palette.size()],tag,sz<0)
	# Trotoar adalah ruang pejalan kaki. Perabot ditempatkan pada lahan di luar
	# trotoar, dengan margin dari atap, dinding, jalur masuk, jalur NPC dan prop lain.
	var guard:=LayoutGuard.new(Rect2(c-Vector2(41.5,41.5),Vector2(83,83)).intersection(Rect2(-124,-124,248,248)),road_rects)
	for child in district.get_children():
		if child.name in ["Taman","Lapangan","GarisLapangan"]: continue
		guard.add(LayoutGuard.footprint(child))
	# Sisakan ruang interaksi di jalur NPC quest sisi timur-laut setiap distrik.
	guard.add(Rect2(c+Vector2(6.8,-10.5)-Vector2(1.4,1.4),Vector2(2.8,2.8)))
	# Papan distrik menghadap dua arah tanpa billboard yang menembus papan.
	var sign_at:=_slot(district,guard,Vector3(-10.0,0,7.8),Vector2(3.8,.35))
	_sign(district,sign_at,str(info["name"]).to_upper(),theme)
	for x in [-9.0,9.0]:
		for z in [-29.0,-8.7,9.0,29.0]:
			var at:=_slot(district,guard,Vector3(x,0,z),Vector2(1.9,1.9))
			_tree(district,at,theme)
	for x in [-6.8,6.8]:
		for z in [-22.0,22.0]:
			var at:=_slot(district,guard,Vector3(x,0,z),Vector2(.5,.5))
			_lamp(district,at)
	for desired in [Vector3(18.5,0,7.0),Vector3(-18.5,0,-7.0)]:
		var at:=_slot(district,guard,desired,Vector2(2.2,.72))
		_bench(district,at,PI if desired.z<0 else 0.0)

	# Warga berjalan pada jalur yang tidak melintasi dinding.
	_citizen(district,"Warga "+str(info["name"]),Vector3(5.3,0,-10),Vector3(5.3,0,-29),theme,"Di "+str(info["name"])+" ada banyak hal untuk dipelajari.",next_quest_index)
	next_quest_index+=1
	_citizen(district,"Sahabat "+str(info["name"]),Vector3(-5.3,0,10),Vector3(-5.3,0,29),theme.lightened(.2),"Gunakan M untuk membuka peta besar dan mencari NPC dengan tanda seru emas.")
	var car = CAR.instantiate()
	car.route = RoadNetwork.district_loop(c)
	car.position=car.route[0]
	car.paint=theme
	car.speed=4.5
	district.add_child(car)
	car_count += 1

func _building(parent:Node3D,p:Vector3,dimensions:Vector3,color:Color,tag:String,turn:bool) -> void:
	var group := Node3D.new()
	group.name = "Gedung_" + str(building_count+1)
	group.set_meta("building_purpose",tag)
	parent.add_child(group)
	group.position = p
	group.rotation.y = PI if turn else 0.0
	var w := dimensions.x
	var h := dimensions.y
	var d := dimensions.z
	if h>=9.0:
		w=minf(w,18.0 if tag in ["KAMPUS ILMU","MENARA INVESTA"] else 8.15)
		d=minf(d,18.0 if tag in ["KAMPUS ILMU","MENARA INVESTA"] else 8.15)
		dimensions=Vector3(w,h,d)
	var outward:bool=absf(p.z)>20.0
	group.rotation.y=PI if ((p.z<0) != outward) else 0.0
	# Model rumah asli Kenney untuk bidang rendah. Pertahankan landmark besar serta gedung tinggi.
	if h<9.0 and tag!="KAMPUS ILMU" and tag!="MENARA INVESTA":
		var asset_name:=AssetKit.building_name(asset_building_count)
		var variation:=posmod(asset_building_count+int(absf(parent.position.x/84.0)),4)
		var house:=AssetKit.place(group,asset_name,Vector3.ZERO,Vector3(w,h+1.0,d),variation,true,true,0.0)
		var house_rect:Rect2=house.get_meta("map_bounds")
		building_rects.append(house_rect)
		asset_building_count+=1
		building_count+=1
		if tag!="RUMAH":
			var b:AABB=house.get_meta("local_bounds")
			AssetKit.marker(group,tag,Vector3(0,minf(b.size.y+.2,5.8),-b.size.z/2-.3))
		# Jalur masuk mengarah ke trotoar terdekat, tidak ke rumah di belakang.
		var path_side:float=signf(p.z)
		if not outward: path_side=-path_side
		var house_edge:float=house_rect.end.y if path_side>0 else house_rect.position.y
		var district_z:float=parent.global_position.z
		var sidewalk_z:float
		if outward:
			var street:=clampf(district_z+signf(p.z)*42.0,-118.0,118.0)
			sidewalk_z=street-path_side*(3.4+2.2)
		else:
			sidewalk_z=district_z-path_side*(4.0+2.2)
		var path_length:float=(sidewalk_z-house_edge)*path_side
		if path_length>.35:
			var z:float=(house_edge+sidewalk_z)/2-parent.global_position.z
			AssetKit.place(parent,"path-long",Vector3(p.x,.008,z),Vector3(1.45,.045,path_length),0,false,false)
		if str(parent.name).contains("Permukiman") and asset_building_count%2==0:
			# Pagar di sisi lahan, bukan melintang pada jalur masuk.
			var fence_side:float=signf(p.x) if absf(p.x)<20.0 else -signf(p.x)
			var fence_x:float=p.x+fence_side*(house_rect.size.x/2+.65)
			AssetKit.place(parent,"fence",Vector3(fence_x,0,p.z),Vector3(3.6,1.05,.36),0,true,false,PI/2)
		return

	_box(group,"Dinding",Vector3(0,h/2,0),dimensions,color,true,245)
	_box(group,"Atap",Vector3(0,h+.18,0),Vector3(w+.30,.36,d+.30),ROOF,true,245)
	_box(group,"Pondasi",Vector3(0,.16,0),Vector3(w+.2,.32,d+.2),TRIM,true,150)
	_box(group,"Pintu",Vector3(0,1.2,-d/2-.055),Vector3(1.7,2.4,.11),DARK,true,95)
	_box(group,"Kanopi",Vector3(0,2.8,-d/2-.55),Vector3(3.3,.18,1.15),GOLD,true,120)
	var levels := maxi(1,int((h-2.10)/2.2)+1)
	for level in range(levels):
		var y := 1.5+level*2.2
		for x in [-w*.3,w*.3]:
			# Papan nama lantai dua tidak menutup jendela fasad.
			if level!=1:
				_box(group,"Kaca",Vector3(x,y,-d/2-.055),Vector3(w*.22,1.15,.11),GLASS,false,95)
			_box(group,"JendelaBelakang",Vector3(x,y,d/2+.055),Vector3(w*.22,1.15,.11),GLASS,false,95)
		for side in [-1.0,1.0]:
			for z in [-d*.28,0.0,d*.28]:
				_box(group,"KacaSamping",Vector3(side*(w/2+.05),y,z),Vector3(.1,1.15,d*.19),GLASS,false,95)
	_box(group,"Papan",Vector3(0,minf(h-.40,3.5),-d/2-.10),Vector3(w*.76,.67,.2),DARK,true,110)
	var text_w:float=ThemeDB.fallback_font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,58).x
	_label(group,Vector3(0,minf(h-.40,3.5),-d/2-.245),tag,minf(.009,(w*.76-.30)/maxf(text_w,1.0)))
	var gp := group.global_position
	var rect:=Rect2(Vector2(gp.x-w/2,gp.z-d/2),Vector2(w,d))
	building_rects.append(rect)
	building_count+=1
	var side:float=signf(p.z) if outward else -signf(p.z)
	var edge:float=rect.end.y if side>0 else rect.position.y
	var center:float=parent.global_position.z
	var target:float=clampf(center+signf(p.z)*42.0,-118.0,118.0)-side*5.6 if outward else center-side*6.2
	var distance:float=(target-edge)*side
	if distance>.35:
		AssetKit.place(parent,"path-long",Vector3(p.x,.008,(edge+target)/2-center),Vector3(1.8,.045,distance),0,false,false)

func _landmark(parent:Node3D,kind:String,theme:Color) -> void:
	var p:=Vector3(-18.5,0,-18.5)
	match kind:
		"park":
			_box(parent,"Taman",p+Vector3(0,.012,0),Vector3(23,.024,23),Color(.53,.74,.38),false,200)
			_cylinder(parent,"KolamSolid",p+Vector3(0,.55,0),6.5,1.1,Color(.56,.65,.65),true)
			_cylinder(parent,"AirKolam",p+Vector3(0,1.13,0),6.1,.06,Color(.24,.65,.82),true)
			_cylinder(parent,"AirMancur",p+Vector3(0,1.7,0),.55,1.1,TRIM,true)
			for x in [-26.5,-10.5]:
				for z in [-26.5,-10.5]:
					_tree(parent,Vector3(x,0,z),theme)
			_bench(parent,p+Vector3(0,0,8.5))
		"sport":
			_box(parent,"Lapangan",p+Vector3(0,.019,0),Vector3(24,.038,24),Color(.28,.61,.34),false,205)
			_box(parent,"GarisLapangan",p+Vector3(0,.05,0),Vector3(24,.015,.16),WHITE,false,160)
			for s in [-1.0,1.0]:
				_box(parent,"Tribun",p+Vector3(s*8.4,1.25,0),Vector3(2.6,2.5,19),theme,true,200)
				for z in [-9.0,9.0]:
					_box(parent,"Gawang",p+Vector3(s*5.8,1.5,z),Vector3(.22,3.0,.22),TRIM,true,160)
		"lake":
			_box(parent,"Dermaga",p+Vector3(0,.45,0),Vector3(19.5,.9,19.5),WOOD,true,235)
			_box(parent,"KolamDanau",p+Vector3(0,.96,0),Vector3(17,.12,17),Color(.24,.59,.73),true,230)
			for side in [-1.0,1.0]:
				_box(parent,"PagarDermaga",p+Vector3(side*8.7,1.50,0),Vector3(.22,1.1,17.4),TRIM,true,170)
				_box(parent,"PagarDermaga",p+Vector3(0,1.50,side*8.7),Vector3(17.4,1.1,.22),TRIM,true,170)
			_tree(parent,p+Vector3(11.2,0,-8.0),theme)
		"market":
			for x in [-24.5,-13.0]:
				for z in [-24.5,-13.0]:
					_building(parent,Vector3(x,0,z),Vector3(8.4,4.8,8.6),theme,"PASAR CERIA",true)
		"housing":
			for x in [-24.5,-13.0]:
				for z in [-24.5,-13.0]:
					_building(parent,Vector3(x,0,z),Vector3(8.2,4.6,8.1),theme.lightened(rng.randf_range(0,.2)),"RUMAH",true)
		_:
			var tag := "KAMPUS ILMU" if kind=="campus" else "MENARA INVESTA"
			_building(parent,p,Vector3(20,11.5 if kind=="campus" else 27.0,20),theme,tag,true)

func _tree(parent:Node3D,p:Vector3,_color:Color) -> void:
	var large:bool=posmod(roundi(p.x+p.z),2)==0
	var tree:=AssetKit.place(parent,"tree-large" if large else "tree-small",p,Vector3(1.9,4.0 if large else 3.1,1.9),0,true,false)
	tree.add_to_group("layout_props")
func _lamp(parent:Node3D,p:Vector3) -> void:
	var group:=Node3D.new()
	group.name="LampuJalan"
	parent.add_child(group)
	group.position=p
	group.add_to_group("layout_props")
	_cylinder(group,"Tiang",Vector3(0,1.7,0),.15,3.4,DARK,true)
	_box(group,"Lampu",Vector3(0,3.4,0),Vector3(.48,.35,.48),GOLD,true,90)


func _bench(parent:Node3D,p:Vector3,yaw:float=0.0) -> void:
	var group:=Node3D.new()
	group.name="BangkuTaman"
	parent.add_child(group)
	group.position=p
	group.rotation.y=yaw
	group.add_to_group("layout_props")
	_box(group,"Dudukan",Vector3(0,.49,0),Vector3(2.2,.30,.70),WOOD,true,85)
	_box(group,"Sandaran",Vector3(0,.82,.24),Vector3(2.2,.58,.18),WOOD,true,85)
	for x in [-.8,.8]:
		_box(group,"Kaki",Vector3(x,.22,0),Vector3(.2,.44,.64),DARK,true,75)


func _sign(parent:Node3D,p:Vector3,caption:String,color:Color) -> void:
	var s := Node3D.new()
	s.name="PapanDistrik"
	parent.add_child(s)
	s.position=p
	s.add_to_group("layout_props")
	_box(s,"TiangKiri",Vector3(-1.4,.92,0),Vector3(.14,1.84,.14),DARK,true,130)
	_box(s,"TiangKanan",Vector3(1.4,.92,0),Vector3(.14,1.84,.14),DARK,true,130)
	_box(s,"Papan",Vector3(0,1.9,0),Vector3(3.8,.78,.22),color.darkened(.38),true,150)
	# Kedua bidang teks persis di luar permukaan papan; ukuran mengikuti panjang nama.
	for face in [-1.0,1.0]:
		var label:=Label3D.new()
		label.text=caption
		label.font_size=64
		var measured:float=ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x
		label.pixel_size=minf(.0095,3.50/maxf(measured,1.0))
		label.outline_size=4
		label.position=Vector3(0,1.9,face*.125)
		label.rotation.y=PI if face<0 else 0.0
		label.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		label.visibility_range_end=80
		s.add_child(label)

func _slot(parent:Node3D,guard:RefCounted,desired:Vector3,size:Vector2) -> Vector3:
	var p:=parent.global_position+desired
	var chosen:Vector2=guard.choose(Vector2(p.x,p.z),size)
	if not is_finite(chosen.x):
		push_error("Tidak ada slot aman untuk perabot "+str(parent.name))
		return desired
	return Vector3(chosen.x-parent.global_position.x,desired.y,chosen.y-parent.global_position.z)


func _citizen(parent:Node3D,nick:String,a:Vector3,b:Vector3,color:Color,dialogue:String,quest_index:int=-1) -> void:
	var npc = NPC.instantiate()
	npc.citizen_name=nick
	npc.dialogue=dialogue
	npc.quest_index=quest_index
	npc.shirt_color=color
	npc.waypoints=PackedVector3Array([a,b])
	npc.position=a
	parent.add_child(npc)
	npc_count+=1

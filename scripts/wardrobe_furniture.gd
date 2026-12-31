extends RefCounted
## Lemari pakaian dan tas yang diletakkan di ruangan/kelas.
## Benda visual tas tidak mengubah collision meja atau status inventaris.
const HOME_APPROACH:=Vector3(2.45,.05,2.35)
const HOME_CENTER:=Vector3(4.04,0,2.35)
const HOME_SIZE:=Vector3(1.58,2.28,.88)
const SCHOOL_BAG_POS:=Vector3(-12.25,.805,-9.44)
const HOME_RADIUS:=1.20
const BODY_NAME:="PlayerWardrobe"
const HOME_BAG_NAME:="HomeBackpack"
const SCHOOL_BAG_NAME:="SchoolBackpack"

static func _material(color:Color,roughness:float=.72) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=roughness
	return mat

static func _box(parent:Node3D,name_text:String,p:Vector3,size:Vector3,color:Color) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=_material(color)
	var part:=MeshInstance3D.new()
	part.name=name_text
	part.mesh=mesh
	parent.add_child(part)
	part.position=p
	return part

static func _rounded(parent:Node3D,name_text:String,p:Vector3,size:Vector3,color:Color) -> MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radius=.5
	mesh.height=1
	mesh.radial_segments=20
	mesh.rings=12
	mesh.material=_material(color)
	var part:=MeshInstance3D.new()
	part.name=name_text
	part.mesh=mesh
	part.scale=size
	parent.add_child(part)
	part.position=p
	return part

static func _fallback_bag() -> Node3D:
	# Cadangan ringan bila aset model belum tersedia. Warna mengikuti tas SD Investa.
	var bag:=Node3D.new()
	var blue:=Color("#426b9b")
	var yellow:=Color("#d5aa55")
	var dark:=Color("#324b6b")
	_rounded(bag,"BackpackShell",Vector3(0,.26,0),Vector3(.38,.50,.24),blue)
	_rounded(bag,"FrontPocket",Vector3(0,.14,.105),Vector3(.31,.22,.095),yellow)
	_box(bag,"PocketZip",Vector3(0,.225,.155),Vector3(.24,.016,.032),dark)
	_box(bag,"ZipPull",Vector3(.11,.207,.17),Vector3(.024,.033,.018),Color("#f4d797"))
	for side in [-1,1]:
		_rounded(bag,"SidePocket",Vector3(side*.18,.15,.018),Vector3(.072,.23,.16),yellow)
		_box(bag,"ShoulderStrap",Vector3(side*.115,.26,-.109),Vector3(.047,.40,.025),dark)
	var handle:=_box(bag,"CarryHandle",Vector3(0,.50,0),Vector3(.12,.043,.045),dark)
	handle.rotation.x=.16
	return bag

static func _bag() -> Node3D:
	# Model dipisahkan dari mesh pemain oleh helper kostum agar bentuk/warna identik.
	var path:="res://scripts/player_wardrobe_visual.gd"
	if ResourceLoader.exists(path):
		var model_script=load(path)
		if model_script:
			var bag:Node3D=model_script.make_bag_prop()
			if is_instance_valid(bag):return bag
	return _fallback_bag()

static func build_home(interior:Node3D) -> Node3D:
	if not is_instance_valid(interior):return null
	var old:=interior.get_node_or_null(BODY_NAME)
	if is_instance_valid(old):return old as Node3D
	var body:=StaticBody3D.new()
	body.name=BODY_NAME
	interior.add_child(body)
	body.position=HOME_CENTER
	body.rotation.y=PI/2.0 # Arah depan kabinet ke tengah kamar.
	# Collider utuh menjaga pemain dan kamera tidak menembus kabinet.
	var collider:=CollisionShape3D.new()
	collider.name="CollisionShape3D"
	var shape:=BoxShape3D.new()
	shape.size=HOME_SIZE
	collider.shape=shape
	collider.position=Vector3(0,HOME_SIZE.y*.5,0)
	body.add_child(collider)
	var wood:=Color("#b88761")
	var wood_light:=Color("#d4ab83")
	var wood_inner:=Color("#9b7658")
	var navy:=Color("#4b7392")
	var cream:=Color("#e5d1ad")
	var brass:=Color("#c5a052")
	# Panel belakang, sisi kabinet, plinth, dan tutup.
	_box(body,"BackPanel",Vector3(0,1.14,.40),Vector3(1.58,2.28,.08),wood_inner)
	for side in [-1,1]:
		_box(body,"SidePanel",Vector3(side*.75,1.14,0),Vector3(.08,2.28,.88),wood)
		_box(body,"FrontFrame",Vector3(side*.75,1.14,-.43),Vector3(.10,2.28,.055),wood_light)
	_box(body,"Plinth",Vector3(0,.07,0),Vector3(1.58,.14,.88),navy)
	_box(body,"Crown",Vector3(0,2.22,0),Vector3(1.58,.12,.88),navy)
	_box(body,"OpenShelf",Vector3(0,.78,0),Vector3(1.43,.10,.80),wood_light)
	_box(body,"CubbyFloor",Vector3(0,.14,0),Vector3(1.43,.08,.80),wood_light)
	_box(body,"CubbyDivider",Vector3(.07,.46,0),Vector3(.06,.62,.78),wood)
	# Pintu atas dengan panel cekung, bingkai dan gagang logam.
	for side in [-1,1]:
		var x:=float(side)*.365
		_box(body,"Door",Vector3(x,1.50,-.417),Vector3(.70,1.31,.065),wood_light)
		_box(body,"DoorInset",Vector3(x,1.50,-.458),Vector3(.57,1.13,.025),cream)
		for height in [1.01,1.99]:
			_box(body,"DoorRail",Vector3(x,height,-.472),Vector3(.58,.035,.028),wood)
		_box(body,"HandleMount",Vector3(float(side)*.105,1.45,-.489),Vector3(.055,.06,.027),wood_inner)
		_box(body,"DoorHandle",Vector3(float(side)*.105,1.45,-.527),Vector3(.042,.18,.047),brass)
	# Baju lipat di kompartemen bawah; slot satunya dipakai tas.
	for i in range(3):
		var color:Color=[Color("#eae2d0"),Color("#7ea6b0"),Color("#b97972")][i]
		_box(body,"FoldedClothes",Vector3(.39,.22+float(i)*.078,-.04),Vector3(.43,.075,.43),color)
		_box(body,"FoldedHem",Vector3(.39,.239+float(i)*.078,-.27),Vector3(.42,.025,.022),color.darkened(.12))
	var wardrobe_label:=Label3D.new()
	wardrobe_label.name="WardrobeLabel"
	wardrobe_label.text="LEMARI BAJU"
	wardrobe_label.font_size=42
	wardrobe_label.pixel_size=.007
	wardrobe_label.outline_size=7
	wardrobe_label.modulate=Color("#fff0be")
	wardrobe_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(wardrobe_label)
	wardrobe_label.position=Vector3(0,2.49,-.47)
	# Tas diletakkan di cubby (alas y=.18), tidak perlu collider tambahan.
	var bag:=_bag()
	bag.name=HOME_BAG_NAME
	body.add_child(bag)
	bag.position=Vector3(-.32,.18,-.08)
	bag.rotation.y=PI
	bag.scale=Vector3.ONE*.88
	bag.hide()
	return body

static func near_wardrobe(player:Node3D,interior:Node3D) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(interior):return false
	if not interior.has_node(BODY_NAME):return false
	var point:=interior.to_local(player.global_position)
	# Tidak aktif dari balik dinding atau sisi belakang lemari.
	return point.y>=-.1 and point.y<1.1 and point.x<3.45 and Vector2(point.x-HOME_APPROACH.x,point.z-HOME_APPROACH.z).length()<HOME_RADIUS

static func show_home_bag(interior:Node3D,visible:bool) -> void:
	var cabinet:=build_home(interior)
	if not is_instance_valid(cabinet):return
	var bag:=cabinet.get_node_or_null(HOME_BAG_NAME) as Node3D
	if is_instance_valid(bag):bag.visible=visible

static func show_school_bag(school:Node3D,visible:bool) -> void:
	if not is_instance_valid(school):return
	var bag:=school.get_node_or_null(SCHOOL_BAG_NAME) as Node3D
	if not is_instance_valid(bag):
		bag=_bag()
		bag.name=SCHOOL_BAG_NAME
		school.add_child(bag)
		bag.position=SCHOOL_BAG_POS
		bag.rotation.y=.15
	bag.visible=visible

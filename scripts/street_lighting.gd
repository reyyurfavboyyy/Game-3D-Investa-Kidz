extends Node3D
## PJU fisik di tepi trotoar, cahaya hangat otomatis dan pool lampu terdekat
## agar 200+ lampu tidak membebani GPU renderer Compatibility.
const POOL_SIZE:=18
const RANGE:=16.5
const GROUND_SHADER=preload("res://shaders/street_light_pool.gdshader")
var main:Node
var lights:Array[OmniLight3D]=[]
var points:Array[Vector3]=[]
var poles:Array[StaticBody3D]=[]
var new_poles:=0
var original_fixtures:=0
var level:=0.0
var refresh_timer:=0.0
var lens_mat:StandardMaterial3D
var metal_mat:StandardMaterial3D
var base_mat:StandardMaterial3D
var pool_mat:ShaderMaterial
var pools:MultiMeshInstance3D
var shapes:Dictionary={}
var batches:Dictionary={}
var pole_shape:CylinderShape3D

func configure(game:Node) -> void:
	main=game
	metal_mat=_material(Color("#485863"))
	base_mat=_material(Color("#344651"))
	lens_mat=_material(Color("#f0ddb2"))
	lens_mat.emission_enabled=true
	lens_mat.emission=Color("#ffc96c")
	lens_mat.emission_energy_multiplier=0
	pole_shape=CylinderShape3D.new()
	pole_shape.radius=.17
	pole_shape.height=4.45
	# Setiap ruas diberi dua lampu berselang-seling, jauh dari zebra cross.
	var network:Node=main.get_node("WorldExpansion/RoadNetwork")
	var axes:Array=network.AXES
	for axis_value in axes:
		var axis:float=float(axis_value)
		var curb:float=network.width(axis)*.5+.36
		for i in range(axes.size()-1):
			var a:float=float(axes[i])
			var b:float=float(axes[i+1])
			var middle:float=(a+b)*.5
			for side_value in [-1.0,1.0]:
				var side:float=float(side_value)
				var along:float=middle+side*6.5
				_place(Vector3(along,.083,axis+side*curb),Vector3(0,0,-side))
				_place(Vector3(axis+side*curb,.083,along),Vector3(-side,0,0))
	# Di depan sekolah dan jalur halaman, tidak menghalangi pintu gerbang.
	for side_value in [-1.0,1.0]:
		var side:float=float(side_value)
		_place(Vector3(side*6.5,.055,-124.8),Vector3(-side,0,0))
		_place(Vector3(side*8.8,.055,-132.6),Vector3(-side,0,0))
	_flush_models()
	# Lampu yang sudah ada di pusat kota/distrik ikut menyala; jangan buat duplikat tiang.
	for n in main.get_node("City/StreetFurniture").get_children():
		var lantern:=n.get_node_or_null("Lantern") as MeshInstance3D
		if lantern!=null:
			_register_fixture(lantern)
	for n in get_tree().get_nodes_in_group("layout_props"):
		var lantern:=n.get_node_or_null("Lampu/Mesh") as MeshInstance3D
		if lantern!=null:
			_register_fixture(lantern)
	_build_ground_pools()
	for i in range(POOL_SIZE):
		var light:=OmniLight3D.new()
		light.name="CahayaAktif_%02d"%i
		light.light_color=Color("#ffdda0")
		light.omni_range=RANGE
		light.omni_attenuation=1.2
		light.shadow_enabled=false
		light.light_specular=.35
		add_child(light)
		light.hide()
		lights.append(light)
	set_clock(420)

func _material(color:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.77
	return m

func _add(kind:String,shape:Mesh,mat:Material,fixture_transform:Transform3D) -> void:
	if not shapes.has(kind):
		shape.material=mat
		shapes[kind]=shape
		batches[kind]=[]
	batches[kind].append(fixture_transform)

func _cylinder(kind:String,p:Vector3,r:float,h:float,mat:Material) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=10
	mesh.rings=1
	_add(kind,mesh,mat,Transform3D(Basis.IDENTITY,p))

func _box(kind:String,p:Vector3,size:Vector3,mat:Material,orientation:Basis) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	_add(kind,mesh,mat,Transform3D(orientation,p))

func _place(p:Vector3,inward:Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name="TiangPJU_%03d"%new_poles
	add_child(body)
	body.position=p
	var collision:=CollisionShape3D.new()
	collision.name="CollisionShape3D"
	collision.shape=pole_shape
	collision.position.y=2.225
	body.add_child(collision)
	poles.append(body)
	new_poles+=1
	_cylinder("Base",p+Vector3(0,.13,0),.21,.26,base_mat)
	_cylinder("Pole",p+Vector3(0,2.25,0),.105,4.40,metal_mat)
	_cylinder("Collar",p+Vector3(0,.42,0),.135,.32,base_mat)
	var arm_basis:=Basis(Vector3.UP,atan2(inward.x,inward.z))
	_box("Arm",p+Vector3(0,4.32,0)+inward*.54,Vector3(.12,.13,1.2),metal_mat,arm_basis)
	_box("Housing",p+Vector3(0,4.30,0)+inward*1.15,Vector3(.38,.22,.76),metal_mat,arm_basis)
	var lens_pos:=p+Vector3(0,4.15,0)+inward*1.15
	_box("Lens",lens_pos,Vector3(.29,.09,.61),lens_mat,arm_basis)
	points.append(lens_pos-Vector3(0,.12,0))

func _register_fixture(lantern:MeshInstance3D) -> void:
	lantern.material_override=lens_mat
	points.append(lantern.global_position-Vector3(0,.16,0))
	original_fixtures+=1

func _flush_models() -> void:
	for kind in batches:
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=shapes[kind]
		multi.instance_count=batches[kind].size()
		for i in range(multi.instance_count):multi.set_instance_transform(i,batches[kind][i])
		var node:=MultiMeshInstance3D.new()
		node.name="PJU_"+kind
		node.multimesh=multi
		add_child(node)

func _build_ground_pools() -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(18,18)
	pool_mat=ShaderMaterial.new()
	pool_mat.shader=GROUND_SHADER
	pool_mat.set_shader_parameter("strength",0.0)
	plane.material=pool_mat
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=plane
	multi.instance_count=points.size()
	for i in range(points.size()):
		var p:Vector3=points[i]
		p.y=.092
		multi.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	pools=MultiMeshInstance3D.new()
	pools.name="SorotJalan"
	pools.multimesh=multi
	pools.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pools)
	pools.hide()

func set_clock(minutes:float) -> void:
	# Pukul 17:00 mulai menyala, mencapai cahaya penuh pukul 18:30.
	level=smoothstep(1020.0,1110.0,minutes)
	lens_mat.albedo_color=Color("#e8dcba").lerp(Color("#fff4cf"),level)
	lens_mat.emission_energy_multiplier=2.0*level
	pool_mat.set_shader_parameter("strength",level)
	pools.visible=level>.005
	_update_nearby()

func _process(delta:float) -> void:
	if level<=.005:return
	refresh_timer+=delta
	if refresh_timer>=.30:
		refresh_timer=0
		_update_nearby()

func _update_nearby() -> void:
	if level<=.005 or not is_instance_valid(main.player):
		for light in lights:light.hide()
		return
	var p:Vector3=main.player.global_position
	var nearest:Array[Vector3]=[]
	for point in points:
		if point.distance_squared_to(p)<65.0*65.0:nearest.append(point)
	nearest.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(p)<b.distance_squared_to(p))
	for i in range(lights.size()):
		var light:=lights[i]
		if i>=nearest.size():
			light.hide()
			continue
		light.position=nearest[i]
		light.light_energy=3.0*level
		light.show()

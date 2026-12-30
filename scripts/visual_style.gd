extends Node
## Preset visual v15. Semua perubahan hanya render/material; fisika dan data save terpisah.
const SKY=preload("res://shaders/sky_daylight.gdshader")
const SURFACE=preload("res://shaders/city_surface.gdshader")
const WATER=preload("res://shaders/stylized_water.gdshader")
const SkinStyle=preload("res://scripts/skin_style.gd")
var surfaces:Dictionary={}
var water_mat:ShaderMaterial
var env:Environment
var advanced:bool=false
var changed_surfaces:int=0
var changed_waters:int=0

func configure(main:Node3D) -> void:
	var we:WorldEnvironment=main.get_node("WorldEnvironment")
	env=we.environment
	var sun:DirectionalLight3D=main.get_node("DirectionalLight3D")
	var fill:DirectionalLight3D=main.get_node("FillLight")
	# Pagi cerah, pencahayaan wajah dan bayangan lebih lembut.
	sun.rotation_degrees=Vector3(-51,145,0)
	sun.light_color=Color(1.0,.94,.83)
	sun.light_energy=.80
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=100.0
	sun.directional_shadow_split_1=.12
	sun.directional_shadow_split_2=.30
	sun.directional_shadow_split_3=.58
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.9
	sun.light_angular_distance=1.1
	sun.shadow_blur=1.8
	fill.rotation_degrees=Vector3(-27,-35,0)
	fill.light_color=Color(.85,.86,.94)
	fill.light_energy=.18
	# Pastikan langit memakai shader yang juga dibutuhkan siklus siang-malam.
	if env.sky == null:
		env.sky = Sky.new()
	var shader_mat := env.sky.sky_material as ShaderMaterial
	if shader_mat == null or shader_mat.shader != SKY:
		shader_mat = ShaderMaterial.new()
		shader_mat.shader = SKY
		env.sky.sky_material = shader_mat
	shader_mat.set_shader_parameter("sun_direction",sun.global_transform.basis.z.normalized())
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(.89,.90,.96)
	env.ambient_light_energy=.44
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=105.0
	env.fog_depth_end=355.0
	env.fog_depth_curve=1.25
	env.fog_density=.34
	env.fog_light_color=Color(.68,.79,.88)
	env.fog_sky_affect=.0
	env.adjustment_enabled=true
	env.adjustment_brightness=.99
	env.adjustment_contrast=1.04
	env.adjustment_saturation=.96
	advanced=RenderingServer.get_current_rendering_method()=="forward_plus"
	if advanced:
		# AO memberi kontak bayangan di kaki, bangunan dan pojok jalan.
		env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure=.92
		env.ssao_enabled=true
		env.ssao_radius=1.15
		env.ssao_intensity=1.15
		env.ssao_power=1.2
		env.ssao_detail=.45
		env.ssao_sharpness=.82
		env.glow_enabled=false
	else:
		env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		env.ssao_enabled=false
	# Shader hanya ditaruh pada objek visual. Resource mesh dan collider dipertahankan.
	var floor_mesh:MeshInstance3D=main.get_node("Floor/MeshInstance3D")
	_set_surface(floor_mesh,0,Color(.28,.45,.24))
	var road:Node=main.get_node("WorldExpansion/RoadNetwork")
	for item in road.get_children():
		if item is MultiMeshInstance3D:
			var mesh:Mesh= item.multimesh.mesh
			var material=mesh.surface_get_material(0)
			if not material is StandardMaterial3D:continue
			var color:Color=material.albedo_color
			if color.is_equal_approx(Color(.18,.22,.26)):
				_set_surface(item,1,Color(.17,.20,.23))
			elif color.is_equal_approx(Color(.55,.58,.57)):
				_set_surface(item,2,Color(.55,.56,.52))
			elif color.is_equal_approx(Color(.76,.79,.75)):
				_set_surface(item,2,Color(.65,.65,.60))
	var plaza:Node=main.get_node("City/Plaza")
	_set_surface(plaza.get_node("PlazaPaving"),3,Color(.66,.63,.56))
	water_mat=ShaderMaterial.new()
	water_mat.shader=WATER
	_set_water(plaza.get_node("Fountain/Water"))
	for item in main.get_node("WorldExpansion").find_children("*","MeshInstance3D",true,false):
		var parent:Node=item.get_parent()
		var label:String=String(parent.name)
		if label.begins_with("SurroundingLand"):
			_set_surface(item,0,Color(.27,.42,.25))
		elif label=="Taman":
			_set_surface(item,0,Color(.36,.52,.26))
		elif label=="Lapangan":
			_set_surface(item,0,Color(.24,.43,.25))
		elif label=="AirKolam" or label=="KolamDanau":
			_set_water(item)
	# Perbaiki respons cahaya pada material asli karakter tanpa mengubah warna vertex atau rig.
	for mesh in main.get_node("Player/Visual/ModelPivot").find_children("*","MeshInstance3D",true,false):
		for index in range(mesh.mesh.get_surface_count()):
			var material=mesh.get_active_material(index)
			if material is StandardMaterial3D:
				mesh.set_surface_override_material(index,SkinStyle.uniform_material(material))

func _get_surface(kind:int,color:Color) -> ShaderMaterial:
	var key:=str(kind)+str(color)
	if not surfaces.has(key):
		var material:=ShaderMaterial.new()
		material.shader=SURFACE
		material.set_shader_parameter("kind",kind)
		material.set_shader_parameter("base_color",color)
		surfaces[key]=material
	return surfaces[key]

func _set_surface(node:GeometryInstance3D,kind:int,color:Color) -> void:
	node.material_override=_get_surface(kind,color)
	changed_surfaces+=1

func _set_water(node:GeometryInstance3D) -> void:
	node.material_override=water_mat
	changed_waters+=1

func _exit_tree() -> void:
	surfaces.clear()
	water_mat=null
	env=null

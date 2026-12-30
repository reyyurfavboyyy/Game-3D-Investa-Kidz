extends Node
## Preset anime stylized. Render dan material terpisah dari collision, gameplay dan save.
const SkinStyle=preload("res://scripts/skin_style.gd")
const STYLIZED_GRAPHICS_ENABLED:=SkinStyle.STYLIZED_GRAPHICS_ENABLED
const GLOW_ENABLED:=true
const SHADOW_STRENGTH:=.14
const RIM_STRENGTH:=.13
const WIND_AMPLITUDE:=.012
const SKY=preload("res://shaders/sky_daylight.gdshader")
const SURFACE=preload("res://shaders/stylized_env.gdshader")
const LEGACY_SURFACE=preload("res://shaders/city_surface.gdshader")
const TOON=preload("res://shaders/stylized_toon.gdshader")
const FOLIAGE=preload("res://shaders/stylized_foliage.gdshader")
const WATER=preload("res://shaders/stylized_water.gdshader")
var surfaces:Dictionary={}
var water_mat:ShaderMaterial
var river_mat:ShaderMaterial
var toon_overlay:ShaderMaterial
var toon_materials:Dictionary={}
var foliage_materials:Dictionary={}
var native_materials:Dictionary={}
var window_materials:Dictionary={}
var styled_windows:=0
var styled_actors:=0
var styled_foliage:=0
var styled_buildings:=0
var motion_time:=0.0
var motion_tick:=0.0
var phase_sun:=Vector3(.4,.7,.4).normalized()
var phase_shadow:=Color("#b8c7ee")
var phase_rim:=Color("#fff0d4")
var phase_night:=0.0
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
	sun.directional_shadow_max_distance=92.0 if STYLIZED_GRAPHICS_ENABLED else 100.0
	sun.directional_shadow_split_1=.10
	sun.directional_shadow_split_2=.27
	sun.directional_shadow_split_3=.56
	sun.directional_shadow_blend_splits=true
	sun.shadow_normal_bias=.90
	sun.shadow_bias=.075
	sun.light_angular_distance=0.0 # PCF stabil: hindari noise temporal PCSS pada wajah.
	sun.shadow_blur=1.5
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
	env.adjustment_saturation=1.045 if STYLIZED_GRAPHICS_ENABLED else .96
	advanced=RenderingServer.get_current_rendering_method()=="forward_plus"
	if advanced:
		# AO memberi kontak bayangan di kaki, bangunan dan pojok jalan.
		env.tonemap_mode=Environment.TONE_MAPPER_ACES if STYLIZED_GRAPHICS_ENABLED else Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure=.93
		env.ssao_enabled=true
		env.ssao_radius=.78
		env.ssao_intensity=.72
		env.ssao_power=1.05
		env.ssao_detail=.25
		env.ssao_sharpness=.78
		# Hanya Forward+: satu glow sangat kecil dari sumber HDR, bukan bloom layar penuh.
		env.glow_enabled=STYLIZED_GRAPHICS_ENABLED and GLOW_ENABLED
		env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity=.11
		env.glow_strength=.60
		env.glow_bloom=0.0
		env.glow_hdr_threshold=1.75
		env.glow_hdr_scale=.85
		env.glow_hdr_luminance_cap=4.0
	else:
		env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		env.ssao_enabled=false
		env.glow_enabled=false
	process_mode=Node.PROCESS_MODE_PAUSABLE
	# Shader hanya ditaruh pada objek visual. Resource mesh dan collider dipertahankan.
	var floor_mesh:MeshInstance3D=main.get_node("Floor/MeshInstance3D")
	_set_surface(floor_mesh,0,Color(.32,.53,.29))
	var road:Node=main.get_node("WorldExpansion/RoadNetwork")
	for item in road.get_children():
		if item is MultiMeshInstance3D:
			var mesh:Mesh= item.multimesh.mesh
			var material=mesh.surface_get_material(0)
			if not material is StandardMaterial3D:continue
			var color:Color=material.albedo_color
			if color.is_equal_approx(Color(.18,.22,.26)):
				_set_surface(item,1,Color(.23,.26,.30))
			elif color.is_equal_approx(Color(.55,.58,.57)):
				_set_surface(item,2,Color(.55,.56,.52))
			elif color.is_equal_approx(Color(.76,.79,.75)):
				_set_surface(item,2,Color(.65,.65,.60))
	var plaza:Node=main.get_node("City/Plaza")
	_set_surface(plaza.get_node("PlazaPaving"),3,Color(.68,.65,.57))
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
	if STYLIZED_GRAPHICS_ENABLED:
		toon_overlay=SkinStyle.get_toon_pass()
		apply_actor(main.player.get_node("Visual/ModelPivot"))
		for npc in main.citizens:apply_actor(npc.visual)
		for asset in get_tree().get_nodes_in_group("kenney_assets"):_style_kenney(asset)
		_style_building_walls(main.get_node("WorldExpansion"))
		_style_building_walls(main.get_node("City/Buildings"))
		_style_backdrop(main.get_node("WorldExpansion/WorldBackdrop"))
		apply_phase(sun.global_transform.basis.z.normalized(),0.0,0.0,1.0)

func _get_surface(kind:int,color:Color) -> ShaderMaterial:
	var key:=str(kind)+str(color)
	if not surfaces.has(key):
		var material:=ShaderMaterial.new()
		material.shader=SURFACE if STYLIZED_GRAPHICS_ENABLED else LEGACY_SURFACE
		material.set_shader_parameter("kind",kind)
		material.set_shader_parameter("base_color",color)
		if STYLIZED_GRAPHICS_ENABLED:_phase_material(material)
		surfaces[key]=material
	return surfaces[key]

func _set_surface(node:GeometryInstance3D,kind:int,color:Color) -> void:
	node.material_override=_get_surface(kind,color)
	changed_surfaces+=1

func _set_water(node:GeometryInstance3D) -> void:
	node.material_override=water_mat
	changed_waters+=1

func _simple(source:StandardMaterial3D) -> bool:
	# Tidak mengonversi material yang memuat tekstur atau mode khusus.
	return source.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and source.cull_mode==BaseMaterial3D.CULL_BACK and not source.emission_enabled and not source.subsurf_scatter_enabled and source.albedo_texture==null and source.normal_texture==null and source.roughness_texture==null and source.metallic_texture==null and source.ao_texture==null and not source.vertex_color_use_as_albedo

func _toon(source:StandardMaterial3D) -> ShaderMaterial:
	var key:=str(source.albedo_color)+str(source.roughness)
	if not toon_materials.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=TOON
		mat.set_shader_parameter("base_color",source.albedo_color)
		mat.set_shader_parameter("roughness",source.roughness)
		mat.set_shader_parameter("rim_strength",RIM_STRENGTH)
		_phase_material(mat)
		toon_materials[key]=mat
	return toon_materials[key]

func apply_actor(root:Node3D) -> void:
	if not STYLIZED_GRAPHICS_ENABLED or not is_instance_valid(root):return
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible or mesh.mesh==null or mesh.has_meta("stylized_actor"):continue
		# Mata, mulut dan bingkai yang kecil mempertahankan material asli.
		var label:=String(mesh.name).to_lower()
		if label.begins_with("eye") or label.begins_with("mouth") or label.begins_with("frame"):continue
		var source:Material=mesh.get_active_material(0)
		if mesh.skin!=null:
			# Pass tersedia dari pembuat material skin dan pakaian. Jangan membuat
			# surface override yang akan ikut tertinggal saat mesh outfit berubah.
			pass
		elif source is StandardMaterial3D and _simple(source) and mesh.mesh.get_surface_count()==1:
			mesh.material_override=_toon(source)
		else:
			_attach_toon_pass(mesh)
		mesh.set_meta("stylized_actor",true)
		styled_actors+=1

func _attach_toon_pass(mesh:MeshInstance3D) -> void:
	# Next pass tidak menyebabkan masalah cleanup GeometryInstance.material_overlay
	# pada headless Godot; material dasar tidak diubah, hanya salin resource lokal.
	if mesh.material_override!=null:
		var primary:Material=mesh.material_override
		if primary.next_pass==null:
			var local:=primary.duplicate() as Material
			local.next_pass=toon_overlay
			mesh.material_override=local
		return
	for i in range(mesh.mesh.get_surface_count()):
		var primary:=mesh.get_active_material(i)
		if primary!=null and primary.next_pass==null:
			var local:=primary.duplicate() as Material
			local.next_pass=toon_overlay
			mesh.set_surface_override_material(i,local)

func apply_school(school:Node3D) -> void:
	if not STYLIZED_GRAPHICS_ENABLED:return
	for npc in school.npcs:apply_actor(npc.visual)
	for student in school.seated_students:apply_actor(student)
	if is_instance_valid(school.canteen.vendor):apply_actor(school.canteen.vendor.visual)
	for asset in school.find_children("*","Node3D",true,false):
		if asset.has_meta("kenney_asset"):_style_kenney(asset)

func _native_building(source:StandardMaterial3D) -> StandardMaterial3D:
	# Resource salinan mempertahankan seluruh atlas dan normal/roughness map.
	var key:=source.get_instance_id()
	if not native_materials.has(key):
		var mat:=source.duplicate() as StandardMaterial3D
		mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		if mat.roughness_texture==null:mat.roughness=maxf(mat.roughness,.78)
		if mat.metallic_texture==null:mat.metallic_specular=.19
		native_materials[key]=mat
	return native_materials[key]

func _style_kenney(asset:Node3D) -> void:
	var name_text:=String(asset.get_meta("kenney_asset",""))
	for mesh in asset.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null or mesh.has_meta("stylized_kenney"):continue
		if name_text.begins_with("tree"):
			if mesh.material_override==null and mesh.mesh.get_surface_count()==1:
				var source:=mesh.get_active_material(0) as StandardMaterial3D
				var foliage:=_foliage(source,mesh.mesh.get_aabb())
				if foliage!=null:
					mesh.set_surface_override_material(0,foliage)
					styled_foliage+=1
		elif name_text.begins_with("building"):
			if mesh.material_override is StandardMaterial3D:
				mesh.material_override=_native_building(mesh.material_override)
				styled_buildings+=1
			elif mesh.material_override==null:
				for i in range(mesh.mesh.get_surface_count()):
					var source:=mesh.get_active_material(i) as StandardMaterial3D
					if source!=null:
						mesh.set_surface_override_material(i,_native_building(source))
						styled_buildings+=1
		mesh.set_meta("stylized_kenney",true)

func _style_building_walls(root:Node3D) -> void:
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible or mesh.mesh==null or mesh.mesh.get_surface_count()!=1:continue
		var source:=mesh.get_active_material(0) as StandardMaterial3D
		if source==null or not _simple(source):continue
		var label:=String(mesh.name)
		var window:bool=source.albedo_color.is_equal_approx(Color(.22,.42,.53)) or label in ["GlassL","GlassR"] or (label.begins_with("Upper") and label.ends_with("Glass")) or label.begins_with("SideWindow")
		if window:
			# Hanya bidang kaca solid prosedural. Atlas rumah Kenney tidak dimodifikasi.
			var key:=source.get_instance_id()
			if not window_materials.has(key):
				var mat:=source.duplicate() as StandardMaterial3D
				mat.emission_enabled=true
				mat.emission=Color("#ffd6a2")
				mat.emission_energy_multiplier=0.0
				window_materials[key]=mat
			mesh.material_override=window_materials[key]
			styled_windows+=1
		elif label in ["Walls","Roof","Foundation"] or String(mesh.get_parent().name) in ["Dinding","Atap","Pondasi"]:
			_set_surface(mesh,4,source.albedo_color)

func _foliage(source:StandardMaterial3D,bounds:AABB) -> ShaderMaterial:
	# Texture albedo asli digunakan; bila ada normal/roughness/metallic/AO khusus,
	# tetap gunakan material asli agar detailnya tidak hilang.
	if source==null or source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or source.normal_texture!=null or source.roughness_texture!=null or source.metallic_texture!=null or source.ao_texture!=null or source.emission_enabled:return null
	var key:=str(source.get_instance_id())+str(bounds.position.y)+str(bounds.size.y)
	if not foliage_materials.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=FOLIAGE
		mat.set_shader_parameter("base_color",source.albedo_color)
		mat.set_shader_parameter("use_albedo",source.albedo_texture!=null)
		if source.albedo_texture!=null:mat.set_shader_parameter("albedo_tex",source.albedo_texture)
		mat.set_shader_parameter("use_vertex_color",source.vertex_color_use_as_albedo)
		mat.set_shader_parameter("uv_scale",Vector2(source.uv1_scale.x,source.uv1_scale.y))
		mat.set_shader_parameter("uv_offset",Vector2(source.uv1_offset.x,source.uv1_offset.y))
		mat.set_shader_parameter("base_y",bounds.position.y)
		mat.set_shader_parameter("mesh_height",maxf(.01,bounds.size.y))
		mat.set_shader_parameter("wind_strength",bounds.size.y*WIND_AMPLITUDE)
		mat.set_shader_parameter("daylight",1.0-phase_night)
		mat.set_shader_parameter("motion_time",motion_time)
		foliage_materials[key]=mat
	return foliage_materials[key]

func _style_backdrop(border:Node3D) -> void:
	if not is_instance_valid(border):return
	for item in border.get_children():
		if item is MultiMeshInstance3D and (String(item.name).begins_with("Forest_") or String(item.name).begins_with("Hedge_") or String(item.name).begins_with("Grass_") or String(item.name)=="RiverReeds"):
			var mesh:Mesh=item.multimesh.mesh
			if mesh.get_surface_count()!=1:continue
			var source:=mesh.surface_get_material(0) as StandardMaterial3D
			var foliage:=_foliage(source,mesh.get_aabb())
			if foliage!=null:
				item.material_override=foliage
				styled_foliage+=1
	var river:=border.get_node_or_null("RiverWater") as MeshInstance3D
	if river!=null:
		river_mat=ShaderMaterial.new()
		river_mat.shader=WATER
		river_mat.set_shader_parameter("deep_color",Color("#247c99"))
		river_mat.set_shader_parameter("shallow_color",Color("#58b1b4"))
		river_mat.set_shader_parameter("edge_foam",.72)
		river.material_override=river_mat
		var ripples:=border.get_node_or_null("RiverRipple")
		if ripples!=null:ripples.hide()

func _phase_material(mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("sun_direction",phase_sun)
	mat.set_shader_parameter("shadow_tint",phase_shadow)
	if mat.shader==TOON:mat.set_shader_parameter("rim_tint",phase_rim)

func apply_phase(direction:Vector3,night:float,sunset:float,_dawn:float) -> void:
	if not STYLIZED_GRAPHICS_ENABLED:return
	phase_sun=direction
	phase_night=night
	if advanced:env.tonemap_exposure=lerpf(.93,.83,night)
	phase_shadow=Color("#b9c9f1").lerp(Color("#c3b6ea"),sunset).lerp(Color("#a9bfe6"),night)
	phase_rim=Color("#fff1d4").lerp(Color("#ffd2a0"),sunset).lerp(Color("#b6d5ff"),night)
	for mat in surfaces.values():_phase_material(mat)
	for mat in toon_materials.values():_phase_material(mat)
	for mat in foliage_materials.values():mat.set_shader_parameter("daylight",1.0-night)
	for mat in window_materials.values():mat.emission_energy_multiplier=night*.42+sunset*.08
	if toon_overlay!=null:
		toon_overlay.set_shader_parameter("sun_direction",phase_sun)
		toon_overlay.set_shader_parameter("shadow_tint",Color("#56668c").lerp(Color("#685781"),sunset).lerp(Color("#667d9f"),night))
		toon_overlay.set_shader_parameter("rim_tint",phase_rim)
		toon_overlay.set_shader_parameter("shadow_strength",SHADOW_STRENGTH*(1.0-night*.40))
		toon_overlay.set_shader_parameter("rim_strength",RIM_STRENGTH)

func _process(delta:float) -> void:
	# Tidak menggunakan TIME shader, yang tetap berjalan saat SceneTree dijeda.
	motion_time=fmod(motion_time+delta,3600.0)
	motion_tick+=delta
	if motion_tick<1.0/30.0:return
	motion_tick=0.0
	if water_mat!=null:water_mat.set_shader_parameter("motion_time",motion_time)
	if river_mat!=null:river_mat.set_shader_parameter("motion_time",motion_time)
	for mat in foliage_materials.values():mat.set_shader_parameter("motion_time",motion_time)

func _exit_tree() -> void:
	surfaces.clear()
	toon_materials.clear()
	foliage_materials.clear()
	native_materials.clear()
	window_materials.clear()
	toon_overlay=null
	water_mat=null
	river_mat=null
	env=null

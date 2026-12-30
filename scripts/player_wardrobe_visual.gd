extends RefCounted
## Cosmetics only: keep the real player's Skeleton3D, Skin, AnimationPlayer and collider intact.
## The derived meshes reuse the original vertex/UV skin bind, with a reconstructed clothed back.
const SkinStyle = preload("res://scripts/skin_style.gd")
const UNIFORM_PATH := "res://assets/models/InvestaKidz-Uniform-NoBag.glb"
const CASUAL_PATH := "res://assets/models/InvestaKidz-Casual-NoBag.glb"
const BAG_PATH := "res://assets/models/InvestaKidz-Backpack-Prop.glb"
var model_mesh:MeshInstance3D
var original_mesh:Mesh
var skin_material:Material
var fabric_material:ShaderMaterial
var variants:Dictionary={}
var mode:="uniform_bag"

func configure(player:Node3D) -> bool:
	var pivot:=player.get_node_or_null("Visual/ModelPivot")
	if pivot==null:return false
	for found in pivot.find_children("*","MeshInstance3D",true,false):
		if found.mesh!=null and found.skin!=null:
			model_mesh=found
			break
	if not is_instance_valid(model_mesh):return false
	original_mesh=model_mesh.mesh
	var source:=model_mesh.get_active_material(0)
	skin_material=SkinStyle.uniform_material(source) if source is StandardMaterial3D else source
	fabric_material=ShaderMaterial.new()
	var cloth_shader:=Shader.new()
	# UV2.x carries the original height; the hem remains fixed while animating.
	cloth_shader.code="""
shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec4 shirt_color : source_color = vec4(0.78,0.77,0.75,1.0);
uniform vec4 shorts_color : source_color = vec4(0.47,0.13,0.12,1.0);
void fragment() {
	float is_shirt = smoothstep(0.700,0.704,UV2.x);
	ALBEDO = mix(shorts_color.rgb,shirt_color.rgb,is_shirt);
	ROUGHNESS = 0.85;
	SPECULAR = 0.24;
}
"""
	fabric_material.shader=cloth_shader
	fabric_material.next_pass=SkinStyle.get_toon_pass()
	variants["uniform_bag"]=original_mesh
	mode="uniform_bag"
	return true

func _get_mesh(path:String) -> Mesh:
	if not ResourceLoader.exists(path):return null
	var scene:=load(path) as PackedScene
	if scene==null:return null
	var root:=scene.instantiate()
	var result:Mesh
	for child in root.find_children("*","MeshInstance3D",true,false):
		if child.mesh!=null:
			result=child.mesh
			break
	root.free()
	return result

func apply(new_mode:String) -> bool:
	if not is_instance_valid(model_mesh) or not new_mode in ["uniform_bag","uniform","casual"]:return false
	if not variants.has(new_mode):
		var mesh:=_get_mesh(UNIFORM_PATH if new_mode=="uniform" else CASUAL_PATH)
		if mesh==null:
			push_warning("Pakaian belum diimpor: "+new_mode)
			return false
		variants[new_mode]=mesh
	model_mesh.mesh=variants[new_mode]
	model_mesh.set_surface_override_material(0,skin_material)
	if model_mesh.mesh.get_surface_count()>1:
		fabric_material.set_shader_parameter("shirt_color",Color("#397fae") if new_mode=="casual" else Color("#c5c5bf"))
		fabric_material.set_shader_parameter("shorts_color",Color("#29364d") if new_mode=="casual" else Color("#7d2825"))
		model_mesh.set_surface_override_material(1,fabric_material)
	mode=new_mode
	return true

static func make_bag_prop() -> Node3D:
	# Exterior is extracted from the same blue-yellow original backpack texture.
	# Origin is bottom center; dimensions approximately .45 x .51 x .255 metre.
	var root:=Node3D.new()
	root.name="SchoolBackpack"
	var scene:=load(BAG_PATH) as PackedScene
	if scene!=null:
		root.add_child(scene.instantiate())
		root.set_meta("original_backpack",true)
	# Soft navy rear padding covers the cut mesh's inward-facing side (no skin/rig).
	var pad:=MeshInstance3D.new()
	pad.name="BackPadding"
	var shape:=CapsuleMesh.new()
	shape.radius=.183
	shape.height=.48
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#315482")
	mat.roughness=.85
	shape.material=mat
	pad.mesh=shape
	pad.position=Vector3(0,.25,-.075)
	pad.scale=Vector3(1.14,1,.24)
	root.add_child(pad)
	return root


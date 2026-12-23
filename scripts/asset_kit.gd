extends RefCounted
## Adaptor aset GLB Kenney: visual asli tetap terpisah dari collider.
const BASE := "res://assets/kenney-suburban/"
const BUILDING_TYPES := "abcdefghijklmnopqrstu"
static var scene_cache: Dictionary = {}
static var material_cache: Dictionary = {}

static func building_name(index:int) -> String:
	return "building-type-"+BUILDING_TYPES.substr(posmod(index*5,BUILDING_TYPES.length()),1)

static func _meshes(root:Node3D) -> Array[Node]:
	var result:Array[Node]=[]
	if root is MeshInstance3D: result.append(root)
	result.append_array(root.find_children("*","MeshInstance3D",true,false))
	return result

static func _bounds(parent:Node3D, meshes:Array[Node]) -> AABB:
	var bounds:=AABB()
	var first:=true
	for item in meshes:
		var m:=item as MeshInstance3D
		var relative:=parent.global_transform.affine_inverse()*m.global_transform
		var box:=relative*m.get_aabb()
		bounds=box if first else bounds.merge(box)
		first=false
	return bounds

static func place(parent:Node3D,asset:String,p:Vector3,size:Vector3,variant:int=0,solid:bool=true,uniform:bool=true,yaw:float=0.0) -> Node3D:
	# Instansiasi PackedScene dari GLB asli, bukan menggambar ulang placeholder.
	if not scene_cache.has(asset):
		scene_cache[asset]=load(BASE+asset+".glb")
	var anchor:=Node3D.new()
	anchor.name="Kenney_"+asset.replace("-","_")
	parent.add_child(anchor)
	anchor.position=p
	anchor.rotation.y=yaw
	anchor.set_meta("kenney_asset",asset)
	anchor.add_to_group("kenney_assets")
	var pivot:=Node3D.new()
	pivot.name="Model"
	anchor.add_child(pivot)
	var model:Node3D=scene_cache[asset].instantiate()
	pivot.add_child(model)
	var meshes:=_meshes(model)
	var box:=_bounds(anchor,meshes)
	var factor:=size/box.size
	if uniform:
		var s:=minf(factor.x,minf(factor.y,factor.z))
		factor=Vector3.ONE*s
	pivot.scale=factor
	pivot.position=Vector3(-box.get_center().x,-box.position.y,-box.get_center().z)*factor
	for item in meshes:
		var mesh:=item as MeshInstance3D
		mesh.visibility_range_end=245.0 if asset.begins_with("building") else 160.0
		mesh.set_meta("kenney_visual",true)
		if variant>0:
			var key:=str(variant)
			if not material_cache.has(key):
				var mat:=StandardMaterial3D.new()
				mat.albedo_texture=load(BASE+"Variations/variation-"+["a","b","c"][posmod(variant-1,3)]+".png")
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mat.roughness=.85
				material_cache[key]=mat
			mesh.material_override=material_cache[key]
	if solid:
		# Bentuk segitiga statis dibangun dari vertex visual yang sudah diskalakan.
		# Tidak ada BoxShape besar yang menghalangi ruang kosong di samping rumah.
		var faces:=PackedVector3Array()
		for item in meshes:
			var mesh:=item as MeshInstance3D
			var relative:=anchor.global_transform.affine_inverse()*mesh.global_transform
			for vertex in mesh.mesh.get_faces():
				faces.append(relative*vertex)
		var body:=StaticBody3D.new()
		body.name="Solid"
		anchor.add_child(body)
		var collider:=CollisionShape3D.new()
		collider.name="CollisionShape3D"
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision=true
		collider.shape=shape
		body.add_child(collider)
	var actual:=_bounds(anchor,meshes)
	anchor.set_meta("local_bounds",actual)
	var global_box:=anchor.global_transform*actual
	anchor.set_meta("map_bounds",Rect2(Vector2(global_box.position.x,global_box.position.z),Vector2(global_box.size.x,global_box.size.z)))
	return anchor

static func hide_legacy(node:Node3D) -> void:
	# Visual dan shape pengganti tersedia; nonaktifkan collider lama agar tidak ada tembok gaib.
	for item in node.find_children("*","",true,false):
		if item is MeshInstance3D or item is Label3D: item.hide()
		if item is CollisionShape3D: item.disabled=true

static func marker(parent:Node3D,text:String,p:Vector3) -> void:
	var l:=Label3D.new()
	l.text=text
	l.position=p
	l.font_size=42
	l.pixel_size=.009
	l.outline_size=8
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.visibility_range_end=35.0
	parent.add_child(l)

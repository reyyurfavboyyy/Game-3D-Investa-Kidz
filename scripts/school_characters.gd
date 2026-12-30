extends RefCounted
const SkinStyle=preload("res://scripts/skin_style.gd")
static var outfit_sources:Dictionary={}
static var cloth_shader:Shader
static var school_cloth:ShaderMaterial
## Karakter sekolah: setiap murid mempunyai profil tetap, terpisah dari pemain.
## Model seragam asli tetap dipakai. Mesh salinan mengubah bentuk wajah/rambut,
## sementara skin, UV, skeleton, collision dan klip animasi tetap utuh.

static func _mat(c:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=.82
	return m

static func _part(parent:Node3D, nm:String, mesh:Mesh, pos:Vector3, color:Color, sc:Vector3=Vector3.ONE) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=nm
	n.mesh=mesh
	n.material_override=_mat(color)
	parent.add_child(n)
	n.position=pos
	n.scale=sc
	return n

static func _oval(parent:Node3D,nm:String,pos:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=.5
	m.height=1
	m.radial_segments=16
	m.rings=10
	return _part(parent,nm,m,pos,c,size)

static func _box(parent:Node3D,nm:String,pos:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	return _part(parent,nm,m,pos,c)

static func _cone(parent:Node3D,nm:String,pos:Vector3,top:float,bottom:float,h:float,c:Color, depth:float=1.0) -> MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=top
	m.bottom_radius=bottom
	m.height=h
	m.radial_segments=16
	return _part(parent,nm,m,pos,c,Vector3(1,1,depth))

static func _glasses(parent:Node3D, center:Vector3, spacing:float, radius:float, c:Color) -> void:
	for side in [-1,1]:
		var ring:=TorusMesh.new()
		ring.inner_radius=radius-.009
		ring.outer_radius=radius+.008
		ring.rings=20
		ring.ring_segments=8
		var n:=_part(parent,"Frame",ring,center+Vector3(side*spacing,0,0),c,Vector3(1,.8,1))
		n.rotation.x=PI/2
		_box(parent,"Temple",center+Vector3(side*(spacing+radius),0,.065),Vector3(.014,.014,.14),c)
	_box(parent,"Bridge",center,Vector3(maxf(.025,2*(spacing-radius)),.012,.015),c)

static func _skirt(mesh:ArrayMesh,variant:int,casual:bool=false) -> void:
	# Rok lipit seragam SD, ikut skin panggul/paha yang sudah ada.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=32
	for i in range(count):
		for corner in [[i,0],[i+1,0],[i+1,1],[i,0],[i+1,1],[i,1]]:
			var a:float=float(corner[0])*TAU/count
			var down:bool=corner[1]==1
			var pleat:float=.010 if int(corner[0])%2==0 and down else 0.0
			var rx:float=.25+pleat if down else .218
			var rz:float=.151+pleat if down else .147
			var v:=Vector3(cos(a)*rx,.302 if down else .525,-.052+sin(a)*rz)
			st.set_bones(PackedInt32Array([0,9,12,0]))
			var left:=smoothstep(-.12,.12,v.x)
			var movement:=.62 if down else .0
			st.set_weights(PackedFloat32Array([1-movement,movement*left,movement*(1-left),0]))
			st.add_vertex(v)
	st.generate_normals()
	var mat:=_mat(Color("#30405a") if casual else (Color("#782328") if variant%2==0 else Color("#85272d")))
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.next_pass=SkinStyle.get_toon_pass()
	st.set_material(mat)
	st.commit(mesh)

static func student(model:Node3D, variant:int, girl:bool) -> void:
	model.set_meta("student_variant",variant)
	model.set_meta("student_girl",girl)
	var heads:=model.find_children("*","Skeleton3D",true,false)
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	if heads.is_empty() or meshes.is_empty():return
	var skel:=heads[0] as Skeleton3D
	var part:=meshes[0] as MeshInstance3D
	var src:=part.mesh as ArrayMesh
	if not src:return
	var updated:=_student_mesh(src,variant,girl,"uniform_bag")
	part.mesh=updated
	model.set_meta("student_mesh_instance",part)
	model.set_meta("student_mesh_uniform_bag",updated)
	model.set_meta("student_outfit","uniform_bag")
	model.set_meta("student_bag_carried",true)
	var width:=.86+float(posmod(variant*7,13))*.023
	# Aksesori ikut bone Head ketika berjalan, membaca, atau bicara.
	var head:=BoneAttachment3D.new()
	head.name="HeadAccessories"
	head.bone_name="Head"
	skel.add_child(head)
	var pivot:=Node3D.new()
	head.add_child(pivot)
	pivot.transform=skel.get_bone_global_rest(skel.find_bone("Head")).affine_inverse()
	var hair:=Color("#262324")
	if girl:
		if variant%3==0:
			# Rambut bob sebahu dengan dua sisi membingkai pipi.
			for side in [-1,1]:
				_oval(pivot,"Bob",Vector3(side*.194*width,1.25,.026),Vector3(.14,.37,.23),hair)
			_oval(pivot,"BobBack",Vector3(0,1.30,.098),Vector3(.40,.40,.23),hair)
		elif variant%3==1:
			for side in [-1,1]:
				_oval(pivot,"TwinTail",Vector3(side*.21,1.23,.085),Vector3(.14,.40,.15),hair)
				_oval(pivot,"HairTie",Vector3(side*.21,1.37,.088),Vector3(.15,.055,.16),Color("#e5b36d"))
		else:
			_oval(pivot,"Ponytail",Vector3(0,1.27,.18),Vector3(.18,.42,.20),hair)
			_oval(pivot,"HairTie",Vector3(0,1.43,.15),Vector3(.18,.06,.16),Color("#cd7384"))
		_box(pivot,"HairClip",Vector3(-.145*width,1.405,-.16),Vector3(.074,.022,.025),Color("#e8b454")).rotation.z=.30
	if variant%4==0 or variant%7==0:
		_glasses(pivot,Vector3(0,1.295,-.264),.105*width,.065,Color("#3e3332") if variant%2==0 else Color("#375b73"))

static func teacher(npc:CharacterBody3D,outfit:Color=Color("#b87467"),variant:int=0) -> void:
	# Model dewasa terpisah: Bu Mirna, bukan model warga laki-laki.
	var visual:Node3D=npc.visual
	for old in visual.find_children("*","MeshInstance3D",true,false):old.hide()
	visual.set_meta("school_role","female_teacher")
	var skin:Color=[Color("#bd8866"),Color("#d2a17d"),Color("#9f7155"),Color("#e0b092")][variant%4]
	var hair:=Color("#27201f")
	var blouse:=outfit
	var dark:=Color("#524d59")
	var cream:=Color("#f1dfc8")
	_cone(visual,"LongSkirt",Vector3(0,.52,0),.18,.245,.81,dark,.78)
	_cone(visual,"Waistband",Vector3(0,.935,0),.18,.18,.075,dark,.78)
	_oval(visual,"Blouse",Vector3(0,1.15,0),Vector3(.45,.48,.27),blouse)
	_cone(visual,"BlouseHem",Vector3(0,.99,0),.19,.18,.16,blouse,.76)
	_oval(visual,"Neck",Vector3(0,1.40,0),Vector3(.13,.19,.13),skin)
	for side in [-1,1]:
		var leg:Node3D=npc.legs[0 if side==-1 else 1]
		leg.position=Vector3(side*.10,.36,0)
		_box(leg,"TeacherShoe",Vector3(0,-.285,-.055),Vector3(.15,.13,.24),dark)
		var collar:=_box(visual,"Collar",Vector3(side*.064,1.33,-.13),Vector3(.095,.12,.025),cream)
		collar.rotation.z=side*.36
	_box(visual,"TeacherBadge",Vector3(-.11,1.195,-.145),Vector3(.095,.055,.025),cream)
	_box(visual,"BlouseSeam",Vector3(0,1.15,-.142),Vector3(.014,.24,.012),Color("#93584c"))
	for i in range(2):
		var ap:Node3D=npc.arms[i]
		var side:float=-1.0 if i==0 else 1.0
		ap.position=Vector3(side*.24,1.32,0)
		var sleeve:=_oval(ap,"Sleeve",Vector3(side*.025,-.18,0),Vector3(.15,.39,.15),blouse)
		sleeve.rotation.z=side*.14
		_oval(ap,"Hand",Vector3(side*.047,-.40,0),Vector3(.105,.16,.11),skin)
	var h:Node3D=npc.head_pivot
	h.position=Vector3(0,1.42,0)
	_oval(h,"Face",Vector3(0,.19,-.015),Vector3(.35,.43,.33),skin)
	_oval(h,"HairCap",Vector3(0,.29,.027),Vector3(.38,.33,.36),hair)
	if variant%3==0:_oval(h,"HairBun",Vector3(0,.30,.20),Vector3(.21,.23,.18),hair)
	elif variant%3==1:
		_oval(h,"HairBack",Vector3(0,.08,.095),Vector3(.37,.49,.25),hair)
		for side in [-1,1]:_oval(h,"HairSide",Vector3(side*.16,.08,.045),Vector3(.10,.42,.17),hair)
	else:_oval(h,"Ponytail",Vector3(0,.08,.22),Vector3(.18,.46,.19),hair)
	for side in [-1,1]:
		_oval(h,"Ear",Vector3(side*.17,.18,-.018),Vector3(.075,.105,.075),skin)
		_oval(h,"Earring",Vector3(side*.184,.13,-.03),Vector3(.027,.035,.026),Color("#f2c06b"))
		var fringe:=_oval(h,"SideSweep",Vector3(side*.10,.305,-.118),Vector3(.18,.14,.14),hair)
		fringe.rotation.z=side*.35
		_oval(h,"EyeWhite",Vector3(side*.073,.205,-.161),Vector3(.095,.055,.045),cream)
		_oval(h,"Iris",Vector3(side*.073,.205,-.184),Vector3(.041,.046,.025),Color("#4c3129"))
		_oval(h,"Pupil",Vector3(side*.073,.205,-.197),Vector3(.023,.030,.012),Color("#1e1a1b"))
		_oval(h,"EyeHighlight",Vector3(side*.073-.007,.216,-.204),Vector3(.012,.013,.007),Color.WHITE)
		_oval(h,"Brow",Vector3(side*.073,.253,-.16),Vector3(.09,.019,.023),hair).rotation.z=side*.13
	_oval(h,"Nose",Vector3(0,.165,-.177),Vector3(.064,.075,.063),skin)
	_oval(h,"Lips",Vector3(0,.105,-.157),Vector3(.10,.028,.034),Color("#8a4948"))
	if variant%2==0:_glasses(h,Vector3(0,.205,-.207),.073,.059,Color("#533d48"))
	npc.get_node("NameLabel").position.y=2.10
	npc.get_node("Hint").position.y=2.38
	npc.marker.position.y=2.52
	var col:=npc.get_node("SolidCollision") as CollisionShape3D
	var shape:=col.shape.duplicate() as CapsuleShape3D
	shape.height=1.93
	col.shape=shape
	col.position.y=.965

# Source mesh memakai skeleton, skin dan UV yang sama persis dengan InvestaStudent-Rigged.
# Buat varian muka/rambut di atas model tanpa tas, bukan mengganti model anak dengan wajah pemain.
static func _outfit_source(outfit:String) -> ArrayMesh:
	if outfit_sources.has(outfit):return outfit_sources[outfit]
	var path:String="res://assets/models/InvestaKidz-Casual-NoBag.glb" if outfit=="casual" else "res://assets/models/InvestaKidz-Uniform-NoBag.glb"
	var packed:=load(path) as PackedScene
	if not packed:return null
	var root:=packed.instantiate()
	var result:ArrayMesh
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh is ArrayMesh:
			result=mesh.mesh
			break
	root.free()
	if result:outfit_sources[outfit]=result
	return result

static func _fabric_for(outfit:String,variant:int) -> ShaderMaterial:
	if outfit=="uniform" and school_cloth:return school_cloth
	if cloth_shader==null:
		cloth_shader=Shader.new()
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
	var material:=ShaderMaterial.new()
	material.shader=cloth_shader
	material.next_pass=SkinStyle.get_toon_pass()
	if outfit=="casual":
		var colors:Array[Color]=[Color("#3b8b81"),Color("#c77d45"),Color("#397fae"),Color("#a66c88")]
		material.set_shader_parameter("shirt_color",colors[posmod(variant,colors.size())])
		material.set_shader_parameter("shorts_color",Color("#29364d"))
	else:
		material.set_shader_parameter("shirt_color",Color("#c5c5bf"))
		material.set_shader_parameter("shorts_color",Color("#7d2825"))
		school_cloth=material
	return material

static func set_student_outfit(model:Node3D,outfit:String) -> bool:
	if not is_instance_valid(model) or outfit not in ["uniform_bag","uniform","casual"]:return false
	if not model.has_meta("student_mesh_instance"):return false
	var part:=model.get_meta("student_mesh_instance") as MeshInstance3D
	if not is_instance_valid(part):return false
	var key:="student_mesh_"+outfit
	var mesh:ArrayMesh=model.get_meta(key) as ArrayMesh if model.has_meta(key) else null
	if mesh==null:
		var source:=_outfit_source(outfit)
		if source==null:return false
		mesh=_student_mesh(source,int(model.get_meta("student_variant",0)),bool(model.get_meta("student_girl",false)),outfit)
		model.set_meta(key,mesh)
	part.mesh=mesh
	model.set_meta("student_outfit",outfit)
	model.set_meta("student_bag_carried",outfit=="uniform_bag")
	return true

static func _student_mesh(src:ArrayMesh,variant:int,girl:bool,outfit:String) -> ArrayMesh:
	var width:=.86+float(posmod(variant*7,13))*.023
	var length:=.90+float(posmod(variant*5+3,11))*.021
	var jaw:=.84+float(posmod(variant*3+1,9))*.045
	var hair_style:=posmod(variant,5)
	var head_height:=1.36
	var updated:=ArrayMesh.new()
	for s in range(src.get_surface_count()):
		var arr:=src.surface_get_arrays(s)
		var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
		var mat:=src.surface_get_material(s) as StandardMaterial3D
		var img:Image=mat.albedo_texture.get_image() if mat and mat.albedo_texture else null
		if img and img.is_compressed():img.decompress()
		var cols:=PackedColorArray()
		cols.resize(verts.size())
		var tone:Color=[Color(1,1,1),Color(.82,.72,.66),Color(.94,.85,.77),Color(.70,.64,.59),Color(.96,.94,.85)][posmod(variant,5)]
		for i in range(verts.size()):
			var v:=verts[i]
			cols[i]=Color.WHITE
			if img and (v.y>1.08 or absf(v.x)>.28 or (v.y>.19 and v.y<.31)):
				var tc:=img.get_pixel(clampi(int(uv[i].x*img.get_width()),0,img.get_width()-1),clampi(int(uv[i].y*img.get_height()),0,img.get_height()-1))
				if tc.r>tc.g*1.12 and tc.g>tc.b*1.05 and tc.r>.28:cols[i]=tone
			# Bentuk pipi, jarak mata, dan hidung berbeda dengan deformasi lokal halus.
			if v.y>1.13 and v.y<1.40 and v.z<-.13:
				var eye:=exp(-pow((v.y-1.29)/.065,2.0))*exp(-pow((absf(v.x)-.10)/.085,2.0))
				v.x+=signf(v.x)*eye*float(posmod(variant*3,7)-3)*.009
				var nose:=exp(-pow(v.x/.054,2.0)-pow((v.y-1.235)/.066,2.0))
				v.z+=nose*float(posmod(variant*5,7)-3)*.009
			var blend:=smoothstep(1.025,1.13,v.y)
			var chin:=1.0-smoothstep(1.12,1.29,v.y)
			var sx:=lerpf(1.0,width*lerpf(1.0,jaw,chin),blend)
			var sy:=lerpf(1.0,length,blend)
			var sz:=lerpf(1.0,.94+float(posmod(variant*11,7))*.024,blend)
			v.x*=sx
			v.y=lerpf(v.y,head_height+(v.y-head_height)*sy,blend)
			v.z*=sz
			# Ubah siluet rambut asli, bukan hanya warna seragam.
			var crown:=smoothstep(1.35,1.52,v.y)
			var flatten:float=[.0,.085,.035,.105,.055][hair_style]
			if girl:flatten=maxf(flatten,.07)
			v.y-=crown*flatten
			v.x+=crown*float(hair_style-2)*.013
			verts[i]=v
			if i<normals.size():normals[i]=Vector3(normals[i].x/sx,normals[i].y/sy,normals[i].z/sz).normalized()
		arr[Mesh.ARRAY_VERTEX]=verts
		arr[Mesh.ARRAY_NORMAL]=normals
		arr[Mesh.ARRAY_COLOR]=cols
		updated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		if outfit!="uniform_bag" and s==1:
			updated.surface_set_material(s,_fabric_for(outfit,variant))
		elif mat:
			var local_mat:=SkinStyle.uniform_material(mat)
			local_mat.vertex_color_use_as_albedo=true
			updated.surface_set_material(s,local_mat)
		else:updated.surface_set_material(s,src.surface_get_material(s))
	if girl:_skirt(updated,variant,outfit=="casual")
	return updated

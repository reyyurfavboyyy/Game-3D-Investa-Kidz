extends RefCounted
const Motion=preload("res://scripts/character_motion.gd")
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

static func _glasses(parent:Node3D, center:Vector3, spacing:float, radius:float, c:Color, pupil:bool=false) -> void:
	for side in [-1,1]:
		var ring:=TorusMesh.new()
		ring.inner_radius=radius-.009
		ring.outer_radius=radius+.008
		ring.rings=20
		ring.ring_segments=8
		var n:=_part(parent,"Frame",ring,center+Vector3(side*spacing,0,0),c,Vector3(1,.8,1))
		n.rotation.x=PI/2
		_box(parent,"Temple",center+Vector3(side*(spacing+radius+(.022 if pupil else 0.0)),0,.122 if pupil else .065),Vector3(.014,.014,.252 if pupil else .14),c).rotation.y=side*.18 if pupil else 0.0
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
	var mat:=_mat(Color("#443353") if casual else (Color("#782328") if variant%2==0 else Color("#85272d")))
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.next_pass=SkinStyle.get_toon_pass()
	st.set_material(mat)
	st.commit(mesh)

# ID tokoh tidak berubah saat peran tugas berganti atau saat bertemu di kota.
const NAMED_PUPILS:={"Dina":30,"Fajar":31,"Lala":32,"Bimo":33,"Ari":34,"Tari":35,"Raka":40,"Siti":41,"Nisa":42}
const RAKA:=40
const DINA:=30
const HAIR_COLORS:=[Color("#2c2330"),Color("#432b24"),Color("#241e23"),Color("#393038"),Color("#2b2020")]
const ACCENTS:=[Color("#efaa31"),Color("#d3656b"),Color("#5596aa"),Color("#8b78c0"),Color("#eab588")]

static func _width(id:int) -> float:
	return 1.06 if id==RAKA else .86+float(posmod(id*7,13))*.023

static func _face_length(id:int) -> float:
	return .92 if id==RAKA else .90+float(posmod(id*5+3,11))*.021

static func _depth(id:int) -> float:
	return .94+float(posmod(id*11,7))*.024

static func _haircut(id:int,girl:bool) -> String:
	if girl:
		if id in [DINA,4,26]:return "double_bun"
		if id in [32,2,24]:return "bob"
		if id in [41,0,6]:return "pigtails"
		return "ponytail"
	if id in [RAKA,7]:return "curls"
	if id in [31,5,11]:return "side_part"
	if id in [33,3]:return "crop"
	return "quiff"

# Semua bagian rambut sewarna disatukan sekali, bukan satu draw call per ikal.
static func _lock(st:SurfaceTool,shape:SphereMesh,p:Vector3,size:Vector3,roll:float=0.0) -> void:
	var pose:=Transform3D(Basis(Vector3.BACK,roll).scaled_local(size),p)
	st.append_from(shape,0,pose)

static func _hair(pivot:Node3D,id:int,cut:String) -> void:
	var st:=SurfaceTool.new()
	var ball:=SphereMesh.new()
	ball.radius=.5
	ball.height=1.0
	ball.radial_segments=10
	ball.rings=6
	var color:Color=Color("#372423") if id==RAKA else HAIR_COLORS[posmod(id,HAIR_COLORS.size())]
	var accent:Color=ACCENTS[posmod(id,ACCENTS.size())]
	var sign_x:=1.0 if id%3==1 else -1.0
	# Mahkota menutup ujung rambut runcing lama, tanpa menyentuh mata atau telinga.
	_lock(st,ball,Vector3(0,1.405,-.038),Vector3(.475,.304,.448))
	_lock(st,ball,Vector3(0,1.32,.059),Vector3(.432,.382,.282))
	for side in [-1,1]:
		_lock(st,ball,Vector3(side*.185,1.349,-.054),Vector3(.109,.212,.25),side*.16)
	match cut:
		"curls":
			for i in range(11):
				var a:=TAU*float(i)/11.0
				var r:=.167+.024*cos(3.0*a)
				_lock(st,ball,Vector3(.185*cos(a),1.424+.022*sin(4.0*a),-.042+.174*sin(a)),Vector3(r*1.1,r*.98,r))
			for i in range(6):
				var a:=TAU*float(i)/6.0
				_lock(st,ball,Vector3(.114*cos(a),1.514+.014*sin(3*a+.6),-.042+.12*sin(a)),Vector3(.18,.164,.18))
			_lock(st,ball,Vector3(0,1.55,-.045),Vector3(.19,.147,.19))
		"side_part":
			_lock(st,ball,Vector3(-.085*sign_x,1.417,-.197),Vector3(.323,.145,.161),.35*sign_x)
			_lock(st,ball,Vector3(.154*sign_x,1.421,-.147),Vector3(.174,.132,.154),-.45*sign_x)
		"crop":
			_lock(st,ball,Vector3(0,1.419,-.156),Vector3(.44,.157,.249))
		"quiff":
			for i in range(3):
				_lock(st,ball,Vector3((i-1)*.112,1.485+.028*i,-.108),Vector3(.161,.221,.272),-.54)
		"double_bun","pigtails":
			var high:=cut=="double_bun"
			for side in [-1,1]:
				var pos:=Vector3(side*.219,1.517 if high else 1.22,.06)
				_lock(st,ball,pos,Vector3(.19,.19,.19) if high else Vector3(.15,.38,.164),side*.22)
				_oval(pivot,"Ribbon",Vector3(side*.185,1.451 if high else 1.353,.048),Vector3(.143,.07,.165),accent).rotation.z=side*.42
		"bob":
			for side in [-1,1]:
				_lock(st,ball,Vector3(side*.193,1.26,.001),Vector3(.138,.414,.278))
			_lock(st,ball,Vector3(0,1.265,.102),Vector3(.437,.406,.197))
		"ponytail":
			_lock(st,ball,Vector3(0,1.333,.194),Vector3(.227,.425,.196))
			_oval(pivot,"Ribbon",Vector3(0,1.463,.147),Vector3(.212,.088,.18),accent)
	if cut in ["bob","double_bun","ponytail","pigtails"]:
		for i in range(3):
			_lock(st,ball,Vector3((i-1)*.115,1.426+.008*i,-.194+.023*absf(i-1)),Vector3(.194,.173,.14),sign_x*.22)
		_oval(pivot,"HairClip",Vector3(-.154*sign_x,1.419,-.232),Vector3(.092,.037,.033),accent).rotation.z=.50*sign_x
	var hair_mesh:=st.commit()
	_part(pivot,"StudentHair",hair_mesh,Vector3.ZERO,color)

static func student(model:Node3D, variant:int, girl:bool) -> void:
	model.set_meta("student_variant",variant)
	model.set_meta("student_girl",girl)
	var heads:=model.find_children("*","Skeleton3D",true,false)
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	if heads.is_empty() or meshes.is_empty():return
	var skel:=heads[0] as Skeleton3D
	var anims:=model.find_children("*","AnimationPlayer",true,false)
	if not anims.is_empty():Motion.install(anims[0],skel,str(variant))
	var part:=meshes[0] as MeshInstance3D
	var src:=part.mesh as ArrayMesh
	if not src:return
	var updated:=_student_mesh(src,variant,girl,"uniform_bag")
	part.mesh=updated
	model.set_meta("student_mesh_instance",part)
	model.set_meta("student_mesh_uniform_bag",updated)
	model.set_meta("student_outfit","uniform_bag")
	model.set_meta("student_bag_carried",true)
	var cut:=_haircut(variant,girl)
	model.set_meta("student_haircut",cut)
	var head:=BoneAttachment3D.new()
	head.name="HeadAccessories"
	head.bone_name="Head"
	skel.add_child(head)
	var pivot:=Node3D.new()
	head.add_child(pivot)
	# Sesuaikan aksesori dengan bentuk kepala yang sama pada setiap pakaian.
	var scale_head:=Vector3(_width(variant),_face_length(variant),_depth(variant))
	var rest:=Transform3D(Basis.from_scale(scale_head),Vector3(0,1.36*(1.0-scale_head.y),0))
	pivot.transform=skel.get_bone_global_rest(skel.find_bone("Head")).affine_inverse()*rest
	_hair(pivot,variant,cut)
	if variant in [RAKA,32,35,4,9,26]:
		var spacing:=.092+float(posmod(variant*3,7)-3)*.007
		_glasses(pivot,Vector3(0,1.265,-.258),spacing,.065,Color("#263046") if variant==RAKA else Color("#543642"),true)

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
uniform bool striped=false;
void fragment() {
	float is_shirt = smoothstep(0.700,0.704,UV2.x);
	ALBEDO = mix(shorts_color.rgb,shirt_color.rgb,is_shirt);
	if (striped) {
		float stripe=1.0-smoothstep(0.022,0.026,abs(UV2.x-0.885));
		ALBEDO=mix(ALBEDO,vec3(0.96,0.81,0.53),stripe);
	}
	ROUGHNESS = 0.85;
	SPECULAR = 0.24;
}
"""
	var material:=ShaderMaterial.new()
	material.shader=cloth_shader
	material.next_pass=SkinStyle.get_toon_pass()
	if outfit=="casual":
		# Kaus biru dan celana navy adalah kombinasi khusus pemain.
		var shirt:=Color("#e47732") if variant==RAKA else (Color("#9b5e9b") if variant==DINA else Color("#338173"))
		material.set_shader_parameter("shirt_color",shirt)
		material.set_shader_parameter("striped",variant==RAKA)
		material.set_shader_parameter("shorts_color",Color("#414739") if variant==RAKA else Color("#443353"))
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
	var width:=_width(variant)
	var length:=_face_length(variant)
	var jaw:=.84+float(posmod(variant*3+1,9))*.045
	var depth:=_depth(variant)
	var eye_scale:=.86+float(posmod(variant*3,5))*.065
	var eye_offset:=float(posmod(variant*3,7)-3)*.007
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
				var eye:=exp(-pow((v.y-1.265)/.069,2.0))*exp(-pow((absf(v.x)-.092)/.073,2.0))
				v.x+=signf(v.x)*eye*eye_offset
				v.y+=(v.y-1.265)*eye*(eye_scale-1.0)
				var nose:=exp(-pow(v.x/.054,2.0)-pow((v.y-1.235)/.066,2.0))
				v.z+=nose*float(posmod(variant*5,7)-3)*.009
			var blend:=smoothstep(1.025,1.13,v.y)
			var chin:=1.0-smoothstep(1.12,1.29,v.y)
			var sx:=lerpf(1.0,width*lerpf(1.0,jaw,chin),blend)
			var sy:=lerpf(1.0,length,blend)
			var sz:=lerpf(1.0,depth,blend)
			v.x*=sx
			v.y=lerpf(v.y,head_height+(v.y-head_height)*sy,blend)
			v.z*=sz
			# Padatkan hanya puncak rambut bawaan. Hindari lipatan/balik normal.
			var crown:=smoothstep(1.307,1.39,v.y)
			v.x*=1.0-.27*crown
			v.z=lerpf(v.z,(v.z+.04)*.67-.04,crown)
			if v.y>1.37:v.y=1.37+(v.y-1.37)*.46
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

extends RefCounted
## Tubuh warga dewasa. Bagian ber-UV diambil dari GLB lokal; pakaian dijahit
## sebagai permukaan berprofil. Pivot lama tetap menggerakkan tangan dan barang.
const Motion=preload("res://scripts/character_motion.gd")
const SkinStyle=preload("res://scripts/skin_style.gd")
const HUMAN=preload("res://assets/models/InvestaKidz-Casual-NoBag.glb")
static var hero_height:=0.0
const PANTS:=[Color("#243752"),Color("#43404c"),Color("#3b4855"),Color("#614536"),Color("#314942")]
const TONES:=[Color.WHITE,Color("#e5baa0"),Color("#d9a685"),Color("#ffdfc2"),Color("#f2c3ad")]
const ACCENT:=[Color("#f8bc44"),Color("#fff0cd"),Color("#8dd9db"),Color("#e98562")]
const PEOPLE:=["Pak Deni","Bu Mirna","Pak Arif","Bu Rini","Bu Tia","Bu Rani","Pak Budi","Kak Ardi","Bu Sari","Pak Fajar","Kak Maya","Kak Nanda","Bu Intan","Pak Joko","Kak Lestari","Kak Bayu","Kak Wulan","Kak Dimas","Bu Nining","Kak Rini","Pak Rio","Kak Rafi","Kak Sinta","Pak Yoga","Kak Aji","Kak Rere"]
static func player_height() -> float:
	if hero_height==0.0:
		var model:=preload("res://assets/models/InvestaKidz-Uniform-Rigged.glb").instantiate()
		var body:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		hero_height=body.get_aabb().size.y
		model.free()
	return hero_height

static var parts:Dictionary={}
static var cloth_material:StandardMaterial3D
var visual:Node3D
var arms:Array[Node3D]
var legs:Array[Node3D]
var head:Node3D
var shoes:Array[MeshInstance3D]=[]
var torso:MeshInstance3D
var height:=0.0
var stage:=false

# Pisahkan segitiga kepala, telapak tangan dan sepatu sekali saja.
# Batas ini khusus atlas InvestaKidz-Casual-NoBag, bukan koordinat dunia.
static func _read_atlas() -> void:
	var scene:=HUMAN.instantiate()
	var source:ArrayMesh=scene.find_children("*","MeshInstance3D",true,false)[0].mesh
	var a:=source.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var mat:=SkinStyle.uniform_material(source.surface_get_material(0))
	for key in ["Face","HandL","HandR","FootL","FootR"]:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var side:=1.0 if key.ends_with("R") else -1.0
		var basis_local:=Basis.IDENTITY
		var center:=Vector3(0,1.062,-.041)
		if key.begins_with("Hand"):
			center=Vector3(side*.425,.68,-.063)
			basis_local=Basis(Vector3.BACK,-side*.55)
		elif key.begins_with("Foot"):center=Vector3(side*.115,.00056,-.036)
		for j in range(0,indices.size(),3):
			var p:Vector3=(vertices[indices[j]]+vertices[indices[j+1]]+vertices[indices[j+2]])/3
			if key=="Face":
				if p.y<1.02:continue
			elif key.begins_with("Hand"):
				if p.x*side<.375 or p.y>.696 or p.y<.46:continue
			elif p.x*side<=0 or p.y>.173:continue
			for k in range(j,j+3):
				var i:=indices[k]
				var v:=vertices[i]
				if key=="Face":
					# Sisakan wajah, telinga, alis dan UV; bagian atas di bawah gaya rambut.
					v.y=minf(v.y,1.37)
					v.x*=1.0-.25*smoothstep(1.32,1.39,v.y)
				st.set_uv(uv[i])
				st.set_normal(basis_local*normals[i])
				st.add_vertex(basis_local*(v-center))
		st.index()
		st.set_material(mat)
		parts[key]=st.commit()
	scene.free()

# Bedakan pipi, rahang dan jarak mata sedikit pada salinan vertex GLB.
# UV, warna atlas dan skala node tetap utuh. Lima variasi untuk seluruh kota.
static func _face_variant(index:int) -> ArrayMesh:
	var key:="Face"+str(index)
	if parts.has(key):return parts[key]
	var arr:Array=parts["Face"].surface_get_arrays(0)
	var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v:=verts[i]
		var jaw:=smoothstep(.01,.09,v.y)*(1.0-smoothstep(.10,.245,v.y))
		var eye:=exp(-pow((v.y-.20)/.057,2.0)-pow((absf(v.x)-.092)/.054,2.0))
		v.x*=1.0+jaw*(.044*(index-1))
		v.x+=signf(v.x)*float(index-2)*.003*eye
		v.y+=eye*(v.y-.20)*(.04*index-.16)
		verts[i]=v
	arr[Mesh.ARRAY_VERTEX]=verts
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,parts["Face"].surface_get_material(0))
	parts[key]=mesh
	return mesh

static func _node(parent:Node3D,label:String,mesh:Mesh,p:Vector3=Vector3.ZERO) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.name=label
	item.mesh=mesh
	item.position=p
	parent.add_child(item)
	return item

static func _cloth() -> SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if cloth_material==null:
		cloth_material=StandardMaterial3D.new()
		cloth_material.vertex_color_use_as_albedo=true
		cloth_material.vertex_color_is_srgb=true
		cloth_material.roughness=.85
		cloth_material.next_pass=SkinStyle.get_toon_pass()
	st.set_material(cloth_material)
	return st

# Irisan [tinggi, lebar setengah, kedalaman setengah, geser X, geser Z].
static func _profile(st:SurfaceTool,rows:Array,tone:Color) -> void:
	const N:=14
	var strip:=PackedVector3Array()
	for row in rows:
		for j in N:
			var a:=TAU*j/N
			strip.append(Vector3(row[1]*cos(a)+row[3],row[0],row[2]*sin(a)+row[4]))
	st.set_color(tone)
	for i in range(rows.size()-1):
		for j in N:
			var u:=i*N+j
			var v:=i*N+(j+1)%N
			for idx in [u,v+N,u+N,u,v,v+N]:st.add_vertex(strip[idx])

static func _panel(st:SurfaceTool,points:Array,color:Color) -> void:
	st.set_color(color)
	for i in range(1,points.size()-1):
		for j in [0,i+1,i]:st.add_vertex(points[j])

static func _finish(st:SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.index()
	return st.commit()

func build(root:Node3D,shoulders:Array[Node3D],hips:Array[Node3D],neck:Node3D,id:int,female:bool,shirt:Color,stylist:Script) -> void:
	if parts.is_empty():_read_atlas()
	visual=root
	arms=shoulders
	legs=hips
	head=neck
	stage=id==3
	for old in visual.find_children("*","MeshInstance3D",true,false):old.hide()
	visual.scale=Vector3.ONE
	var wide:=.226 if female else .26
	var bottoms:Color=PANTS[id%PANTS.size()]
	var accent:Color=ACCENT[id%ACCENT.size()]
	var skin:Color=TONES[id%TONES.size()]
	var jacket:=(id%3==0 or id==2) and not stage
	var polo:=id%3==2 and id!=2
	match id:
		0:shirt=Color("#246672")
		1:shirt=Color("#b45e4d")
		2:shirt=Color("#24426a")
		3:shirt=Color("#218577")
		4:shirt=Color("#945278")
		5:shirt=Color("#c87b38")
	var face_mat:StandardMaterial3D=parts["Face"].surface_get_material(0).duplicate()
	face_mat.albedo_color=skin
	var top:=_cloth()
	_profile(top,[[.88,.16,.12,0,0],[.96,.22,.154,0,0],[1.08,.208,.146,0,0]],bottoms)
	_profile(top,[[1.025,.218,.153,0,0],[1.058,.22,.155,0,0]],bottoms.darkened(.4))
	_profile(top,[[1.045,.219,.158,0,0],[1.105,.224,.16,0,0],[1.25,wide*.85,.15,0,0],[1.45,wide,.178,0,-.006],[1.56,wide,.149,0,0],[1.61,wide*.72,.116,0,0],[1.654,.08,.08,0,0],[1.655,.001,.001,0,0]],shirt)
	_profile(top,[[1.60,.082,.076,0,0],[1.76,.071,.078,0,-.005]],Color("#b17353")*skin)
	_profile(top,[[1.59,.126,.112,0,0],[1.654,.092,.091,0,0]],Color("#fff0d4"))
	for s in [-1.0,1.0]:
		var lapel:=[Vector3(0,1.522,-.185),Vector3(.068*s,1.641,-.111),Vector3(.125*s,1.594,-.141),Vector3(.078*s,1.495,-.186)]
		if s<0:lapel.reverse()
		if not polo:_panel(top,lapel,Color("#fff0df"))
		if jacket:
			var edge:=[Vector3(.100*s,1.58,-.137),Vector3(.173*s,1.546,-.147),Vector3(0,1.255,-.193)]
			if s<0:edge.reverse()
			_panel(top,edge,shirt.darkened(.4))
	if polo:
		_profile(top,[[1.35,wide*.942,.176,0,-.007],[1.409,wide*.99,.181,0,-.007]],accent)
	if jacket:
		_panel(top,[Vector3(-.019,1.52,-.192),Vector3(.019,1.52,-.192),Vector3(.038,1.312,-.195),Vector3(0,1.265,-.195),Vector3(-.038,1.312,-.195)],accent)
	for j in 3:
		if jacket or polo:continue
		var y:=1.2+j*.103
		var z:float=[-.16,-.175,-.19][j]
		_panel(top,[Vector3(-.012,y,z),Vector3(0,y+.014,z),Vector3(.012,y,z),Vector3(0,y-.014,z)],accent)
	if not stage and (id<7 or id%4==0):
		_panel(top,[Vector3(.068,1.48,-.185),Vector3(.173,1.48,-.156),Vector3(.173,1.417,-.156),Vector3(.068,1.417,-.185)],Color("#ffeacf"))
		_panel(top,[Vector3(.075,1.47,-.187),Vector3(.165,1.47,-.161),Vector3(.165,1.451,-.161),Vector3(.075,1.451,-.187)],accent.darkened(.25))
	if stage:
		_panel(top,[Vector3(-.132,1.485,-.195),Vector3(.132,1.485,-.195),Vector3(.192,.82,-.208),Vector3(-.192,.82,-.208)],Color("#ffe1a8"))
		_panel(top,[Vector3(-.091,1.11,-.213),Vector3(.091,1.11,-.213),Vector3(.076,.99,-.213),Vector3(-.076,.99,-.213)],shirt)
	torso=_node(visual,"Busana",_finish(top))
	for i in 2:
		var s:=float(i*2-1)
		var suffix:="L" if i==0 else "R"
		var arm:=arms[i]
		arm.position=Vector3(s*wide,1.51,0)
		var sleeve:=_cloth()
		_profile(sleeve,[[-.53,.059,.061,s*.095,-.089],[-.425,.071,.073,s*.088,-.034],[-.30,.077,.078,s*.069,.016],[-.13,.092,.094,s*.036,.013],[0,.094,.108,0,0],[.058,.071,.086,-s*.025,0],[.082,.001,.001,-s*.052,0]],shirt)
		_profile(sleeve,[[-.554,.062,.064,s*.095,-.1],[-.509,.066,.068,s*.095,-.08]],accent if id%2 else shirt.darkened(.25))
		_node(arm,"Lengan",_finish(sleeve))
		var hand:=_node(arm,"Jari",parts["Hand"+suffix],Vector3(s*.095,-.54,-.097))
		hand.material_override=face_mat
		hand.rotation.x=.27
		var leg:=legs[i]
		leg.position=Vector3(.112*s,.974,0)
		var pants:=_cloth()
		_profile(pants,[[-.848,.088,.094,0,0],[-.77,.082,.087,0,0],[-.54,.089,.1,0,-.013],[-.45,.093,.107,0,-.025],[-.32,.1,.117,0,-.01],[-.16,.114,.133,0,0],[0,.116,.143,0,0],[.037,.091,.11,0,0]],bottoms)
		_profile(pants,[[-.852,.09,.097,0,0],[-.814,.091,.097,0,0]],bottoms.darkened(.24))
		_node(leg,"Celana",_finish(pants))
		shoes.append(_node(leg,"Sepatu",parts["Foot"+suffix],Vector3(0,-.974,0)))
	head.position=Vector3(0,1.675,0)
	var face:=_node(head,"Wajah",_face_variant(id%5))
	face.material_override=face_mat
	var cap:=Node3D.new()
	head.add_child(cap)
	cap.position=Vector3(0,-1.062,.041)
	var cut:String=["bob","bob","bob","ponytail","ponytail"][id%5] if female else ["side_part","quiff","crop","curls"][id%4]
	stylist._hair(cap,60+id,cut)
	if id in [0,2,9,13,23]:
		# Kumis tipis mengikuti kontur bibir atas.
		var detail:=_cloth()
		for s in [-1.0,1.0]:
			var strip:=[Vector3(0,.116,-.226),Vector3(s*.039,.112,-.218),Vector3(s*.059,.089,-.205),Vector3(s*.017,.098,-.218),Vector3(0,.101,-.225)]
			if s<0:strip.reverse()
			_panel(detail,strip,Color("#402921"))
		_node(head,"Kumis",_finish(detail))
	if id in [0,1,5,6,11,14,17,20,25,28,31]:
		stylist._glasses(cap,Vector3(0,1.265,-.258),.092,.065,Color("#2e3642"),true)
	var raw:=0.0
	for item in head.find_children("*","MeshInstance3D",true,false):
		if item.visible:raw=maxf(raw,(visual.global_transform.affine_inverse()*item.global_transform*item.get_aabb()).end.y)
	var ratio:float=(1.355+.009*(id%5)) if female else (1.429+.010*(id%6))
	height=ratio*player_height()
	visual.scale=Vector3.ONE*height/raw
	visual.set_meta("actor_height",height)
	visual.set_meta("adult_source",HUMAN.resource_path)
	visual.set_meta("adult_style",id)

func plant(surface:float) -> void:
	# Tempelkan telapak terbawah, bukan koordinat Y CharacterBody3D.
	var floor_y:=INF
	for shoe in shoes:
		var local:Transform3D=shoe.get_parent().transform*shoe.transform
		floor_y=minf(floor_y,(local*shoe.get_aabb()).position.y)
	visual.position.y=surface-(visual.get_parent() as Node3D).global_position.y-floor_y*visual.scale.y

func update(npc:CharacterBody3D) -> void:
	var scene:=npc.get_tree().current_scene
	var at:=npc.global_position
	var level:=at.y
	if stage:level=at.y-.01
	elif scene:
		var school:=scene.get_node_or_null("SchoolCampus") as Node3D
		var roads:=scene.get_node_or_null("WorldExpansion/RoadNetwork") as Node3D
		if school and absf(at.z-school.global_position.z)<28:level=Motion._surface(school,at,true)
		elif roads:level=Motion._surface(roads,at,false)
	plant(level)
	torso.position.y=.005*sin(npc.phase*.21)

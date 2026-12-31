extends Node3D
## Seluruh posisi lokal terhadap kampus. Hanya perabot di tepi memakai box solid.
const TILE:=Color("#bd5438")
const TRIM:=Color("#fff1d5")
const NAVY:=Color("#244762")
const TEAL:=Color("#176963")
const TIMBER:=Color("#874b30")
const HONEY:=Color("#cd8950")
const GOLD:=Color("#ffc861")
const RED:=Color("#db5142")
const FLAG_POS:=Vector3(-14.65,0,1.25)
const FLAG_SHADER=preload("res://shaders/school_flag.gdshader")
const SCHEDULE:=["07:00 Jam Pelajaran 1","09:00 Istirahat","10:00 Jam Pelajaran 2","12:00 Pulang"]
var pieces:Dictionary={}
var flag_material:ShaderMaterial
var elapsed:=0.0
var campus:Node3D

func build(school:Node3D) -> void:
	campus=school
	process_mode=Node.PROCESS_MODE_PAUSABLE
	_roof()
	_boards()
	_veranda()
	_court()
	_flag()
	# Semua balok kecil sewarna dirender bersama, tanpa collider atau bayangan baru.
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	for color in pieces:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=pieces[color].size()
		for i in range(batch.instance_count):batch.set_instance_transform(i,pieces[color][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.material_override=campus._mat(color)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	pieces.clear()

func _block(p:Vector3,size:Vector3,color:Color,rot:Vector3=Vector3.ZERO) -> void:
	if not pieces.has(color):pieces[color]=[]
	pieces[color].append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))

func _solid(label:String,p:Vector3,size:Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name=label
	var shape:=BoxShape3D.new()
	shape.size=size
	var col:=CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
	add_child(body)
	body.position=p

func _mesh(label:String,mesh:Mesh,p:Vector3,mat:Material) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position=p
	return node

func _text(label:String,caption:String,p:Vector3,w:float,h:float,color:Color) -> Label3D:
	var line:=Label3D.new()
	line.name=label
	line.font_size=64
	line.text=caption
	var bounds:=ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,64)
	line.pixel_size=minf(w/(bounds.x+6.0),h/(bounds.y+6.0))
	line.modulate=color
	line.outline_size=0
	line.double_sided=false
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.position=p
	add_child(line)
	return line

func _slope(start:Vector3,finish:Vector3,width:float,rows:int) -> void:
	var d:=finish-start
	var rot:=Vector3(atan2(-d.y,d.z),0,0)
	var center:=(start+finish)*.5
	_block(center,Vector3(width,.16,d.length()),TILE,rot)
	var normal:=Basis.from_euler(rot).y
	for i in range(rows):
		var point:=start.lerp(finish,(i+.5)/rows)
		_block(point+normal*.084,Vector3(width,.025,.045),TILE.darkened(.18),rot)
	var count:=ceili(width/.47)
	for j in range(count):
		var rib:=center+normal*.092+Vector3((float(j)+.5)*width/count-width*.5,0,0)
		_block(rib,Vector3(.062,.049,d.length()),TILE.lightened(.08),rot)
	for sign_x in [-1,1]:
		_block(center+Vector3(sign_x*width*.5,0,0),Vector3(.16,.28,d.length()+.1),TRIM,rot)

func _roof() -> void:
	# Pelana: puncak di tengah, kanopi berada di bawah ujung genteng depan.
	var peak:=Vector3(0,7.9,-12)
	_slope(Vector3(0,4.84,-20.2),peak,36.6,15)
	_slope(peak,Vector3(0,4.84,-3.8),36.6,15)
	_block(peak+Vector3(0,.12,0),Vector3(36.95,.24,.37),TILE.darkened(.16))
	for z in [-20.2,-3.8]:
		_block(Vector3(0,4.76,z),Vector3(36.8,.26,.16),TRIM)
	_block(Vector3(0,4.34,-4.93),Vector3(34.6,.30,.42),TRIM)
	# Tutup ujung segitiga agar langit tidak terlihat dari samping.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var x:float=side*17.47
		st.set_normal(Vector3(side,0,0))
		for p in [Vector3(x,4.4,-19.15),Vector3(x,4.4,-4.8),Vector3(x,7.84,-12),
			Vector3(x,7.84,-12),Vector3(x,4.4,-4.8),Vector3(x,5.14,-4.8),
			Vector3(x,4.4,-19.15),Vector3(x,7.84,-12),Vector3(x,5.14,-19.15)]:st.add_vertex(p)
	var end_mat:=campus._mat(TRIM).duplicate() as StandardMaterial3D
	end_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mesh("Gables",st.commit(),Vector3.ZERO,end_mat)
	_slope(Vector3(0,4.61,-4.83),Vector3(0,4.21,-.15),34.65,9)
	_block(Vector3(0,4.05,-.16),Vector3(34.8,.28,.17),TRIM)
	_block(Vector3(0,3.88,-.17),Vector3(34.8,.09,.16),TEAL)
	for x in [-16.5,-4.4,4.4,16.5]:
		_block(Vector3(x,3.75,-.8),Vector3(.48,.24,.48),NAVY)
		_block(Vector3(x,.52,-.8),Vector3(.41,.09,.41),GOLD)
		for side in [-1,1]:
			_block(Vector3(x+side*.36,3.565,-.8),Vector3(.92,.115,.18),TIMBER,Vector3(0,0,side*.67))
	_block(Vector3(0,3.86,-.8),Vector3(34.3,.12,.28),TIMBER)

func _plaque(label:String,caption:String,p:Vector3,w:float,h:float) -> void:
	_block(p,Vector3(w,h,.14),NAVY)
	_block(p+Vector3(0,0,.078),Vector3(w-.11,h-.10,.032),GOLD)
	_block(p+Vector3(0,0,.105),Vector3(w-.165,h-.15,.034),TEAL)
	_text(label,caption,p+Vector3(0,0,.133),w-.55,h-.205,TRIM)

func _boards() -> void:
	_plaque("SchoolTitle","SEKOLAH CERIA",Vector3(0,4.15,-.025),5.35,.78)
	# Papan ruang tepat segaris dengan pintu, di depan bel dan tiang kanopi.
	_plaque("ClassTitle","RUANG KELAS",Vector3(-10,3.94,-.025),3.28,.71)
	_plaque("LibraryTitle","PERPUSTAKAAN",Vector3(9,3.94,-.025),3.7,.71)
	# Tengah bukaan dua tiang. Dudukan menonjol melewati ambang jendela.
	var x:=0.0
	_block(Vector3(x,2.11,-4.71),Vector3(2.78,2.03,.20),TIMBER)
	_block(Vector3(x,2.11,-4.55),Vector3(3.0,2.17,.125),TIMBER)
	_block(Vector3(x,2.11,-4.471),Vector3(2.83,2.0,.046),HONEY)
	_block(Vector3(x,2.83,-4.436),Vector3(2.71,.445,.036),NAVY)
	_text("ScheduleTitle","JADWAL HARI INI",Vector3(x,2.83,-4.406),2.49,.365,TRIM)
	for i in range(4):
		var y:=2.395-i*.35
		_block(Vector3(x,y,-4.435),Vector3(2.71,.326,.032),TRIM if i%2==0 else Color("#e1ede0"))
		_text("Schedule"+str(i),SCHEDULE[i],Vector3(x,y,-4.405),2.50,.307,NAVY)
	x=-15.825
	_block(Vector3(x,2.145,-4.73),Vector3(2.65,1.77,.12),TIMBER)
	_block(Vector3(x,2.145,-4.65),Vector3(2.49,1.60,.057),HONEY)
	_block(Vector3(x,2.695,-4.605),Vector3(2.30,.36,.036),TEAL)
	_text("ArtTitle","KARYA SISWA",Vector3(x,2.695,-4.57),2.1,.31,TRIM)
	for i in range(3):
		var px:=x+(i-1)*.755
		_block(Vector3(px,1.981,-4.603),Vector3(.665,.865,.043),TRIM,Vector3(0,0,(i-1)*.07))
		_block(Vector3(px,2.361,-4.564),Vector3(.16,.079,.043),RED)
		_block(Vector3(px,1.81,-4.562),Vector3(.48,.233,.016),[TEAL,RED,NAVY][i])
		_block(Vector3(px-.07,2.092,-4.56),Vector3(.245,.245,.018),[GOLD,TEAL,RED][i],Vector3(0,0,.75))
		_block(Vector3(px+.16,2.178,-4.56),Vector3(.115,.115,.017),GOLD)

func _veranda() -> void:
	# Sandaran dan kaki bangku lama di halaman dan kantin, tanpa menggeser dudukan.
	for side in [-1,1]:
		_block(Vector3(-14.7,.18,10+side*.71),Vector3(.50,.36,.13),NAVY)
		_block(Vector3(-15.0,.50,10+side*.71),Vector3(.10,.10,.125),NAVY)
		for x in [-16.5,16.5]:
			_block(Vector3(x+side*.735,.225,16),Vector3(.148,.45,.53),NAVY)
			_block(Vector3(x+side*.735,.64,16.28),Vector3(.15,.11,.104),TIMBER)
	# Dua garis pandu membingkai jalur dari gerbang ke selasar.
	for x in [-2.27,2.27]:
		_block(Vector3(x,.0305,9.00),Vector3(.16,.008,18.60),HONEY)
		_block(Vector3(x,.066,21.0),Vector3(.16,.008,5.48),HONEY)
	for x in [-6.63,5.64]:
		_solid("Bench",Vector3(x,.31,-4.18),Vector3(2.21,.53,.62))
		for side in [-1,1]:
			_block(Vector3(x+side*.84,.293,-4.19),Vector3(.13,.49,.48),NAVY)
			_block(Vector3(x+side*.84,.731,-4.431),Vector3(.11,.70,.10),NAVY)
		for i in range(3):
			_block(Vector3(x,.531,-4.38+.206*i),Vector3(2.23,.093,.181),HONEY)
		for y in [.792,1.024]:_block(Vector3(x,y,-4.356),Vector3(2.23,.19,.084),TIMBER)
	for x in [-16.35,16.35]:
		_solid("Planter",Vector3(x,.331,-3.55),Vector3(1.46,.57,.68))
		_block(Vector3(x,.32,-3.55),Vector3(1.43,.55,.61),TILE)
		_block(Vector3(x,.579,-3.55),Vector3(1.51,.108,.70),TRIM)
		_block(Vector3(x,.64,-3.55),Vector3(1.4,.045,.6),TIMBER)
		for i in range(4):
			var shrub:=SphereMesh.new()
			shrub.radial_segments=8
			shrub.rings=4
			var leaf:=_mesh("Shrub",shrub,Vector3(x-.51+i*.34,.79,-3.55),campus._mat([Color("#408457"),Color("#76aa56")][i%2]))
			leaf.scale=Vector3(.53,.49+.13*(i%2),.58)
			_block(Vector3(x-.51+i*.34,.912,-3.305),Vector3(.088,.088,.090),GOLD if i%2==0 else RED,Vector3(0,0,.785))
	for i in range(2):
		var x:=-13.85+i*.78
		var color:Color=[Color("#278858"),Color("#efb12d")][i]
		_solid("SortBin",Vector3(x,.561,-4.112),Vector3(.661,1.035,.64))
		_block(Vector3(x,.515,-4.112),Vector3(.62,.935,.604),color)
		_block(Vector3(x,1.011,-4.112),Vector3(.68,.135,.65),color.darkened(.16))
		_block(Vector3(x,.835,-3.80),Vector3(.425,.113,.048),NAVY)
		_block(Vector3(x,.557,-3.792),Vector3(.551,.219,.047),TRIM)
		_text("Bin"+str(i),["ORGANIK","PLASTIK"][i],Vector3(x,.557,-3.756),.50,.196,NAVY)

func _court() -> void:
	_block(Vector3(8,.049,7.5),Vector3(.085,.014,10.9),TRIM)
	for side in [-1,1]:
		_block(Vector3(8+side*4,.049,7.5),Vector3(.085,.014,3.42),TRIM)
		for z in [5.8,9.2]:_block(Vector3(8+side*4.5,.047,z),Vector3(.995,.014,.085),TRIM)
	for i in range(32):
		var a:=TAU*i/32.0
		_block(Vector3(8+cos(a)*1.29,.052,7.5+sin(a)*1.29),Vector3(.085,.014,.257),TRIM,Vector3(0,-a,0))
	# Pita terakota tipis membatasi lapangan dari ubin halaman.
	for x in [2.8,13.2]:_block(Vector3(x,.032,7.5),Vector3(.31,.009,11.67),TILE)
	for z in [1.8,13.2]:_block(Vector3(8,.032,z),Vector3(10.10,.009,.31),TILE)

func _flag() -> void:
	var pos:=FLAG_POS
	_solid("FlagBase",pos+Vector3(0,.25,0),Vector3(.89,.5,.89))
	_block(pos+Vector3(0,.15,0),Vector3(.94,.30,.94),NAVY)
	_block(pos+Vector3(0,.37,0),Vector3(.72,.14,.72),TRIM)
	_block(pos+Vector3(0,.515,0),Vector3(.46,.15,.46),NAVY)
	var pole:=CylinderMesh.new()
	pole.top_radius=.043
	pole.bottom_radius=.068
	pole.height=5.8
	pole.radial_segments=10
	_mesh("Pole",pole,pos+Vector3(0,3.47,0),campus._mat(Color("#b7c5cd")))
	var tip:=SphereMesh.new()
	tip.radius=.094
	tip.height=.188
	tip.radial_segments=8
	tip.rings=4
	_mesh("Finial",tip,pos+Vector3(0,6.403,0),campus._mat(GOLD))
	var cloth:=PlaneMesh.new()
	cloth.orientation=PlaneMesh.FACE_Z
	cloth.size=Vector2(2.04,1.36)
	cloth.subdivide_width=14
	cloth.subdivide_depth=5
	flag_material=ShaderMaterial.new()
	flag_material.shader=FLAG_SHADER
	_mesh("MerahPutih",cloth,pos+Vector3(1.06,5.55,0),flag_material)

func _process(delta:float) -> void:
	# Tidak memakai TIME shader agar ikut berhenti ketika SceneTree di-pause.
	if flag_material!=null:
		elapsed=fmod(elapsed+delta,TAU*100.0)
		flag_material.set_shader_parameter("phase",elapsed)

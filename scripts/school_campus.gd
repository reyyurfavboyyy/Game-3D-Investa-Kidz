extends Node3D
const Exterior=preload("res://scripts/school_exterior.gd")
## Bab 1: Hari sekolah. Tugas akademik terpisah dari nilai kuis kota.
const NPC=preload("res://scenes/npc.tscn")
const Characters=preload("res://scripts/school_characters.gd")
const Dismissal=preload("res://scripts/school_dismissal.gd")
const ClassroomSeating=preload("res://scripts/classroom_seating.gd")
const SchoolBackpacks=preload("res://scripts/school_backpacks.gd")
const SchoolCanteen=preload("res://scripts/school_canteen.gd")
const AssetKit=preload("res://scripts/asset_kit.gd")
const ORIGIN:=Vector3(0,0,-149)
const ENTRANCE:=Vector3(0,.05,-124)
var awaiting_arrival:=false
const SPAWN:=Vector3(-10,.05,-10.4)
const TOTAL:=8
const PERIOD_SIZE:=4
const RECESS_SECONDS:=120.0
const RETURN_NOTICE:=30.0
const NAVY:=Color("#375b73")
const CREAM:=Color("#f1e5cd")
const BRICK:=Color("#c67856")
const WOOD:=Color("#9c6747")
const GRASS:=Color("#527e46")
const GRAY:=Color("#b8b9aa")
var npcs:Array[CharacterBody3D]=[]
var npc_ids:Dictionary={}
var litter_nodes:Array[Node3D]=[]
var gate:StaticBody3D
var gate_visual:Node3D
var gate_label:Label3D
var gate_label_inside:Label3D
var greeting_label:Label3D
var grade:=4
var day_number:=1
var routine:=0
var book_title:="buku bacaan"
var errand_name:="Buku Raka"
var collect_name:="Piket Siti"
var item_name:="kertas sampah"
var errand_place:="perpustakaan"
var friend_name:="Raka"
var helper_name:="Pak Deni"
var correct:Array[int]=[]
var book_state:=0 # 0 belum, 1 ambil dari perpustakaan, 2 bawa, 3 selesai
var clean_state:=0 # 0 belum, 1 bersihkan, 2 selesai
var collected_litter:Array[int]=[]
var gate_open:=false
var question_index:=-1
var bank:Dictionary={}
var style:Node
var material_cache:Dictionary={}
var checkpoint:String=""
var seated_students:Array[Node3D]=[]
var walking_students:Array[CharacterBody3D]=[]
var school_audience:AudioStreamPlayer
var school_bell:AudioStreamPlayer
var dismissal:Node3D
var classroom:Node
var backpacks:Node3D
var canteen:Node3D
var period:="morning"
var recess_left:=RECESS_SECONDS
var legacy_completed:=false

func configure(selected_grade:int,visual_style:Node,current_day:int=1) -> void:
	position=ORIGIN
	grade=selected_grade
	day_number=current_day
	routine=posmod(day_number-1,4)
	book_title=["buku bacaan","atlas Indonesia","kotak alat prakarya","papan permainan Matematika"][routine]
	errand_name=["Buku Raka","Atlas Nisa","Alat Prakarya Raka","Permainan Nisa"][routine]
	collect_name=["Piket Siti","Temukan Pensil","Pilah Botol Plastik","Kumpulkan Alat Olahraga"][routine]
	item_name=["kertas sampah","pensil yang hilang","botol plastik","bola latihan"][routine]
	friend_name=["Raka","Nisa","Raka","Nisa"][routine]
	helper_name=["Pak Deni","Pak Deni","Pak Arif","Pak Arif"][routine]
	errand_place="perpustakaan" if routine<2 else "dekat gerbang"
	style=visual_style
	var f:=FileAccess.open("res://data/scheduled_school_questions.json",FileAccess.READ)
	if f:
		var parsed=JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:bank=parsed.get(str(routine+1),{})
	if bank.is_empty():push_error("Bank soal jadwal sekolah tidak tersedia.")
	if day_number>4:_renew_math()
	_build_campus()
	backpacks=SchoolBackpacks.new()
	backpacks.name="ClassmateBackpacks"
	add_child(backpacks)
	backpacks.configure(self)
	canteen=SchoolCanteen.new()
	canteen.name="SchoolCanteen"
	add_child(canteen)
	canteen.configure(self)
	_setup_school_audio()
	dismissal=Dismissal.new()
	dismissal.name="SchoolDismissal"
	add_child(dismissal)
	dismissal.configure(self)
	classroom=ClassroomSeating.new()
	classroom.name="ClassroomSeating"
	add_child(classroom)
	classroom.configure(self)
	_refresh()

func _renew_math() -> void:
	# Sesudah modul empat hari, matematika memakai angka baru yang dihitung otomatis.
	var q:Dictionary=bank[str(grade)][0].duplicate(true)
	var a:=4+posmod(day_number*7,8)
	var b:=3+posmod(day_number*11,9)
	var result:=0
	q["category"]="Matematika"
	if grade==4:
		result=a*b
		q["question"]="Ada %d kelompok, masing-masing %d pensil. Berapa semuanya?"%[a,b]
		q["explanation"]="%d × %d = %d pensil."%[a,b,result]
	elif grade==5:
		result=a*b+5
		q["question"]="Ada %d rak berisi %d buku per rak. Guru menambah 5 buku. Berapa total buku?"%[a,b]
		q["explanation"]="(%d × %d) + 5 = %d buku."%[a,b,result]
	else:
		var total:=a*20
		var percent:=b*5
		result=int(total*percent/100.0)
		q["question"]="Berapa %d%% dari %d?"%[percent,total]
		q["explanation"]="%d%% × %d = %d."%[percent,total,result]
	var options:Array[String]=[str(result+3),str(result+9),str(maxi(0,result-2))]
	var index:=posmod(day_number,4)
	options.insert(index,str(result))
	q["id"]="daily_%d_%d_math"%[day_number,grade]
	q["options"]=options
	q["answer"]=index
	bank[str(grade)][0]=q

func _mat(color:Color) -> StandardMaterial3D:
	if not material_cache.has(color):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=.84
		material_cache[color]=m
	return material_cache[color]

func _box(parent:Node3D,label:String,p:Vector3,size:Vector3,color:Color,solid:bool=true) -> Node3D:
	var node:Node3D=StaticBody3D.new() if solid else Node3D.new()
	node.name=label
	parent.add_child(node)
	node.position=p
	var mesh:=MeshInstance3D.new()
	mesh.name="Visual"
	var box:=BoxMesh.new()
	box.size=size
	box.material=_mat(color)
	mesh.mesh=box
	node.add_child(mesh)
	if solid:
		var col:=CollisionShape3D.new()
		col.name="Collision"
		var shape:=BoxShape3D.new()
		shape.size=size
		col.shape=shape
		node.add_child(col)
	return node

func _sign(parent:Node3D,text:String,p:Vector3,pixel_size:float=.016,billboard:bool=false,color:Color=Color.WHITE) -> Label3D:
	var l:=Label3D.new()
	l.text=text
	l.font_size=52
	l.pixel_size=pixel_size
	l.outline_size=8
	l.modulate=color
	l.position=p
	if billboard:l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

func _build_campus() -> void:
	var ground:=_box(self,"SchoolGround",Vector3(0,-.5,0),Vector3(48,1,48),GRASS)
	if is_instance_valid(style):ground.get_node("Visual").material_override=style._get_surface(0,Color(.34,.52,.28))
	# Kampus sekarang benar-benar terhubung ke trotoar utara kota.
	_box(self,"EntranceWalk",Vector3(0,.038,24.5),Vector3(6.0,.045,5.5),GRAY,false)
	var yard:=_box(self,"SchoolYard",Vector3(0,.013,5),Vector3(28,.026,33),GRAY,false)
	if is_instance_valid(style):yard.get_node("Visual").material_override=style._get_surface(2,Color(.71,.69,.615))
	# Batas kampus solid. Celah 6 unit hanya pada gerbang depan.
	_box(self,"WallNorth",Vector3(0,1.8,-21),Vector3(42,3.6,.35),CREAM)
	_box(self,"WallWest",Vector3(-21,1.8,0),Vector3(.35,3.6,42),CREAM)
	_box(self,"WallEast",Vector3(21,1.8,0),Vector3(.35,3.6,42),CREAM)
	for x in [-12.0,12.0]:
		_box(self,"FrontFence",Vector3(x,1.75,21),Vector3(18,3.5,.35),CREAM)
		_box(self,"FenceTop",Vector3(x,3.55,21),Vector3(18,.18,.48),NAVY)
	for x in [-3.3,3.3]:
		_box(self,"GatePillar",Vector3(x,2.0,21),Vector3(.7,4.0,.8),NAVY)
	_box(self,"GateArch",Vector3(0,4.15,21),Vector3(7.2,.65,.85),NAVY)
	_sign(self,"SD INVESTA",Vector3(0,4.16,21.48),.012,false,Color("#f9d28b")).double_sided=false
	gate=StaticBody3D.new()
	gate.name="LockedSchoolGate"
	add_child(gate)
	gate.position=Vector3(0,1.65,21)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(6.0,3.3,.45)
	var collision:=CollisionShape3D.new()
	collision.name="Collision"
	collision.shape=shape
	gate.add_child(collision)
	gate_visual=Node3D.new()
	gate.add_child(gate_visual)
	for x in range(-5,6):
		_box(gate_visual,"GateBar",Vector3(x*.54,0,0),Vector3(.10,3.2,.17),NAVY,false)
	for y in [-1.4,0.0,1.4]:
		_box(gate_visual,"GateRail",Vector3(0,y,0),Vector3(6,.14,.25),NAVY,false)
	gate_label=_sign(self,"GERBANG TERKUNCI",Vector3(0,3.62,21.47),.0065,false,Color("#ffd06c"))
	gate_label_inside=_sign(self,"GERBANG TERKUNCI",Vector3(0,3.62,20.53),.0065,false,Color("#ffd06c"))
	gate_label_inside.rotation.y=PI
	gate_label.double_sided=false
	gate_label_inside.double_sided=false
	_box(self,"GateStatusBoard",Vector3(0,3.62,21),Vector3(4.7,.35,.82),NAVY,false)
	# Gedung dua ruang aktif: kelas kiri, perpustakaan kanan. Atap tinggi menjaga kamera.
	var classroom_floor:=_box(self,"SchoolFoundation",Vector3(0,.015,-12),Vector3(35,.03,15),CREAM,false)
	if is_instance_valid(style):classroom_floor.get_node("Visual").material_override=style._get_surface(3,Color(.71,.66,.55))
	_box(self,"SchoolBackWall",Vector3(0,2.2,-19),Vector3(35,4.4,.38),CREAM)
	for x in [-17.3,17.3]:
		_box(self,"SchoolSideWall",Vector3(x,2.2,-12),Vector3(.38,4.4,14),CREAM)
		_box(self,"LowerWallBand",Vector3(x,0.5,-12),Vector3(.46,1.0,14),NAVY,false)
	# Dinding pemisah penuh dan hanya dua pintu, bukan muka bangunan terbuka.
	_box(self,"ClassDivider",Vector3(0,2.1,-12),Vector3(.36,4.2,14),CREAM)
	_facade_section(-17.3,-11.4)
	_facade_section(-8.6,7.6)
	_facade_section(10.4,17.3)
	_doorway(-10.0)
	_doorway(9.0)
	_box(self,"SchoolRoof",Vector3(0,4.65,-12),Vector3(35.7,.45,15),CREAM)
	_box(self,"RoofTrim",Vector3(0,4.46,-4.65),Vector3(35.7,.28,.55),Exterior.TRIM,false)
	_box(self,"Veranda",Vector3(0,4.0,-2.7),Vector3(34,.24,4.5),NAVY)
	for x in [-16.5,-4.4,4.4,16.5]:
		_box(self,"VerandaPillar",Vector3(x,1.96,-.8),Vector3(.245,3.92,.245),Exterior.TRIM)
		_box(self,"ColumnBase",Vector3(x,.26,-.8),Vector3(.385,.52,.385),NAVY,false)
	var walk:=_box(self,"CoveredWalkway",Vector3(0,.028,-2.6),Vector3(34,.035,4.6),GRAY,false)
	if is_instance_valid(style):walk.get_node("Visual").material_override=style._get_surface(3,Color("#d6b588"))
	var exterior:=Exterior.new()
	exterior.name="SchoolExterior"
	add_child(exterior)
	exterior.build(self)
	_box(self,"Chalkboard",Vector3(-10,2.85,-18.72),Vector3(7,1.75,.12),Color("#30564b"),false)
	# Sapaan mengikuti sesi, hanya terlihat dari dalam kelas.
	greeting_label=_sign(self,"",Vector3(-10,3.255,-18.63),.0057,false)
	greeting_label.visibility_range_end=13.25
	greeting_label.double_sided=false
	greeting_label.outline_size=2
	# Tiga baris nyata, dua meja per sisi, lorong tengah selebar sekitar 2 m.
	for r in range(3):
		for col in range(4):
			var x:float=[-14.5,-11.8,-8.2,-5.5][col]
			var z:float=-9.5-r*2.6
			var p:=Vector3(x,0,z)
			var notebook:=_desk(p)
			if not (col==1 and r==0) and not (col==2 and r==2):
				_seated_student(p+Vector3(0,0,1.0),r*4+col,notebook)
	_box(self,"TeacherDesk",Vector3(-12,.72,-16.5),Vector3(2.0,.15,.85),WOOD)
	for x in [-12.8,-11.2]:
		for z in [-16.82,-16.18]:_box(self,"TeacherDeskLeg",Vector3(x,.35,z),Vector3(.13,.70,.13),NAVY,false)
	# Pencahayaan interior dan plafon supaya kelas tidak gelap.
	for x in [-10.0,9.0]:
		var lamp:=OmniLight3D.new()
		lamp.name="ClassroomLight"
		lamp.position=Vector3(x,3.45,-11.5)
		lamp.light_color=Color(1,.91,.76)
		lamp.light_energy=1.55
		lamp.omni_range=11.5
		lamp.omni_attenuation=.75
		add_child(lamp)
		var lamp_panel:=_box(self,"CeilingPanel",Vector3(x,4.26,-11.5),Vector3(3.8,.12,.65),Color("#fff6d7"),false)
		var emissive:=StandardMaterial3D.new()
		emissive.albedo_color=Color("#fff4d5")
		emissive.emission_enabled=true
		emissive.emission=Color("#fff4d5")
		emissive.emission_energy_multiplier=.5
		lamp_panel.get_node("Visual").material_override=emissive
	_box(self,"Ceiling",Vector3(0,4.36,-12),Vector3(34.7,.10,14.5),Color("#e6dec9"),false)
	# Poster dan rak rendah memberi suasana ruang belajar.
	for x in [-16.1,-3.8,3.8,16.1]:
		_box(self,"PosterFrame",Vector3(x,2.5,-18.62),Vector3(1.25,1.25,.12),NAVY,false)
		_box(self,"Poster",Vector3(x,2.5,-18.53),Vector3(1.08,1.08,.04),[Color("#f1c67b"),Color("#96c3a4"),Color("#a2c8d9"),Color("#f0ad94")][posmod(roundi(x),4)],false)
	_sign(self,"7 × 8" if routine==0 and day_number==1 else "MTK",Vector3(-16.1,2.5,-18.45),.008,false,Color("#344f58"))
	_sign(self,"IPA",Vector3(-3.8,2.5,-18.45),.008,false,Color("#344f58"))
	_sign(self,"BUKU",Vector3(3.8,2.5,-18.45),.008,false,Color("#344f58"))
	_sign(self,"BACA",Vector3(16.1,2.5,-18.45),.008,false,Color("#344f58"))
	for z in [-17,-14,-11]:
		_box(self,"Bookshelf",Vector3(15.5,1.35,z),Vector3(.85,2.7,2.2),WOOD)
		for k in range(4):
			_box(self,"Book",Vector3(15.0,1.0+k*.36,z-.5),Vector3(.18,.27,1.2),[BRICK,NAVY,Color("#e6b755"),GRASS][k],false)
	_box(self,"LibraryTable",Vector3(10.5,.82,-13),Vector3(2.5,.18,1.2),WOOD)
	for x in [9.5,11.5]:
		_box(self,"ReadingChair",Vector3(x,.35,-11.9),Vector3(.62,.13,.60),NAVY)
		_box(self,"ReadingChairBack",Vector3(x,.67,-11.62),Vector3(.62,.64,.12),NAVY,false)
		var notebook:=_box(self,"OpenBook",Vector3(x,.94,-12.63),Vector3(.45,.045,.32),Color("#f0e9cb"),false)
		_seated_student(Vector3(x,0,-11.9),int(x)+15,notebook)
	for x in [3.0,5.0]:
		_box(self,"BookRack",Vector3(x,1.20,-17.4),Vector3(1.4,2.4,.62),WOOD)
		for row in range(4):
			_box(self,"RackDivider",Vector3(x,.28+row*.53,-17.4),Vector3(1.4,.08,.62),NAVY,false)
			for k in range(4):_box(self,"LibraryBook",Vector3(x-.50+k*.30,.53+row*.53,-17.22),Vector3(.20,.34,.35),[BRICK,NAVY,Color("#e6b755"),GRASS][(row+k)%4],false)
	for x in [-12,12]:
		for z in [3,12]:
			AssetKit.place(self,"tree-small",Vector3(x+(-4 if x<0 else 4),0,z),Vector3(2.4,4.8,2.4),0,true,false)
	# Lapangan dan marka tanpa mengganggu jalur menuju gerbang.
	_box(self,"SportCourt",Vector3(8,.026,7.5),Vector3(10,.025,11),Color("#42978c"),false)
	for x in [3.0,13.0]:
		_box(self,"CourtLine",Vector3(x,.051,7.5),Vector3(.10,.014,11),Color.WHITE,false)
	for z in [2.0,13.0]:
		_box(self,"CourtLine",Vector3(8,.051,z),Vector3(10,.014,.10),Color.WHITE,false)
	_box(self,"BasketPost",Vector3(13.8,1.7,7.5),Vector3(.23,3.4,.23),NAVY)
	_box(self,"Backboard",Vector3(13.45,3.15,7.5),Vector3(.14,.8,1.2),CREAM,false)
	# Satu tiang, sesuai posisi alas bendera di SchoolExterior.
	var pole:=_box(self,"FlagPole",Exterior.FLAG_POS+Vector3(0,3.18,0),Vector3(.13,6.36,.13),NAVY)
	pole.get_node("Visual").hide()
	# Detail halaman: pagar berwarna, bangku dan tanaman.
	for x in [-21.0,21.0]:
		_box(self,"SideWallTrim",Vector3(x,.5,0),Vector3(.44,1.0,42),NAVY,false)
		_box(self,"SideWallCap",Vector3(x,3.55,0),Vector3(.48,.16,42),NAVY,false)
	for x in [-12.0,12.0]:
		_box(self,"FrontWallTrim",Vector3(x,.48,20.76),Vector3(18,.9,.11),NAVY,false)
	for x in [-16.5,16.5]:
		_box(self,"BenchSeat",Vector3(x,.54,16.0),Vector3(2.0,.18,.72),WOOD)
		_box(self,"BenchBack",Vector3(x,.94,16.28),Vector3(2.0,.58,.13),WOOD)
		AssetKit.place(self,"planter",Vector3(signf(x)*18.36,.0,-3.55),Vector3(1.3,.65,1.1),0,true,false)
	_canteen()
	# Kotak sampah dan pot di area piket.
	_box(self,"WasteBin",Vector3(17.5,.57,13),Vector3(.75,1.14,.75),Color("#437c63"))
	_box(self,"WasteBinLid",Vector3(17.5,1.15,13),Vector3(.84,.15,.84),NAVY,false)
	_sign(self,"SAMPAH",Vector3(17.5,.84,13.44),.006,false,Color.WHITE)
	# Murid latar mengikuti rute pendek dan tidak ikut status lima tugas.
	_walker("Dina",Vector3(-5,.05,1.8),[Vector3(-5,.05,1.8),Vector3(-5,.05,6.5),Vector3(-9,.05,6.5)],.89)
	_walker("Fajar",Vector3(5,.05,1.3),[Vector3(5,.05,1.3),Vector3(11,.05,1.3)],.95)
	_walker("Lala",Vector3(-10,.05,12),[Vector3(-10,.05,12),Vector3(-10,.05,16),Vector3(-14,.05,16)],.86)
	_walker("Bimo",Vector3(5,.05,15.5),[Vector3(5,.05,15.5),Vector3(11,.05,15.5)],.96)
	_walker("Ari",Vector3(-1.8,.05,-2),[Vector3(-1.8,.05,-2),Vector3(-7,.05,-2)],.91)
	_walker("Tari",Vector3(15,.05,5),[Vector3(15,.05,5),Vector3(15,.05,8.3)],.85)
	_npc("teacher","Bu Mirna","Guru kelas",Vector3(-10,.05,-15),Color("#8b645a"),false)
	_npc("friend",friend_name,"Teman sekelas",Vector3(-11,.05,2),Color("#ce5256"),true)
	_npc("librarian","Pak Deni","Pustakawan",Vector3(7,.05,-12.2),Color("#437f8a"),false)
	_npc("clean","Siti","Teman piket",Vector3(11,.05,11),Color("#bd626f"),true)
	_npc("guard","Pak Arif","Penjaga sekolah",Vector3(-4.5,.05,18),Color("#557555"),false)
	_npc("friend2","Nisa" if friend_name=="Raka" else "Raka","Teman sekolah",Vector3(-5,.05,10),Color("#df9d43"),true)
	for i in range(3):
		var patterns:Array=[[Vector3(-7,.08,6),Vector3(7,.08,4),Vector3(14,.08,14)],[Vector3(-8,.08,3.5),Vector3(3,.08,10),Vector3(12,.08,15)],[Vector3(-9,.08,7),Vector3(1,.08,7),Vector3(10,.08,16.5)],[Vector3(-3,.08,5),Vector3(5,.08,12),Vector3(12,.08,3.5)]]
		var pos:Vector3=patterns[routine][i]
		var sizes:Array=[Vector3(.43,.035,.33),Vector3(.38,.045,.055),Vector3(.13,.17,.13),Vector3(.24,.24,.24)]
		var colors:Array=[Color("#faf6e7"),Color("#f9bf53"),Color("#72c5de"),Color("#e28c52")]
		var paper:=_box(self,"BarangMisi"+str(i),pos,sizes[routine],colors[routine],false)
		if routine==2:
			var bottle:=CylinderMesh.new()
			bottle.top_radius=.058
			bottle.bottom_radius=.066
			bottle.height=.23
			bottle.material=_mat(colors[routine])
			paper.get_node("Visual").mesh=bottle
			paper.position.y=.123
			_box(paper,"BottleCap",Vector3(0,.125,0),Vector3(.06,.04,.06),NAVY,false)
		if routine==3:
			var ball:=SphereMesh.new()
			ball.radius=.15
			ball.height=.30
			ball.material=_mat(colors[routine])
			paper.get_node("Visual").mesh=ball
			paper.position.y=.17
		paper.rotation.y=.6+i*.7
		_sign(paper,["KERTAS","PENSIL","BOTOL","BOLA"][routine],Vector3(0,.60,0),.008,true,Color("#80e5c0"))
		litter_nodes.append(paper)

func _facade_section(a:float,b:float) -> void:
	var width:float=b-a
	var mid:float=(a+b)*.5
	_box(self,"FacadeBase",Vector3(mid,.63,-5),Vector3(width,1.26,.40),CREAM)
	_box(self,"FacadeBaseTrim",Vector3(mid,.35,-4.75),Vector3(width,.70,.08),NAVY,false)
	_box(self,"FacadeTop",Vector3(mid,3.64,-5),Vector3(width,1.12,.40),CREAM)
	var cells:int=maxi(1,roundi(width/3.15))
	var span:float=width/cells
	for i in range(cells):
		var x:float=a+span*(i+.5)
		# Bidang mading dan jadwal tetap memakai bentuk penghalang jendela lama.
		var blank:=is_equal_approx(x,-.5) or is_equal_approx(x,-15.825)
		var pane:=_box(self,"WallPanel" if blank else "WindowGlass",Vector3(x,2.17,-5),Vector3(span-.26,1.84,.13),CREAM if blank else Color("#79b5c9"),true)
		_box(self,"WindowJamb",Vector3(a+span*i,2.17,-5),Vector3(.26,1.9,.42),Exterior.TRIM,true)
		if blank:
			_box(self,"WallFacing",Vector3(x,2.17,-4.90),Vector3(span-.26,1.84,.20),CREAM,false)
			continue
		var glass:=StandardMaterial3D.new()
		glass.albedo_color=Color(.32,.65,.79,.48)
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness=.27
		glass.metallic_specular=.28
		pane.get_node("Visual").material_override=glass
		pane.get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for dx in [-.5,0.0,.5]:
			var rail:=_box(self,"WindowMullion",Vector3(x+dx*(span-.31),2.17,-4.891),Vector3(.084,1.87,.13),Exterior.TRIM,false)
			rail.get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for y in [1.28,2.53,3.043]:
			var bar:=_box(self,"WindowHorizontal",Vector3(x,y,-4.873),Vector3(span-.23,.09,.13),Exterior.TRIM,false)
			bar.get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(self,"WindowSill",Vector3(x,1.23,-4.83),Vector3(span,.15,.48),Exterior.TIMBER,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(self,"WindowEnd",Vector3(b,2.17,-5),Vector3(.20,1.9,.42),CREAM,true)
	_box(self,"WallStripe",Vector3(mid,.747,-4.755),Vector3(width,.088,.085),Exterior.HONEY,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _doorway(x:float) -> void:
	_box(self,"DoorLintel",Vector3(x,3.55,-5),Vector3(2.8,1.30,.40),CREAM)
	_box(self,"DoorCasing",Vector3(x,2.92,-4.757),Vector3(2.93,.19,.17),Exterior.TIMBER,false)
	for side in [-1.0,1.0]:
		_box(self,"DoorFrame",Vector3(x+side*1.30,1.44,-4.86),Vector3(.16,2.88,.22),Exterior.TIMBER,false)
		# Dua daun pintu terbuka ke dalam; posisi dan ukuran collider tetap.
		var door:=_box(self,"OpenDoor",Vector3(x+side*1.22,1.30,-5.66),Vector3(1.16,2.6,.13),WOOD,true)
		door.rotation.y=PI/2
		for y in [-.65,.54]:
			_box(door,"DoorInset",Vector3(0,y,-side*.068),Vector3(.926,1,.028),Exterior.TIMBER,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_box(door,"DoorPanel",Vector3(0,y,-side*.093),Vector3(.81,.862,.028),Exterior.HONEY,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(door,"DoorHandle",Vector3(.37,0,-side*.11),Vector3(.16,.056,.10),Exterior.GOLD,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _canteen() -> void:
	var x:float=-17.2
	var z:float=7.3
	_box(self,"CanteenBack",Vector3(x-1.4,1.38,z),Vector3(.30,2.75,3.8),CREAM)
	for zz in [-1.85,1.85]:
		_box(self,"CanteenSupport",Vector3(x+1.2,1.34,z+zz),Vector3(.22,2.68,.22),NAVY)
	_box(self,"CanteenRoof",Vector3(x,2.78,z),Vector3(3.5,.24,4.1),BRICK)
	_box(self,"CanteenCounter",Vector3(x+.62,.76,z),Vector3(.92,1.52,3.2),WOOD)
	for i in range(5):
		_box(self,"SnackBox",Vector3(x+.65,1.60,z-1.12+i*.56),Vector3(.45,.19,.34),[Color("#e5b44d"),Color("#b06f4b"),Color("#a0c97b"),Color("#e69b79"),Color("#eee4bd")][i],false)
	_box(self,"KioskPlaque",Vector3(x+1.73,2.915,z+.61),Vector3(.13,.58,1.06),Exterior.TEAL,false).get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label:=_sign(self,"KANTIN",Vector3(x+1.817,2.915,z+.61),.00425,false,Color("#f6e5b6"))
	label.double_sided=false
	label.outline_size=2
	label.rotation.y=PI/2
	_box(self,"CanteenBench",Vector3(-14.7,.45,10.0),Vector3(.64,.18,2.0),WOOD)
	_box(self,"CanteenBenchBack",Vector3(-15.0,.83,10.0),Vector3(.16,.60,2.0),WOOD,false)

func _seated_student(p:Vector3,variant:int,book:Node3D=null) -> void:
	var packed:=load("res://assets/models/InvestaStudent-Rigged.glb") as PackedScene
	if not packed:return
	var holder:=Node3D.new()
	holder.name="SeatedStudent_"+str(variant)
	add_child(holder)
	holder.position=p
	holder.set_meta("desk_book",book)
	var model:Node3D=packed.instantiate()
	holder.add_child(model)
	Characters.student(model,variant,variant%2==0)
	Characters.fit_student(model)
	model.position.y=.035
	var anims:=model.find_children("*","AnimationPlayer",true,false)
	if not anims.is_empty():
		var player:AnimationPlayer=anims[0]
		if player.has_animation("SitRead"):
			player.get_animation("SitRead").loop_mode=Animation.LOOP_LINEAR
			player.play("SitRead")
			player.seek(fmod(variant*.31,3.9),true)
	# Collider pada badan duduk, di samping collider kursi; tidak menutup lorong.
	var body:=StaticBody3D.new()
	body.name="OccupiedChair"
	holder.add_child(body)
	var col:=CollisionShape3D.new()
	col.name="CollisionShape3D"
	var shape:=CapsuleShape3D.new()
	shape.radius=.32
	shape.height=1.13
	col.shape=shape
	col.position.y=.68
	body.add_child(col)
	seated_students.append(holder)

func _walker(nm:String,p:Vector3,route:Array,scale_factor:float) -> void:
	var npc:CharacterBody3D=NPC.instantiate()
	npc.name="School_Walker_"+nm
	npc.citizen_name=nm
	npc.shirt_color=Color("#f1ebd6")
	npc.position=p
	npc.quest_index=-1
	npc.speed=1.05+fmod(scale_factor,.2)
	npc.waypoints=PackedVector3Array(route)
	add_child(npc)
	npc.remove_from_group("npc_citizens")
	npc.configure_profile({"name":nm,"role":"Murid SD Investa","greeting":"Hai! Aku sedang beristirahat sebentar sebelum kembali belajar."})
	npc.use_school_avatar(scale_factor,30+walking_students.size(),nm in ["Dina","Lala","Tari"])
	npc.get_node("Hint").hide()
	npc_ids[npc]="ambient"
	npcs.append(npc)
	walking_students.append(npc)

func _desk(p:Vector3) -> Node3D:
	_box(self,"DeskTop",p+Vector3(0,.74,0),Vector3(1.65,.13,.76),WOOD)
	for x in [-.7,.7]:
		for z in [-.28,.28]:
			_box(self,"DeskLeg",p+Vector3(x,.36,z),Vector3(.12,.72,.12),NAVY,false)
	_box(self,"Chair",p+Vector3(0,.35,1.0),Vector3(.65,.13,.62),NAVY)
	_box(self,"ChairBack",p+Vector3(0,.67,1.28),Vector3(.65,.62,.12),NAVY,false)
	return _box(self,"Notebook",p+Vector3(.23,.83,0),Vector3(.40,.04,.29),Color("#e7ca65"),false)

func _npc(id:String,nm:String,role:String,p:Vector3,color:Color,child:bool) -> void:
	var npc:CharacterBody3D=NPC.instantiate()
	npc.name="School_"+id
	npc.position=p
	npc.shirt_color=color
	npc.citizen_name=nm
	npc.quest_index=-1
	npc.waypoints=PackedVector3Array()
	add_child(npc)
	npc.remove_from_group("npc_citizens")
	npc.configure_profile({"name":nm,"role":role})
	if id in ["teacher","librarian"]:npc.visual.rotation.y=PI
	if child:
		npc.get_node("Visual").scale=Vector3.ONE*.88
		npc.use_school_avatar(.89 if id=="clean" else .94,40+["friend","clean","friend2"].find(id),nm!="Raka")
	elif id=="teacher":
		Characters.teacher(npc)
		# Sisakan ruang di bawah tulisan papan saat kamera dekat guru.
		npc.get_node("NameLabel").position.y-=.075
	else:Characters.adult(npc,false,color)
	npc.get_node("Hint").hide()
	npcs.append(npc)
	npc_ids[npc]=id

func tasks_done() -> int:
	# Tugas sosial saat istirahat tidak menghambat jam pulang.
	return 5 if legacy_completed else correct.size()

func task_total() -> int:
	return 5 if legacy_completed else TOTAL

func side_done() -> int:
	return (1 if book_state==3 else 0)+(1 if clean_state==2 else 0)

func all_done() -> bool:
	return legacy_completed or correct.size()==TOTAL

func next_question() -> int:
	if legacy_completed or period not in ["morning","afternoon"]:return -1
	var first:=0 if period=="morning" else PERIOD_SIZE
	for i in range(first,first+PERIOD_SIZE):
		if not correct.has(i):return i
	return -1

func period_finished() -> bool:
	return period in ["morning","afternoon"] and next_question()<0

func period_name() -> String:
	match period:
		"morning":return "PELAJARAN PAGI"
		"recess":return "ISTIRAHAT"
		"afternoon":return "PELAJARAN 2"
		_:return "PULANG SEKOLAH"

func begin_question() -> Dictionary:
	question_index=next_question()
	var questions:Array=bank.get(str(grade),[])
	if question_index<0 or question_index>=questions.size():return {}
	return questions[question_index]

func greeting(npc:CharacterBody3D) -> String:
	var id:String=npc_ids.get(npc,"")
	if id=="teacher":
		return "Selamat istirahat! Kamu boleh membantu teman. Kalau sudah siap, kembali ke bangku untuk pelajaran kedua." if period=="recess" else "Silakan duduk di bangkumu untuk belajar bersama."
	if period!="recess" and id!="guard":return "Kita bisa mengobrol saat istirahat, ya!"
	if id=="friend":
		match book_state:
			0:return "Hei, hari ini aku perlu %s. Bisa ambilkan dari %s?"%[book_title,helper_name]
			1:return "Temui %s di %s."%[helper_name,errand_place]
			2:return "Apa kamu sudah membawa %s?"%book_title
			_:return "Terima kasih sudah membantuku!"
	if id==("librarian" if routine<2 else "guard") and book_state==1:return "%s sudah tersedia. Silakan ambil untuk %s."%[book_title,friend_name]
	if id=="clean":
		if clean_state==0:return "Misi hari ini: %s. Ada tiga %s di halaman. Bantu kumpulkan, yuk!"%[collect_name,item_name]
		if clean_state==2:return "Terima kasih! Tugas kita selesai."
		return "%s terkumpul %d dari 3. Kembali padaku setelah semuanya diambil."%[item_name.capitalize(),collected_litter.size()]
	if id=="guard":return "Selamat jalan! Hati-hati di jalan dan patuhi aturan lalu lintas." if all_done() else "Belum waktunya keluar. Gerbang terbuka setelah pelajaran kedua selesai."
	return "Selamat pagi! Semangat belajar."

func choices(npc:CharacterBody3D) -> Array:
	var action:=""
	var id:String=npc_ids.get(npc,"")
	if period=="recess":
		match id:
			"friend":
				if book_state==0:action="Bantu: "+errand_name
				elif book_state==2:action="Serahkan "+book_title
			"clean":
				if clean_state==0:action=collect_name
				elif clean_state==1 and collected_litter.size()==3:action="Laporkan selesai"
		if id==("librarian" if routine<2 else "guard") and book_state==1:action="Ambil "+book_title
	return [action,"","","Akhiri percakapan"]

func interact(npc:CharacterBody3D,index:int) -> Dictionary:
	if index!=0 or period!="recess":return {"message":greeting(npc)}
	var id:String=npc_ids.get(npc,"")
	if id=="friend":
		if book_state==0:book_state=1
		elif book_state==2:book_state=3
	elif id==("librarian" if routine<2 else "guard") and book_state==1:
		book_state=2
		_refresh()
		return {"message":"Ini %s. Bawa kembali kepada %s di halaman, ya."%[book_title,friend_name]}
	elif id=="clean":
		if clean_state==0:clean_state=1
		elif clean_state==1 and collected_litter.size()==3:clean_state=2
	_refresh()
	return {"message":greeting(npc)}

func submit(index:int) -> Dictionary:
	if question_index<0 or question_index>=TOTAL or index<0 or index>3:return {}
	var q:Dictionary=bank[str(grade)][question_index]
	var right:bool=index==int(q["answer"])
	if right and not correct.has(question_index):correct.append(question_index)
	question_index=-1
	_refresh()
	return {"correct":right,"correct_index":q["answer"],"explanation":q["explanation"]}

func nearest_litter(p:Vector3) -> int:
	if period!="recess" or clean_state!=1:return -1
	var best:=2.05
	var found:=-1
	for i in range(litter_nodes.size()):
		if collected_litter.has(i):continue
		var d:=p.distance_to(litter_nodes[i].global_position)
		if d<best:best=d;found=i
	return found

func collect_litter(i:int) -> bool:
	if period!="recess" or clean_state!=1 or i<0 or i>=3 or collected_litter.has(i):return false
	collected_litter.append(i)
	_refresh()
	return true

func _setup_school_audio() -> void:
	var wave:=load("res://assets/audio/schoolyard.wav") as AudioStreamWAV
	if wave:
		school_audience=AudioStreamPlayer.new()
		school_audience.name="SchoolyardAmbience"
		wave=wave.duplicate() as AudioStreamWAV
		wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin=0
		wave.loop_end=int(wave.get_length()*wave.mix_rate)
		school_audience.stream=wave
		school_audience.volume_db=-34.0
		add_child(school_audience)
		school_audience.play()
	var bell:=load("res://assets/audio/school_bell.wav") as AudioStreamWAV
	if bell:
		school_bell=AudioStreamPlayer.new()
		school_bell.name="SchoolBell"
		school_bell.stream=bell
		school_bell.volume_db=-22
		add_child(school_bell)

func play_bell(dismissal_bell:bool=false) -> void:
	if is_instance_valid(school_bell):
		var level:float=get_parent().audio.effects_level
		school_bell.volume_db=linear_to_db(maxf(.0001,level*(.44 if dismissal_bell else .20)))
		if level>0:school_bell.play()

func _process(_delta:float) -> void:
	if is_instance_valid(school_audience):
		var main:Node=get_parent()
		var quiet:bool=main.ui.modal_active
		var nearby:bool=main.school_active or main.player.global_position.distance_to(to_global(Vector3(0,0,10)))<30.0
		school_audience.volume_db=linear_to_db(maxf(.0001,main.audio.effects_level*(.027 if quiet else .085) if nearby else .0001))

func _refresh() -> void:
	if greeting_label:
		if period=="dismissed" or all_done():
			greeting_label.text="WAKTUNYA PULANG\nSampai jumpa besok"
		elif period=="afternoon":
			greeting_label.text="PELAJARAN KEDUA\nAyo belajar lagi"
		elif period=="recess":
			greeting_label.text="ISTIRAHAT\nKembali pukul 10:00"
		else:
			greeting_label.text="SELAMAT PAGI\nBelajar bersama"
	if is_instance_valid(canteen):canteen.set_open(period=="recess" and not awaiting_arrival and not all_done())
	if is_instance_valid(classroom):classroom.set_seat_available(not awaiting_arrival and not all_done() and not classroom.seated and not get_parent().class_transition and period in ["morning","recess","afternoon"])
	for i in range(litter_nodes.size()):litter_nodes[i].visible=period=="recess" and clean_state==1 and not collected_litter.has(i)
	for npc in npcs:
		var action:Array=choices(npc)
		var marker:Label3D=npc.marker
		marker.visible=not npc.talking and action[0]!=""
		marker.text="!" if action[0]!="" else ""
		marker.modulate=Color("#ffd070") if npc_ids[npc]=="teacher" else Color("#8ce6cf")
	if gate_label:
		gate_label.text="MASUK SEKOLAH" if awaiting_arrival else ("GERBANG TERBUKA" if gate_open else ("WAKTUNYA PULANG" if all_done() else "GERBANG TERKUNCI"))
		gate_label_inside.text=gate_label.text

func open_for_arrival() -> void:
	period="morning"
	awaiting_arrival=true
	gate_open=true
	gate_visual.position.x=6.2
	gate.get_node("Collision").set_deferred("disabled",true)
	_refresh()

func lock_for_class() -> void:
	awaiting_arrival=false
	gate_open=false
	gate_visual.position.x=0
	gate.get_node("Collision").set_deferred("disabled",false)
	_refresh()
	play_bell()

func open_after_school() -> void:
	period="dismissed"
	awaiting_arrival=false
	gate_open=true
	gate_visual.position.x=6.2
	gate.get_node("Collision").set_deferred("disabled",true)
	dismissal.restore_dismissed()
	_refresh()


func _open_gate() -> void:
	if not is_instance_valid(gate) or gate_open:return
	# Gerbang otomatis bergeser; collider tetap aktif hingga animasi selesai.
	var t:=create_tween()
	t.tween_property(gate_visual,"position:x",6.2,.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	gate_open=true
	gate.get_node("Collision").set_deferred("disabled",true)
	_refresh()
	get_parent()._refresh_hud()

func can_exit(p:Vector3) -> bool:
	var q:Vector3=to_local(p)
	return all_done() and gate_open and q.z>21.5 and absf(q.x)<3.0

func objective() -> String:
	if all_done():return "Pulang sekolah • Ikuti teman ke gerbang" if gate_open else "Pelajaran selesai • Bel pulang"
	if period=="recess":
		if book_state==1:return "Istirahat • Ambil %s dari %s atau kembali ke bangku"%[book_title,helper_name]
		if book_state==2:return "Istirahat • Serahkan %s ke %s atau kembali ke bangku"%[book_title,friend_name]
		if clean_state==1:return "Istirahat • Kumpulkan %s %d/3 atau lanjut belajar"%[item_name,collected_litter.size()]
		return "Istirahat • Jajan, bantu teman, atau ke kelas"
	return "Belajar • Duduk di bangkumu"

func journal() -> String:
	return "%s\nPelajaran: %d/%d\nBantuan teman (opsional): %d/2\n%s: %s\n%s: %s (%d/3)\n\n%s"%[period_name(),tasks_done(),task_total(),side_done(),errand_name,["Belum diterima","Cari "+helper_name,"Kembali ke "+friend_name,"Selesai"][book_state],collect_name,["Belum diterima","Sedang berlangsung","Selesai"][clean_state],collected_litter.size(),objective()]

func map_text() -> String:
	return "UTARA | GEDUNG SEKOLAH\nKiri: kelas dan bangku pemain\nKanan: perpustakaan (Pak Deni)\n\nTENGAH | HALAMAN / LAPANGAN\nKiri: kantin (F untuk jajan)\nKanan: lapangan bola\nBantuan teman tersedia saat istirahat.\n\nSELATAN | GERBANG\nTerbuka setelah dua sesi belajar selesai."

func snapshot(global_pos:Vector3) -> Dictionary:
	var p:Vector3=to_local(global_pos)
	var data:={"schedule_version":1,"period":period,"legacy_completed":legacy_completed,"correct":correct.duplicate(),"book_state":book_state,"clean_state":clean_state,"litter":collected_litter.duplicate(),"gate_open":gate_open,"position":[clampf(p.x,-20,20),clampf(p.y,.05,4),clampf(p.z,-20,21.2)]}
	if period=="recess":data["recess_left"]=recess_left
	return data

func restore(data:Dictionary) -> Vector3:
	correct.clear()
	for v in data.get("correct",[]):correct.append(int(v))
	book_state=int(data.get("book_state",0))
	clean_state=int(data.get("clean_state",0))
	collected_litter.clear()
	for v in data.get("litter",[]):collected_litter.append(int(v))
	if int(data.get("schedule_version",0))==1:
		period=str(data.get("period","morning"))
		legacy_completed=bool(data.get("legacy_completed",false))
	else:
		# Beri pengakuan hari lama yang sudah selesai tanpa mengarang delapan jawaban baru.
		legacy_completed=correct.size()==3 and book_state==3 and clean_state==2
		period="dismissed" if legacy_completed else "morning"
	gate_open=bool(data.get("gate_open",false)) and all_done()
	if gate_open:
		gate.get_node("Collision").set_deferred("disabled",true)
		gate_visual.position.x=6.2
		dismissal.restore_dismissed()
	elif period=="recess":
		# Save lama tidak mencatat sisa detik. Berikan istirahat penuh, termasuk di jam 10:00.
		var left:Variant=data.get("recess_left",RECESS_SECONDS)
		recess_left=RECESS_SECONDS
		if (left is float or left is int) and is_finite(float(left)):
			recess_left=clampf(float(left),0.0,RECESS_SECONDS)
		classroom.restore_recess()
		if recess_left<=RETURN_NOTICE:classroom.start_walk_back()
	_refresh()
	var pos:Array=data.get("position",[SPAWN.x,SPAWN.y,SPAWN.z])
	return to_global(Vector3(float(pos[0]),maxf(.05,float(pos[1])),float(pos[2])))

func complete_practice() -> bool:
	if question_index<0 or question_index>=TOTAL or correct.has(question_index):return false
	correct.append(question_index)
	question_index=-1
	_refresh()
	return true

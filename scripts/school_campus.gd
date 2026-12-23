extends Node3D
## Bab 1: Hari sekolah. Tugas akademik terpisah dari nilai kuis kota.
const NPC=preload("res://scenes/npc.tscn")
const Characters=preload("res://scripts/school_characters.gd")
const Dismissal=preload("res://scripts/school_dismissal.gd")
const AssetKit=preload("res://scripts/asset_kit.gd")
const ORIGIN:=Vector3(800,0,0)
const SPAWN:=Vector3(-10,.05,-10.4)
const TOTAL:=5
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
var grade:=4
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

func configure(selected_grade:int,visual_style:Node) -> void:
	position=ORIGIN
	grade=selected_grade
	style=visual_style
	var f:=FileAccess.open("res://data/school_questions.json",FileAccess.READ)
	if f:
		var parsed=JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:bank=parsed
	_build_campus()
	_setup_school_audio()
	dismissal=Dismissal.new()
	dismissal.name="SchoolDismissal"
	add_child(dismissal)
	dismissal.configure(self)
	_refresh()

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

func _sign(parent:Node3D,text:String,p:Vector3,scale:float=.016,billboard:bool=false,color:Color=Color.WHITE) -> Label3D:
	var l:=Label3D.new()
	l.text=text
	l.font_size=52
	l.pixel_size=scale
	l.outline_size=8
	l.modulate=color
	l.position=p
	if billboard:l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

func _build_campus() -> void:
	var ground:=_box(self,"SchoolGround",Vector3(0,-.5,0),Vector3(48,1,48),GRASS)
	if is_instance_valid(style):ground.get_node("Visual").material_override=style._get_surface(0,Color(.34,.52,.28))
	var surrounding:=_box(self,"Surrounding",Vector3(0,-1.0,0),Vector3(140,.3,140),GRASS,false)
	if is_instance_valid(style):surrounding.get_node("Visual").material_override=style._get_surface(0,Color(.32,.47,.27))
	var yard:=_box(self,"SchoolYard",Vector3(0,.013,5),Vector3(28,.026,33),GRAY,false)
	if is_instance_valid(style):yard.get_node("Visual").material_override=style._get_surface(2,Color(.62,.63,.58))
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
	_sign(self,"SD INVESTA",Vector3(0,4.16,20.48),.015,false,Color("#f9d28b")).rotation.y=PI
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
	gate_label=_sign(self,"GERBANG TERKUNCI",Vector3(0,2.5,20.30),.012,true,Color("#ffd06c"))
	# Vista lingkungan luar gerbang, sehingga transisi ke Bab 2 tampak terhubung.
	# Pemain ditransfer setelah melewati gerbang, tidak menjelajah stage dekorasi ini.
	var outside:=_box(self,"OutsideGround",Vector3(0,-.5,47),Vector3(55,1,48),GRASS,false)
	if is_instance_valid(style):outside.get_node("Visual").material_override=style._get_surface(0,Color(.34,.52,.28))
	var road:=_box(self,"OutsideRoad",Vector3(0,.018,45),Vector3(7.5,.036,44),NAVY,false)
	if is_instance_valid(style):road.get_node("Visual").material_override=style._get_surface(1,Color(.17,.20,.23))
	for x in [-5.3,5.3]:
		var walk:=_box(self,"OutsideSidewalk",Vector3(x,.035,45),Vector3(2.0,.04,44),GRAY,false)
		if is_instance_valid(style):walk.get_node("Visual").material_override=style._get_surface(2,Color(.55,.56,.52))
	for z in [25,30,35,40,45,50,55,60]:
		_box(self,"OutsideRoadMark",Vector3(0,.045,z),Vector3(.13,.015,2.5),Color("#e8c752"),false)
	for i in range(4):
		var x:float=-11.0 if i%2==0 else 11.0
		var z:float=31.0+floori(i/2.0)*12.0
		AssetKit.place(self,AssetKit.building_name(i+3),Vector3(x,0,z),Vector3(8.5,6,8.5),i%3,false,true,PI/2 if x<0 else -PI/2)
		AssetKit.place(self,"tree-small",Vector3(x*.72,0,z+4.6),Vector3(1.8,3.7,1.8),0,false,false)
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
	_doorway(-10.0,"KELAS %d"%grade)
	_doorway(9.0,"PERPUSTAKAAN")
	_box(self,"SchoolRoof",Vector3(0,4.65,-12),Vector3(35.7,.45,15),BRICK)
	_box(self,"RoofTrim",Vector3(0,4.46,-4.65),Vector3(35.7,.28,.55),NAVY,false)
	_box(self,"Veranda",Vector3(0,4.0,-2.7),Vector3(34,.24,4.5),NAVY)
	for x in [-16.5,-4.4,4.4,16.5]:
		_box(self,"VerandaPillar",Vector3(x,1.96,-.8),Vector3(.36,3.92,.36),CREAM)
		_box(self,"ColumnBase",Vector3(x,.34,-.8),Vector3(.48,.68,.48),NAVY,false)
	# Atap miring dan papan nama statis berada di depan fasad, tidak billboard.
	var front_roof:=_box(self,"RoofSouth",Vector3(0,5.55,-8.2),Vector3(36,.24,8.0),BRICK,false)
	front_roof.rotation.x=deg_to_rad(19)
	var back_roof:=_box(self,"RoofNorth",Vector3(0,5.55,-15.8),Vector3(36,.24,8.0),BRICK,false)
	back_roof.rotation.x=deg_to_rad(-19)
	_box(self,"RidgeCap",Vector3(0,6.88,-12),Vector3(36,.23,.36),Color("#a85a42"),false)
	_box(self,"SchoolNameBoard",Vector3(0,4.47,-.36),Vector3(12.5,.66,.16),NAVY,false)
	_sign(self,"SD INVESTA  •  SEKOLAH CERIA",Vector3(0,4.46,-.24),.014,false,Color("#f9d28b"))
	_box(self,"CoveredWalkway",Vector3(0,.028,-2.6),Vector3(34,.035,4.6),GRAY,false)
	_box(self,"Chalkboard",Vector3(-10,2.85,-18.72),Vector3(7,1.75,.12),Color("#30564b"),false)
	_sign(self,"SELAMAT PAGI\nBelajar bersama",Vector3(-10,2.85,-18.48),.012,false)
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
	_sign(self,"7 × 8",Vector3(-16.1,2.5,-18.45),.008,false,Color("#344f58"))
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
	# Papan jadwal terpasang di lorong, bukan teks mengambang.
	_box(self,"NoticeBoard",Vector3(-3,1.80,-4.57),Vector3(2.8,1.50,.13),WOOD,false)
	_sign(self,"JADWAL HARI INI",Vector3(-3,2.22,-4.43),.008,false,Color("#fff0ca"))
	for i in range(3):
		_box(self,"NoticePaper",Vector3(-3,1.15+.40*i,-4.47),Vector3(2.22,.32,.05),Color("#f3e4bd"),false)
		_sign(self,["PIKET & PULANG","ISTIRAHAT","07.00 • BELAJAR"][i],Vector3(-3,1.15+.40*i,-4.39),.006,false,Color("#394e5c"))
	for x in [-12,12]:
		for z in [3,12]:
			AssetKit.place(self,"tree-small",Vector3(x+(-4 if x<0 else 4),0,z),Vector3(2.4,4.8,2.4),0,true,false)
	# Lapangan dan marka tanpa mengganggu jalur menuju gerbang.
	var court:=_box(self,"SportCourt",Vector3(8,.026,7.5),Vector3(10,.025,11),Color("#b5a477"),false)
	for x in [3.0,13.0]:
		_box(self,"CourtLine",Vector3(x,.051,7.5),Vector3(.10,.014,11),Color.WHITE,false)
	for z in [2.0,13.0]:
		_box(self,"CourtLine",Vector3(8,.051,z),Vector3(10,.014,.10),Color.WHITE,false)
	_box(self,"BasketPost",Vector3(13.8,1.7,7.5),Vector3(.23,3.4,.23),NAVY)
	_box(self,"Backboard",Vector3(13.45,3.15,7.5),Vector3(.14,.8,1.2),CREAM,false)
	_box(self,"FlagPole",Vector3(-13.2,2.5,7),Vector3(.13,5,.13),NAVY)
	_box(self,"FlagRed",Vector3(-12.44,4.5,7),Vector3(1.4,.43,.04),Color("#c84c4c"),false)
	_box(self,"FlagWhite",Vector3(-12.44,4.07,7),Vector3(1.4,.43,.04),Color.WHITE,false)
	# Detail halaman: pagar berwarna, bangku dan tanaman.
	for x in [-21.0,21.0]:
		_box(self,"SideWallTrim",Vector3(x,.5,0),Vector3(.44,1.0,42),NAVY,false)
		_box(self,"SideWallCap",Vector3(x,3.55,0),Vector3(.48,.16,42),NAVY,false)
	for x in [-12.0,12.0]:
		_box(self,"FrontWallTrim",Vector3(x,.48,20.76),Vector3(18,.9,.11),NAVY,false)
	for x in [-16.5,16.5]:
		_box(self,"BenchSeat",Vector3(x,.54,16.0),Vector3(2.0,.18,.72),WOOD)
		_box(self,"BenchBack",Vector3(x,.94,16.28),Vector3(2.0,.58,.13),WOOD)
		AssetKit.place(self,"planter",Vector3(x,.02,-.4),Vector3(1.3,.65,1.1),0,true,false)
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
	_npc("friend","Raka","Teman sekelas",Vector3(-11,.05,2),Color("#ce5256"),true)
	_npc("librarian","Pak Deni","Pustakawan",Vector3(7,.05,-12.2),Color("#437f8a"),false)
	_npc("clean","Siti","Teman piket",Vector3(11,.05,11),Color("#bd626f"),true)
	_npc("guard","Pak Arif","Penjaga sekolah",Vector3(-4.5,.05,18),Color("#557555"),false)
	_npc("friend2","Nisa","Teman sekolah",Vector3(-5,.05,10),Color("#df9d43"),true)
	for i in range(3):
		var pos:Vector3=[Vector3(-7,.08,6),Vector3(7,.08,4),Vector3(14,.08,14)][i]
		var paper:=_box(self,"SampahKertas"+str(i),pos,Vector3(.43,.035,.33),Color("#faf6e7"),false)
		paper.rotation.y=.6+i*.7
		_sign(paper,"KERTAS",Vector3(0,.60,0),.008,true,Color("#80e5c0"))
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
		var pane:=_box(self,"WindowGlass",Vector3(x,2.17,-5),Vector3(span-.26,1.84,.13),Color("#79b5c9"),true)
		var glass:=StandardMaterial3D.new()
		glass.albedo_color=Color(.34,.67,.77,.43)
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness=.20
		pane.get_node("Visual").material_override=glass
		pane.get_node("Visual").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(self,"WindowMullion",Vector3(x,2.17,-4.90),Vector3(.11,1.89,.16),NAVY,false)
		_box(self,"WindowHorizontal",Vector3(x,2.16,-4.90),Vector3(span-.14,.10,.17),NAVY,false)
		_box(self,"WindowJamb",Vector3(a+span*i,2.17,-5),Vector3(.26,1.9,.42),CREAM,true)
		_box(self,"WindowSill",Vector3(x,1.23,-4.83),Vector3(span,.15,.48),NAVY,false)
	_box(self,"WindowEnd",Vector3(b,2.17,-5),Vector3(.20,1.9,.42),CREAM,true)

func _doorway(x:float,caption:String) -> void:
	_box(self,"DoorLintel",Vector3(x,3.55,-5),Vector3(2.8,1.30,.40),CREAM)
	for side in [-1.0,1.0]:
		_box(self,"DoorFrame",Vector3(x+side*1.30,1.44,-4.96),Vector3(.16,2.88,.22),NAVY,false)
		# Pintu berada pada posisi terbuka, rapat sisi kusen. Jalan masuk tetap lega.
		var door:=_box(self,"OpenDoor",Vector3(x+side*1.22,1.30,-5.66),Vector3(1.16,2.6,.13),WOOD,true)
		door.rotation.y=PI/2
		_box(door,"DoorHandle",Vector3(.37,0,.1),Vector3(.09,.10,.1),Color("#d3b875"),false)
	_box(self,"RoomSign",Vector3(x,3.56,-4.73),Vector3(4.4,.61,.13),NAVY,false)
	_sign(self,caption,Vector3(x,3.56,-4.59),.011,false,Color("#f8d78f"))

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
	var label:=_sign(self,"KANTIN",Vector3(x+1.77,2.52,z),.014,false,Color("#f6e5b6"))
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
	var scale_factor:float=.88+float(posmod(variant,4))*.025
	model.scale=Vector3.ONE*scale_factor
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
		npc.use_school_avatar(.89 if id=="clean" else .94,40+["friend","clean","friend2"].find(id),id!="friend")
	elif id=="teacher":Characters.teacher(npc)
	npc.get_node("Hint").hide()
	npcs.append(npc)
	npc_ids[npc]=id

func tasks_done() -> int:
	return correct.size()+(1 if book_state==3 else 0)+(1 if clean_state==2 else 0)

func all_done() -> bool:
	return tasks_done()==TOTAL

func next_question() -> int:
	for i in range(3):
		if not correct.has(i):return i
	return -1

func greeting(npc:CharacterBody3D) -> String:
	match npc_ids.get(npc,""):
		"teacher":return "Selamat pagi! Sebelum istirahat, mari jawab tiga pertanyaan. Kalau belum benar, kamu bisa mencoba lagi." if next_question()>=0 else "Hebat! Ketiga latihan sudah benar. Bantu temanmu; setelah semua tugas selesai, bel pulang akan berbunyi."
		"friend":
			match book_state:
				0:return "Hei, aku lupa mengambil buku bacaan di perpustakaan. Bisa bantu ambilkan dari Pak Deni?"
				1:return "Pak Deni ada di ruangan perpustakaan sebelah kanan kelas."
				2:return "Wah, apa kamu sudah membawa bukunya?"
				_:return "Terima kasih sudah membantuku mengambil buku!"
		"librarian":return "Selamat datang di perpustakaan. Buku yang dibutuhkan Raka sudah tersedia." if book_state==1 else "Buku boleh dipinjam dengan izin. Jika Raka membutuhkan bantuan, temui dia di halaman."
		"clean":
			if clean_state==0:return "Ada tiga kertas berserakan di halaman. Bantu aku membersihkannya, yuk!"
			if clean_state==2:return "Terima kasih! Halaman kita jadi bersih."
			return "Kertas terkumpul %d dari 3. Kembali padaku setelah semuanya diambil."%collected_litter.size()
		"guard":return "Selamat jalan! Hati-hati di jalan dan patuhi aturan lalu lintas." if all_done() else "Belum waktunya keluar. Bel pulang akan berbunyi setelah semua tugas selesai."
	return str(npc.profile.get("greeting","Selamat pagi! Belajar bersama teman selalu lebih menyenangkan. Semangat!"))

func choices(npc:CharacterBody3D) -> Array:
	var action:=""
	match npc_ids.get(npc,""):
		"teacher":
			var i:=next_question()
			if i>=0:action="Latihan %d / 3"%(i+1)
		"friend":
			if book_state==0:action="Bantu ambil buku"
			elif book_state==2:action="Serahkan buku"
		"librarian":
			if book_state==1:action="Pinjam buku untuk Raka"
		"clean":
			if clean_state==0:action="Bantu piket"
			elif clean_state==1 and collected_litter.size()==3:action="Laporkan selesai"
		"guard":
			if not all_done():action="Lihat tugas yang tersisa"
	return [action,"","","Akhiri percakapan"]

func interact(npc:CharacterBody3D,index:int) -> Dictionary:
	if index!=0:return {}
	var id:String=npc_ids.get(npc,"")
	if id=="teacher":
		question_index=next_question()
		if question_index>=0:
			var questions:Array=bank.get(str(grade),[])
			if question_index<questions.size():return {"question":questions[question_index]}
	elif id=="friend":
		if book_state==0:book_state=1
		elif book_state==2:book_state=3
	elif id=="librarian" and book_state==1:
		book_state=2
		_refresh()
		return {"message":"Ini buku bacaannya. Bawa kembali kepada Raka di halaman, ya."}
	elif id=="clean":
		if clean_state==0:clean_state=1
		elif clean_state==1 and collected_litter.size()==3:clean_state=2
	_refresh()
	return {"message":greeting(npc)}

func submit(index:int) -> Dictionary:
	if question_index<0 or question_index>=3:return {}
	var q:Dictionary=bank[str(grade)][question_index]
	var right:bool=index==int(q["answer"])
	if right and not correct.has(question_index):correct.append(question_index)
	question_index=-1
	_refresh()
	return {"correct":right,"correct_index":q["answer"],"explanation":q["explanation"]}

func nearest_litter(p:Vector3) -> int:
	if clean_state!=1:return -1
	var best:=2.05
	var found:=-1
	for i in range(litter_nodes.size()):
		if collected_litter.has(i):continue
		var d:=p.distance_to(litter_nodes[i].global_position)
		if d<best:best=d;found=i
	return found

func collect_litter(i:int) -> bool:
	if clean_state!=1 or i<0 or i>=3 or collected_litter.has(i):return false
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
		school_audience.volume_db=linear_to_db(maxf(.0001,main.audio.effects_level*(.027 if quiet else .085)))

func _refresh() -> void:
	for i in range(litter_nodes.size()):litter_nodes[i].visible=clean_state==1 and not collected_litter.has(i)
	for npc in npcs:
		var action:Array=choices(npc)
		var marker:Label3D=npc.marker
		marker.visible=not npc.talking and action[0]!=""
		marker.text="!" if action[0]!="" else ""
		marker.modulate=Color("#ffd070") if npc_ids[npc]=="teacher" else Color("#8ce6cf")
	if gate_label:gate_label.text="GERBANG TERBUKA" if gate_open else ("WAKTUNYA PULANG" if all_done() else "GERBANG TERKUNCI")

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
	if next_question()>=0:return "Temui Bu Mirna di ruang kelas."
	if book_state==0:return "Temui Raka di halaman."
	if book_state==1:return "Pinjam buku dari Pak Deni di perpustakaan."
	if book_state==2:return "Serahkan buku kepada Raka."
	if clean_state==0:return "Temui Siti di lapangan."
	if clean_state==1:return "Ambil kertas %d/3, lalu lapor Siti."%collected_litter.size()
	if not gate_open:return "Semua tugas selesai! Bel pulang berbunyi."
	return "Waktunya pulang! Ikuti teman keluar gerbang."

func journal() -> String:
	return "LATIHAN KELAS: %d/3 benar\nBUKU RAKA: %s\nPIKET SITI: %s (%d/3 kertas)\n\n%s"%[correct.size(),["Belum diterima","Cari Pak Deni","Kembali ke Raka","Selesai"][book_state],["Belum diterima","Sedang berlangsung","Selesai"][clean_state],collected_litter.size(),objective()]

func map_text() -> String:
	return "UTARA • GEDUNG SEKOLAH\nKiri: ruang kelas (Bu Mirna)\nKanan: perpustakaan (Pak Deni)\n\nTENGAH • HALAMAN / LAPANGAN\nRaka di kiri, Siti di kanan\n\nSELATAN • GERBANG\nPak Arif di dekat gerbang"

func snapshot(global_pos:Vector3) -> Dictionary:
	var p:Vector3=to_local(global_pos)
	return {"correct":correct.duplicate(),"book_state":book_state,"clean_state":clean_state,"litter":collected_litter.duplicate(),"gate_open":gate_open,"position":[clampf(p.x,-20,20),clampf(p.y,.05,4),clampf(p.z,-20,21.2)]}

func restore(data:Dictionary) -> Vector3:
	correct.clear()
	for v in data.get("correct",[]):correct.append(int(v))
	book_state=int(data.get("book_state",0))
	clean_state=int(data.get("clean_state",0))
	collected_litter.clear()
	for v in data.get("litter",[]):collected_litter.append(int(v))
	gate_open=bool(data.get("gate_open",false)) and all_done()
	if gate_open:
		gate.get_node("Collision").set_deferred("disabled",true)
		gate_visual.position.x=6.2
		dismissal.restore_dismissed()
	_refresh()
	var p:Array=data.get("position",[SPAWN.x,SPAWN.y,SPAWN.z])
	return to_global(Vector3(float(p[0]),maxf(.05,float(p[1])),float(p[2])))

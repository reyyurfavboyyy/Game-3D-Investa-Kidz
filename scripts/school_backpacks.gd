extends Node3D
## Semua murid (bukan guru) menyimpan tas di meja/rak selama berada di sekolah.
const Characters=preload("res://scripts/school_characters.gd")
const BagVisual=preload("res://scripts/player_wardrobe_visual.gd")
var campus:Node3D
var records:Array[Dictionary]=[]
var rack:StaticBody3D
var bag_template:Node3D

func configure(school:Node3D) -> void:
	campus=school
	bag_template=BagVisual.make_bag_prop()
	# Bangku dan meja tetap milik holder di kelas. Tas tidak ikut bergerak saat istirahat.
	for h in campus.seated_students:
		var pos:Vector3=h.position
		if pos.x>0:
			pos+=Vector3(.28 if pos.x<10.5 else -.28,.91,-1.30)
		else:pos+=Vector3(-.45,.805,-1.05)
		_register(h,h.get_child(0),pos)
	# Murid di halaman/perpustakaan yang tidak memiliki meja sendiri memakai rak tas.
	_make_rack()
	var i:=0
	for n in campus.npcs:
		if not is_instance_valid(n.school_avatar):continue
		var pos:Vector3=rack.position+Vector3(-.66+float(i%3)*.66,.17+floorf(float(i)/3.0)*.54,0)
		_register(n,n.school_avatar,pos)
		i+=1
	if is_instance_valid(bag_template):
		bag_template.free()
		bag_template=null

func _register(student_node:Node3D,model:Node3D,pos:Vector3) -> void:
	var bag:=bag_template.duplicate() as Node3D
	bag.name="ClassmateBag_%02d"%records.size()
	add_child(bag)
	bag.position=pos
	bag.scale=Vector3.ONE*.70
	bag.rotation.y=0.14*float(records.size()%5-2)
	if Characters.set_student_outfit(model,"uniform"):
		bag.show()
	else:
		push_warning("Tas murid belum dapat dipisahkan: "+student_node.name)
		bag.hide()
	records.append({"owner":student_node,"model":model,"prop":bag})

func _panel(parent:Node3D,nm:String,pos:Vector3,size:Vector3,color:Color) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=.85
	mesh.material=mat
	var part:=MeshInstance3D.new()
	part.name=nm
	part.mesh=mesh
	parent.add_child(part)
	part.position=pos

func _make_rack() -> void:
	rack=StaticBody3D.new()
	rack.name="RakTasMurid"
	add_child(rack)
	rack.position=Vector3(13.5,0,-4.15)
	var wood:=Color("#ac805f")
	var trim:=Color("#4c7183")
	_panel(rack,"Back",Vector3(0,.93,-.24),Vector3(2.18,1.86,.08),wood)
	for x in [-1.04,1.04]:
		_panel(rack,"Side",Vector3(x,.93,0),Vector3(.10,1.86,.56),wood)
	for row in range(4):
		_panel(rack,"Shelf",Vector3(0,.12+.54*row,0),Vector3(2.18,.10,.56),trim)
	var col:=CollisionShape3D.new()
	col.name="CollisionShape3D"
	var box:=BoxShape3D.new()
	box.size=Vector3(2.18,1.86,.56)
	col.shape=box
	col.position=Vector3(0,.93,0)
	rack.add_child(col)
	var label:=Label3D.new()
	label.text="RAK TAS"
	label.font_size=40
	label.pixel_size=.008
	label.outline_size=7
	label.modulate=Color("#ffeeab")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	rack.add_child(label)
	label.position=Vector3(0,2.06,.23)

func take_bag(student_node:Node3D) -> void:
	for row in records:
		if row["owner"]!=student_node:continue
		if Characters.set_student_outfit(row["model"],"uniform_bag"):
			row["prop"].hide()
		return

func finish_day() -> void:
	# Saat load setelah bel pulang, tidak ada tas tertinggal di kelas/rak.
	for row in records:
		take_bag(row["owner"])
		row["prop"].hide()

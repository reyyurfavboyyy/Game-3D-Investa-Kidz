extends Node3D
const Motion=preload("res://scripts/character_motion.gd")
const NPCHeading=preload("res://scripts/npc_heading.gd")
## Sutradara adegan pulang: bel, persiapan serempak, rute kelas -> gerbang.
## Setelah kamera kembali, siswa tetap berjalan sampai benar-benar keluar.
const LENGTH:=12.8
const GATE_TIME:=7.0
var campus:Node3D
var main:Node
var bell:Node3D
var cam:Camera3D
var layer:CanvasLayer
var caption:Label
var heading:Label
var actors:Array[Dictionary]=[]
var elapsed:=0.0
var started:=false
var cinematic:=false
var gate_requested:=false
var departed:=0
var shot:=-1
var teacher:CharacterBody3D

func configure(s:Node3D) -> void:
	campus=s
	main=s.get_parent()
	_build_bell()
	set_physics_process(false)

func _metal(c:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=.45
	m.roughness=.38
	return m

func _mesh(parent:Node3D,nm:String,mesh:Mesh,p:Vector3,m:Material) -> MeshInstance3D:
	var o:=MeshInstance3D.new()
	o.name=nm
	o.mesh=mesh
	o.material_override=m
	parent.add_child(o)
	o.position=p
	return o

func _build_bell() -> void:
	# Bel fisik di serambi; ayunan diputar bersama bunyi bel saat pulang.
	var brass:=_metal(Color("#d3a04c"))
	var navy:=_metal(Color("#374d59"))
	var beam:=BoxMesh.new()
	beam.size=Vector3(.46,.12,.22)
	_mesh(self,"BellBracket",beam,Vector3(-7.8,3.78,-1.0),navy)
	bell=Node3D.new()
	bell.name="SchoolBellPivot"
	add_child(bell)
	bell.position=Vector3(-7.8,3.68,-1.0)
	var cap:=CylinderMesh.new()
	cap.top_radius=.09
	cap.bottom_radius=.20
	cap.height=.26
	_mesh(bell,"BellBody",cap,Vector3(0,-.15,0),brass)
	var lip:=CylinderMesh.new()
	lip.top_radius=.20
	lip.bottom_radius=.29
	lip.height=.14
	_mesh(bell,"BellFlare",lip,Vector3(0,-.34,0),brass)
	var dark:=CylinderMesh.new()
	dark.top_radius=.25
	dark.bottom_radius=.25
	dark.height=.025
	_mesh(bell,"BellMouth",dark,Vector3(0,-.42,0),navy)
	var clapper:=SphereMesh.new()
	clapper.radius=.075
	clapper.height=.15
	_mesh(bell,"Clapper",clapper,Vector3(0,-.48,0),brass)


func begin() -> void:
	if started or not campus.all_done():return
	started=true
	main.daily.dismissal()
	cinematic=true
	elapsed=0
	main.player.controls_enabled=false
	main.player.velocity=Vector3.ZERO
	main.nearest=null
	main.nearest_litter=-1
	main.ui.begin_return()
	main.ui.mode="dismissal"
	main.ui.hud.hide()
	main.ui.prompt.hide()
	_prepare_students()
	_make_overlay()
	cam=Camera3D.new()
	cam.name="DismissalCamera"
	cam.fov=52
	add_child(cam)
	cam.make_current()
	campus.play_bell(true)
	_set_shot(0)
	set_physics_process(true)
	campus._refresh()
	main._refresh_hud()

func _prepare_students() -> void:
	for adult in campus.npcs:
		if campus.npc_ids.get(adult,"")=="teacher":teacher=adult
	for i in range(campus.seated_students.size()):
		var h:Node3D=campus.seated_students[i]
		var model:Node3D=h.get_child(0)
		var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
		var p:Vector3=h.position
		var library:=p.x>0
		var row:int=clampi(roundi((-p.z-8.5)/2.6),0,2)
		var aisle:float
		var door:float
		if library:
			aisle=8.0 if p.x<10.5 else 13.0
			door=9.0+(-.62 if p.x<10.5 else .62)
		else:
			aisle=-16.0 if p.x< -13 else (-10.55 if p.x< -10 else (-9.45 if p.x< -7 else -4.0))
			door=-10.0+(-.62 if p.x< -10 else .62)
		var route:Array[Vector3]=[Vector3(aisle,.035,p.z),Vector3(aisle,.035,-6.45),Vector3(door,.035,-6.45),Vector3(door,.035,-3.2)]
		var lane:float=[-1.6,0.0,1.6][i%3]
		route.append_array(_yard_route(Vector3(door,.035,-3.2),lane,i))
		var launch:=3.5+float(row)*1.45+float(i%4)*.32
		if library:launch=4.0+float(i%2)*.6
		actors.append({"node":h,"visual":model,"anim":anim,"book":h.get_meta("desk_book",null),"initial":p,"route":route,"index":0,"launch":launch,"pack":false,"walking":false,"done":false,"speed":2.65+float(i%3)*.12})
	# Anak yang sudah berada di halaman langsung menuju gerbang.
	var copy:Array=campus.npcs.duplicate()
	for n in copy:
		if not is_instance_valid(n.school_avatar):continue
		var p:Vector3=n.position
		var i:=actors.size()
		n.set_physics_process(false)
		n.end_talk()
		n.velocity=Vector3.ZERO
		n.get_node("NameLabel").hide()
		n.get_node("Hint").hide()
		n.marker.hide()
		campus.backpacks.take_bag(n)
		campus.npcs.erase(n)
		var route:Array[Vector3]=_yard_route(p,[-1.6,0.0,1.6][i%3],i)
		actors.append({"node":n,"visual":n.visual,"anim":n.school_animation,"book":null,"initial":p,"route":route,"index":0,"launch":2.2+float(i-12)*.32,"pack":true,"walking":false,"done":false,"speed":2.5+float(i%3)*.16})

func _yard_route(p:Vector3,lane:float,i:int) -> Array[Vector3]:
	var result:Array[Vector3]=[]
	var h:=p
	if p.z<0:
		# Celah di antara pilar serambi, bukan menembus dinding.
		var passage:=p.x
		for pillar in [-16.5,-4.4,4.4,16.5]:
			if absf(passage-pillar)<.85:passage=pillar+1.1
		result.append(Vector3(passage,.035,p.z))
		result.append(Vector3(passage,.035,1.4))
		h=Vector3(passage,.035,1.4)
	# Jalur sisi kanan lapangan menghindari tiang basket dan tempat sampah.
	if h.x>13.5 and h.z<14:
		result.append(Vector3(14.9,.035,14.7))
		h=Vector3(14.9,.035,14.7)
	if h.z<16.5:result.append(Vector3(lane,.035,16.5))
	result.append(Vector3(lane,.035,19.25))
	result.append(Vector3(lane,.035,22.25))
	var side:float=-1 if i%2==0 else 1
	result.append(Vector3(side*5.3,.05,23.0+float(i%3)*.25))
	result.append(Vector3(side*17.0,.05,23.0+float(i%3)*.25))
	return result

func _make_overlay() -> void:
	layer=CanvasLayer.new()
	layer.layer=30
	add_child(layer)
	var root:=Control.new()
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for bottom in [false,true]:
		var bar:=ColorRect.new()
		bar.color=Color(.025,.045,.07,.96)
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
		bar.offset_top=-90 if bottom else 0
		bar.offset_bottom=0 if bottom else 55
	heading=Label.new()
	root.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	heading.offset_top=12
	heading.offset_bottom=48
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",22)
	heading.modulate=Color("#f3cd86")
	heading.text="HARI %d SELESAI   |   SD INVESTA"%main.daily.day
	caption=Label.new()
	root.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top=-78
	caption.offset_bottom=-9
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",22)

func _set_shot(which:int) -> void:
	shot=which
	if not cinematic:return
	match which:
		0:
			cam.fov=40
			cam.position=Vector3(-7.8,2.85,1.70)
			cam.look_at(campus.to_global(Vector3(-7.8,3.34,-1.0)))
			caption.text="KRING... KRING!  |  Bel pulang berbunyi."
		1:
			cam.fov=63
			cam.position=Vector3(-10.0,2.85,-6.1)
			cam.look_at(campus.to_global(Vector3(-10,1.0,-13.4)))
			caption.text="Bu Mirna: Hebat! Waktunya rapikan buku dan bersiap pulang."
			if is_instance_valid(teacher):teacher.begin_talk(campus.to_global(Vector3(-10,0,-9)))
			var pan:=create_tween()
			pan.tween_property(cam,"position",Vector3(-9.2,2.65,-6.4),4.3).set_trans(Tween.TRANS_SINE)
		2:
			cam.fov=58
			cam.position=Vector3(4.6,3.15,12.2)
			cam.look_at(campus.to_global(Vector3(0,1.35,20.3)))
			caption.text="Gerbang dibuka. Teman-teman berjalan pulang bersama."
			if is_instance_valid(teacher):teacher.end_talk()

func _pack(a:Dictionary) -> void:
	a["pack"]=true
	var b:Node3D=a["book"]
	var h:Node3D=a["node"]
	# Buku bergerak dari meja ke depan badan lalu dimasukkan ke tas.
	if is_instance_valid(b):
		var t:=create_tween()
		t.tween_property(b,"position",h.position+Vector3(0,.8,-.20),.42).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(b,"position",h.position+Vector3(0,.86,.15),.35)
		t.tween_callback(b.hide)
	var anim:AnimationPlayer=a["anim"]
	var stand:=create_tween()
	stand.tween_interval(.44)
	stand.tween_callback(func():campus.backpacks.take_bag(h))
	stand.tween_callback(func():anim.play("Idle",.52))
	anim.speed_scale=1.0

func _move_actor(a:Dictionary,delta:float,i:int) -> void:
	if a["done"]:return
	if not a["pack"] and elapsed>=2.35+float(i%4)*.085:_pack(a)
	if elapsed<float(a["launch"]):return
	var node:Node3D=a["node"]
	var route:Array=a["route"]
	var idx:int=a["index"]
	if idx>=route.size():
		a["done"]=true
		node.hide()
		if node is CharacterBody3D:
			node.collision_layer=0
			node.collision_mask=0
		else:
			node.get_node("OccupiedChair/CollisionShape3D").set_deferred("disabled",true)
		departed+=1
		return
	var target:Vector3=route[idx]
	if target.z>20.0 and not campus.gate_open:return
	var v:Vector3=target-node.position
	v.y=0
	if v.length()<.12:
		a["index"]=idx+1
		return
	var dir:=v.normalized()
	var next:Vector3=node.position+dir*minf(v.length(),float(a["speed"])*delta)
	# Jarak antrean: siswa tidak berlari menembus pemain atau teman di depannya.
	var blocked:=false
	if not cinematic:
		var pp:Vector3=campus.to_local(main.player.global_position)
		blocked=Vector2(next.x-pp.x,next.z-pp.z).length()<.65
	for j in range(i):
		var other:Dictionary=actors[j]
		if not other["done"] and other["walking"]:
			var op:Vector3=other["node"].position
			if Vector2(op.x-next.x,op.z-next.z).length()<.58:
				blocked=true
				break
	var anim:AnimationPlayer=a["anim"]
	if blocked:
		if anim.current_animation!="Idle":anim.play("Idle",.2)
		return
	var visual:Node3D=a["visual"]
	if not a["walking"]:
		a["walking"]=true
		if not node is CharacterBody3D:
			var c:CollisionShape3D=node.get_node("OccupiedChair/CollisionShape3D")
			c.position.y=.72
	if not NPCHeading.turn_for_step(visual,dir,delta):
		if anim.current_animation!="Idle":anim.play("Idle",.12)
		return
	node.position=Vector3(next.x,.035,next.z)
	if anim.current_animation!="Walk":
		anim.get_animation("Walk").loop_mode=Animation.LOOP_LINEAR
		anim.play("Walk",.18)
	anim.speed_scale=Motion.pace(minf(v.length()/delta,float(a["speed"])),false,anim.get_parent().global_basis.y.length())

func _physics_process(delta:float) -> void:
	elapsed+=delta
	bell.rotation.z=sin(elapsed*TAU*2.4)*.48*maxf(0.0,1.0-elapsed/2.5)
	if cinematic:
		if elapsed>=2.2 and shot==0:_set_shot(1)
		if elapsed>=6.8 and shot==1:_set_shot(2)
		if elapsed>=LENGTH:_finish_camera()
	if elapsed>=GATE_TIME and not gate_requested:
		gate_requested=true
		campus._open_gate()
	for i in range(actors.size()):_move_actor(actors[i],delta,i)
	if departed>=actors.size() and not cinematic:
		set_physics_process(false)

func _finish_camera() -> void:
	cinematic=false
	main.player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	if is_instance_valid(cam):cam.queue_free()
	if is_instance_valid(layer):layer.queue_free()
	main.ui.close_modal()
	main.player.controls_enabled=true
	main._refresh_hud()

func restore_dismissed() -> void:
	# Save saat gerbang sudah terbuka: tidak mengulang cutscene atau memenuhi kelas lagi.
	started=true
	campus.backpacks.finish_day()
	for h in campus.seated_students:
		h.hide()
		h.get_node("OccupiedChair/CollisionShape3D").set_deferred("disabled",true)
		var b:Node3D=h.get_meta("desk_book",null)
		if is_instance_valid(b):b.hide()
		departed+=1
	for n in campus.npcs.duplicate():
		if is_instance_valid(n.school_avatar):
			n.hide()
			n.set_physics_process(false)
			n.collision_layer=0
			n.collision_mask=0
			campus.npcs.erase(n)
			departed+=1

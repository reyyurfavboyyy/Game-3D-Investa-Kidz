extends Node3D
## Simulasi edukasi: 24 simpang lampu, 24 simpang STOP; kendali lajur kiri.
## Titik henti berasal dari marka yang sudah dibuat RoadNetwork, sama bagi semua mobil.
const AXES=[-118.0,-84.0,-42.0,0.0,42.0,84.0,118.0]
const CAR_NOSE:=1.39
const CAR_BUFFER:=.18
const DARK:=Color(.075,.095,.12)
const METAL:=Color(.39,.45,.47)
const WHITE:=Color(.98,.98,.94)
const RED:=Color(.92,.07,.08)
const GREEN:=Color(.12,.90,.28)
const AMBER:=Color(1,.79,.07)
var road
var junctions:Array[Dictionary]=[]
var approaches:Array[Dictionary]=[]
var lamps:Array[Dictionary]=[]
var owners:Dictionary={}
var phase_override:Dictionary={} # untuk QA deterministik, tidak dipakai gameplay biasa
var clock:float=0
var materials:Dictionary={}
var meshes:Dictionary={}
var sign_counts:Dictionary={"signal":0,"stop":0,"speed":0,"zebra":0}
var pedestrians:Array[Node]=[]

func configure(network:Node3D) -> void:
	road=network
	add_to_group("traffic_control")
	pedestrians=get_tree().get_nodes_in_group("npc_citizens")
	pedestrians.append_array(get_tree().get_nodes_in_group("player"))
	for rect in road.junction_rects:
		var c:Vector2=rect.get_center()
		var outer:bool=absf(c.x)==118 or absf(c.y)==118
		var info:Dictionary={"center":c,"rect":rect,"kind":"stop" if outer else "signal","offset":float(posmod(roundi(c.x+c.y),11))*.7}
		junctions.append(info)
		for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
			if not _exists(c,d):continue
			var horizontal:bool=absf(d.x)>.5
			var half_along:float=rect.size.x/2 if horizontal else rect.size.y/2
			var half_across:float=rect.size.y/2 if horizontal else rect.size.x/2
			var left:=Vector2(d.y,-d.x)
			var stop_center:Vector2=c-d*(half_along+3.25)
			var crossing_center:Vector2=c-d*(half_along+1.6)
			var cross_size:=Vector2(1.7,half_across*2-.8) if horizontal else Vector2(half_across*2-.8,1.7)
			var approach:Dictionary={"junction":info,"direction":d,"horizontal":horizontal,"stop":stop_center,"crossing":Rect2(crossing_center-cross_size/2,cross_size),"half_across":half_across}
			approaches.append(approach)
			var pole_at:Vector2=stop_center+d*.35+left*(half_across+.23)
			if outer:_stop_sign(pole_at,d)
			else:_traffic_signal(pole_at,d,info,horizontal)
			# Rambu batas kecepatan saat mendekati zebra dan simpang.
			# Pilih satu arah per simpang untuk menghindari terlalu banyak tiang.
			if (d==Vector2.DOWN and not outer) or (outer and d==Vector2.RIGHT):
				_speed_sign(stop_center-d*5.5+left*(half_across+.23),d,10)
			if d==Vector2.DOWN and not outer:
				_speed_sign(c+d*(half_along+9.0)+left*(half_across+.23),d,20)
			if (d==Vector2.RIGHT and not outer) or (outer and d==Vector2.UP):
				_zebra_sign(stop_center-d*4.8+left*(half_across+.23),d)
	_update_visuals()

func _exists(c:Vector2,d:Vector2)->bool:
	# Arah masuk tidak boleh berasal dari luar peta; plaza tetap khusus pejalan kaki.
	if (c.x==-118 and d.x>0) or (c.x==118 and d.x<0):return false
	if (c.y==-118 and d.y>0) or (c.y==118 and d.y<0):return false
	return true

func _physics_process(delta:float) -> void:
	clock+=delta
	_update_visuals()

func phase(info:Dictionary)->String:
	var center:Vector2=info["center"]
	if phase_override.has(center):return str(phase_override[center])
	var t:=fposmod(clock+float(info["offset"]),16.0)
	if t<6.0:return "EW_GREEN"
	if t<7.2:return "EW_YELLOW"
	if t<8.0:return "ALL_RED"
	if t<14.0:return "NS_GREEN"
	if t<15.2:return "NS_YELLOW"
	return "ALL_RED"

func color_for(info:Dictionary,horizontal:bool)->String:
	var p:=phase(info)
	if (horizontal and p=="EW_GREEN") or (not horizontal and p=="NS_GREEN"):return "green"
	if (horizontal and p=="EW_YELLOW") or (not horizontal and p=="NS_YELLOW"):return "yellow"
	return "red"

func approach_for(pos:Vector3,direction:Vector3)->Dictionary:
	var p:=Vector2(pos.x,pos.z)
	var d:=Vector2(direction.x,direction.z).normalized()
	var best:float=19.0
	var result:Dictionary={}
	for a in approaches:
		var ad:Vector2=a["direction"]
		if d.dot(ad)<.985:continue
		var center:Vector2=a["junction"]["center"]
		var perpendicular:=Vector2(-ad.y,ad.x)
		if absf((center-p).dot(perpendicular))>float(a["half_across"])-.12:continue
		var stop:Vector2=a["stop"]
		var distance:float=(stop-p).dot(ad)-CAR_NOSE-CAR_BUFFER
		if distance<-.27 or distance>=best:continue
		best=distance
		result=a.duplicate()
		result["distance"]=maxf(0,distance)
	return result

func pedestrian_at(rect:Rect2)->bool:
	for person in pedestrians:
		if not is_instance_valid(person):continue
		if person is CharacterBody3D and person.collision_layer==0:continue
		var p:Vector3=person.global_position
		if p.y<1.65 and rect.grow(.22).has_point(Vector2(p.x,p.z)):return true
	return false

func zebra_distance(pos:Vector3,direction:Vector3)->float:
	# Berlaku pula saat meninggalkan simpang/perempatan, bukan hanya saat lampu merah.
	var p:=Vector2(pos.x,pos.z)
	var d:=Vector2(direction.x,direction.z).normalized()
	var horizontal:=absf(d.x)>.5
	var best:float=INF
	for r in road.crossings:
		if horizontal!=(r.size.x<r.size.y):continue
		var center:Vector2=r.get_center()
		var side:=Vector2(-d.y,d.x)
		var half_side:float=r.size.y/2 if horizontal else r.size.x/2
		if absf((center-p).dot(side))>half_side+.15:continue
		var half_along:float=r.size.x/2 if horizontal else r.size.y/2
		var ahead:float=(center-p).dot(d)
		if ahead<-half_along-1.4 or ahead>10.0:continue
		if pedestrian_at(r):best=minf(best,maxf(0,ahead-half_along-CAR_NOSE-.28))
	return best

func can_enter(key:Vector2,car:Node)->bool:
	return not owners.has(key) or not is_instance_valid(owners[key]) or owners[key]==car

func enter(key:Vector2,car:Node)->bool:
	if not can_enter(key,car):return false
	owners[key]=car
	return true

func release(key:Vector2,car:Node)->void:
	if owners.get(key)==car:owners.erase(key)

func junction_rect(key:Vector2)->Rect2:
	for info in junctions:
		if info["center"]==key:return info["rect"]
	return Rect2()

func _mat(color:Color,emissive:bool=false)->StandardMaterial3D:
	var key:=str(color)+str(emissive)
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=.8
		if emissive:
			m.emission_enabled=true
			m.emission=color
			m.emission_energy_multiplier=1.5
		materials[key]=m
	return materials[key]

func _box(parent:Node3D,p:Vector3,size:Vector3,color:Color,solid:bool=false)->MeshInstance3D:
	var key:="box"+str(size)
	if not meshes.has(key):
		var b:=BoxMesh.new();b.size=size;meshes[key]=b
	var v:=MeshInstance3D.new()
	v.mesh=meshes[key]
	v.material_override=_mat(color)
	v.visibility_range_end=90
	parent.add_child(v)
	v.position=p
	if solid:
		var body:=StaticBody3D.new()
		body.position=p
		parent.add_child(body)
		var col:=CollisionShape3D.new()
		var shape:=BoxShape3D.new();shape.size=size
		col.shape=shape
		body.add_child(col)
	return v

func _disc(parent:Node3D,p:Vector3,r:float,depth:float,color:Color,segments:int=20)->MeshInstance3D:
	var key:="disc"+str(r)+str(depth)+str(segments)
	if not meshes.has(key):
		var m:=CylinderMesh.new()
		m.top_radius=r;m.bottom_radius=r;m.height=depth;m.radial_segments=segments
		meshes[key]=m
	var v:=MeshInstance3D.new()
	v.mesh=meshes[key]
	v.material_override=_mat(color)
	v.visibility_range_end=90
	parent.add_child(v)
	v.position=p
	v.rotation.x=PI/2
	return v

func _anchor(at:Vector2,d:Vector2,name_:String)->Node3D:
	var s:=Node3D.new()
	s.name=name_
	add_child(s)
	s.position=Vector3(at.x,.075,at.y)
	s.rotation.y=atan2(-d.x,-d.y)
	return s

func _pole(parent:Node3D,height:float)->void:
	_box(parent,Vector3(0,height/2,0),Vector3(.14,height,.14),METAL,true)
	_box(parent,Vector3(0,.055,0),Vector3(.22,.11,.22),DARK,true)

func _label(parent:Node3D,text_:String,p:Vector3,pixel:float,color:Color)->void:
	var l:=Label3D.new()
	l.text=text_;l.font_size=64;l.pixel_size=pixel;l.outline_size=0;l.modulate=color
	l.visibility_range_end=65
	parent.add_child(l);l.position=p

func _traffic_signal(at:Vector2,d:Vector2,info:Dictionary,horizontal:bool)->void:
	var s:=_anchor(at,d,"LampuLaluLintas")
	_pole(s,2.72)
	_box(s,Vector3(0,2.9,0),Vector3(.46,1.04,.32),DARK)
	var red_n:=_disc(s,Vector3(0,3.22,.19),.145,.06,RED.darkened(.80))
	var yellow_n:=_disc(s,Vector3(0,2.90,.19),.145,.06,AMBER.darkened(.82))
	var green_n:=_disc(s,Vector3(0,2.58,.19),.145,.06,GREEN.darkened(.82))
	lamps.append({"info":info,"horizontal":horizontal,"red":red_n,"yellow":yellow_n,"green":green_n,"last":""})
	sign_counts["signal"]+=1

func _stop_sign(at:Vector2,d:Vector2)->void:
	var s:=_anchor(at,d,"RambuSTOP");_pole(s,1.87)
	_disc(s,Vector3(0,2.04,0),.39,.13,WHITE,8)
	_disc(s,Vector3(0,2.04,.075),.34,.035,RED,8)
	_label(s,"STOP",Vector3(0,2.04,.10),.0044,WHITE)
	sign_counts["stop"]+=1

func _speed_sign(at:Vector2,d:Vector2,limit:int=10)->void:
	var s:=_anchor(at,d,"Batas"+str(limit));_pole(s,1.87)
	_disc(s,Vector3(0,2.04,0),.36,.10,RED)
	_disc(s,Vector3(0,2.04,.065),.285,.03,WHITE)
	_label(s,str(limit),Vector3(0,2.04,.088),.006,DARK)
	sign_counts["speed"]+=1

func _zebra_sign(at:Vector2,d:Vector2)->void:
	var s:=_anchor(at,d,"RambuPenyeberangan");_pole(s,1.89)
	var plate:=_box(s,Vector3(0,2.04,0),Vector3(.52,.52,.09),AMBER)
	plate.rotation.z=PI/4
	# Piktogram orang dan zebra disusun dari geometri kecil.
	_disc(s,Vector3(0,2.2,.06),.055,.025,DARK,12)
	_box(s,Vector3(0,2.06,.06),Vector3(.055,.20,.025),DARK)
	var hand:=_box(s,Vector3(.025,2.09,.06),Vector3(.20,.035,.027),DARK)
	hand.rotation.z=.5
	for side in [-1.0,1.0]:
		var leg:=_box(s,Vector3(side*.045,1.94,.06),Vector3(.039,.14,.027),DARK)
		leg.rotation.z=side*.55
	for x in [-.12,0.0,.12]:_box(s,Vector3(x,1.84,.06),Vector3(.075,.03,.025),DARK)
	sign_counts["zebra"]+=1

func _update_visuals()->void:
	for item in lamps:
		var color:=color_for(item["info"],item["horizontal"])
		if item["last"]==color:continue
		item["last"]=color
		item["red"].material_override=_mat(RED if color=="red" else RED.darkened(.82),color=="red")
		item["yellow"].material_override=_mat(AMBER if color=="yellow" else AMBER.darkened(.82),color=="yellow")
		item["green"].material_override=_mat(GREEN if color=="green" else GREEN.darkened(.82),color=="green")

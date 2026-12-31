extends Node3D
const NPCHeading=preload("res://scripts/npc_heading.gd")
const AmbientPedestrians=preload("res://scripts/ambient_pedestrians.gd")
const AmbientAnimals=preload("res://scripts/ambient_animals.gd")
## Rutinitas warga: bekerja, merawat taman, istirahat dan menyapa, bukan patroli tanpa tujuan.
const NONE:=Vector2i(999,999)
const ROUTINES:={
	"Bu Rani":[["read","Membaca buku pelajaran"],["write","Menyiapkan catatan"],["rest","Beristirahat"]],
	"Pak Budi":[["read","Memeriksa buku"],["write","Mencatat peminjaman"],["read","Membaca buku"]],
	"Dina":[["read","Belajar mandiri"],["wave","Menyapa warga"],["rest","Menikmati kota"]],
	"Raka":[["write","Mengerjakan latihan"],["wave","Menyapa teman"],["read","Membaca buku"]],
	"Kak Ardi":[["water","Menyiram tanaman"],["observe","Memeriksa taman"],["rest","Beristirahat"]],
	"Bu Sari":[["write","Mencatat pengamatan"],["observe","Mengamati lingkungan"],["read","Membaca laporan"]],
	"Pak Fajar":[["phone","Menghubungi petugas"],["write","Memeriksa agenda kota"],["wave","Menyapa warga"]],
	"Kak Maya":[["water","Merawat tanaman"],["write","Mencatat ukuran taman"],["rest","Menikmati taman"]],
	"Kak Nanda":[["exercise","Pemanasan olahraga"],["wave","Memberi arahan"],["exercise","Peregangan ringan"]],
	"Bu Intan":[["wave","Memperhatikan lalu lintas"],["observe","Mengamati jalan"],["rest","Beristirahat"]],
	"Pak Joko":[["carry","Menata persediaan"],["write","Mencatat harga barang"],["carry","Memeriksa stok"]],
	"Kak Lestari":[["observe","Mengamati danau"],["write","Mencatat kebersihan air"],["rest","Menikmati danau"]],
	"Kak Bayu":[["write","Mencatat tanaman"],["observe","Mengamati bukit"],["wave","Menyambut pengunjung"]],
	"Kak Wulan":[["water","Merawat tanaman"],["observe","Melihat kondisi taman"],["rest","Beristirahat"]],
	"Kak Dimas":[["exercise","Pemanasan olahraga"],["wave","Mengajak warga berolahraga"],["rest","Beristirahat"]],
	"Bu Nining":[["write","Mencatat daftar barang"],["phone","Menghubungi pasar"],["carry","Memeriksa kiriman"]],
	"Kak Rini":[["observe","Memeriksa kebersihan danau"],["write","Mencatat temuan"],["rest","Beristirahat"]],
	"Pak Rio":[["wave","Memberi petunjuk arah"],["read","Membaca denah"],["write","Mencatat rute"]],
	"Kak Rafi":[["carry","Mengantar buku"],["read","Memeriksa daftar buku"],["rest","Beristirahat"]],
	"Kak Sinta":[["wave","Memberi arahan perjalanan"],["phone","Mengecek jadwal"],["observe","Mengamati jalan"]],
	"Pak Yoga":[["phone","Memeriksa pesan"],["wave","Menyapa warga"],["rest","Beristirahat"]],
	"Kak Aji":[["carry","Membawa belanjaan"],["phone","Memeriksa pesan"],["rest","Beristirahat"]],
	"Bu Tia":[["water","Merawat tanaman"],["read","Membaca buku"],["wave","Menyapa tetangga"]],
	"Kak Rere":[["read","Membaca buku"],["phone","Memeriksa pesan"],["rest","Beristirahat"]]
}
var schedule:Node
var main:Node
var records:Dictionary={}
var prepared:=false
var materials:Dictionary={}
var fountains:Array[Dictionary]=[]
var birds:Array[Dictionary]=[]
var kiosks:Array[Node3D]=[]
var ambient_pedestrians:Node3D
var ambient_animals:Node3D
var elapsed:=0.0
var last_day:=-1

func configure(owner_schedule:Node) -> void:
	schedule=owner_schedule
	main=schedule.main

func _physics_process(_delta:float) -> void:
	if prepared:return
	if schedule.grid==null:schedule._build_grid()
	prepare()

func prepare() -> void:
	if prepared:return
	prepared=true
	last_day=main.daily.day
	var reserved:Array[Vector2i]=[]
	for npc in main.citizens:
		var anchor:Vector3=npc.city_day_anchor
		var start:Vector2i=schedule._nearest(anchor,5)
		var slots:Array[Vector2i]=[]
		var routine_seed:=absi(npc.citizen_name.hash())%1009
		for n in range(3):
			var target:=_choose_stop(start,anchor,routine_seed+n*137,reserved)
			if target==NONE:target=start
			slots.append(target)
			reserved.append(target)
		var actions:Array=ROUTINES.get(npc.citizen_name,[["observe","Mengamati lingkungan"],["wave","Menyapa warga"],["rest","Beristirahat"]])
		var label:=Label3D.new()
		label.name="CityActivity"
		label.font_size=29
		label.pixel_size=.0052
		label.outline_size=9
		label.outline_modulate=Color("#111e2e")
		label.modulate=Color("#9be5e0")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visibility_range_end=13
		npc.add_child(label)
		label.position.y=npc.get_node("NameLabel").position.y-.235
		label.hide()
		var props:Dictionary={}
		for action in actions:
			var kind:String=action[0]
			if props.has(kind):continue
			if kind in ["read","write","phone","carry","water"]:
				var prop:=_make_hand_prop(npc,kind)
				if prop!=null:props[kind]=prop
		var initial:Array=actions[routine_seed%3]
		records[npc]={"slots":slots,"actions":actions,"stage":routine_seed%3,"timer":3.0+float(routine_seed%13)*.4,"route":PackedVector3Array(),"index":0,"blocked":0.0,"last_dist":INF,"target":start,"phase":float(routine_seed)*.17,"label":label,"props":props,"arrivals":0,"walks":0,"kind":initial[0],"text":initial[1]}
		npc.city_life=self
	for npc in main.citizens:
		if npc.citizen_name in ["Pak Joko","Bu Nining"]:_place_kiosk(npc,reserved)
	_make_fountains()
	_make_birds()
	# Figuran terpisah dari records, warga misi dan daftar dialog.
	ambient_pedestrians=AmbientPedestrians.new()
	ambient_pedestrians.name="AmbientPedestrians"
	add_child(ambient_pedestrians)
	ambient_pedestrians.configure(main,schedule)
	ambient_animals=AmbientAnimals.new()
	ambient_animals.name="AmbientAnimals"
	add_child(ambient_animals)
	ambient_animals.configure(main,schedule)
	set_physics_process(false)

func _choose_stop(start:Vector2i,anchor:Vector3,routine_seed:int,reserved:Array[Vector2i]) -> Vector2i:
	if start==NONE:return NONE
	var grid:AStarGrid2D=schedule.grid
	var angle:=float(routine_seed%360)*PI/180.0
	var desired:=Vector2(anchor.x,anchor.z)+Vector2(cos(angle),sin(angle))*7.0
	var candidates:Array[Vector2i]=[]
	for x in range(start.x-10,start.x+11):
		for z in range(start.y-10,start.y+11):
			var cell:=Vector2i(x,z)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell) or grid.get_point_weight_scale(cell)>1.2:continue
			var d:=Vector2(cell).distance_to(Vector2(anchor.x,anchor.z))
			if d<3.0 or d>10.0:continue
			var free:=true
			for used in reserved:
				if Vector2(cell).distance_to(Vector2(used))<3.0:free=false;break
			if free:candidates.append(cell)
	candidates.sort_custom(func(a,b):return Vector2(a).distance_squared_to(desired)<Vector2(b).distance_squared_to(desired))
	for i in range(mini(candidates.size(),35)):
		var cell:Vector2i=candidates[i]
		var path:Array[Vector2i]=grid.get_id_path(start,cell)
		if path.size()<3 or path.size()>18:continue
		var safe:=true
		for step in path:
			if grid.get_point_weight_scale(step)>1.2:safe=false;break
		if safe:return cell
	return NONE

func _mat(c:Color) -> StandardMaterial3D:
	if not materials.has(c):
		var m:=StandardMaterial3D.new()
		m.albedo_color=c
		m.roughness=.8
		materials[c]=m
	return materials[c]

func _box(parent:Node3D,p:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var b:=BoxMesh.new()
	b.size=size
	b.material=_mat(c)
	var n:=MeshInstance3D.new()
	n.mesh=b
	n.position=p
	n.visibility_range_end=68.0
	parent.add_child(n)
	return n

func _round(parent:Node3D,p:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var s:=SphereMesh.new()
	s.radial_segments=10
	s.rings=5
	s.material=_mat(c)
	var n:=MeshInstance3D.new()
	n.mesh=s
	n.position=p
	n.scale=size
	n.visibility_range_end=68
	parent.add_child(n)
	return n

func _make_hand_prop(npc:Node3D,kind:String) -> Node3D:
	var limb:Node3D=npc.arms[1]
	var pos:=Vector3(.095,-.607,-.222) if npc.adult_avatar else Vector3(.0,-.42,-.045)
	var neutral:=Basis.IDENTITY
	if npc.adult_avatar and kind in ["read","write"]:neutral=Basis(Vector3.RIGHT,-.82)
	if is_instance_valid(npc.school_avatar):
		var skels:Array[Node]=npc.school_avatar.find_children("*","Skeleton3D",true,false)
		if skels.is_empty():return null
		var skel:Skeleton3D=skels[0]
		var hand:=skel.find_bone("Hand_R")
		if hand<0:return null
		var attachment:=BoneAttachment3D.new()
		attachment.bone_name="Hand_R"
		skel.add_child(attachment)
		limb=attachment
		pos=Vector3(0,-.035,-.015)
		neutral=skel.get_bone_global_rest(hand).basis.orthonormalized().inverse()
	var prop:=Node3D.new()
	prop.name="CityProp_"+kind
	limb.add_child(prop)
	prop.transform=Transform3D(neutral,pos)
	match kind:
		"read","write":
			var w:=.26 if kind=="read" else .19
			_box(prop,Vector3.ZERO,Vector3(w,.045,.19),Color("#347eca") if kind=="read" else Color("#a87854"))
			_box(prop,Vector3(0,.028,0),Vector3(w-.022,.018,.17),Color("#fff1c5"))
			if kind=="read":_box(prop,Vector3(0,.041,0),Vector3(.012,.01,.17),Color("#c8c1ab"))
			else:
				for i in range(3):_box(prop,Vector3(0,.041,-.044+i*.032),Vector3(w*.7,.009,.009),Color("#6692a3"))
		"phone":
			_box(prop,Vector3.ZERO,Vector3(.077,.021,.135),Color("#343c50"))
			_box(prop,Vector3(0,.014,0),Vector3(.063,.006,.107),Color("#80d9ea"))
		"carry":
			_box(prop,Vector3(0,-.12,0),Vector3(.29,.25,.24),Color("#bf9465"))
			_box(prop,Vector3(0,.013,0),Vector3(.055,.013,.25),Color("#e9d5a2"))
		"water":
			_round(prop,Vector3(0,-.09,0),Vector3(.18,.20,.25),Color("#4b9cbe"))
			_box(prop,Vector3(0,-.04,-.17),Vector3(.07,.07,.25),Color("#4b9cbe")).rotation.x=.4
			_box(prop,Vector3(0,.02,.035),Vector3(.12,.14,.036),Color("#376876"))
	prop.hide()
	return prop

func _place_kiosk(npc:Node3D,reserved:Array[Vector2i]) -> void:
	var anchor:Vector3=npc.city_day_anchor
	var grid:AStarGrid2D=schedule.grid
	var origin:=Vector2i(roundi(anchor.x),roundi(anchor.z))
	var candidates:Array[Vector2i]=[]
	for x in range(origin.x-10,origin.x+11):
		for z in range(origin.y-10,origin.y+11):
			var c:=Vector2i(x,z)
			if Vector2(c).distance_to(Vector2(origin))<4.0 or Vector2(c).distance_to(Vector2(origin))>10.0:continue
			var ok:=true
			for dx in range(-2,3):
				for dz in range(-2,3):
					var q:=c+Vector2i(dx,dz)
					if not grid.region.has_point(q) or grid.is_point_solid(q) or grid.get_point_weight_scale(q)>1.2:ok=false
			for q in reserved:
				if Vector2(q).distance_to(Vector2(c))<3.2:ok=false
			if ok:candidates.append(c)
	candidates.sort_custom(func(a,b):return Vector2(a).distance_squared_to(Vector2(origin))<Vector2(b).distance_squared_to(Vector2(origin)))
	if candidates.is_empty():return
	var chosen:Vector2i=candidates[0]
	var booth:=StaticBody3D.new()
	booth.name="KiosPasar" if npc.citizen_name=="Pak Joko" else "PosTerminal"
	booth.collision_layer=1
	booth.collision_mask=0
	add_child(booth)
	booth.global_position=Vector3(chosen.x,0,chosen.y)
	var front:=Vector2(origin-chosen)
	booth.rotation.y=roundf(atan2(-front.x,-front.y)/(PI/2.0))*PI/2.0
	var cream:=Color("#f5dca7")
	var red:=Color("#e67d56") if npc.citizen_name=="Pak Joko" else Color("#51a9ba")
	_box(booth,Vector3(0,.52,0),Vector3(1.65,1.04,1.05),Color("#b88a60"))
	_box(booth,Vector3(0,1.075,0),Vector3(1.82,.12,1.20),cream)
	for x in [-.79,.79]:
		for z in [-.48,.48]:_box(booth,Vector3(x,1.55,z),Vector3(.07,1.0,.07),Color("#6b6558"))
	for i in range(6):_box(booth,Vector3(-.75+i*.30,2.08,-.02),Vector3(.30,.12,1.42),red if i%2==0 else cream)
	_box(booth,Vector3(0,1.94,-.72),Vector3(1.8,.24,.08),red)
	var caption:=Label3D.new()
	caption.text="PASAR CERIA" if npc.citizen_name=="Pak Joko" else "INFO TERMINAL"
	caption.font_size=46
	caption.pixel_size=.007
	caption.outline_size=5
	caption.position=Vector3(0,1.94,-.77)
	caption.rotation.y=PI
	caption.visibility_range_end=65
	booth.add_child(caption)
	for i in range(3):
		_box(booth,Vector3(-.52+i*.50,1.23,.02),Vector3(.36,.22,.42),Color("#a9764c"))
		for x in [-1,1]:
			for z in [-1,1]:_round(booth,Vector3(-.52+i*.50+x*.082,1.39,z*.10),Vector3(.13,.13,.13),[Color("#e76758"),Color("#9bd05b"),Color("#fac25d")][i])
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.82,2.15,1.42)
	var collider:=CollisionShape3D.new()
	collider.name="CollisionShape3D"
	collider.shape=shape
	collider.position.y=1.075
	booth.add_child(collider)
	schedule._paint(Rect2(Vector2(chosen)-Vector2(1.55,1.55),Vector2(3.1,3.1)),1.0,true)
	kiosks.append(booth)

# Jari-jari dan tinggi lokal tiap profil diputar 16 sisi seperti KolamSolid.
# Seluruh ornamen menjadi satu mesh, tanpa collider dan tanpa bayangan tambahan.
func _fountain_band(st:SurfaceTool,lo:Vector2,hi:Vector2,color:Color) -> void:
	st.set_color(color)
	for i in range(16):
		var a:=Vector2.from_angle(TAU*i/16.0)
		var b:=Vector2.from_angle(TAU*(i+1)/16.0)
		var p:=Vector3(a.x*lo.x,lo.y,a.y*lo.x)
		var q:=Vector3(b.x*lo.x,lo.y,b.y*lo.x)
		var r:=Vector3(b.x*hi.x,hi.y,b.y*hi.x)
		var s:=Vector3(a.x*hi.x,hi.y,a.y*hi.x)
		st.set_normal((s-p).cross(q-p).normalized())
		for v in [p,q,r,p,r,s]:st.add_vertex(v)

func _park_bowl(top:Node3D) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone:=Color("#eadabe")
	var trim:=Color("#fff1d5")
	var slate:=Color("#56818a")
	# Tinggi diukur dari lantai taman; bibir luar tetap dalam radius asli 6,5.
	_fountain_band(st,Vector2(6.27,1.10),Vector2(6.5,1.21),slate)
	_fountain_band(st,Vector2(6.5,1.21),Vector2(6.5,1.29),stone)
	_fountain_band(st,Vector2(6.5,1.29),Vector2(6.04,1.29),trim)
	_fountain_band(st,Vector2(6.04,1.29),Vector2(6.04,1.13),stone)
	# Kaki bertingkat, mangkuk dan cerat di atas tiang asli.
	_fountain_band(st,Vector2(1.26,1.14),Vector2(1.15,1.34),slate)
	_fountain_band(st,Vector2(1.15,1.34),Vector2(.86,1.34),trim)
	_fountain_band(st,Vector2(.86,1.34),Vector2(.54,1.64),stone)
	_fountain_band(st,Vector2(.54,1.86),Vector2(1.32,2.28),stone)
	_fountain_band(st,Vector2(1.32,2.28),Vector2(1.37,2.38),slate)
	_fountain_band(st,Vector2(1.37,2.38),Vector2(1.37,2.48),stone)
	_fountain_band(st,Vector2(1.37,2.48),Vector2(1.21,2.48),trim)
	_fountain_band(st,Vector2(1.21,2.48),Vector2(1.21,2.43),stone)
	_fountain_band(st,Vector2(1.21,2.43),Vector2(.22,2.43),Color("#47c2ce"))
	_fountain_band(st,Vector2(.22,2.43),Vector2(.15,2.65),slate)
	_fountain_band(st,Vector2(.15,2.65),Vector2(.025,2.65),trim)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	st.set_material(mat)
	st.index()
	var bowl:=MeshInstance3D.new()
	bowl.name="MangkukTaman"
	bowl.mesh=st.commit()
	bowl.position.y=-top.position.y
	bowl.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bowl.visibility_range_end=155
	top.add_child(bowl)

func _make_fountains() -> void:
	for district_name in ["Bukit Hijau","Taman Raya"]:
		var district:Node3D=main.get_node("WorldExpansion").district_nodes[district_name]
		var top:Node3D=district.get_node_or_null("AirMancur")
		if top==null:continue
		var water_mesh:=SphereMesh.new()
		water_mesh.radius=.055
		water_mesh.height=.11
		water_mesh.radial_segments=8
		water_mesh.rings=4
		water_mesh.material=_mat(Color("#c5eafe"))
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=water_mesh
		batch.instance_count=36
		var holder:=MultiMeshInstance3D.new()
		holder.multimesh=batch
		holder.visibility_range_end=95
		holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(holder)
		holder.global_position=top.global_position+Vector3(0,.52,0)
		var park:bool=district_name=="Taman Raya"
		if park:
			_park_bowl(top)
			holder.global_position.y=district.global_position.y+2.65
		fountains.append({"node":holder,"batch":batch,"park":park})

func _make_birds() -> void:
	for i in range(6):
		var bird:=Node3D.new()
		bird.name="Burung"
		add_child(bird)
		_round(bird,Vector3.ZERO,Vector3(.24,.19,.40),Color("#e8e3d9"))
		var wings:Array[Node3D]=[]
		for s in [-1.0,1.0]:
			var hinge:=Node3D.new()
			bird.add_child(hinge)
			hinge.position.x=s*.08
			_box(hinge,Vector3(s*.30,0,.025),Vector3(.58,.045,.18),Color("#536778"))
			wings.append(hinge)
		# Dua kawanan masing-masing tiga ekor yang sudah ada, tanpa bayangan dinamis.
		for mesh in bird.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var center:=Vector3(-102,11.5,-103) if i<3 else Vector3(-102,11.5,-19)
		birds.append({"node":bird,"wings":wings,"center":center,"angle":float(i%3)*.9,"height":float(i%3)*.28})

func _process(delta:float) -> void:
	if not prepared:return
	elapsed+=delta
	if main.daily.day!=last_day:
		last_day=main.daily.day
		for npc in records:reset_npc(npc)
	var eye:Vector3=main.player.global_position
	for info in fountains:
		var holder:MultiMeshInstance3D=info["node"]
		var near:=holder.global_position.distance_squared_to(eye)<10000.0
		holder.visible=near
		if not near:continue
		for i in range(36):
			var t:=fposmod(elapsed*.82+float(i%12)/12.0,1.0)
			var a:=floorf(float(i)/12.0)*TAU/3.0+elapsed*.20
			var pos:=Vector3(cos(a)*t*2.4,t*(1.0-t)*4.6,sin(a)*t*2.4)
			var drop:=Basis.IDENTITY
			if info["park"]:
				# Tiga pancaran dari cerat ke air kolam (2,65 turun ke 1,16).
				var radial:=Vector3(cos(a),0,sin(a))
				pos=radial*(3.1*t)+Vector3.UP*(t*(1.0-t)*6.8-1.49*t)
				var tangent:=(radial*3.1+Vector3.UP*(5.31-13.6*t)).normalized()
				var across:=radial.cross(Vector3.UP)
				drop=Basis(across*.76,tangent*2.15,across.cross(tangent)*.76)
			info["batch"].set_instance_transform(i,Transform3D(drop,pos))
	for info in birds:
		var bird:Node3D=info["node"]
		var c:Vector3=info["center"]
		bird.visible=c.distance_squared_to(eye)<17000.0 and main.daily.minutes<1140
		if not bird.visible:continue
		var a:float=elapsed*.27+info["angle"]
		bird.global_position=c+Vector3(cos(a)*12.0,info["height"]+sin(elapsed*1.6+info["angle"])*.4,sin(a)*9.0)
		bird.rotation.y=atan2(sin(a),-cos(a))
		for i in range(2):info["wings"][i].rotation.z=(1.0 if i==0 else -1.0)*sin(elapsed*9.0+info["angle"])*.65

func reset_npc(npc:Node3D) -> void:
	if not records.has(npc):return
	var r:Dictionary=records[npc]
	r["route"]=PackedVector3Array()
	r["index"]=0
	r["blocked"]=0.0
	r["last_dist"]=INF
	r["timer"]=3.0+float(absi(npc.citizen_name.hash())%10)*.6
	r["kind"]="rest"
	r["text"]="Bersiap memulai aktivitas"
	_hide_action(r)

func _hide_action(r:Dictionary) -> void:
	r["label"].hide()
	for prop in r["props"].values():prop.hide()

func suppress(npc:Node3D) -> void:
	if records.has(npc):_hide_action(records[npc])

func _start_walk(npc:Node3D,r:Dictionary) -> void:
	var phase:=0
	if main.daily.minutes>=1020:phase=2
	elif main.daily.minutes>=720:phase=1
	var slot:int=(int(r["stage"])+phase)%3
	var target:Vector2i=r["slots"][slot]
	r["stage"]=(int(r["stage"])+1)%3
	if target==NONE:return
	var path:PackedVector3Array=schedule._route(npc,target)
	var safe:=true
	for point in path:
		var cell:=Vector2i(roundi(point.x),roundi(point.z))
		if schedule.grid.get_point_weight_scale(cell)>1.2:safe=false;break
	if path.is_empty() or not safe:
		r["timer"]=10.0
		return
	r["route"]=path
	r["target"]=target
	r["index"]=0
	r["blocked"]=0.0
	r["last_dist"]=INF
	r["action_index"]=slot
	r["walks"]=int(r["walks"])+1
	_hide_action(r)

func advance(npc:CharacterBody3D,delta:float) -> void:
	if not records.has(npc):return
	var r:Dictionary=records[npc]
	if npc.get_node("Hint").visible:return
	var route:PackedVector3Array=r["route"]
	var idx:int=r["index"]
	if route.is_empty():
		r["timer"]=float(r["timer"])-delta
		if float(r["timer"])<=0.0:_start_walk(npc,r)
		return
	while idx<route.size():
		var toward:=route[idx]-npc.global_position
		toward.y=0
		var dist:=toward.length()
		if dist<.24:
			idx+=1
			r["index"]=idx
			r["last_dist"]=INF
			continue
		var step:=toward.normalized()
		var speed:=minf(1.45,dist/maxf(.001,delta))
		if not NPCHeading.turn_for_step(npc.visual,step,delta,true):
			r["last_dist"]=INF
			return
		npc.velocity.x=step.x*speed
		npc.velocity.z=step.z*speed
		if float(r["last_dist"])-dist<delta*.12:r["blocked"]=float(r["blocked"])+delta
		else:r["blocked"]=maxf(0.0,float(r["blocked"])-delta*2)
		r["last_dist"]=dist
		if float(r["blocked"])>2.2:
			r["route"]=PackedVector3Array()
			r["index"]=0
			r["blocked"]=0.0
			r["timer"]=8.0
			r["kind"]="observe"
			r["text"]="Melihat sekitar"
			npc.velocity.x=0
			npc.velocity.z=0
		return
	r["route"]=PackedVector3Array()
	r["index"]=0
	r["arrivals"]=int(r["arrivals"])+1
	r["timer"]=24.0+float(absi(npc.citizen_name.hash())%22)
	var action:Array=r["actions"][int(r.get("action_index",0))]
	r["kind"]=action[0]
	r["text"]=action[1]
	var face:Vector3=npc.city_day_anchor-npc.global_position
	if face.length_squared()>.3:r["yaw"]=atan2(-face.x,-face.z)

func decorate(npc:CharacterBody3D,delta:float,moving:bool) -> void:
	if not records.has(npc):return
	var r:Dictionary=records[npc]
	if npc.city_home_state!=0 or npc.talking or moving or not r["route"].is_empty():
		_hide_action(r)
		return
	r["phase"]=float(r["phase"])+delta
	var t:float=r["phase"]
	var kind:String=r["kind"]
	var label:Label3D=r["label"]
	label.text=str(r.get("text","Menikmati suasana kota"))
	label.visible=not npc.get_node("Hint").visible and npc.visible
	var props:Dictionary=r["props"]
	for k in props:props[k].visible=(k==kind)
	var mix:=1.0-exp(-7.0*delta)
	if r.has("yaw") and not npc.get_node("Hint").visible:npc.visual.rotation.y=lerp_angle(npc.visual.rotation.y,float(r["yaw"]),mix*.6)
	if is_instance_valid(npc.school_animation):return
	var right:=0.0
	var left:=0.0
	var tilt:=0.0
	match kind:
		"read":right=.98;left=.83;tilt=.17+.03*sin(t*2.2)
		"write":right=1.10+.10*sin(t*4.2);left=.62;tilt=.19
		"phone":right=1.95+.06*sin(t*2.0);tilt=-.05
		"carry":right=.42+.12*sin(t*1.8);left=.22
		"water":right=.66+.28*sin(t*2.0);left=.15;tilt=.09
		"wave":right=1.25+.38*sin(t*3.3);left=.10
		"exercise":right=.95+.8*sin(t*2.3);left=.95-.8*sin(t*2.3)
		"observe":tilt=.06*sin(t)
		_:tilt=.025*sin(t*.7)
	npc.arms[1].rotation.x=lerpf(npc.arms[1].rotation.x,right,mix)
	npc.arms[0].rotation.x=lerpf(npc.arms[0].rotation.x,left,mix)
	npc.arms[1].rotation.z=lerpf(npc.arms[1].rotation.z,-.22*sin(t*2.8) if kind=="wave" else 0.0,mix)
	npc.head_pivot.rotation.x=lerpf(npc.head_pivot.rotation.x,tilt,mix)
	npc.head_pivot.rotation.y=lerpf(npc.head_pivot.rotation.y,.2*sin(t*.7) if kind in ["observe","rest"] else 0.0,mix)

func avatar_clip(npc:Node3D) -> String:
	if not records.has(npc):return "Idle"
	var r:Dictionary=records[npc]
	return "Talk" if r["route"].is_empty() and r["kind"] in ["read","write","wave"] else "Idle"

func pose_active(npc:Node3D,moving:bool) -> bool:
	return records.has(npc) and npc.city_home_state==0 and not npc.talking and not moving and records[npc]["route"].is_empty()

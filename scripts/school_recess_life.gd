extends Node3D
const Motion=preload("res://scripts/character_motion.gd")
const NPCHeading=preload("res://scripts/npc_heading.gd")
## Sepuluh murid asli beraktivitas saat istirahat, bukan salinan NPC baru.
## Jalur halaman diperiksa collider; bola adalah properti visual permainan operan.
const PLAYERS:=[0,1,2,3]
const CUSTOMERS:=[4,5,6]
const CHAT:=[7,8]
const SOCCER_SPOTS:Array[Vector3]=[
	Vector3(5.1,.035,4.3),Vector3(10.8,.035,4.3),
	Vector3(10.2,.035,9.7),Vector3(5.2,.035,9.9)
]
const QUEUE_Z:=6.4
const SERVICE_X:=-15.4
const SNACK_SPOTS:Array[Vector3]=[
	Vector3(-13.0,.035,9.6),Vector3(-12.0,.035,10.7),Vector3(-13.0,.035,11.8)
]
const STROLL:Array[Vector3]=[
	Vector3(1.0,.035,14.1),Vector3(-1.0,.035,14.1),Vector3(-1.0,.035,9.2),Vector3(1.0,.035,9.2)
]
const BALL_HEIGHT:=.228
const BALL_CENTER:=Vector3(7.9,BALL_HEIGHT,7.2)
const KICK_CONTACT:=.34
const KICK_LENGTH:=.72
const SUPPORT_OFFSETS:Array[Vector3]=[Vector3.ZERO,Vector3(.65,0,.35),Vector3(-.50,0,.62),Vector3(.20,0,-.65)]
var kick_count:=0
var kick_elapsed:=0.0
var support_targets:Array[Vector3]=[]
var support_round:=0
var kick_direction:=Vector3.FORWARD
var kicking_actor:=-1
var kick_init:=false
var classroom:Node3D
var campus:Node3D
var player:CharacterBody3D
var active:=false
var states:Array[Dictionary]=[]
var queue:Array[int]=[]
var ball:Node3D
var ball_t:=0.0
var ball_from:=BALL_CENTER
var ball_to:=BALL_CENTER
var pass_duration:=1.0
var carrier:=0
var receiver:=1
var phase:="chase"
var phase_time:=0.0
var passes:=0
var purchases:=0
var chats:=0
var stroll_laps:=0
var elapsed:=0.0
var probe:=CapsuleShape3D.new()
var query:=PhysicsShapeQueryParameters3D.new()
var mat_cache:Dictionary={}

func configure(seating:Node3D) -> void:
	classroom=seating
	campus=seating.campus
	player=seating.player
	probe.radius=.28
	probe.height=1.12
	query.shape=probe
	query.collision_mask=7
	query.collide_with_bodies=true
	query.collide_with_areas=false
	for i in range(classroom.actors.size()):
		var a:Dictionary=classroom.actors[i]
		var state:Dictionary={"ready":false,"food":null,"stage":"waiting","timer":0.0,"route":[],"index":0,"moved":0.0}
		if i in CUSTOMERS:state["food"]=_create_food(a,i)
		if i in PLAYERS:_install_kick(a["anim"])
		states.append(state)
	_make_ball()
	support_targets.assign(SOCCER_SPOTS)
	set_physics_process(false)

# Animasi tendangan sekali jalan: kaki kanan mundur, ayun, kontak, lalu kembali.
# Gunakan skeleton/track dari model yang sudah ada, bukan klip lari di tempat.
func _install_kick(anim:AnimationPlayer) -> void:
	if anim.has_animation("recess/KickPass"):return
	var idle:Animation=anim.get_animation("Idle")
	var kick:=idle.duplicate(true) as Animation
	kick.length=KICK_LENGTH
	kick.loop_mode=Animation.LOOP_NONE
	var times:Array[float]=[0.0,.16,KICK_CONTACT,.46,KICK_LENGTH]
	for j in range(kick.get_track_count()):
		if kick.track_get_key_count(j)==0:continue
		var base:Variant=idle.track_get_key_value(j,0)
		var path:=String(kick.track_get_path(j))
		for k in range(kick.track_get_key_count(j)-1,-1,-1):kick.track_remove_key(j,k)
		for k in range(times.size()):
			var value:Variant=base
			if kick.track_get_type(j)==Animation.TYPE_ROTATION_3D:
				var angles:Array=[0.0,0.0,0.0,0.0,0.0]
				if path.ends_with(":Thigh_R"):angles=[0.0,-.40,.76,.49,0.0]
				elif path.ends_with(":Shin_R"):angles=[0.0,.65,-.04,.24,0.0]
				elif path.ends_with(":Foot_R"):angles=[0.0,-.20,-.10,.04,0.0]
				elif path.ends_with(":Spine"):angles=[0.0,.08,-.10,-.05,0.0]
				elif path.ends_with(":UpperArm_L"):angles=[0.0,.18,-.30,-.16,0.0]
				elif path.ends_with(":UpperArm_R"):angles=[0.0,-.16,.26,.12,0.0]
				value=(base as Quaternion)*Quaternion(Vector3.RIGHT,float(angles[k]))
			kick.track_insert_key(j,times[k],value)
	var library:=AnimationLibrary.new()
	library.add_animation("KickPass",kick)
	anim.add_animation_library("recess",library)

func _mat(c:Color) -> StandardMaterial3D:
	if not mat_cache.has(c):
		var m:=StandardMaterial3D.new()
		m.albedo_color=c
		m.roughness=.7
		mat_cache[c]=m
	return mat_cache[c]

func _sphere(parent:Node3D,pos:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=.5
	m.height=1
	m.radial_segments=16
	m.rings=8
	m.material=_mat(c)
	var mesh:=MeshInstance3D.new()
	mesh.mesh=m
	mesh.position=pos
	mesh.scale=size
	parent.add_child(mesh)
	return mesh

func _box(parent:Node3D,pos:Vector3,size:Vector3,c:Color) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	m.material=_mat(c)
	var mesh:=MeshInstance3D.new()
	mesh.mesh=m
	mesh.position=pos
	parent.add_child(mesh)
	return mesh

func _make_ball() -> void:
	ball=Node3D.new()
	ball.name="SoccerBall"
	add_child(ball)
	_sphere(ball,Vector3.ZERO,Vector3.ONE*.36,Color("#f7f5e8"))
	# Patch gelap pada bola putih, mudah dibedakan dari bola tugas piket.
	for d in [Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
		var patch:=_sphere(ball,d*.174,Vector3(.12,.019,.12),Color("#27364b"))
		patch.quaternion=Quaternion(Vector3.UP,d)
	ball.position=BALL_CENTER
	ball.hide()

func _create_food(a:Dictionary,i:int) -> Node3D:
	var model:Node3D=a["visual"]
	var skels:=model.find_children("*","Skeleton3D",true,false)
	if skels.is_empty():return null
	var skeleton:Skeleton3D=skels[0]
	var hand:=skeleton.find_bone("Hand_R")
	if hand<0:return null
	var attachment:=BoneAttachment3D.new()
	attachment.name="RecessHand"
	attachment.bone_name="Hand_R"
	skeleton.add_child(attachment)
	var prop:=Node3D.new()
	prop.name="Snack"
	attachment.add_child(prop)
	prop.transform=Transform3D(skeleton.get_bone_global_rest(hand).basis.orthonormalized().inverse(),Vector3(0,-.04,-.015))
	if i%2==0:
		_sphere(prop,Vector3.ZERO,Vector3(.18,.12,.15),Color("#d99d53"))
		_sphere(prop,Vector3(0,.024,0),Vector3(.175,.078,.145),Color("#f4c77a"))
		for j in range(3):_sphere(prop,Vector3(-.045+j*.045,.058,0),Vector3(.016,.006,.015),Color("#f3e7ca"))
	else:
		_box(prop,Vector3.ZERO,Vector3(.08,.13,.065),Color("#e3b147"))
		_box(prop,Vector3(0,.015,-.036),Vector3(.064,.04,.006),Color("#fff2be"))
		_box(prop,Vector3(.023,.091,.016),Vector3(.014,.09,.014),Color("#f1f1e3"))
	prop.hide()
	return prop

func start() -> void:
	active=true
	elapsed=0.0
	passes=0
	kick_count=0
	kick_elapsed=0
	kicking_actor=-1
	kick_init=false
	support_round=0
	support_targets.assign(SOCCER_SPOTS)
	purchases=0
	chats=0
	stroll_laps=0
	carrier=0
	receiver=1
	phase="chase"
	phase_time=0.0
	ball_t=0.0
	ball.position=BALL_CENTER
	ball.rotation=Vector3.ZERO
	ball.hide()
	queue.clear()
	for i in range(states.size()):
		var r:Dictionary=states[i]
		r["ready"]=false
		r["stage"]="waiting"
		r["route"]=[]
		r["index"]=0
		r["timer"]=0.0
		r["moved"]=0.0
		if is_instance_valid(r["food"]):r["food"].hide()
	set_physics_process(true)

func arrive(i:int) -> void:
	if not active or i<0 or i>=states.size() or states[i]["ready"]:return
	var r:Dictionary=states[i]
	r["ready"]=true
	r["stage"]="playing" if i in PLAYERS else ("queue" if i in CUSTOMERS else "relax")
	r["timer"]=0.0
	if i in CUSTOMERS:queue.append(i)
	if _soccer_ready():ball.show()

func stop() -> void:
	active=false
	set_physics_process(false)
	ball.hide()
	queue.clear()
	for i in range(states.size()):
		var r:Dictionary=states[i]
		if is_instance_valid(r["food"]):r["food"].hide()
		var a:Dictionary=classroom.actors[i]
		a["visual"].rotation.x=0.0
		a["anim"].speed_scale=1.0

func return_route(i:int) -> Array[Vector3]:
	# Ketika bel masuk, siswa berjalan ke titik awal halaman sebelum rute balik kelas.
	# Rute kanopi kantin menghindari tiang bendera dan meja jual.
	var result:Array[Vector3]=[]
	if i in CUSTOMERS and states[i]["ready"]:
		var node:Node3D=classroom.actors[i]["node"]
		if node.position.x< -13.0:
			var z:float=5.6 if node.position.z<7.0 else 8.6
			result.append(Vector3(-12.0,.035,z))
			result.append(Vector3(-12.0,.035,float(classroom.actors[i]["spot"].z)))
	return result

func _play(i:int,clip:String,speed:float=1.0) -> void:
	var animation:AnimationPlayer=classroom.actors[i]["anim"]
	if animation.current_animation!=clip and animation.has_animation(clip):
		animation.get_animation(clip).loop_mode=Animation.LOOP_NONE if clip=="recess/KickPass" else Animation.LOOP_LINEAR
		animation.play(clip,.10 if clip=="recess/KickPass" else .15)
	animation.speed_scale=speed

func _face(i:int,dir:Vector3,delta:float) -> void:
	dir.y=0
	if dir.length_squared()<.001:return
	var v:Node3D=classroom.actors[i]["visual"]
	v.rotation.y=lerp_angle(v.rotation.y,atan2(-dir.x,-dir.z),1-exp(-12.0*delta))

func _clear(i:int,p:Vector3) -> bool:
	# Kapsul menolak dinding, teman, dan pemain; tidak memindahkan NPC menembus obstacle.
	var node:Node3D=classroom.actors[i]["node"]
	var body:StaticBody3D=node.get_node("OccupiedChair")
	query.exclude=[body.get_rid()]
	query.transform=Transform3D(Basis.IDENTITY,campus.to_global(p+Vector3(0,.70,0)))
	var results:=campus.get_world_3d().direct_space_state.intersect_shape(query,1)
	return results.is_empty()

func _go(i:int,target:Vector3,speed:float,delta:float,run:bool=false) -> bool:
	var node:Node3D=classroom.actors[i]["node"]
	var dist:=target-node.position
	dist.y=0
	if dist.length()<.12:
		_play(i,"Idle")
		return true
	var dir:=dist.normalized()
	# Uji posisi berikut dan alternatif kecil jika pemain memotong jalur.
	var step:=minf(dist.length(),speed*delta)
	for angle in [0.0,.70,-.70,1.2,-1.2]:
		var moved:Vector3=dir.rotated(Vector3.UP,angle)*step
		var next:=node.position+moved
		if next.z<.9 or next.z>18.0 or absf(next.x)>18.0:continue
		if not _clear(i,next):continue
		var visual:Node3D=classroom.actors[i]["visual"]
		if not NPCHeading.turn_for_step(visual,moved,delta):
			_play(i,"Idle")
			return false
		node.position=Vector3(next.x,.035,next.z)
		states[i]["moved"]=float(states[i]["moved"])+step
		_play(i,"Run" if run else "Walk",Motion.pace(step/delta,run,visual.scale.y))
		return false
	_play(i,"Idle")
	return false

func _soccer_ready() -> bool:
	if states.size()<4:return false
	for i in PLAYERS:
		if not states[i]["ready"]:return false
	return true

func _support(i:int,delta:float) -> void:
	# Pemain tanpa bola menunggu/membuka ruang, bukan mengejar target sinus yang
	# berubah setiap frame. Gerakan baru dimulai hanya setelah operan berikutnya.
	if i==kicking_actor and kick_elapsed<KICK_LENGTH:return
	var target:Vector3=support_targets[i]
	if _go(i,target,1.75,delta):_face(i,ball.position-classroom.actors[i]["node"].position,delta)

func _player_blocks(a:Vector3,b:Vector3) -> bool:
	var p:Vector3=campus.to_local(player.global_position)
	var closest:=Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(a.x,a.z),Vector2(b.x,b.z))
	return closest.distance_to(Vector2(p.x,p.z))<.63

func _choose_receiver() -> int:
	for offset in [1,2,3]:
		var j:int=(carrier+offset)%4
		if not _player_blocks(ball.position,SOCCER_SPOTS[j]):return j
	return -1

func _soccer(delta:float) -> void:
	if not _soccer_ready():return
	ball.show()
	if kicking_actor>=0:kick_elapsed+=delta
	if phase=="chase":
		var next_receiver:=_choose_receiver()
		if next_receiver<0:
			for i in PLAYERS:_support(i,delta)
			return
		receiver=next_receiver
		var direction:Vector3=SOCCER_SPOTS[receiver]-ball.position
		direction.y=0
		direction=direction.normalized()
		var behind:=ball.position-direction*.44+direction.cross(Vector3.UP)*.10
		behind.y=.035
		var reached:=_go(carrier,behind,2.55,delta,true)
		for i in PLAYERS:
			if i!=carrier:_support(i,delta)
		if reached:
			kick_direction=direction
			phase="kick"
			phase_time=0.0
			kick_init=false
	elif phase=="kick":
		var visual:Node3D=classroom.actors[carrier]["visual"]
		for i in PLAYERS:
			if i!=carrier:_support(i,delta)
		# Benar-benar menghadap rekan sebelum mengayunkan kaki.
		if not kick_init:
			_play(carrier,"Idle")
			if not NPCHeading.turn_for_step(visual,kick_direction,delta):return
			var target:=SOCCER_SPOTS[receiver]
			if _player_blocks(ball.position,target):
				phase="chase"
				return
			kick_init=true
			kicking_actor=carrier
			kick_elapsed=0.0
			_play(carrier,"recess/KickPass")
			kick_count+=1
			return
		phase_time+=delta
		if phase_time>=KICK_CONTACT:
			ball_from=ball.position
			ball_to=SOCCER_SPOTS[receiver]
			ball_to.y=BALL_HEIGHT
			if _player_blocks(ball_from,ball_to):
				phase="chase"
				kick_init=false
				return
			ball_t=0.0
			pass_duration=maxf(.65,ball_from.distance_to(ball_to)/4.7)
			phase="pass"
			passes+=1
			support_round+=1
			for i in PLAYERS:
				# Satu tujuan ruang yang stabil sepanjang operan; tidak berputar terus.
				if i!=receiver:support_targets[i]=SOCCER_SPOTS[i]+SUPPORT_OFFSETS[(support_round+i)%SUPPORT_OFFSETS.size()]
	elif phase=="pass":
		# Bola menggelinding di rumput; perjalanan dimulai tepat saat kaki menyentuh.
		var trial:=minf(1.0,ball_t+delta/pass_duration)
		var next:=ball_from.lerp(ball_to,1.0-pow(1.0-trial,1.25))
		var pp:Vector3=campus.to_local(player.global_position)
		if Vector2(next.x-pp.x,next.z-pp.z).length()>.51:ball_t=trial
		var previous:=ball.position
		ball.position=ball_from.lerp(ball_to,1.0-pow(1.0-ball_t,1.25))
		ball.position.y=BALL_HEIGHT+sin(ball_t*PI)*.025
		var v:=ball.position-previous
		v.y=0.0
		if v.length()>.001:ball.rotate(Vector3(v.z,0,-v.x).normalized(),v.length()/.18)
		for i in PLAYERS:
			if i==receiver:
				var approach:=ball_to-ball_from
				approach.y=0.0
				var intercept:=ball_to+approach.normalized()*.52
				intercept.y=.035
				if _go(i,intercept,2.3,delta,true):_face(i,ball.position-classroom.actors[i]["node"].position,delta)
			else:_support(i,delta)
		if ball_t>=1.0:
			carrier=receiver
			phase="chase"

func _start_walk(i:int,path:Array,stage:String) -> void:
	var r:Dictionary=states[i]
	r["route"]=path
	r["index"]=0
	r["stage"]=stage
	r["timer"]=0.0

func _route(i:int,delta:float) -> bool:
	var r:Dictionary=states[i]
	var route:Array=r["route"]
	var index:int=r["index"]
	if index>=route.size():return true
	if _go(i,route[index],1.55,delta):
		r["index"]=index+1
	return int(r["index"])>=route.size()

func _canteen(delta:float) -> void:
	# Antrean bergerak maju saat transaksi selesai. Jalur pelanggan NPC tidak menutup
	# tombol beli pemain di bagian tengah konter (z 7.3).
	var served:=-1
	for j in range(queue.size()):
		var i:int=queue[j]
		var r:Dictionary=states[i]
		var target:=Vector3(SERVICE_X+float(j)*1.14,.035,QUEUE_Z)
		var reached:=_go(i,target,1.50,delta)
		if reached:
			_face(i,Vector3.LEFT,delta)
			if j==0:
				_play(i,"Talk",.9)
				r["timer"]=float(r["timer"])+delta
				if float(r["timer"])>=2.5:served=i
			else:_play(i,"Idle")
		elif j==0:r["timer"]=0.0
	if served>=0:
		queue.pop_front()
		purchases+=1
		var r:Dictionary=states[served]
		if is_instance_valid(r["food"]):r["food"].show()
		var vendor:Node=campus.get_node_or_null("SchoolCanteen")
		if is_instance_valid(vendor) and vendor.has_method("ambient_purchase"):vendor.ambient_purchase()
		_start_walk(served,[Vector3(-15.4,.035,5.25),Vector3(-12.0,.035,5.3),Vector3(-12.0,.035,8.55),SNACK_SPOTS[served-4]],"leave")
	for i in CUSTOMERS:
		if not states[i]["ready"]:continue
		var r:Dictionary=states[i]
		match String(r["stage"]):
			"leave":
				if _route(i,delta):
					r["stage"]="eat"
					r["timer"]=0.0
			"eat":
				_face(i,Vector3(1,0,0),delta)
				_play(i,"Talk",.74)
				r["timer"]=float(r["timer"])+delta
				if float(r["timer"])>=10.0+float(i-4)*2.0:
					if is_instance_valid(r["food"]):r["food"].hide()
					_start_walk(i,[Vector3(-11.9,.035,8.8),Vector3(-11.9,.035,5.65)],"return")
			"return":
				if _route(i,delta):
					r["stage"]="queue"
					r["timer"]=0.0
					queue.append(i)

func _leisure(delta:float) -> void:
	if states[7]["ready"] and states[8]["ready"]:
		var a:Node3D=classroom.actors[7]["node"]
		var b:Node3D=classroom.actors[8]["node"]
		# Teman mengobrol sambil berganti lokasi kecil, tanpa menghalangi misi.
		var step:=int(elapsed/14.0)%2
		var pa:=Vector3(-7.8,.035,11.9+step*1.4)
		var pb:=Vector3(-6.6,.035,11.9+step*1.4)
		if _go(7,pa,1.2,delta):
			_face(7,b.position-a.position,delta)
			_play(7,"Talk" if fmod(elapsed,4.0)<2.1 else "Idle")
		if _go(8,pb,1.2,delta):
			_face(8,a.position-b.position,delta)
			_play(8,"Idle" if fmod(elapsed,4.0)<2.1 else "Talk")
		chats=int(elapsed/4.0)
	if states[9]["ready"]:
		var r:Dictionary=states[9]
		var idx:int=int(r["index"])%STROLL.size()
		if _go(9,STROLL[idx],1.25,delta):
			r["timer"]=float(r["timer"])+delta
			_face(9,Vector3(1,0,-1),delta)
			if float(r["timer"])>=3.0:
				r["timer"]=0.0
				r["index"]=idx+1
				if idx==STROLL.size()-1:stroll_laps+=1

func _physics_process(delta:float) -> void:
	if not active:return
	elapsed+=delta
	# Waktu dunia boleh berhenti di 10.00; kegiatan berlangsung sampai pemain masuk kelas.
	_soccer(delta)
	_canteen(delta)
	_leisure(delta)

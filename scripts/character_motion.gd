extends Node
## Lapisan visual untuk kedua GLB dengan rig identik. Klip dihitung sekali,
## dengan cache terpisah untuk pemain dan siswa. Tidak menulis ke resource impor.
const STEPS:=48
const LOOPS:=["Idle","Walk","Run"]
const ROADS=preload("res://scripts/road_network.gd")
# Fase: tumit menyentuh tanah, tumpuan, dorongan ujung kaki, ayun, pemulihan.
# Derajat: paha, tekuk lutut, sudut telapak terhadap lantai.
const WALK:=[Vector3(29,12,11),Vector3(19,22,1),Vector3(7,13,0),
	Vector3(-7,11,-1),Vector3(-20,23,-16),Vector3(0,55,-13),
	Vector3(29,58,-2),Vector3(39,39,7)]
const RUN:=[Vector3(38,22,8),Vector3(19,37,0),Vector3(-6,23,-6),
	Vector3(-24,20,-16),Vector3(-28,36,-20),Vector3(2,80,-24),
	Vector3(41,84,-15),Vector3(52,51,3)]
static var clips:Dictionary={}
var player:AnimationPlayer
var skeleton:Skeleton3D
var rig:Node3D
var feet:Array[int]=[]
var rest_inverse:Array[Transform3D]=[]
var idle_phase:=0.0
var facing:=0.0
var first_frame:=true
var shoulders:Array[int]=[]
var shoulder_space:=0.0

static func install(anim:AnimationPlayer,sk:Skeleton3D,identity:String="",hero:bool=false) -> void:
	if anim.has_node("CharacterMotion"):return
	# Jika kelak GLB diganti, jangan menerapkan track ke rig yang tidak cocok.
	if not sk or sk.get_bone_count()!=15 or not anim.has_animation_library(""):return
	for bone in _pose(0.0,"Idle"):
		if sk.find_bone(bone)<0:return
	var source:=anim.get_animation_library("")
	var library:=AnimationLibrary.new()
	var group:=hero_clips if hero else clips
	if group.is_empty():
		for key in LOOPS:group[key]=_make_clip(sk,key,hero)
	for key in source.get_animation_list():
		library.add_animation(key,group.get(key,source.get_animation(key)))
	anim.remove_animation_library("")
	anim.add_animation_library("",library)
	var motion:=new()
	motion.name="CharacterMotion"
	motion.player=anim
	motion.skeleton=sk
	motion.rig=sk.get_parent() as Node3D
	if hero:
		motion.shoulders.assign([sk.find_bone("UpperArm_L"),sk.find_bone("UpperArm_R")])
	for side in ["L","R"]:
		var idx:=sk.find_bone("Foot_"+side)
		motion.feet.append(idx)
		motion.rest_inverse.append(sk.get_bone_global_rest(idx).affine_inverse())
	if not identity.is_empty():
		# Acak stabil per siswa, tidak menggeser RNG bank soal.
		var rng:=RandomNumberGenerator.new()
		rng.seed=("Investa:"+identity).hash()
		motion.idle_phase=rng.randf()
		anim.animation_started.connect(motion._start_idle)
	motion.process_priority=5
	motion.process_mode=Node.PROCESS_MODE_PAUSABLE
	anim.add_child(motion)

func _start_idle(clip_name:StringName) -> void:
	if clip_name==&"Idle":
		player.speed_scale=1.0
		player.seek(idle_phase*player.current_animation_length,false)

static func pace(speed:float,running:bool,model_scale:float=1.0) -> float:
	# Jarak per siklus (dua langkah). Batasi irama pada kecepatan arcade pemain.
	var velocity:=speed/maxf(.5,model_scale)
	var distance:=1.29 if running else .86
	var duration:=.60 if running else .80
	var base:=1.66 if running else 1.28
	var fast:=2.52 if running else 2.02
	var top:=7.2 if running else 3.9
	var rate:=velocity/distance
	if rate>base:rate=lerpf(base,fast,clampf((velocity-base*distance)/(top-base*distance),0,1))
	return maxf(.25,rate)*duration

static func _leg(t:float,running:bool) -> Vector3:
	var poses:=RUN if running else WALK
	var u:=fposmod(t,1.0)*poses.size()
	var i:=floori(u)
	return poses[i].cubic_interpolate(poses[(i+1)%8],poses[(i+7)%8],poses[(i+2)%8],u-i)

static func _pose(t:float,key:String) -> Dictionary:
	var theta:=TAU*t
	var wave:=sin(theta)
	var stride:=cos(theta)
	var idle:=key=="Idle"
	var run:=key=="Run"
	var yaw:=0.0 if idle else stride*(6.0 if run else 4.0)
	var lean:=-1.5+1.1*wave if idle else (-10.0 if run else -3.0)+1.1*cos(2*theta)
	var pose:Dictionary={}
	pose["Hip"]=Vector3(0,yaw,0)
	pose["Spine"]=Vector3(lean,-yaw*1.85 if not idle else 1.4*wave,-.9*wave)
	pose["Head"]=Vector3(-lean*.65+.9*sin(theta+.8),yaw*.65 if not idle else 3.2*sin(theta-.85),.65*wave)
	for side in ["L","R"]:
		var s:=1.0 if side=="L" else -1.0
		var forward:=-s*cos(theta-.22)
		var arm:=-6.0+1.9*sin(theta+s*.5)
		var elbow:=14.0+2.5*sin(theta+s*.5-.35)
		var leg:=Vector3(3.0+s*.75*wave,6.0+s*1.5*wave,0)
		if not idle:
			arm=(-10.0 if run else -5.0)+(33.0 if run else 23.0)*forward
			elbow=(57.0 if run else 20.0)+(18.0 if run else 12.0)*forward
			leg=_leg(t if s>0 else t+.5,run)
		# Lengan atas GLB terbuka sekitar 42 derajat. Dekatkan tanpa
		# menjepit tangan ke pinggang atau rok saat kaki bergerak maju.
		pose["UpperArm_"+side]=Vector3(arm,0,-s*(29.5 if idle else 28.5))
		pose["Forearm_"+side]=Vector3(elbow,0,s*2.5)
		pose["Hand_"+side]=Vector3(-7+2*wave*s,s*(-9.0 if run else -3.0),s*5)
		var roll:=1.8*wave if idle else 0.0
		pose["Thigh_"+side]=Vector3(leg.x,0,roll)
		pose["Shin_"+side]=Vector3(-leg.y,0,0)
		pose["Foot_"+side]=Vector3(leg.z-leg.x+leg.y,0,-roll)
	return pose

# Pose khusus pemain. Sumbu gambar karakter: depan -Z, atas +Y, melintang +X.
# Setiap baris: sudut paha, fleksi lutut, sudut telapak terhadap lantai.
const HERO_WALK:=[
	Vector3(34,14,13),Vector3(27,19,6),Vector3(20,19,1),Vector3(12,16,0),
	Vector3(4,12,0),Vector3(-6,10,-1),Vector3(-15,10,-5),Vector3(-23,13,-13),
	Vector3(-28,22,-23),Vector3(-20,44,-28),Vector3(1,60,-24),Vector3(18,64,-15),
	Vector3(31,59,-4),Vector3(39,50,4),Vector3(43,39,9),Vector3(40,23,13)]
# Dorongan ujung kaki, tekuk belakang, pemulihan, lalu lutut maju.
const HERO_RUN:=[
	Vector3(46,26,12),Vector3(37,33,6),Vector3(26,37,1),Vector3(14,29,0),
	Vector3(-2,20,-4),Vector3(-20,16,-18),Vector3(-35,14,-33),Vector3(-41,26,-50),
	Vector3(-39,58,-72),Vector3(-33,85,-82),Vector3(-16,107,-79),Vector3(7,117,-65),
	Vector3(29,109,-52),Vector3(48,95,-35),Vector3(54,70,-12),Vector3(51,40,10)]
static var hero_clips:Dictionary={}

static func player_pace(actual:float,sprinting:bool,walk_speed:float,sprint_speed:float) -> float:
	# Satu putaran = dua pijakan. Jangan melambat ketika Shift baru ditekan
	# atau dilepas: fase dan frekuensi tetap mengikuti laju horizontal nyata.
	var walk_hz:=pace(minf(actual,walk_speed),false)/.80
	var ratio:=clampf((actual-walk_speed)/maxf(.01,sprint_speed-walk_speed),0.0,1.0)
	var hz:=lerpf(walk_hz,2.72,ratio)
	return hz*(.60 if sprinting else .80)

static func _player_pose(pose:Dictionary,t:float,key:String) -> void:
	var theta:=TAU*t
	var stride:=cos(theta)
	if key=="Idle":
		# Sekitar 8 derajat tersisa dari A-pose impor, tangan di luar celana.
		for side in ["L","R"]:
			var s:=1.0 if side=="L" else -1.0
			pose["UpperArm_"+side].z=-s*33.7
			pose["Forearm_"+side]=Vector3(21.0+1.7*sin(theta+.4*s),0,-s*.9)
		return
	var run:=key=="Run"
	var keys:=HERO_RUN if run else HERO_WALK
	var yaw:=(8.0 if run else 5.0)*stride
	var lean:=(-13.35 if run else -4.0)+(.48 if run else .55)*cos(2.0*theta)
	pose["Hip"]=Vector3(0,yaw,0)
	pose["Spine"]=Vector3(lean,-2.0*yaw,(-1.4 if run else -.8)*sin(theta))
	# Sudut pandang akhir dalam ruang model. Rig ini tidak punya Neck.
	pose["Head"]=Vector3((1.6 if run else .7)+.35*sin(2.0*theta),-.14*yaw,0)
	for side in ["L","R"]:
		var s:=1.0 if side=="L" else -1.0
		var count:=keys.size()
		var u:=fposmod(t+(0.0 if s>0 else .5),1.0)*count
		var i:=floori(u)
		var leg:Vector3=keys[i].cubic_interpolate(keys[(i+1)%count],keys[(i+count-1)%count],keys[(i+2)%count],u-i)
		pose["Thigh_"+side]=Vector3(leg.x,0,0)
		pose["Shin_"+side]=Vector3(-leg.y,0,0)
		pose["Foot_"+side]=Vector3(leg.z-leg.x+leg.y,0,0)
		# Puncak ayunan tangan dekat saat kaki lawan menyentuh lantai.
		var drive:=-s*cos(theta+.10)
		if run:
			pose["UpperArm_"+side]=Vector3(1.0+53.0*drive,0,s*(8.5-1.6*drive))
			pose["Forearm_"+side]=Vector3(86.0+3.0*drive,0,s*(1.0-17.0*smoothstep(.15,1.0,drive)))
			pose["Hand_"+side]=Vector3(-5.0-2.0*drive,s*8,-s*4)
		else:
			pose["UpperArm_"+side]=Vector3(-2.0+27.0*drive,0,s*10.0)
			pose["Forearm_"+side]=Vector3(28.0+10.0*drive,0,s*(3.0-5.0*drive))
			pose["Hand_"+side]=Vector3(-4.0,s*3,-s*2)

static func _rotation(deg:Vector3) -> Basis:
	return Basis(Vector3.RIGHT,deg_to_rad(deg.x))*Basis(Vector3.UP,deg_to_rad(deg.y))*Basis(Vector3.BACK,deg_to_rad(deg.z))

# Sudut lengan ditentukan di bidang gerak badan, bukan dengan menambah
# Euler X lokal siku pada lengan yang sudah dirotasi dari pose impor.
static func _arm_basis(segment:Vector3,pitch:float,flare:float) -> Basis:
	var rest_roll:=atan2(segment.x,-segment.y)
	var rest_pitch:=atan2(-segment.z,Vector2(segment.x,segment.y).length())
	return Basis(Vector3.RIGHT,deg_to_rad(pitch)-rest_pitch)*Basis(Vector3.BACK,deg_to_rad(flare)-rest_roll)

static func _swing(sk:Skeleton3D,pose:Dictionary,side:String) -> Dictionary:
	var arm:Vector3=pose["UpperArm_"+side]
	var elbow:Vector3=pose["Forearm_"+side]
	var shoulder:=sk.get_bone_global_rest(sk.find_bone("UpperArm_"+side)).origin
	var joint:=sk.get_bone_global_rest(sk.find_bone("Forearm_"+side)).origin
	var wrist:=sk.get_bone_global_rest(sk.find_bone("Hand_"+side)).origin
	var upper:=_arm_basis(joint-shoulder,arm.x,arm.z)
	var lower:=_arm_basis(wrist-joint,arm.x+elbow.x,elbow.z)
	# Buang rotasi yang sudah diwarisi dari bahu sebelum konversi ke bone lokal.
	return {"UpperArm_"+side:upper,"Forearm_"+side:upper.inverse()*lower}

static func _make_clip(sk:Skeleton3D,key:String,hero:bool) -> Animation:
	var a:=Animation.new()
	a.length=4.2 if key=="Idle" else (.60 if key=="Run" else .80)
	a.loop_mode=Animation.LOOP_LINEAR
	var hip:=sk.find_bone("Hip")
	var origin:=sk.get_bone_rest(hip).origin
	var path:=String(sk.get_parent().get_parent().get_path_to(sk))+":"
	var xyz:=a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(xyz,NodePath(path+"Hip"))
	var tracks:Dictionary={}
	for i in sk.get_bone_count():
		var track:=a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(track,NodePath(path+String(sk.get_bone_name(i))))
		tracks[i]=track
	for frame in range(STEPS+1):
		var t:=float(frame)/STEPS
		var at:=t*a.length
		var roll:=sin(TAU*t)
		var offset:=Vector3(-.0115*roll,0,0)
		if key!="Idle":
			offset=Vector3(.012*roll,-.022-(.020 if key=="Run" else .011)*cos(TAU*2*t),0)
		a.position_track_insert_key(xyz,at,origin+offset)
		var pose:Dictionary={} if hero and key!="Idle" else _pose(t,key)
		var overrides:Dictionary={}
		if hero:
			_player_pose(pose,t,key)
			if key!="Idle":
				# Batalkan rotasi warisan dari Hip dan Spine, termasuk yaw dan roll.
				var torso:=_rotation(pose["Hip"])*_rotation(pose["Spine"])
				overrides["Head"]=torso.inverse()*_rotation(pose["Head"])
				for side in ["L","R"]:overrides.merge(_swing(sk,pose,side))
		for i in sk.get_bone_count():
			var bone:=String(sk.get_bone_name(i))
			var deg:Vector3=pose[bone]
			var change:=_rotation(deg)
			if overrides.has(bone):change=overrides[bone]
			# Sumbu lokal tiap sendi berbeda. Ubah rotasi model ke ruang induknya.
			var parent:=sk.get_bone_parent(i)
			var basis_inv:=Basis.IDENTITY if parent<0 else sk.get_bone_global_rest(parent).basis.inverse()
			var local:=basis_inv*change*sk.get_bone_global_rest(i).basis
			a.rotation_track_insert_key(tracks[i],at,local.orthonormalized().get_rotation_quaternion())
	return a

# Geometri ubin tidak memakai collider tersendiri. Simpan tinggi permukaan
# per blok kecil pada node dunia, bukan melakukan raycast atau pencarian jalur.
static func _register(grid:Dictionary,box:AABB) -> void:
	var lo:=Vector2i(floori(box.position.x/8),floori(box.position.z/8))
	var hi:=Vector2i(floori(box.end.x/8),floori(box.end.z/8))
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var cell:=Vector2i(x,z)
			if not grid.has(cell):grid[cell]=[]
			grid[cell].append(box)

static func _surface(layer:Node3D,point:Vector3,school:bool) -> float:
	if not layer.has_meta("foot_surfaces"):
		var cells:Dictionary={}
		if school:
			for part in ["SchoolFoundation","SchoolYard","CoveredWalkway","SportCourt","EntranceWalk"]:
				var mesh:=layer.get_node_or_null(part+"/Visual") as MeshInstance3D
				if mesh:_register(cells,mesh.global_transform*mesh.get_aabb())
		else:
			for color in [ROADS.ASPHALT,ROADS.WALK_COLOR,ROADS.CURB]:
				for tile:Transform3D in layer.batches.get(color,[]):
					_register(cells,layer.global_transform*tile*AABB(-Vector3.ONE*.5,Vector3.ONE))
		layer.set_meta("foot_surfaces",cells)
	var grid:Dictionary=layer.get_meta("foot_surfaces")
	var cell:=Vector2i(floori(point.x/8),floori(point.z/8))
	var height:=point.y if not school else 0.0
	if grid.has(cell):
		for box:AABB in grid[cell]:
			if point.x>=box.position.x and point.x<=box.end.x and point.z>=box.position.z and point.z<=box.end.z:
				height=maxf(height,box.end.y)
	return height

# Empat titik pada telapak asli: ujung, tengah, tumit, dipakai setelah blend.
func _process(delta:float) -> void:
	if not rig.is_visible_in_tree() or not player.is_playing():return
	# Tanpa clavicle terpisah, sisi dalam siku dapat terlipat ke badan.
	# Kembalikan ke posisi rest saat beralih ke duduk, dialog atau lompat.
	if not shoulders.is_empty():
		var space:=.027 if player.current_animation=="Idle" else .044
		if player.current_animation not in LOOPS:space=0.0
		shoulder_space=space if first_frame else move_toward(shoulder_space,space,.5*delta)
		for i in 2:
			var rest:=skeleton.get_bone_rest(shoulders[i]).origin
			rest.x+=shoulder_space if i==0 else -shoulder_space
			skeleton.set_bone_pose_position(shoulders[i],rest)
	var model:=rig.get_parent() as Node3D
	var at:=model.global_position
	# Interpolasi sisa perubahan arah hanya pada rig, bukan arah collider/rute.
	var yaw:=model.global_rotation.y
	if first_frame or player.current_animation not in LOOPS:facing=yaw
	first_frame=false
	var diff:=angle_difference(yaw,facing)
	var lag:=clampf(diff*exp(-22.0*delta),-.17,.17)
	facing=yaw+lag
	rig.rotation.y=lag
	if player.current_animation not in LOOPS or absf(at.y)>.14:
		rig.position.y=move_toward(rig.position.y,0.0,delta*.9)
		return
	# Di luar kampus, jalan dan trotoar, gunakan lantai fisik asli.
	var scene:=get_tree().current_scene
	var height:=at.y
	if scene:
		var school:=scene.get_node_or_null("SchoolCampus") as Node3D
		var roads:=scene.get_node_or_null("WorldExpansion/RoadNetwork") as Node3D
		if school and absf(at.z-school.global_position.z)<28:height=_surface(school,at,true)
		elif roads:height=_surface(roads,at,false)
	var low:=INF
	for i in 2:
		var x:=1.0 if i==0 else -1.0
		var skin:=skeleton.get_bone_global_pose(feet[i])*rest_inverse[i]
		for p in [Vector3(.154*x,.0014,-.246),Vector3(.218*x,.00056,-.1823),Vector3(.146*x,.00297,.01972),Vector3(.125*x,.0039,.0244)]:
			low=minf(low,(skin*p).y)
	var target:=(height-at.y)/model.global_basis.y.length()-low
	rig.position.y=clampf(target,-.13,.16)

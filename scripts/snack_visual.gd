extends Node3D
## Properti kecil di tangan kanan. Hanya pemain mendapat klip ini, bukan NPC.
const Motion=preload("res://scripts/character_motion.gd")
const LENGTH:=1.55
var sk:Skeleton3D
var hand:int
var player:CharacterBody3D
var props:Dictionary={}
var library:=AnimationLibrary.new()
var shown:=""
var elapsed:=0.0
var eating:=false

func configure(target:CharacterBody3D) -> void:
	player=target
	process_priority=8
	set_process(false)
	var rigs:Array=player.model_pivot.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty() or not is_instance_valid(player.animation):return
	sk=rigs[0]
	hand=sk.find_bone("Hand_R")
	if hand<0 or sk.find_bone("UpperArm_R")<0 or sk.find_bone("Forearm_R")<0:return
	_make_props()

func _clip(drink:bool) -> Animation:
	# Salin Idle agar gerak napas dan kaki tetap sama. Hitung arah di ruang model,
	# lalu kembalikan putaran ke sumbu lokal masing-masing tulang.
	var clip:Animation=player.animation.get_animation("Idle").duplicate(true)
	clip.loop_mode=Animation.LOOP_NONE
	clip.length=LENGTH
	var tracks:Dictionary={}
	for i in clip.get_track_count():
		var bone:=String(clip.track_get_path(i).get_subname(0))
		if bone not in ["UpperArm_R","Forearm_R","Head"]:continue
		tracks[bone]=i
		while clip.track_get_key_count(i)>0:clip.track_remove_key(i,0)
	for frame in 32:
		var at:=frame*.05
		var lift:=_lift(at)
		var sip:=sin(PI*clampf((at-.55)/.48,0,1))
		var pitch:=lerpf(7,81 if drink else 83,lift)
		var elbow:=lerpf(24,81 if drink else 93,lift)
		var pose:={"UpperArm_R":Vector3(pitch,0,lerpf(-12,1,lift)),
			"Forearm_R":Vector3(elbow,0,lerpf(0,40,lift))}
		var changes:=Motion._swing(sk,pose,"R")
		changes["Head"]=Basis(Vector3.RIGHT,deg_to_rad((5.0+4*sip if drink else -6.0-3*sip)*lift))
		for bone in tracks:
			var idx:=sk.find_bone(bone)
			var parent_basis:=sk.get_bone_global_rest(sk.get_bone_parent(idx)).basis
			var rot:Basis=parent_basis.inverse()*changes[bone]*sk.get_bone_global_rest(idx).basis
			clip.rotation_track_insert_key(tracks[bone],at,rot.orthonormalized().get_rotation_quaternion())
	return clip

func _lift(t:float) -> float:
	return smoothstep(.04,.56,t)*(1.0-smoothstep(1.0,1.50,t))

func _piece(parent:Node3D,at:Vector3,dimensions:Vector3,tint:String,rounded:bool=false,tilt:float=0.0) -> void:
	var part:=MeshInstance3D.new()
	if rounded:
		var ball:=SphereMesh.new()
		ball.radial_segments=10
		ball.rings=5
		part.mesh=ball
	else:part.mesh=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position=at
	part.scale=dimensions
	part.rotation.z=tilt
	parent.add_child(part)

func _make_props() -> void:
	for key in ["roti","susu","air","pisang"]:
		var obj:=Node3D.new()
		add_child(obj)
		props[key]=obj
		obj.hide()
		match key:
			"roti":
				_piece(obj,Vector3.ZERO,Vector3(.17,.11,.13),"#de9240",true)
				_piece(obj,Vector3(0,.018,0),Vector3(.164,.095,.128),"#ffc66d",true)
				for i in range(-1,2):_piece(obj,Vector3(i*.033,.063,0),Vector3(.012,.008,.015),"#fff3ca",true)
			"pisang":
				for i in range(-2,3):
					_piece(obj,Vector3(i*.035,i*i*.011,0),Vector3(.073,.055,.055),"#ffda42",true,i*.44)
				_piece(obj,Vector3(.09,.073,0),Vector3(.017,.035,.02),"#926035",false,-.55)
			"susu":
				_piece(obj,Vector3.ZERO,Vector3(.095,.134,.083),"#fff6de")
				_piece(obj,Vector3(0,.006,0),Vector3(.097,.061,.085),"#579be0")
				_piece(obj,Vector3(0,.091,0),Vector3(.011,.052,.011),"#f58c76")
			"air":
				_piece(obj,Vector3.ZERO,Vector3(.091,.19,.091),"#85dff9",true)
				_piece(obj,Vector3.ZERO,Vector3(.086,.062,.086),"#3482ca")
				_piece(obj,Vector3(0,.096,0),Vector3(.04,.04,.04),"#bceefe")

func display(item:String) -> void:
	if not props.has(item):item=""
	if shown==item:return
	if shown!="":props[shown].hide()
	shown=item
	visible=item!=""
	set_process(visible)
	if visible:
		props[item].show()
		_process(0.0)

func begin(item:String,drink:bool) -> void:
	elapsed=0.0
	eating=true
	display(item)
	if shown!="":
		# Hanya pasang klip tambahan saat dipakai; daftar klip asli tetap utuh.
		var key:="Drink" if drink else "Eat"
		if not library.has_animation(key):library.add_animation(key,_clip(drink))
		player.animation.add_animation_library("bekal",library)
		player.animation.speed_scale=1.0
		player._play("bekal/"+key,.12)

func finish() -> void:
	if shown!="" and player.animation.has_animation_library("bekal"):
		player.animation.stop(true)
		player.animation.remove_animation_library("bekal")
	eating=false
	display("")

func _process(delta:float) -> void:
	if shown=="":return
	if eating:elapsed+=delta
	var lift:=_lift(elapsed) if eating else 0.0
	var drink:=shown in ["air","susu"]
	var grip:=Vector3(-.022,-.048,-.065)
	var bite:=Vector3(.052,.018,.005) if drink else Vector3(.056,.026,-.023)
	# Ikuti pergelangan aktual juga ketika berjalan. Botol tetap tegak sampai diminum.
	var wrist:=sk.get_bone_global_pose(hand).origin
	global_transform=sk.global_transform*Transform3D(Basis(Vector3.RIGHT,lift*.52 if drink else 0.0),wrist+grip.lerp(bite,lift))
	props[shown].scale=Vector3.ONE*(1.0-.998*smoothstep(.90,1.09,elapsed) if eating else 1.0)

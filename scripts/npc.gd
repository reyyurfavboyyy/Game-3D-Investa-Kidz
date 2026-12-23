extends CharacterBody3D
## Warga berjalan, berpaling ke pemain dan memberi gestur saat dialog.
@export var citizen_name:String="Warga"
@export var dialogue:String="Selamat datang di Kota Ilmu!"
@export var waypoints:PackedVector3Array=PackedVector3Array()
@export var speed:float=1.5
@export var shirt_color:Color=Color(.3,.65,.9)
@export var quest_index:int=-1
@onready var visual:Node3D=$Visual
@onready var label:Label3D=$Dialogue
var index:=0
var wait_time:=0.0
var talking:=false
var quest_completed:=false
## Topik tersimpan per NPC selama sesi, reset ketika Main lagi.
var read_topics:Array[int]=[]
var side_index:int=-1
var side_state:int=0
var profile:Dictionary={}
var phase:=0.0
var talk_phase:=0.0
var talk_target:=Vector3.ZERO
var arms:Array[Node3D]=[]
var legs:Array[Node3D]=[]
var head_pivot:Node3D
var mouth:MeshInstance3D
var marker:Label3D
var school_avatar:Node3D
var school_animation:AnimationPlayer
var school_clip:String=""

func _ready() -> void:
	add_to_group("npc_citizens")
	var material:=StandardMaterial3D.new()
	material.albedo_color=shirt_color
	$Visual/Torso.material_override=material
	$Visual/ArmL.material_override=material
	$Visual/ArmR.material_override=material
	# Pivot baru di bahu/pinggul; mesh dan sepatu bergerak bersama.
	for s in ["L","R"]:
		var arm:Node3D=visual.get_node("Arm"+s)
		var ap:=Node3D.new()
		visual.add_child(ap)
		ap.position=arm.position+Vector3(0,.22,0)
		arm.reparent(ap,true)
		arms.append(ap)
		var leg:Node3D=visual.get_node("Leg"+s)
		var foot:Node3D=visual.get_node("Shoe"+s)
		var lp:=Node3D.new()
		visual.add_child(lp)
		lp.position=leg.position+Vector3(0,.24,0)
		leg.reparent(lp,true)
		foot.reparent(lp,true)
		legs.append(lp)
	head_pivot=Node3D.new()
	visual.add_child(head_pivot)
	head_pivot.position=Vector3(0,1.19,0)
	for part in ["Head","Hair","EyeL","EyeR"]: visual.get_node(part).reparent(head_pivot,true)
	mouth=MeshInstance3D.new()
	var m:=BoxMesh.new()
	m.size=Vector3(.12,.025,.035)
	var mm:=StandardMaterial3D.new()
	mm.albedo_color=Color(.24,.10,.08)
	m.material=mm
	mouth.mesh=m
	head_pivot.add_child(mouth)
	mouth.position=Vector3(0,.11,-.267)
	label.hide()
	$NameLabel.text=citizen_name
	$NameLabel.visibility_range_end=18
	$Hint.text="F  |  Ajak bicara"
	$Hint.visibility_range_end=8
	marker=Label3D.new()
	marker.name="QuestMarker"
	marker.position=Vector3(0,2.34,0)
	marker.font_size=64
	marker.pixel_size=.011
	marker.outline_size=10
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.visibility_range_end=40
	add_child(marker)
	_refresh_marker()

func configure_profile(data:Dictionary) -> void:
	profile=data
	citizen_name=str(data.get("name",citizen_name))
	$NameLabel.text=citizen_name

func _refresh_marker() -> void:
	if marker==null:return
	marker.visible=(quest_index>=0 or side_index>=0) and not talking
	if quest_index>=0:
		marker.text="V" if quest_completed else "!"
		marker.modulate=Color(.46,1.0,.63) if quest_completed else Color(1,.80,.28)
	elif side_index>=0:
		marker.text="V" if side_state==3 else ("!" if side_state==2 else "?")
		marker.modulate=Color(.46,1.0,.63) if side_state==3 else (Color(.77,.48,1) if side_state==2 else Color(.32,.85,1))

func set_side_state(value:int) -> void:
	side_state=value
	_refresh_marker()

func relocate(point:Vector2,patrol:float=2.2) -> void:
	# Posisi global, tetapi waypoint NPC tetap dalam koordinat parent.
	global_position=Vector3(point.x,.025,point.y)
	velocity=Vector3.ZERO
	index=0
	wait_time=0
	var parent_node:=get_parent() as Node3D
	waypoints=PackedVector3Array([parent_node.to_local(Vector3(point.x,0,point.y-patrol)),parent_node.to_local(Vector3(point.x,0,point.y+patrol))])
func complete_quest() -> void:
	quest_completed=true
	_refresh_marker()

func use_school_avatar(height_scale:float=.93,variant:int=0,girl:bool=false) -> void:
	# Model siswa terpisah dari model utama; collider dan logika dialog tetap.
	var packed:=load("res://assets/models/InvestaStudent-Rigged.glb") as PackedScene
	if not packed:return
	for old in visual.find_children("*","MeshInstance3D",true,false):old.hide()
	visual.scale=Vector3.ONE
	school_avatar=packed.instantiate()
	school_avatar.name="SchoolAvatar"
	visual.add_child(school_avatar)
	school_avatar.scale=Vector3.ONE*height_scale
	preload("res://scripts/school_characters.gd").student(school_avatar,variant,girl)
	var players:=school_avatar.find_children("*","AnimationPlayer",true,false)
	if not players.is_empty():
		school_animation=players[0]
		for clip in ["Idle","Walk","Talk","Run"]:
			if school_animation.has_animation(clip):school_animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		_school_play("Idle")

func _school_play(clip:String) -> void:
	if is_instance_valid(school_animation) and school_clip!=clip and school_animation.has_animation(clip):
		school_animation.play(clip,.18)
		school_clip=clip

func begin_talk(target:Vector3) -> void:
	talking=true
	talk_target=target
	talk_phase=0
	$Hint.hide()
	$NameLabel.hide()
	_refresh_marker()

func end_talk() -> void:
	talking=false
	$NameLabel.show()
	_refresh_marker()

func gesture() -> void:
	talk_phase=0

func _physics_process(delta:float) -> void:
	velocity.x=0
	velocity.z=0
	if not is_on_floor():velocity.y-=9.8*delta
	elif velocity.y<0:velocity.y=0
	if talking:
		var toward:=talk_target-global_position
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-toward.x,-toward.z),1.0-exp(-9.0*delta))
	elif wait_time>0:wait_time-=delta
	elif not waypoints.is_empty():
		var direction:Vector3=waypoints[index]-position
		direction.y=0
		if direction.length()<.17:
			index=(index+1)%waypoints.size()
			wait_time=.55
		else:
			var step:=direction.normalized()
			velocity.x=step.x*speed
			velocity.z=step.z*speed
			visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-step.x,-step.z),1.0-exp(-9.0*delta))
	move_and_slide()
	phase+=delta*7.5
	var moving:=Vector2(get_real_velocity().x,get_real_velocity().z).length()>.15
	if is_instance_valid(school_animation):
		_school_play("Talk" if talking else ("Walk" if moving else "Idle"))
		if moving:school_animation.speed_scale=.83
		else:school_animation.speed_scale=1.0
	var swing:=sin(phase) if moving else 0.0
	var mix:=1-exp(-12*delta)
	if talking:talk_phase+=delta
	var wave:=sin(talk_phase*3.2)
	var gesture_amount:float=clampf(1.0-talk_phase/3.5,0.0,1.0) if talking else 0
	for i in range(2):
		var sign_value:float=1 if i==0 else -1
		var arm_target:float=-sign_value*swing*.50
		if talking and i==1:arm_target=(-.65-.30*wave)*gesture_amount
		arms[i].rotation.x=lerpf(arms[i].rotation.x,arm_target,mix)
		arms[i].rotation.z=lerpf(arms[i].rotation.z,.12*wave*gesture_amount if talking and i==1 else 0,mix)
		legs[i].rotation.x=lerpf(legs[i].rotation.x,sign_value*swing*.48,mix)
	visual.position.y=lerpf(visual.position.y,absf(swing)*.035 if moving else .004*sin(phase*.4),mix)
	head_pivot.rotation.x=lerpf(head_pivot.rotation.x,.07*wave if talking else 0,mix)
	mouth.scale.y=lerpf(mouth.scale.y,1+.8*absf(sin(talk_phase*12))*gesture_amount if talking else 1,mix)

func set_hint(active:bool) -> void:
	$Hint.visible=active and not talking

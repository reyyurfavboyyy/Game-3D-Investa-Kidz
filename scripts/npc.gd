extends CharacterBody3D
const Motion=preload("res://scripts/character_motion.gd")
const NPCHeading=preload("res://scripts/npc_heading.gd")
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
var adult_avatar:RefCounted
var school_avatar:Node3D
var school_animation:AnimationPlayer
var school_clip:String=""
# Hanya warga kota memakai state jadwal ini: 0 patroli, 1 pulang, 2 di rumah.
var city_life:Node
var city_home_state:=0
var quest_accessible:=true
var city_day_anchor:=Vector3.ZERO
var city_route:=PackedVector3Array()
var city_route_index:=0
var city_door:=Vector3.ZERO
var city_blocked:=0.0
var city_saved_layer:=4
var city_saved_mask:=15

func _ready() -> void:
	add_to_group("npc_citizens")
	phase=TAU*float(posmod(get_instance_id()*619,997))/997.0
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

func configure_city_avatar() -> void:
	var female_names:Array=["Bu Rani","Dina","Bu Sari","Kak Maya","Bu Intan","Kak Lestari","Kak Wulan","Bu Nining","Kak Rini","Kak Sinta","Bu Tia","Kak Rere"]
	if citizen_name in ["Dina","Raka"]:
		use_school_avatar(.94,0,citizen_name=="Dina")
		# Saat ditemui di kota, kedua sahabat belajar sudah memakai pakaian santai.
		preload("res://scripts/school_characters.gd").set_student_outfit(school_avatar,"casual")
	elif citizen_name in female_names:
		preload("res://scripts/school_characters.gd").teacher(self,shirt_color,absi(citizen_name.hash())%7)
		visual.set_meta("city_gender","female")
	else:
		visual.set_meta("city_gender","male")
		preload("res://scripts/school_characters.gd").adult(self,false,shirt_color)

func position_labels(height:float) -> void:
	visual.set_meta("actor_height",height)
	$NameLabel.position.y=height+(.45 if is_in_group("npc_citizens") else .24)
	$Hint.position.y=height+.77
	$Hint.font_size=32
	$Dialogue.position.y=height+.80
	marker.position.y=height+.91
	if name=="School_teacher":$NameLabel.visibility_range_end=6.5
	$NameLabel.font_size=29
	marker.font_size=42
	marker.pixel_size=.009
	for text_node:Label3D in [$NameLabel,$Hint,$Dialogue,marker]:
		text_node.outline_size=9
		text_node.outline_modulate=Color("#111e2e")


func _refresh_marker() -> void:
	if marker==null:return
	marker.visible=(quest_index>=0 or side_index>=0) and not talking and city_home_state==0 and quest_accessible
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
	city_day_anchor=global_position
	velocity=Vector3.ZERO
	index=0
	wait_time=0
	var parent_node:=get_parent() as Node3D
	waypoints=PackedVector3Array([parent_node.to_local(Vector3(point.x,0,point.y-patrol)),parent_node.to_local(Vector3(point.x,0,point.y+patrol))])
func begin_city_return(route:PackedVector3Array,door:Vector3) -> void:
	if city_home_state==2:return
	if city_home_state==0:
		city_saved_layer=collision_layer
		city_saved_mask=collision_mask
	city_home_state=1
	if is_instance_valid(city_life):city_life.suppress(self)
	city_door=door
	city_route=route
	city_route_index=0
	city_blocked=0
	talking=false
	$Hint.hide()
	_refresh_marker()

func enter_city_home() -> void:
	city_home_state=2
	velocity=Vector3.ZERO
	$Hint.hide()
	_refresh_marker()
	hide()
	# NPC di dalam rumah tidak menjadi collider tak terlihat atau memakai CPU.
	collision_layer=0
	collision_mask=0
	set_physics_process(false)
	if is_instance_valid(school_animation): school_animation.stop()

func reset_city_schedule() -> void:
	if city_home_state==0:return
	city_home_state=0
	city_route.clear()
	city_route_index=0
	city_blocked=0
	global_position=city_day_anchor
	collision_layer=city_saved_layer
	collision_mask=city_saved_mask
	velocity=Vector3.ZERO
	index=0
	wait_time=0
	talking=false
	show()
	$NameLabel.show()
	$Hint.hide()
	school_clip=""
	_school_play("Idle")
	set_physics_process(true)
	_refresh_marker()

func _walk_home(delta:float) -> void:
	# Langkah nyata lewat CharacterBody3D; cukup dekat pintu untuk masuk ke rumah.
	while city_route_index<city_route.size():
		var goal:=city_route[city_route_index]
		var toward:=goal-global_position
		toward.y=0
		if toward.length()>.22:
			var step:=toward.normalized()
			var v:=minf(2.45,toward.length()/maxf(delta,.001))
			if not NPCHeading.turn_for_step(visual,step,delta,true):return
			velocity.x=step.x*v
			velocity.z=step.z*v
			return
		city_route_index+=1
	if not city_route.is_empty():enter_city_home()
	else:city_blocked+=delta

func complete_quest() -> void:
	quest_completed=true
	_refresh_marker()

func use_school_avatar(_height_scale:float=.93,variant:int=0,girl:bool=false) -> void:
	# Model siswa terpisah dari model utama; collider dan logika dialog tetap.
	var packed:=load("res://assets/models/InvestaStudent-Rigged.glb") as PackedScene
	if not packed:return
	for old in visual.find_children("*","MeshInstance3D",true,false):old.hide()
	visual.scale=Vector3.ONE
	school_avatar=packed.instantiate()
	school_avatar.name="SchoolAvatar"
	visual.add_child(school_avatar)
	const Characters=preload("res://scripts/school_characters.gd")
	# Profil ikut nama, bukan urutan spawn atau giliran tugas hari itu.
	Characters.student(school_avatar,Characters.NAMED_PUPILS.get(citizen_name,variant),girl)
	position_labels(Characters.fit_student(school_avatar))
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
	if is_instance_valid(city_life):city_life.suppress(self)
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
	if city_home_state==1:
		_walk_home(delta)
		if city_home_state==2:return
	elif talking:
		var toward:=talk_target-global_position
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-toward.x,-toward.z),1.0-exp(-9.0*delta))
	elif is_instance_valid(city_life):city_life.advance(self,delta)
	elif wait_time>0:wait_time-=delta
	elif not waypoints.is_empty():
		var direction:Vector3=waypoints[index]-position
		direction.y=0
		if direction.length()<.17:
			index=(index+1)%waypoints.size()
			wait_time=.55
		else:
			var step:=direction.normalized()
			if NPCHeading.turn_for_step(visual,step,delta):
				velocity.x=step.x*speed
				velocity.z=step.z*speed
	var before:=global_position
	var wanted_moving:=Vector2(velocity.x,velocity.z).length()>.15
	move_and_slide()
	var actual_step:=global_position-before
	if not talking and Vector2(actual_step.x,actual_step.z).length()>delta*.15:
		NPCHeading.follow_displacement(visual,actual_step)
	if city_home_state==1 and city_route_index<city_route.size():
		var goal:=city_route[city_route_index]
		var b:=Vector2(before.x-goal.x,before.z-goal.z).length()
		var a:=Vector2(global_position.x-goal.x,global_position.z-goal.z).length()
		if b-a<delta*.16 and wanted_moving:city_blocked+=delta
		else:city_blocked=maxf(0,city_blocked-delta*2)
	phase+=delta*(clampf(actual_step.length()/maxf(delta,.001)*4.2,3.8,10.0) if actual_step.length()>.001 else 7.5)
	var actual_speed:=Vector2(get_real_velocity().x,get_real_velocity().z).length()
	var moving:=actual_speed>.15
	if is_instance_valid(school_animation):
		var idle_clip:String=city_life.avatar_clip(self) if is_instance_valid(city_life) and city_home_state==0 else "Idle"
		_school_play("Talk" if talking else ("Walk" if moving else idle_clip))
		school_animation.speed_scale=Motion.pace(actual_speed,false,school_avatar.scale.y) if school_clip=="Walk" else 1.0
		# Model siswa sudah bergerak lewat skeleton; jangan gandakan pantulan pivot lama.
		if is_instance_valid(city_life):city_life.decorate(self,delta,moving)
		return
	var swing:=sin(phase) if moving else 0.0
	var mix:=1-exp(-12*delta)
	if talking:talk_phase+=delta
	var wave:=sin(talk_phase*3.2)
	var gesture_amount:float=clampf(1.0-talk_phase/3.5,0.0,1.0) if talking else 0.0
	var activity_pose:bool=is_instance_valid(city_life) and city_life.pose_active(self,moving)
	for i in range(2):
		var sign_value:float=1 if i==0 else -1
		var arm_target:float=-sign_value*swing*.44+.05+.03*sin(phase*.21+i)
		if talking and i==1:arm_target=(.65+.30*wave)*gesture_amount
		if not activity_pose:
			arms[i].rotation.x=lerpf(arms[i].rotation.x,arm_target,mix)
			arms[i].rotation.z=lerpf(arms[i].rotation.z,.12*wave*gesture_amount if talking and i==1 else 0.0,mix)
		legs[i].rotation.x=lerpf(legs[i].rotation.x,sign_value*swing*.48,mix)
	if adult_avatar:adult_avatar.update(self)
	else:visual.position.y=lerpf(visual.position.y,absf(swing)*.035 if moving else .004*sin(phase*.4),mix)
	if not activity_pose:
		head_pivot.rotation.x=lerpf(head_pivot.rotation.x,.07*wave if talking else 0.0,mix)
		head_pivot.rotation.y=lerpf(head_pivot.rotation.y,0,mix)
	mouth.scale.y=lerpf(mouth.scale.y,1+.8*absf(sin(talk_phase*12))*gesture_amount if talking else 1.0,mix)
	if is_instance_valid(city_life):city_life.decorate(self,delta,moving)

func set_hint(active:bool) -> void:
	$Hint.visible=active and not talking and city_home_state==0 and quest_accessible
	if visual.has_meta("actor_height"):
		marker.position.y=float(visual.get_meta("actor_height"))+(1.20 if $Hint.visible else .91)

func set_quest_accessible(available:bool) -> void:
	quest_accessible=available
	_refresh_marker()
	if not available:$Hint.hide()

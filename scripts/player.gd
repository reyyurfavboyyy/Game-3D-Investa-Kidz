extends CharacterBody3D
const Motion=preload("res://scripts/character_motion.gd")
signal audio_event(event:String,strength:float)
## Lompatan natural: persiapan, impuls fisik, fase udara, redam saat mendarat.
@export var speed:float=3.9
@export var run_speed:float=7.2
@export var jump_velocity:float=2.65
@export var moving_jump_velocity:float=2.95
@export var turn_speed:float=13.0
@onready var visual:Node3D=$Visual
@onready var rig:Node3D=$CameraRig
@onready var model_pivot:Node3D=$Visual/ModelPivot
var animation:AnimationPlayer
var controls_enabled:=false
var interaction_available:=false
var gravity:float=ProjectSettings.get_setting("physics/3d/default_gravity")
var current_clip:=""
var speaking:=false
var talk_target:=Vector3.ZERO
var land_timer:=0.0
var talk_timer:=0.0
var prep_timer:=0.0
var prep_duration:=0.0
var land_duration:=0.0
var move_jump:=false
var jumped:=false
var jump_buffer:=0.0
var launch_speed_y:=2.65
var prep_velocity:=Vector2.ZERO
var camera_world_height:=1.5
var step_distance:float=0.0
var was_stepping:=false

func _ready() -> void:
	$CameraRig/SpringArm3D.add_excluded_object(get_rid())
	camera_world_height=global_position.y+1.5
	var animations:=model_pivot.find_children("*","AnimationPlayer",true,false)
	if not animations.is_empty():
		animation=animations[0]
		var skeletons:=model_pivot.find_children("*","Skeleton3D",true,false)
		if not skeletons.is_empty():Motion.install(animation,skeletons[0],"",true)
		for clip in ["Idle","Walk","Run","Talk"]:
			if animation.has_animation(clip):animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		for clip in ["JumpPrep","JumpPrepRun","Jump","JumpRun","Fall","FallRun","Land","LandRun"]:
			if animation.has_animation(clip):animation.get_animation(clip).loop_mode=Animation.LOOP_NONE
		_play("Idle")

func _play(clip:String,blend:float=.16) -> void:
	if is_instance_valid(animation) and animation.has_animation(clip) and current_clip!=clip:
		# Pertahankan fase kaki ketika Shift ditekan atau dilepas.
		var change_pace:=current_clip in ["Walk","Run"] and clip in ["Walk","Run"] and animation.is_playing() and animation.current_animation_length>0
		var phase:=animation.current_animation_position/animation.current_animation_length if change_pace else 0.0
		animation.play(clip,blend)
		if change_pace:animation.seek(phase*animation.get_animation(clip).length,false)
		current_clip=clip

func _fit_clip(seconds:float) -> void:
	if is_instance_valid(animation) and animation.has_animation(current_clip):
		animation.speed_scale=animation.get_animation(current_clip).length/maxf(.05,seconds)

func _start_prep() -> void:
	var horizontal:=Vector2(velocity.x,velocity.z)
	move_jump=horizontal.length()>1.25
	prep_duration=.11 if move_jump else .15
	prep_timer=prep_duration
	launch_speed_y=moving_jump_velocity if move_jump else jump_velocity
	prep_velocity=horizontal.limit_length(5.2) if move_jump else Vector2.ZERO
	jump_buffer=0
	land_timer=0
	_play("JumpPrepRun" if move_jump else "JumpPrep",.045)

func begin_conversation(target:Vector3) -> void:
	speaking=true
	talk_target=target
	talk_timer=1.7
	land_timer=0
	prep_timer=0
	jump_buffer=0

func end_conversation() -> void:
	speaking=false
	_play("Idle",.20)

func reset_motion_state() -> void:
	prep_timer=0;land_timer=0;jump_buffer=0
	step_distance=0;was_stepping=false
	move_jump=false;jumped=false;speaking=false
	velocity=Vector3.ZERO
	camera_world_height=global_position.y+1.5
	rig.position.y=1.5
	_play("Idle",.05)

func _physics_process(delta:float) -> void:
	var was_floor:=is_on_floor()
	if was_floor:
		if velocity.y<=0:velocity.y=-.4
	else:velocity.y-=gravity*delta
	var axis:=Vector2.ZERO
	if controls_enabled:axis=Input.get_vector("move_left","move_right","move_forward","move_back")
	var sprint:=controls_enabled and Input.is_action_pressed("sprint")
	var travel_speed:=run_speed if sprint else speed
	var direction:Vector3=(rig.global_transform.basis*Vector3(axis.x,0,axis.y)).normalized()
	var desired:=direction*travel_speed*axis.length()

	jump_buffer=maxf(0,jump_buffer-delta)
	if controls_enabled and Input.is_action_just_pressed("jump"):jump_buffer=.12
	if not controls_enabled:jump_buffer=0
	if controls_enabled and was_floor and not speaking and prep_timer<=0 and land_timer<=0 and jump_buffer>0:
		_start_prep()
	var launching:=false
	if prep_timer>0:
		if not controls_enabled or not was_floor:
			prep_timer=0
			jump_buffer=0
		else:
			prep_timer=maxf(0,prep_timer-delta)
			velocity.x=move_toward(velocity.x,prep_velocity.x,35.0*delta)
			velocity.z=move_toward(velocity.z,prep_velocity.y,35.0*delta)
			if prep_timer<=0:
				launching=true
				jumped=true
				velocity.y=launch_speed_y
				# Bawa momentum yang sudah ada; bukan lonjakan kecepatan buatan.
				velocity.x=prep_velocity.x
				velocity.z=prep_velocity.y
				_play("JumpRun" if move_jump else "Jump",.04)
				audio_event.emit("jump",1.0 if move_jump else 0.0)
	elif not was_floor:
		# Di udara momentum tidak berhenti saat W dilepas; arah hanya bisa dikoreksi sedikit.
		if axis.length()>.01 and controls_enabled:
			var cap:=5.2 if move_jump else 2.1
			var air_desired:=direction*minf(travel_speed,cap)*axis.length()
			velocity.x=move_toward(velocity.x,air_desired.x,2.4*delta)
			velocity.z=move_toward(velocity.z,air_desired.z,2.4*delta)
		else:
			velocity.x=move_toward(velocity.x,0,.30*delta)
			velocity.z=move_toward(velocity.z,0,.30*delta)
	else:
		var rate:=23.0 if axis.length()>.01 else 32.0
		if not controls_enabled:rate=90.0
		if land_timer>0:
			var recover:=1.0-land_timer/maxf(land_duration,.05)
			desired*=lerpf(.62,1.0,clampf(recover,0,1))
			rate=16
		velocity.x=move_toward(velocity.x,desired.x,rate*delta)
		velocity.z=move_toward(velocity.z,desired.z,rate*delta)
	if speaking:
		var toward:=talk_target-global_position
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-toward.x,-toward.z),1-exp(-8.0*delta))
	elif not was_floor or launching:
		var air_direction:=Vector2(velocity.x,velocity.z)
		if air_direction.length()>.25:
			visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-air_direction.x,-air_direction.y),1-exp(-3.5*delta))
	elif direction.length_squared()>.001 and prep_timer<=0:
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-direction.x,-direction.z),1-exp(-turn_speed*delta))
	move_and_slide()
	var real_speed:=Vector2(get_real_velocity().x,get_real_velocity().z).length()
	if is_instance_valid(animation):animation.speed_scale=1
	if speaking:
		talk_timer=maxf(0,talk_timer-delta)
		_play("Talk" if talk_timer>0 else "Idle",.20)
	elif prep_timer>0:
		_play("JumpPrepRun" if move_jump else "JumpPrep",.04)
		_fit_clip(prep_duration)
	elif not is_on_floor():
		if was_floor and not launching:
			# Jatuh dari tepi permukaan mendapat pose jatuh, tanpa impuls lompat.
			jumped=false
			move_jump=real_speed>1.25
			launch_speed_y=moving_jump_velocity if move_jump else jump_velocity
		if velocity.y>.12 and jumped:
			_play("JumpRun" if move_jump else "Jump",.045)
			_fit_clip(launch_speed_y/maxf(gravity,.1))
		else:
			_play("FallRun" if move_jump else "Fall",.045)
			_fit_clip(launch_speed_y/maxf(gravity,.1))
	elif not was_floor and current_clip in ["Jump","JumpRun","Fall","FallRun"]:
		land_duration=.21 if move_jump else .24
		land_timer=land_duration
		jumped=false
		_play("LandRun" if move_jump else "Land",.045)
		audio_event.emit("land",1.0 if move_jump else 0.0)
		_fit_clip(land_duration)
	elif land_timer>0:
		land_timer=maxf(0,land_timer-delta)
		_fit_clip(land_duration)
	elif real_speed>.22:
		_play("Run" if sprint else "Walk",.19)
		if animation:animation.speed_scale=Motion.player_pace(real_speed,sprint,speed,run_speed)
	else:_play("Idle",.20)

	# Langkah dihitung dari jarak aktual saat kaki berpijak, bukan tombol input.
	# Saat terbentur dinding, di udara, atau membuka dialog, suara langkah berhenti.
	var walking:bool=controls_enabled and is_on_floor() and current_clip in ["Walk","Run"] and real_speed>.35
	if walking:
		var stride:float=1.52 if current_clip=="Run" else 1.08
		if not was_stepping:step_distance=stride*.65
		step_distance+=real_speed*delta
		if step_distance>=stride:
			step_distance=fmod(step_distance,stride)
			audio_event.emit("step",clampf((real_speed-speed)/(run_speed-speed),0,1))
	else:step_distance=0
	was_stepping=walking

	# Kamera meredam naik/turun tubuh tanpa mengubah collision atau lintasan.
	var target_camera_y:=global_position.y+1.5
	if absf(camera_world_height-target_camera_y)>1.5:camera_world_height=target_camera_y
	else:camera_world_height=lerpf(camera_world_height,target_camera_y,1-exp(-10.0*delta))
	rig.position.y=clampf(camera_world_height-global_position.y,1.24,1.76)
	if position.y<-8:
		position=Vector3(0,.1,0)
		reset_motion_state()

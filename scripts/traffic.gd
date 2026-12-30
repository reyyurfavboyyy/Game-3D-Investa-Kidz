extends CharacterBody3D
## Kendaraan memakai lintasan lajur kiri, berhenti sebelum garis, dan memberi prioritas pejalan kaki.
@export var route:PackedVector3Array=PackedVector3Array()
@export var speed:float=4
@export var paint:Color=Color(.9,.35,.22)
const LIMIT_CITY:=20.0/3.6
const LIMIT_CROSSING:=10.0/3.6
const ACCEL:=3.0
const BRAKE:=7.0
var target_index:=1
var current_speed:float=0
var wait_stop:float=0
var approach_key:=Vector2(INF,INF)
var held_key:=Vector2(INF,INF)
var entered:=false
var stop_reason:="JALAN"
var controller
var tail:StandardMaterial3D
var headlights:StandardMaterial3D
var headlights_on:=false
var day_clock:Node

func _ready() -> void:
	add_to_group("traffic_vehicles")
	var material:=StandardMaterial3D.new()
	material.albedo_color=paint
	$Body.material_override=material
	$Hood.material_override=material
	tail=StandardMaterial3D.new()
	tail.albedo_color=Color(.65,.055,.06)
	tail.emission_enabled=true
	tail.emission=Color(.95,.06,.07)
	tail.emission_energy_multiplier=.15
	$TailL.material_override=tail
	$TailR.material_override=tail
	# Lampu depan hanya material emission, tidak membuat Light3D tambahan.
	headlights=StandardMaterial3D.new()
	headlights.albedo_color=Color(1,.94,.56)
	headlights.roughness=.85
	headlights.emission=Color(1,.93,.68)
	headlights.emission_enabled=false
	$LightL.material_override=headlights
	$LightR.material_override=headlights
	if route.size()>=2:
		position=route[0]
		var step:Vector3=(route[1]-route[0]).normalized()
		rotation.y=atan2(-step.x,-step.z)
		# Mobil distrik sebelumnya muncul tepat di tengah simpang. Mulai di ruas lurus.
		var gp:=global_position
		var near_x:=false
		var near_z:=false
		for axis in [-118.0,-84.0,-42.0,0.0,42.0,84.0,118.0]:
			if absf(gp.x-axis)<2.1:near_x=true
			if absf(gp.z-axis)<2.1:near_z=true
		if near_x and near_z:
			position+=step*minf(11.0,route[0].distance_to(route[1])*.25)

func _release_if_clear() -> void:
	if not is_finite(held_key.x) or controller==null:return
	var r:Rect2=controller.junction_rect(held_key)
	var p:=Vector2(global_position.x,global_position.z)
	if r.grow(.20).has_point(p):entered=true
	if entered and not r.grow(1.75).has_point(p):
		controller.release(held_key,self)
		held_key=Vector2(INF,INF)
		entered=false

func _update_headlights() -> void:
	if not is_instance_valid(day_clock):
		var game:=get_tree().current_scene
		if game!=null:day_clock=game.get_node_or_null("DayCycle")
	if not is_instance_valid(day_clock):return
	var night:bool=day_clock.active and day_clock.phase_name()=="MALAM"
	if night==headlights_on:return
	headlights_on=night
	headlights.emission_enabled=night
	headlights.emission_energy_multiplier=1.8 if night else 0.0

func _physics_process(delta:float) -> void:
	_update_headlights()
	if route.size()<2:return
	if controller==null:controller=get_tree().get_first_node_in_group("traffic_control")
	_release_if_clear()
	var direction:=route[target_index]-position
	direction.y=0
	if direction.length()<.18:
		target_index=(target_index+1)%route.size()
		direction=route[target_index]-position
		direction.y=0
	if direction.length()<.01:return
	var step:=direction.normalized()
	var target_yaw:=atan2(-step.x,-step.z)
	var turn:=lerp_angle(rotation.y,target_yaw,1.0-exp(-8.0*delta))
	var probe:=global_transform
	probe.basis=Basis(Vector3.UP,turn)
	if not test_move(probe,Vector3.ZERO):rotation.y=turn
	var desired:=minf(speed,LIMIT_CITY)
	var motion_cap:float=INF
	stop_reason="JALAN"
	if controller!=null:
		if is_finite(held_key.x):
			desired=minf(desired,LIMIT_CROSSING)
		else:
			var approach:Dictionary=controller.approach_for(global_position,step)
			if not approach.is_empty():
				var info:Dictionary=approach["junction"]
				var key:Vector2=info["center"]
				var distance:float=approach["distance"]
				if key!=approach_key:
					wait_stop=0
					approach_key=key
				if distance<10:desired=minf(desired,LIMIT_CROSSING)
				var permitted:=false
				var reason:="STOP"
				if info["kind"]=="stop":
					if distance<=.22 and current_speed<=.09:wait_stop+=delta
					permitted=wait_stop>=1.0
				else:
					var color:String=controller.color_for(info,approach["horizontal"])
					permitted=color=="green"
					reason="MERAH" if color=="red" else ("KUNING" if color=="yellow" else "SIMPANG")
				var person:bool=controller.pedestrian_at(approach["crossing"])
				if person:reason="ZEBRA"
				elif permitted and not controller.can_enter(key,self):reason="ANTRI"
				# Reservasi hanya satu kendaraan di kotak simpang, termasuk saat belok.
				if permitted and not person and distance<=.22 and controller.enter(key,self):
					held_key=key
					entered=false
					wait_stop=0
				else:
					motion_cap=minf(motion_cap,distance)
					desired=minf(desired,sqrt(2.0*BRAKE*distance))
					if distance<10 and (not permitted or person or not controller.can_enter(key,self)):stop_reason=reason
			else:
				wait_stop=0
				approach_key=Vector2(INF,INF)
		# Zebra di pintu masuk dan keluar simpang tetap mempunyai hak pejalan kaki.
		var zebra:float=controller.zebra_distance(global_position,step)
		if is_finite(zebra):
			motion_cap=minf(motion_cap,zebra)
			desired=minf(desired,sqrt(2.0*BRAKE*zebra))
			stop_reason="ZEBRA"
	# Jarak aman di depan mobil; sweep fisika terakhir mencegah tembus objek.
	var lookahead:=maxf(1.8,current_speed*.65+current_speed*current_speed/(2*BRAKE))
	var collision:=KinematicCollision3D.new()
	if test_move(global_transform,step*lookahead,collision):
		var safe:=maxf(0,collision.get_travel().length()-.65)
		motion_cap=minf(motion_cap,safe)
		desired=minf(desired,sqrt(2.0*BRAKE*safe))
		stop_reason="PEJALAN" if collision.get_collider() is CharacterBody3D and collision.get_collider().collision_layer in [2,4] else "JARAK"
	var old_speed:=current_speed
	current_speed=move_toward(current_speed,desired,(ACCEL if desired>current_speed else BRAKE)*delta)
	var move_distance:=minf(direction.length(),minf(current_speed*delta,motion_cap))
	if move_distance<=.0001 and motion_cap<=.001:current_speed=0
	if move_distance>0:
		var hit:=move_and_collide(step*move_distance)
		if hit:
			current_speed=0
			stop_reason="JARAK"
	if tail:tail.emission_energy_multiplier=1.7 if current_speed<old_speed-.02 or (current_speed<.1 and stop_reason!="JALAN") else .15

func _exit_tree() -> void:
	if is_instance_valid(controller) and is_finite(held_key.x):controller.release(held_key,self)

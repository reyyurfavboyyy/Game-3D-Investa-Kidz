extends Camera3D
## Kamera percakapan dua karakter; transisi halus dan pilih sudut bebas dinding.
var transition:Tween

func _clear_ray(from:Vector3,to:Vector3) -> bool:
	var query:=PhysicsRayQueryParameters3D.create(from,to,1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func begin(player:CharacterBody3D,npc:CharacterBody3D) -> void:
	var old:Camera3D=player.get_node("CameraRig/SpringArm3D/Camera3D")
	global_transform=old.global_transform
	fov=old.fov
	make_current()
	var a:=player.global_position
	var b:=npc.global_position
	var midpoint:=(a+b)/2
	var axis:=b-a
	axis.y=0
	axis=axis.normalized()
	if axis.length()<.01:axis=Vector3.FORWARD
	var side:=Vector3(-axis.z,0,axis.x)
	var eyes:=midpoint+Vector3(0,1.15,0)
	var aim:=midpoint+Vector3(0,.64,0)
	var best_pos:=old.global_position
	var best_score:float=-INF
	for sign_value in [-1.0,1.0]:
		for dist in [4.0,3.4,2.8]:
			var candidate:Vector3=midpoint+side*float(sign_value)*float(dist)-axis*1.0+Vector3(0,1.8,0)
			if not _clear_ray(eyes,candidate):continue
			if not _clear_ray(a+Vector3(0,1.25,0),candidate):continue
			if not _clear_ray(b+Vector3(0,1.30,0),candidate):continue
			var score:float=dist*2.0-candidate.distance_to(old.global_position)*.12
			if score>best_score:
				best_score=score
				best_pos=candidate
	var target:=Transform3D(Basis.IDENTITY,best_pos).looking_at(aim,Vector3.UP)
	if transition and transition.is_running():transition.kill()
	transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	transition.tween_property(self,"global_transform",target,.42)
	transition.tween_property(self,"fov",49.0,.42)

func end(player:CharacterBody3D) -> void:
	var old:Camera3D=player.get_node("CameraRig/SpringArm3D/Camera3D")
	if transition and transition.is_running():transition.kill()
	transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	transition.tween_property(self,"global_transform",old.global_transform,.33)
	transition.tween_property(self,"fov",old.fov,.33)
	await transition.finished
	old.make_current()

extends RefCounted
## Semua avatar menghadap -Z. Putar dahulu sebelum langkah berikutnya.
## Arah dalam koordinat parent Visual; untuk rute dunia gunakan world_space.
static func target_yaw(visual:Node3D, direction:Vector3, world_space:bool=false) -> float:
	var local:=direction
	if world_space:
		local=(visual.get_parent() as Node3D).global_basis.inverse()*direction
	return atan2(-local.x,-local.z)

static func turn_for_step(visual:Node3D,direction:Vector3,delta:float,world_space:bool=false) -> bool:
	if Vector2(direction.x,direction.z).length_squared()<0.000001:return false
	var yaw:=target_yaw(visual,direction,world_space)
	# Putar dengan kecepatan terbatas; jangan geser badan saat belum menghadap tujuan.
	visual.rotation.y=rotate_toward(visual.rotation.y,yaw,12.0*delta)
	if absf(angle_difference(visual.rotation.y,yaw))>0.12:return false
	visual.rotation.y=yaw
	return true

static func follow_displacement(visual:Node3D,direction:Vector3) -> void:
	# move_and_slide kadang membelokkan arah langkah karena collider.
	# Sinkronkan badan dengan perpindahan nyata, bukan arah rute yang tertahan.
	if Vector2(direction.x,direction.z).length_squared()>0.000001:
		var yaw:=target_yaw(visual,direction,true)
		visual.rotation.y=yaw

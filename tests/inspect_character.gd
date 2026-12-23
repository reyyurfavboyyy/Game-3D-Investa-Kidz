extends SceneTree
func _initialize() -> void:
	call_deferred("_inspect")
func _inspect() -> void:
	var model = load("res://assets/models/Model-Character-Investa-Kidz.fbx")
	if model == null:
		push_error("FBX gagal dimuat")
		quit(1)
		return
	var instance = model.instantiate()
	root.add_child(instance)
	var bounds: AABB
	var started := false
	for mesh in instance.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		print("MESH ", mesh.name, " ", b, " surfaces ", mesh.mesh.get_surface_count())
		for i in range(mesh.mesh.get_surface_count()):
			var m = mesh.get_active_material(i)
			print("MAT ", i, " ", m, " ", m.albedo_color if m is StandardMaterial3D else "")
		if not started:
			bounds = b
			started = true
		else:
			bounds = bounds.merge(b)
	print("BOUNDS ", bounds, " END ", bounds.end)
	for anim in instance.find_children("*", "AnimationPlayer", true, false):
		print("ANIMS ", anim.get_animation_list())
	for skel in instance.find_children("*", "Skeleton3D", true, false):
		print("SKELETON ", skel.name, " bones ", skel.get_bone_count())
	instance.queue_free()
	quit(0)

extends SceneTree
## Uji rig dan titik telapak mesh sebenarnya, bukan sekadar tinggi collider.
const Students=preload("res://scripts/school_characters.gd")
const Motion=preload("res://scripts/character_motion.gd")
var errors:=0
var checks:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,label:String) -> void:
	checks+=1
	if ok:print("PASS: ",label)
	else:
		errors+=1
		push_error("FAIL: "+label)

func _shoe_vertices(part:MeshInstance3D) -> Array:
	var shoes:Array=[PackedVector3Array(),PackedVector3Array()]
	for surface in part.mesh.get_surface_count():
		var data:=part.mesh.surface_get_arrays(surface)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		for i in points.size():
			if points[i].y>.016:continue
			var slot:int=data[Mesh.ARRAY_BONES][4*i]
			var foot:=part.skin.get_bind_name(slot)
			if foot=="Foot_L":shoes[0].append(points[i])
			if foot=="Foot_R":shoes[1].append(points[i])
	return shoes

func _sample(anim:AnimationPlayer,part:MeshInstance3D,clip:String,plane:float) -> void:
	var sk:=part.get_node(part.skeleton) as Skeleton3D
	var motion:=anim.get_node("CharacterMotion")
	var shoes:=_shoe_vertices(part)
	var lo:=INF
	var hi:=-INF
	var min_arm:=INF
	var max_arm:=-INF
	var min_rise:=INF
	var max_rise:=-INF
	var idx:=sk.find_bone("Hand_L")
	anim.play(clip,0.0)
	anim.speed_scale=0
	for i in range(48):
		anim.seek(anim.current_animation_length*i/48.0,true)
		motion._process(1.0/60.0)
		var low:=INF
		for side in 2:
			var foot:=sk.find_bone("Foot_L" if side==0 else "Foot_R")
			var skin:=sk.global_transform*sk.get_bone_global_pose(foot)*sk.get_bone_global_rest(foot).affine_inverse()
			for vertex:Vector3 in shoes[side]:low=minf(low,(skin*vertex).y)
		lo=minf(lo,low-plane)
		hi=maxf(hi,low-plane)
		var hand:=sk.get_bone_global_pose(idx).origin
		var hip:=sk.get_bone_global_pose(sk.find_bone("Hip")).origin
		min_arm=minf(min_arm,hand.z)
		max_arm=maxf(max_arm,hand.z)
		min_rise=minf(min_rise,sk.to_global(hip).y)
		max_rise=maxf(max_rise,sk.to_global(hip).y)
	check(not shoes[0].is_empty() and not shoes[1].is_empty() and lo>-.004 and hi<.004,"%s telapak: %.4f hingga %.4f m"%[clip,lo,hi])
	if clip=="Idle":check(sk.get_bone_global_pose(idx).origin.x<.315,"Lengan tidak membentuk A")
	else:check(max_arm-min_arm>.30 and max_rise-min_rise>.008,"Ayunan dan tumpuan "+clip)

func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.7).timeout
	var main=current_scene
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	await create_timer(.5).timeout
	var hero=main.player
	var models:=[hero.model_pivot.get_node("InvestaKidz")]
	var anims:=[hero.animation]
	var parts:=[main.wardrobe.visual.model_mesh]
	var phases:Dictionary={}
	for npc in main.school.npcs:
		if not is_instance_valid(npc.school_avatar):continue
		phases[npc.school_animation.get_node("CharacterMotion").idle_phase]=true
		if npc.citizen_name in ["Raka","Dina"]:
			models.append(npc.school_avatar)
			anims.append(npc.school_animation)
			parts.append(npc.school_avatar.get_meta("student_mesh_instance"))
			npc.set_physics_process(false)
	check(models.size()==3 and phases.size()>=8,"Pemain, Raka, Dina dan variasi fase siswa")
	hero.set_physics_process(false)
	for i in models.size():
		models[i].global_position=main.school.to_global(Vector3(-5+i,.035,8))
		models[i].global_rotation=Vector3.ZERO
		for outfit in ["uniform_bag","uniform","casual"]:
			if i==0:main.wardrobe.visual.apply(outfit)
			else:Students.set_student_outfit(models[i],outfit)
			for clip in ["Idle","Walk","Run"]:_sample(anims[i],parts[i],clip,.026)
		anims[i].speed_scale=1.0
		anims[i].play("Walk",.14)
	check(Motion.pace(1.0,false)<Motion.pace(2.0,false) and Motion.pace(3.9,true)<Motion.pace(7.2,true),"Tempo mengikuti kecepatan")
	await create_timer(.25).timeout
	paused=true
	var time:float=hero.animation.current_animation_position
	var npc_time:float=anims[1].current_animation_position
	await create_timer(.18,true).timeout
	check(time==hero.animation.current_animation_position and npc_time==anims[1].current_animation_position,"Pause menahan pemain dan siswa")
	paused=false
	await create_timer(.15).timeout
	check(time!=hero.animation.current_animation_position and npc_time!=anims[1].current_animation_position,"Animasi kembali berjalan")
	print("HASIL GERAK: ",checks-errors,"/",checks)
	quit(errors)

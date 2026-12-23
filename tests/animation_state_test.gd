extends SceneTree
## Uji lompat realistis pada CharacterBody3D: fase, tinggi, durasi, momentum, tanpa lompatan ganda.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func wait(sec:float):await create_timer(sec).timeout
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await wait(.6)
	var main=current_scene
	var p=main.player
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	p.global_position=Vector3(0,.05,31)
	p.rig.rotation.y=0
	p.visual.rotation.y=0
	p.reset_motion_state()
	await wait(.5)
	check(p.current_clip=="Idle" and p.is_on_floor(),"idle stabil di tanah")
	var skeleton:Skeleton3D=p.model_pivot.find_children("*","Skeleton3D",true,false)[0]
	var idx:=skeleton.find_bone("Spine")
	var rest:=skeleton.get_bone_pose_rotation(idx)
	await wait(.45)
	check(absf(rest.dot(skeleton.get_bone_pose_rotation(idx)))<.999999,"idle tetap punya breathing")
	var start:Vector3=p.global_position
	var apex:=0.0
	var airborne_frames:=0
	var launches:=0
	var was_air:=false
	var phases:Array[String]=[]
	Input.action_press("jump")
	for frame in range(75):
		await physics_frame
		if frame==2:Input.action_release("jump")
		if frame==20:Input.action_press("jump") # menekan Space lagi saat di udara
		if frame==22:Input.action_release("jump")
		if not phases.has(p.current_clip):phases.append(p.current_clip)
		var air:bool=not p.is_on_floor()
		if air:
			airborne_frames+=1
			if not was_air:launches+=1
		was_air=air
		apex=maxf(apex,p.global_position.y-start.y)
	print("STANDING: ",phases," height ",apex," time ",airborne_frames/60.0," launches ",launches)
	check(phases.has("JumpPrep") and phases.has("Jump") and phases.has("Fall") and phases.has("Land"),"lompat diam: ancang-ancang, dorongan, jatuh, redam")
	check(apex>.25 and apex<.47 and airborne_frames>=26 and airborne_frames<=40,"tinggi lompat diam realistis 25–47 cm; waktu udara singkat")
	check(launches==1 and p.is_on_floor() and p.current_clip=="Idle","Space lagi saat udara tidak membuat double jump")
	check(Vector2(p.global_position.x-start.x,p.global_position.z-start.z).length()<.08,"lompat diam tidak bergeser")
	# Uji lari lalu lompat dengan arah berlawanan ketika di udara.
	p.global_position=Vector3(0,.05,32)
	p.reset_motion_state()
	await wait(.2)
	Input.action_press("move_forward")
	await wait(.32)
	check(p.current_clip=="Walk","gerak berjalan")
	Input.action_press("sprint")
	await wait(.3)
	check(p.current_clip=="Run","lari saat Shift")
	var ground:float=p.global_position.y
	var run_apex:=0.0
	var run_frames:=0
	var run_phases:Array[String]=[]
	var reversed:=false
	var released:=false
	var speed_mid:=0.0
	var camera_low:=1.5
	Input.action_press("jump")
	for frame in range(75):
		await physics_frame
		if frame==2:Input.action_release("jump")
		if not run_phases.has(p.current_clip):run_phases.append(p.current_clip)
		if not p.is_on_floor():
			run_frames+=1
			if not released and run_frames>3:
				Input.action_release("move_forward")
				Input.action_release("sprint")
				Input.action_press("move_back")
				released=true
			if run_frames==11:
				speed_mid=p.velocity.z
				reversed=p.velocity.z>0
			camera_low=minf(camera_low,p.rig.position.y)
		if released and frame==29:Input.action_release("move_back")
		run_apex=maxf(run_apex,p.global_position.y-ground)
	Input.action_release("move_back")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("RUN: ",run_phases," height ",run_apex," air ",run_frames/60.0," speed mid ",speed_mid," camera ",camera_low)
	check(run_phases.has("JumpPrepRun") and run_phases.has("JumpRun") and run_phases.has("FallRun") and run_phases.has("LandRun"),"lompat lari memakai pose khusus")
	check(run_apex>.31 and run_apex<.54 and run_frames>=30 and run_frames<=44,"tinggi lompat lari 31–54 cm tanpa float panjang")
	check(not reversed and speed_mid<-.5,"momentum udara tidak langsung berbalik")
	check(camera_low<1.48 and absf(p.rig.position.y-1.5)<.05,"kamera meredam lompatan lalu kembali normal")
	check(p.is_on_floor() and p.current_clip=="Idle","selesai mendarat kembali idle")
	print("HASIL LOMPAT: ",failures," kegagalan")
	quit(failures)

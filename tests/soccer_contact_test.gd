extends SceneTree
var fail:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS ",msg)
	else:fail+=1;push_error("FAIL "+msg)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8,true).timeout
	var m=current_scene
	print("PROFILE ",OS.get_user_data_dir())
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await create_timer(.3,true).timeout
	var s=m.school
	s.correct.assign([0,1,2,3])
	s.period="recess"
	s._refresh()
	m.daily.set_time(600)
	s.classroom.restore_recess()
	m.player.global_position=s.to_global(Vector3(-1,.05,18))
	m.player.reset_motion_state()
	var life=s.classroom.recess_life
	var passes:=0
	var contacts:=0
	var min_dist:=10.0
	var max_foot_motion:=0.0
	var kick_start_pos:=Vector3.ZERO
	var prev_passes:=0
	var prev_kick:=0
	var frames:=0
	for k in range(1800):
		await physics_frame
		frames+=1
		if life.kick_count>prev_kick:
			prev_kick=life.kick_count
			var a:Dictionary=s.classroom.actors[life.kicking_actor]
			var sk:Skeleton3D=a["visual"].find_children("*","Skeleton3D",true,false)[0]
			kick_start_pos=sk.to_global(sk.get_bone_global_pose(sk.find_bone("Foot_R")).origin)
		if life.kicking_actor>=0 and life.kick_elapsed<.70:
			var a:Dictionary=s.classroom.actors[life.kicking_actor]
			var sk:Skeleton3D=a["visual"].find_children("*","Skeleton3D",true,false)[0]
			var foot:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("Foot_R")).origin)
			max_foot_motion=maxf(max_foot_motion,foot.distance_to(kick_start_pos))
			if life.passes>prev_passes:
				var origin:Vector3=life.campus.to_global(life.ball_from)
				var distance:=foot.distance_to(origin)
				print("CONTACT ",life.passes," foot distance=",distance," foot=",foot," ball=",origin, " clip=",a["anim"].current_animation," t=",a["anim"].current_animation_position)
				min_dist=minf(min_dist,distance)
				if distance<.36 and a["anim"].current_animation=="recess/KickPass":contacts+=1
				prev_passes=life.passes
			if life.kick_elapsed<.3:check_ball_still(life)
		passes=life.passes
	check(passes>=5,"operan tetap aktif "+str(passes))
	check(contacts==passes,"semua operan kontak kaki, "+str(contacts)+"/"+str(passes)+" min="+str(min_dist))
	check(max_foot_motion>.20,"bone kaki bergerak saat tendangan "+str(max_foot_motion))
	check(life.ball.position.y<.26,"bola tidak melayang tinggi")
	print("FAILURES ",fail)
	quit(fail)
func check_ball_still(life):
	if life.phase=="kick" and life.phase_time<.3 and life.ball.position.y>.26:fail+=1


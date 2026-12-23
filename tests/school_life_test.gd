extends SceneTree
## Test kondisi screenshot pengguna: fasad sekolah, lorong dan pintu masuk yang benar.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,true).timeout
func snap(name:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../School-v17-"+name+".png")
	root.get_texture().get_image().save_png(path)
	print("CAPTURE ",name)
func move_to(main:Node,p:Vector3,yaw:float=0.0):
	main.player.global_position=main.school.to_global(p)
	main.player.rig.rotation.y=yaw
	main.player.visual.rotation.y=yaw
	main.player.reset_motion_state()
	await tick(.35)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.7)
	var main=current_scene
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	await tick(.7)
	var s=main.school
	check(s.npcs.size()==12 and s.walking_students.size()==6 and s.seated_students.size()==12,"24 warga sekolah termasuk murid berjalan dan duduk")
	var reading:=0
	for n in s.seated_students:
		var a=n.find_children("*","AnimationPlayer",true,false)
		if not a.is_empty() and a[0].current_animation=="SitRead" and a[0].is_playing():reading+=1
	check(reading==12,"12 murid memainkan klip SitRead")
	var before:Array=[]
	for n in s.walking_students:before.append(n.global_position)
	await tick(1.0)
	var moved:=0
	for i in range(before.size()):
		if (s.walking_students[i].global_position-before[i]).length()>.25:moved+=1
	check(moved>=4,"murid latar benar-benar berjalan di rute")
	check(s.school_audience.playing and s.school_bell.stream!=null,"ambience sekolah dan bel termuat")
	check(main.player.get_node("CameraRig/SpringArm3D").spring_length<3.5,"kamera ruang kelas lebih dekat dan tidak di luar pintu")
	await snap("Kelas")
	# Tampak dari halaman seperti screenshot pengguna.
	await move_to(main,Vector3(0,.05,9),0)
	await snap("Fasad")
	# Cek pintu kelas terbuka, fasad kaca/dinding tidak bisa ditembus.
	await move_to(main,Vector3(-10,.05,-2.0),0)
	Input.action_press("move_forward")
	await tick(1.25)
	Input.action_release("move_forward")
	check(s.to_local(main.player.global_position).z < -5.8,"pintu kelas dapat dilalui")
	await move_to(main,Vector3(-14,.05,-2.1),0)
	Input.action_press("move_forward")
	await tick(1.3)
	Input.action_release("move_forward")
	check(s.to_local(main.player.global_position).z > -4.7,"dinding fasad dan jendela solid")
	await move_to(main,Vector3(9,.05,-2),0)
	Input.action_press("move_forward")
	await tick(1.28)
	Input.action_release("move_forward")
	check(s.to_local(main.player.global_position).z < -5.8,"pintu perpustakaan dapat dilalui")
	await move_to(main,Vector3(9,.05,-9.0),0)
	await snap("Perpustakaan")
	await move_to(main,Vector3(-10,.05,8),PI/2)
	await snap("Kantin")
	# Kamera overview tidak mengubah gameplay/posisi save asli.
	var cam:=Camera3D.new()
	main.add_child(cam)
	cam.fov=66
	cam.global_position=s.to_global(Vector3(19,12,22))
	cam.look_at(s.to_global(Vector3(-2,1.4,-7)),Vector3.UP)
	cam.make_current()
	main.ui.hud.hide()
	main.ui.prompt.hide()
	await tick(.45)
	await snap("Overview")
	print("WALKERS MOVED=",moved," READING=",reading)
	print("HASIL SEKOLAH HIDUP: ",failures," kegagalan")
	quit(failures)

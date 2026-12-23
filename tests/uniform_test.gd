extends SceneTree
## Uji model seragam turunan FBX asli. Tidak menulis save pengguna.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,desc:String):
	if ok:print("PASS: ",desc)
	else:failures+=1;push_error("FAIL: "+desc)
func tick(t:float=.35):await create_timer(t,true).timeout
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../Uniform-v18-"+label+".png")
	root.get_texture().get_image().save_png(path)
	print("CAPTURE ",label)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var main=current_scene
	var p=main.player
	var old_save:Dictionary=main.save_manager.read()
	var model:Node3D=p.get_node("Visual/ModelPivot/InvestaKidz")
	check(model.scene_file_path.ends_with("InvestaKidz-Uniform-Rigged.glb"),"karakter utama memakai model seragam baru")
	var skel:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	check(skel.get_bone_count()==15 and p.animation.get_animation_list().size()==12,"15 bone dan 12 klip animasi utuh")
	check(p.get_node("CollisionShape3D").shape is CapsuleShape3D,"collision kapsul asli dipertahankan")
	await snap("Home")
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	await tick(.65)
	check(main.school_active and main.school.npcs.size()==12 and main.school.seated_students.size()==12,"murid aktif dan duduk masih tersedia")
	await snap("Kelas")
	p.global_position=main.school.to_global(Vector3(0,.05,9))
	p.visual.rotation.y=0
	p.reset_motion_state()
	p.controls_enabled=false
	await tick(.35)
	var cam:=Camera3D.new()
	main.add_child(cam)
	cam.fov=43
	cam.global_position=p.global_position+Vector3(.65,1.4,-3.45)
	cam.look_at(p.global_position+Vector3(0,.86,0),Vector3.UP)
	cam.make_current()
	main.ui.hud.hide()
	main.ui.prompt.hide()
	await tick(.35)
	await snap("Depan")
	cam.global_position=p.global_position+Vector3(-.60,1.44,3.40)
	cam.look_at(p.global_position+Vector3(0,.86,0),Vector3.UP)
	await tick(.35)
	await snap("Belakang")
	check(main.save_manager.read()==old_save,"save pengguna tidak berubah")
	print("HASIL SERAGAM: ",failures," kegagalan")
	quit(failures)

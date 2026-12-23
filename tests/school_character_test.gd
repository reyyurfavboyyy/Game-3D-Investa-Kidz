extends SceneTree
## Uji model guru dan profil murid; tidak mengubah save asli.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,desc:String):
	if ok:print("PASS: ",desc)
	else:failures+=1;push_error("FAIL: "+desc)
func tick(t:float=.35):await create_timer(t,true).timeout
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../NPC-v19-"+label+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var main=current_scene
	var saved:Dictionary=main.save_manager.read()
	main.ui.home.start_button.pressed.emit()
	main.ui.home.grade_buttons[0].pressed.emit()
	await tick(.7)
	var school=main.school
	check(school.npcs.size()==12 and school.seated_students.size()==12,"24 warga sekolah")
	var variants:Dictionary={}
	var girls:=0
	var models:Array[Node3D]=[]
	var teacher:CharacterBody3D
	for n in school.npcs:
		if n.name=="School_teacher":teacher=n
		if is_instance_valid(n.school_avatar):models.append(n.school_avatar)
	for h in school.seated_students:
		models.append(h.get_child(0))
	for m in models:
		variant_check(m,variants)
		if m.get_meta("student_girl",false):girls+=1
	check(models.size()==21 and variants.size()==21 and girls>=6,"21 profil unik, murid laki-laki/perempuan")
	check(teacher!=null and teacher.citizen_name=="Bu Mirna" and teacher.visual.get_meta("school_role","")=="female_teacher","Bu Mirna menggunakan model guru perempuan")
	check(main.player.get_node("Visual/ModelPivot/InvestaKidz").scene_file_path.ends_with("InvestaKidz-Uniform-Rigged.glb"),"model asli pemain tidak berubah")
	await snap("Kelas")
	if DisplayServer.get_name()!="headless":
		main.player.controls_enabled=false
		main.ui.hud.hide()
		main.ui.prompt.hide()
		var cam:=Camera3D.new()
		main.add_child(cam)
		cam.fov=40
		cam.global_position=teacher.global_position+Vector3(.4,1.35,3.2)
		cam.look_at(teacher.global_position+Vector3(0,1.06,0))
		cam.make_current()
		await tick(.4)
		teacher.get_node("NameLabel").hide()
		teacher.marker.hide()
		await snap("Bu-Mirna")
		# Barisan contoh hanya untuk screenshot pengujian; tidak disimpan.
		var group:Array[CharacterBody3D]=[]
		for n in school.npcs:
			if is_instance_valid(n.school_avatar):group.append(n)
		for i in range(group.size()):
			var n=group[i]
			n.set_physics_process(false)
			n.global_position=school.to_global(Vector3((i%5-2)*1.15,.05,12) if i<5 else Vector3(11+(i%5),.05,14))
			n.visual.rotation.y=0
			n.school_animation.play("Idle")
			n.get_node("NameLabel").show()
			n.marker.hide()
		cam.fov=48
		cam.global_position=school.to_global(Vector3(0,1.38,6.3))
		cam.look_at(school.to_global(Vector3(0,.85,12)))
		await tick(.4)
		await snap("Murid")
		for i in range(group.size()):
			group[i].global_position=school.to_global(Vector3(10+i,.05,14) if i<5 else Vector3((i-6.5)*1.25,.05,12))
		await tick(.35)
		await snap("Murid-Lain")
	check(main.save_manager.read()==saved,"save asli tidak berubah")
	print("HASIL VARIASI: ",failures," kegagalan")
	quit(failures)
func variant_check(m:Node3D,variants:Dictionary):
	var id:int=m.get_meta("student_variant",-1)
	variants[id]=true
	var anims:=m.find_children("*","AnimationPlayer",true,false)
	var skeletons:=m.find_children("*","Skeleton3D",true,false)
	if id<0 or anims.is_empty() or skeletons.is_empty() or not anims[0].has_animation("Walk"):failures+=1

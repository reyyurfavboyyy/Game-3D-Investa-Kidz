extends SceneTree
var failures:=0
func _initialize() -> void:call_deferred("_run")
func check(ok:bool,label:String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func capture(cam:Camera3D,name:String,p:Vector3,look:Vector3) -> void:
	cam.position=p
	cam.look_at(look)
	await create_timer(.25,true).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name+".png"))
func _run() -> void:
	print("PROFILE ",OS.get_user_data_dir())
	var world:=Node3D.new()
	root.add_child(world)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#e2e9ef")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#fff7ed")
	env.environment.ambient_light_energy=.8
	world.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.1
	sun.rotation_degrees=Vector3(-35,-30,0)
	world.add_child(sun)
	var player:CharacterBody3D=load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await process_frame
	player.set_physics_process(false)
	var animation:AnimationPlayer=player.animation
	var mesh:MeshInstance3D=player.model_pivot.find_children("*","MeshInstance3D",true,false)[0]
	var skin:=mesh.skin
	var controller=load("res://scripts/player_wardrobe_visual.gd").new()
	check(controller.configure(player),"configure")
	var cam:=Camera3D.new()
	world.add_child(cam)
	cam.fov=44
	cam.make_current()
	var original_mesh:=mesh.mesh
	for mode in ["uniform_bag","uniform","casual"]:
		check(controller.apply(mode),"apply "+mode)
		check(mesh.skin==skin and player.animation==animation and player.get_node("CollisionShape3D").shape!=null,"same bind/animation/collider "+mode)
		check(mesh.mesh.get_surface_count()==(1 if mode=="uniform_bag" else 2),"surface count "+mode)
		check(mesh.get_active_material(0).roughness_texture!=null,"original skin mask "+mode)
		if mode!="uniform_bag":
			check(mesh.get_active_material(1) is ShaderMaterial,"fabric color "+mode)
		animation.play("Idle")
		animation.seek(.08,true)
		animation.pause()
		await capture(cam,mode+"-rear",Vector3(0,1.0,2.9),Vector3(0,.8,0))
		await capture(cam,mode+"-front",Vector3(0,1,-2.9),Vector3(0,.8,0))
		await capture(cam,mode+"-side",Vector3(2.9,1.0,.25),Vector3(0,.8,0))
		animation.play("Walk")
		await create_timer(.2,true).timeout
		check(animation.is_playing(),"walk still animates "+mode)
	check(controller.apply("uniform_bag") and mesh.mesh==original_mesh,"restores exact original mesh")
	player.hide()
	var prop:Node3D=controller.make_bag_prop()
	world.add_child(prop)
	check(prop.get_meta("original_backpack",false) and prop.find_children("*","MeshInstance3D",true,false).size()>=2,"original backpack prop")
	await capture(cam,"backpack-prop",Vector3(.65,.48,1.25),Vector3(0,.25,0))
	print("WARDROBE FAILURES ",failures)
	quit(failures)




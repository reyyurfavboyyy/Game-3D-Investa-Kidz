extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.3):await create_timer(t,true).timeout
func shot(name_:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Investa-v23-"+name_+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var original:Dictionary=m.save_manager.read()
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	await tick(.8)
	var d=m.daily
	var rig=d.street_rig
	print("POLES ",rig.new_poles," ORIGINAL ",rig.original_fixtures," TOTAL ",rig.points.size())
	check(rig.new_poles==172 and rig.original_fixtures>=32,"172 tiang baru dan lampu lama aktif")
	check(rig.lights.size()==18 and rig.poles.size()==172,"pool GPU dan tiang solid")
	# Cek benturan tiang dengan struktur lain: tiang berada di tepi trotoar.
	var overlaps:=0
	var road_hits:=0
	for pole in rig.poles:
		var p:Vector3=pole.global_position
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=pole.get_node("CollisionShape3D").shape
		query.transform=Transform3D(Basis.IDENTITY,p+Vector3(0,2.225,0))
		query.collision_mask=1
		query.exclude=[pole.get_rid()]
		var hits:Array=m.get_world_3d().direct_space_state.intersect_shape(query,2)
		if not hits.is_empty():
			print("OVERLAP ",p," ",hits[0]["collider"].get_path())
			overlaps+=1
		for r in m.get_node("WorldExpansion").road_rects:
			if r.grow(.17).has_point(Vector2(p.x,p.z)):road_hits+=1
	check(overlaps==0,"seluruh tiang tidak tumpang tindih collider lain")
	check(road_hits==0,"seluruh tiang tidak masuk aspal kendaraan")
	# Posisi fisik lampu dan kamera pada jalan yang sama untuk foto siang/malam.
	m.player.global_position=Vector3(0,.05,104.0)
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=0
	m.player.reset_motion_state()
	d.set_time(720)
	await tick(.55)
	check(rig.level==0 and not rig.pools.visible and not rig.lights[0].visible,"siang lampu padam")
	await shot("Siang")
	d.set_time(1050)
	await tick(.55)
	check(rig.level>0 and rig.level<1 and rig.lights[0].visible,"senja lampu menyala bertahap")
	await shot("Senja")
	d.set_time(1195)
	await tick(.55)
	check(rig.level==1 and rig.pools.visible and rig.lights[0].visible and rig.lights[0].light_energy>2.0,"malam cahaya nyata dan lensa menyala")
	await shot("Malam")
	var count:=0
	for light in rig.lights:
		if light.visible:count+=1
	check(count<=18 and count>8,"maksimal 18 cahaya dinamis")
	var prev:Vector3=rig.lights[0].position
	m.player.global_position=Vector3(-84,.05,-65.0)
	m.player.reset_motion_state()
	await tick(.65)
	check(rig.lights[0].position.distance_to(prev)>50 and rig.lights[0].position.distance_to(m.player.global_position)<22,"pool mengikuti distrik pemain")
	m.player.rig.rotation.y=0
	m.player.visual.rotation.y=0
	await shot("DistrikMalam")
	m.player.global_position=Vector3(0,.05,-122.5)
	m.player.reset_motion_state()
	await tick(.6)
	await shot("SekolahMalam")
	d.set_time(420)
	await tick(.3)
	check(not rig.pools.visible and not rig.lights[0].visible and rig.lens_mat.emission_energy_multiplier==0,"pagi berikutnya lampu mati")
	check(m.save_manager.read()==original,"save asli tidak berubah")
	print("HASIL LAMPU: ",failures," kegagalan")
	quit(failures)

extends SceneTree
## Verifikasi material sumber, lifecycle pakaian, figuran, fallback renderer dan pause.
var failures:=0
var checks:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func _run():
	if OS.get_user_data_dir().contains("Game Investa - Petualangan Ilmu"):quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8,true).timeout
	var m=current_scene
	m.save_manager.path="user://stylized-test-"+str(Time.get_ticks_usec())+".json"
	var s=m.visual_style
	var renderer:=RenderingServer.get_current_rendering_method()
	var env:Environment=m.get_node("WorldEnvironment").environment
	print("RENDERER ",renderer,"; ACTORS ",s.styled_actors," FOLIAGE ",s.styled_foliage," BUILDINGS ",s.styled_buildings)
	check(s.toon_overlay!=null and s.toon_overlay.shader.resource_path.ends_with("stylized_toon_overlay.gdshader"),"lapisan toon skinned tersedia")
	var mesh:MeshInstance3D=m.player.model_pivot.find_children("*","MeshInstance3D",true,false)[0]
	var original:=mesh.mesh.surface_get_material(0) as StandardMaterial3D
	var active:=mesh.get_active_material(0) as StandardMaterial3D
	check(active!=null and original!=null and active.albedo_texture!=null and active.albedo_texture==original.albedo_texture and active.normal_texture==original.normal_texture and active.roughness_texture!=null,"atlas albedo/normal dan skin mask pemain tetap")
	check(active.next_pass==s.toon_overlay and active.subsurf_scatter_skin_mode and active.subsurf_scatter_enabled==(renderer=="forward_plus"),"toon overlay, SSS dan rim lama tetap sesuai renderer")
	for mode in ["uniform_bag","uniform","casual"]:
		check(m.wardrobe.visual.apply(mode) and mesh.get_active_material(0).next_pass==s.toon_overlay and mesh.get_active_material(0).albedo_texture==original.albedo_texture and mesh.get_active_material(0).roughness_texture!=null,"varian "+mode+" mempertahankan atlas dan toon")
		if mode!="uniform_bag":check(mesh.get_active_material(1).next_pass==s.toon_overlay,"kain varian "+mode+" memakai next pass")
	m.wardrobe.visual.apply("uniform_bag")
	var styled_npc:=0
	for npc in m.citizens:
		if npc.visual.find_children("*","MeshInstance3D",true,false).any(func(item):return item.has_meta("stylized_actor")):styled_npc+=1
	check(styled_npc==24,"semua 24 warga kota diberi gaya toon")
	var figuran=m.daily.city_schedule.life.ambient_pedestrians
	var styled_walker:=0
	for walker in figuran.walkers:
		if walker["visual"].find_children("*","MeshInstance3D",true,false).any(func(item):return item.has_meta("stylized_actor")):styled_walker+=1
	check(styled_walker==6,"enam warga ambient memakai toon")
	check(s.toon_materials.size()>0 and s.toon_materials.values()[0].shader.resource_path.ends_with("stylized_toon.gdshader"),"shader cel solid dipakai ulang")
	var tree_total:=0
	var tree_textured:=0
	var buildings:=0
	var textured_buildings:=0
	for asset in get_nodes_in_group("kenney_assets"):
		var type:=String(asset.get_meta("kenney_asset"))
		for item in asset.find_children("*","MeshInstance3D",true,false):
			var source:=item.mesh.surface_get_material(0) as StandardMaterial3D
			var mat:Material=item.get_active_material(0)
			if type.begins_with("tree"):
				tree_total+=1
				if mat is ShaderMaterial and source!=null and mat.get_shader_parameter("albedo_tex")==source.albedo_texture and source.albedo_texture!=null:tree_textured+=1
			elif type.begins_with("building"):
				buildings+=1
				if mat is StandardMaterial3D and mat.albedo_texture!=null:textured_buildings+=1
	check(tree_total>70 and tree_textured==tree_total,"seluruh pohon kota memakai tekstur Kenney asli")
	check(buildings==94 and textured_buildings==buildings,"94 bangunan mempertahankan atlas StandardMaterial3D")
	var border=m.get_node("WorldExpansion/WorldBackdrop")
	var foliage_batches:=0
	for item in border.find_children("*","MultiMeshInstance3D",true,false):
		if item.material_override is ShaderMaterial and item.material_override.shader==s.FOLIAGE:foliage_batches+=1
	check(foliage_batches>=16 and s.styled_foliage>80,"hutan, semak, alang-alang/rumput memakai shader angin ringan")
	check(border.get_node("RiverWater").material_override==s.river_mat and s.river_mat.get_shader_parameter("edge_foam")>0 and s.changed_waters==4,"sungai dan empat perairan lama memakai shader riak")
	check(m.get_node("Floor/MeshInstance3D").material_override.shader==s.SURFACE,"permukaan stylized")
	check(env.glow_enabled==(renderer=="forward_plus") and env.ssao_enabled==(renderer=="forward_plus"),"SSAO dan glow hanya Forward+")
	check(m.daily.street_lights.size()==18 and m.daily.street_lights.all(func(light):return not light.shadow_enabled),"pool lampu tetap 18 tanpa shadow tambahan")
	check(m.get_node("DirectionalLight3D").shadow_enabled and m.get_node("DirectionalLight3D").light_angular_distance==0.0,"bayangan PCF tanpa noise PCSS")
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await create_timer(.4,true).timeout
	var pupils:=0
	for student in m.school.seated_students:
		if student.find_children("*","MeshInstance3D",true,false).any(func(item):return item.has_meta("stylized_actor")):pupils+=1
	check(pupils==m.school.seated_students.size() and pupils>0,"model siswa duduk ikut stylized saat sekolah dibentuk")
	check(m.school.canteen.vendor.visual.find_children("*","MeshInstance3D",true,false).any(func(item):return item.has_meta("stylized_actor")),"Bu Rini memakai toon")
	m._start_city()
	m.daily.set_time(780)
	var day_tint:Color=s.phase_shadow
	var day_color:=env.fog_light_color
	check(s.styled_windows>0 and s.window_materials.values().all(func(mat):return is_zero_approx(mat.emission_energy_multiplier)),"jendela solid padam siang tanpa tekstur baru")
	m.daily.set_time(1060)
	check(s.phase_shadow!=day_tint and env.fog_light_color!=day_color,"warna bayangan/fog ikut senja")
	m.daily.set_time(1350)
	check(s.phase_night>.99 and env.ambient_light_energy>=.89 and m.daily.character_fill.visible,"malam terbaca dan tint ikut fase")
	check(s.window_materials.values().all(func(mat):return mat.emission_energy_multiplier>.4),"jendela solid berpendar lembut saat malam")
	await create_timer(.15,true).timeout
	var before:float=s.motion_time
	var water_before:float=s.river_mat.get_shader_parameter("motion_time")
	var leaf:ShaderMaterial=s.foliage_materials.values()[0]
	var leaf_before:float=leaf.get_shader_parameter("motion_time")
	paused=true
	await create_timer(.25,true).timeout
	check(is_equal_approx(s.motion_time,before) and is_equal_approx(s.river_mat.get_shader_parameter("motion_time"),water_before) and is_equal_approx(leaf.get_shader_parameter("motion_time"),leaf_before),"riak dan angin berhenti selama pause")
	paused=false
	await create_timer(.25,true).timeout
	check(s.motion_time>before and float(s.river_mat.get_shader_parameter("motion_time"))>water_before and float(leaf.get_shader_parameter("motion_time"))>leaf_before,"riak dan angin lanjut setelah resume")
	print("HASIL STYLIZED: ",checks-failures,"/",checks)
	quit(failures)

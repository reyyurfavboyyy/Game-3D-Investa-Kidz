extends SceneTree
## Memastikan shader hanya memengaruhi render; tidak mengubah collision/map/save.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,desc:String):
	if ok:print("PASS: ",desc)
	else:failures+=1;push_error("FAIL: "+desc)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.75).timeout
	var main=current_scene
	var style=main.visual_style
	var env:Environment=main.get_node("WorldEnvironment").environment
	check(env.sky.sky_material is ShaderMaterial and env.sky.sky_material.shader.resource_path.ends_with("sky_daylight.gdshader"),"sky shader custom")
	check(env.fog_enabled and main.get_node("DirectionalLight3D").shadow_enabled,"kabut jarak ringan dan bayangan aktif")
	check(style.changed_surfaces>=8 and style.changed_waters==4,"rumput, jalan, trotoar, plaza, 4 perairan diberi shader")
	check(main.get_node("Floor/MeshInstance3D").material_override is ShaderMaterial,"shader rumput pada mesh saja")
	check(main.get_node("Floor/CollisionShape3D").shape.size==Vector3(252,1,252),"collider lantai tidak berubah")
	var network=main.get_node("WorldExpansion/RoadNetwork")
	var shaded:=0
	for n in network.get_children():
		if n is MultiMeshInstance3D and n.material_override is ShaderMaterial:shaded+=1
	check(shaded==3 and network.road_rects.size()==132 and network.junction_rects.size()==48,"shader 3 tipe permukaan jalan; jaringan tetap 84 ruas + 48 simpang")
	check(main.player.get_node("CollisionShape3D").shape is CapsuleShape3D and main.citizens.size()==24,"model, collision dan NPC dipertahankan")
	check(main.ui.mode=="home" and main.home_camera.current,"home screen masih berfungsi")
	print("SURFACES=",style.changed_surfaces," WATER=",style.changed_waters)
	print("HASIL SHADER: ",failures," kegagalan")
	quit(failures)

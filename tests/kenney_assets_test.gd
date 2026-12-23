extends SceneTree
var failures:=0
func _initialize(): call_deferred("_run")
func check(ok:bool,label:String):
	if ok: print("PASS: ",label)
	else: failures+=1;push_error("FAIL: "+label)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.5).timeout
	var main=current_scene
	var world=main.get_node("WorldExpansion")
	var assets:=get_nodes_in_group("kenney_assets")
	var counts:Dictionary={}
	var types:Dictionary={}
	var textured:=true
	var solid_ok:=true
	var sample:Dictionary={}
	for asset in assets:
		var name:String=asset.get_meta("kenney_asset")
		var type:String="building" if name.begins_with("building") else ("tree" if name.begins_with("tree") else ("path" if name.begins_with("path") else name))
		counts[type]=counts.get(type,0)+1
		types[name]=true
		var mesh:=asset.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var mat:Material=mesh.material_override if mesh.material_override else mesh.mesh.surface_get_material(0)
		if not (mat is StandardMaterial3D and mat.albedo_texture!=null): textured=false
		if type!="path":
			var shape=asset.get_node_or_null("Solid/CollisionShape3D")
			if shape==null or not shape.shape is ConcavePolygonShape3D or shape.disabled or shape.shape.get_faces().size()<mesh.mesh.get_faces().size()*.95: solid_ok=false; print("FACE MISMATCH ",name)
			if not sample.has(type): sample[type]=asset
	print("ASSET COUNTS: ",counts,"; MODEL TYPES: ",types.size())
	check(counts.get("building",0)==94 and world.asset_building_count==87,"94 bangunan diganti GLB asli")
	var distinct:=0
	for name in types:
		if str(name).begins_with("building"): distinct+=1
	check(distinct==21,"21 tipe bangunan berbeda dipakai")
	check(counts.get("tree",0)>70 and counts.get("path",0)>60 and counts.get("fence",0)>0 and counts.get("planter",0)==4,"pohon, jalur, pagar, planter dipakai")
	check(textured,"seluruh mesh GLB mempunyai albedo texture")
	check(solid_ok,"collider segitiga berasal dari geometri GLB yang sama")
	var hidden:=true
	for name in ["Clinic","Cafe","HomeNorth","HomeWest","Studio","Bakery","HomeSouth"]:
		var b=main.get_node("City/Buildings/"+name)
		hidden=hidden and not b.get_node("Walls").visible and b.get_node("CollisionShape3D").disabled
	check(hidden,"mesh/collider placeholder lama nonaktif")
	# Raycast secara fisik pada rumah, pohon, pagar, serta planter; hanya layer world.
	var space=main.get_world_3d().direct_space_state
	for type in ["building","tree","fence","planter"]:
		var a:Node3D=sample[type]
		var box:AABB=a.get_meta("local_bounds")
		var hit_asset=false
		for frac in [.15,.3,.45,.6,.75]:
			var y:=box.position.y+box.size.y*float(frac)
			for direction in [-1.0,1.0]:
				for x_frac in [-.35,0.0,.35]:
					var x:float=box.size.x*x_frac
					var z0:float=box.end.z+.18 if direction<0 else box.position.z-.18
					var z1:float=box.position.z-.18 if direction<0 else box.end.z+.18
					var start:=a.to_global(Vector3(x,y,z0))
					var finish:=a.to_global(Vector3(x,y,z1))
					var q:=PhysicsRayQueryParameters3D.create(start,finish,1)
					var hit:Dictionary=space.intersect_ray(q)
					if hit.get("collider")==a.get_node("Solid"): hit_asset=true
		check(hit_asset,"raycast collision "+type)
	check(main.get_node("MapManager").building_rects.size()==118,"118 footprint gedung pada peta")
	print("HASIL KENNEY: ",failures," kegagalan")
	quit(failures)

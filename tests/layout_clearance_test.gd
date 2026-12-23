extends SceneTree
const Guard=preload("res://scripts/layout_guard.gd")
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
	var buildings:Array[Node]=main.get_node("City/Buildings").get_children()
	for district in world.district_nodes.values():
		for child in district.get_children():
			if str(child.name).begins_with("Gedung_"): buildings.append(child)
	var props:=get_nodes_in_group("layout_props")
	props.append_array(get_nodes_in_group("central_layout_props"))
	for a in get_nodes_in_group("kenney_assets"):
		if a.get_meta("kenney_asset")=="fence": props.append(a)
	var building_bounds:Array[Rect2]=[]
	for b in buildings: building_bounds.append(Guard.footprint(b))
	var prop_bounds:Array[Rect2]=[]
	for prop in props: prop_bounds.append(Guard.footprint(prop))
	var no_building:=true
	var clear_walk:=true
	var no_prop_overlap:=true
	for i in range(props.size()):
		for j in range(buildings.size()):
			if prop_bounds[i].intersection(building_bounds[j]).get_area()>.015:
				print("BUILDING CLIP ",props[i].get_path()," vs ",buildings[j].get_path())
				no_building=false
		for j in range(i+1,props.size()):
			if prop_bounds[i].intersection(prop_bounds[j]).get_area()>.015:
				print("PROP CLIP ",props[i].get_path()," vs ",props[j].get_path())
				no_prop_overlap=false
		for road in world.road_rects:
			if prop_bounds[i].intersection(road.grow(2.2)).get_area()>.025:
				print("WALK BLOCK ",props[i].get_path())
				clear_walk=false
				break
	check(buildings.size()==118,"118 bangunan dipertahankan")
	check(no_building,"perabot tidak bertumpuk dengan fasad/atap bangunan")
	check(no_prop_overlap,"perabot solid tidak saling bertumpuk")
	check(clear_walk,"trotoar dan ruas bebas perabot")
	var signs:=0
	var signs_ok:=true
	for prop in props:
		if prop.name!="PapanDistrik": continue
		signs+=1
		var labels:=prop.find_children("*","Label3D",true,false)
		if labels.size()!=2: signs_ok=false
		for label in labels:
			var width:float=ThemeDB.fallback_font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
			if label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED or absf(label.position.z)<=.11 or width>3.5+.01: signs_ok=false
	check(signs==8 and signs_ok,"8 papan distrik dua sisi, teks pas dan tidak menembus papan")
	print("PROPS AUDITED ",props.size())
	print("HASIL LAYOUT: ",failures," kegagalan")
	quit(failures)

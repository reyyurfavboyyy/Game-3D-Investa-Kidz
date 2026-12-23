extends Node3D
## Interaksi warga dari seluruh distrik. Perabot kota awal mendapat collision.
const AssetKit = preload("res://scripts/asset_kit.gd")
const LayoutGuard = preload("res://scripts/layout_guard.gd")
@onready var player = get_parent().get_node("Player")
var nearest=null

func _ready() -> void:
	# Jalan pusat menggunakan jaringan global; plaza dan bangunan tetap dipertahankan.
	$Roads.hide()
	_replace_suburban()
	_tidy_center()
	# Bentuk collision tambahan untuk detail lama: lampu, bangku, atap, pohon, dll.
	for container_name in ["Buildings","StreetFurniture","Plaza","Trees"]:
		var container=get_node(container_name)
		for item in container.find_children("*","MeshInstance3D",true,false):
			var mesh_instance:=item as MeshInstance3D
			var n:=str(mesh_instance.name)
			if n=="PlazaPaving" or n.begins_with("Tile") or n=="Walls": continue
			if not mesh_instance.visible or mesh_instance.mesh==null or mesh_instance.has_meta("kenney_visual"): continue
			var aabb:=mesh_instance.get_aabb()
			if aabb.size.y<0.06: continue
			var body:=StaticBody3D.new()
			body.name="SolidDetail"
			mesh_instance.add_child(body)
			var col:=CollisionShape3D.new()
			if mesh_instance.mesh is SphereMesh:
				var sphere:=SphereShape3D.new()
				sphere.radius=mesh_instance.mesh.radius
				col.shape=sphere
			elif mesh_instance.mesh is CylinderMesh:
				var cylinder:=CylinderShape3D.new()
				cylinder.radius=maxf(mesh_instance.mesh.top_radius,mesh_instance.mesh.bottom_radius)
				cylinder.height=mesh_instance.mesh.height
				col.shape=cylinder
			else:
				var box:=BoxShape3D.new()
				box.size=aabb.size
				col.shape=box
				col.position=aabb.get_center()
			body.add_child(col)

func _replace_suburban() -> void:
	# Sekolah, perpustakaan, museum, pasar pusat dan aula tetap landmark unik.
	var names:=["Clinic","Cafe","HomeNorth","HomeWest","Studio","Bakery","HomeSouth"]
	var captions:=["KLINIK","KAFE","","","STUDIO","TOKO ROTI",""]
	for i in range(names.size()):
		var building:Node3D=$Buildings.get_node(names[i])
		var dims:Vector3=building.get_node("Walls").get_aabb().size
		AssetKit.hide_legacy(building)
		var house:=AssetKit.place(building,AssetKit.building_name(i+12),Vector3.ZERO,dims+Vector3(0,.8,0),i%4,true,true,0.0)
		building.set_meta("kenney_bounds",house.get_meta("map_bounds"))
		var b:AABB=house.get_meta("local_bounds")
		if captions[i]!="": AssetKit.marker(building,captions[i],Vector3(0,b.size.y+.2,-b.size.z/2-.3))
	var i:=0
	for tree in $Trees.get_children():
		AssetKit.hide_legacy(tree)
		var kind:="tree-large" if i%2==0 else "tree-small"
		AssetKit.place(tree,kind,Vector3.ZERO,Vector3(1.7,3.8 if i%2==0 else 3.0,1.7),0,true,false)
		i+=1
	for prop in $StreetFurniture.get_children():
		if str(prop.name).begins_with("Planter"):
			AssetKit.hide_legacy(prop)
			AssetKit.place(prop,"planter",Vector3.ZERO,Vector3(1.2,.65,.9),0,true,false)


func _tidy_center() -> void:
	# Area pusat sedikit berbeda karena plaza tetap dipertahankan. Semua
	# pohon dan perabot dipindah sebagai satu node agar collider ikut bergerak.
	var guard:=LayoutGuard.new(Rect2(-40,-40,80,80),get_parent().get_node("WorldExpansion").road_rects)
	for b in $Buildings.get_children(): guard.add(LayoutGuard.footprint(b))
	for prop in $Plaza.get_children():
		if prop.name=="PlazaPaving" or str(prop.name).begins_with("Tile"): continue
		guard.add(LayoutGuard.footprint(prop))
	# Sisakan jalur pejalan kaki di plaza.
	for npc in $NPCs.get_children():
		var waypoints:PackedVector3Array=npc.waypoints
		for i in range(waypoints.size()-1):
			var a:=Vector2(waypoints[i].x,waypoints[i].z)
			var b:=Vector2(waypoints[i+1].x,waypoints[i+1].z)
			var lo:=Vector2(minf(a.x,b.x),minf(a.y,b.y))
			var hi:=Vector2(maxf(a.x,b.x),maxf(a.y,b.y))
			guard.add(Rect2(lo,hi-lo).grow(.7))
	for container in [$Trees,$StreetFurniture]:
		for prop in container.get_children():
			if not guard.place_node(prop): push_error("Tidak ada tempat pusat "+str(prop.name))
			prop.add_to_group("central_layout_props")


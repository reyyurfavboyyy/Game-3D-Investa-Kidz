extends RefCounted
## Pemilihan tempat berdasarkan ukuran visual aktual, bukan koordinat tetap.
var occupied:Array[Rect2]=[]
var roads:Array[Rect2]=[]
var area:Rect2
var min_gap:=.28

static func footprint(node:Node3D) -> Rect2:
	var meshes:Array[Node]=[]
	if node is MeshInstance3D: meshes.append(node)
	meshes.append_array(node.find_children("*","MeshInstance3D",true,false))
	var result:=Rect2()
	var first:=true
	for item in meshes:
		var m:=item as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh==null: continue
		var aabb:=m.global_transform*m.get_aabb()
		var rect:=Rect2(Vector2(aabb.position.x,aabb.position.z),Vector2(aabb.size.x,aabb.size.z))
		result=rect if first else result.merge(rect)
		first=false
	return result

func _init(bounds:Rect2,road_rects:Array[Rect2]):
	area=bounds
	for r in road_rects:
		if bounds.intersects(r.grow(2.3)):
			roads.append(r.grow(2.2))

func add(rect:Rect2) -> void:
	if rect.has_area(): occupied.append(rect)

func available(rect:Rect2) -> bool:
	if not area.encloses(rect.grow(min_gap)): return false
	for r in roads:
		if r.intersects(rect.grow(.10)): return false
	for r in occupied:
		if r.intersects(rect.grow(min_gap)): return false
	return true

func choose(center:Vector2,size:Vector2) -> Vector2:
	# Perimeter spiral: prioritaskan lokasi terdekat tetapi boleh pindah dalam distrik.
	for ring in range(0,85):
		var offsets:Array[Vector2]=[]
		if ring==0:
			offsets.append(Vector2.ZERO)
		else:
			for x in range(-ring,ring+1):
				offsets.append(Vector2(x,-ring))
				offsets.append(Vector2(x,ring))
			for z in range(-ring+1,ring):
				offsets.append(Vector2(-ring,z))
				offsets.append(Vector2(ring,z))
		for offset in offsets:
			var c:=center+offset*.5
			var rect:=Rect2(c-size/2,size)
			if available(rect):
				add(rect)
				return c
	return Vector2(INF,INF)

func place_node(node:Node3D) -> bool:
	var rect:=footprint(node)
	if not rect.has_area(): return true
	var slot:=choose(rect.get_center(),rect.size)
	if not is_finite(slot.x): return false
	var shift:=slot-rect.get_center()
	node.global_position+=Vector3(shift.x,0,shift.y)
	return true

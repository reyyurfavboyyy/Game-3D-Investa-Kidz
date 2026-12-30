extends Control
## Peta 2D north-up: posisi dunia X/Z diproyeksikan menjadi koordinat layar.
signal destination_selected(world_position: Vector3)
var manager
var full_map: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if full_map else Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _scale() -> float:
	return minf(size.x,size.y)/312.0 if full_map else minf(size.x,size.y)/84.0

func _center_world() -> Vector2:
	if full_map: return Vector2(0,-24)
	return Vector2(manager.player.global_position.x,manager.player.global_position.z)

func _to_map(p:Vector2) -> Vector2:
	return size/2 + (p-_center_world())*_scale()

func _box_on_map(rect:Rect2, color:Color) -> void:
	var r := Rect2(_to_map(rect.position),rect.size*_scale())
	r = r.intersection(Rect2(Vector2.ZERO,size))
	if r.has_area():
		draw_rect(r,color)

func _point(p:Vector2,r:float,color:Color) -> void:
	var target := _to_map(p)
	if Rect2(Vector2(r,r),size-Vector2(r*2,r*2)).has_point(target):
		draw_circle(target,r,color)

func _draw() -> void:
	if not is_instance_valid(manager) or not is_instance_valid(manager.player):
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#334b36"))
	# Latar visual saja: batas klik, waypoint dan geometri jalan aktif tetap sama.
	var border:Node=manager.world.get_node_or_null("WorldBackdrop")
	if is_instance_valid(border):
		var river:=PackedVector2Array()
		for point in border.river_outline:river.append(_to_map(point))
		if river.size()>2:draw_colored_polygon(river,Color("#437e92"))
	_box_on_map(Rect2(-126,-126,252,252),Color(.24,.39,.27))
	if is_instance_valid(border):
		_box_on_map(border.EXIT_ROAD,Color(.39,.44,.48))
		_box_on_map(Rect2(125.25,-4.2,.5,8.4),Color("#ce8072"))
	_box_on_map(Rect2(-24,-173,48,48),Color("#68885e"))
	_box_on_map(Rect2(-17.8,-168,35.6,15),Color("#e3b991"))
	var sp:=_to_map(Vector2(0,-141))
	if Rect2(Vector2(12,12),size-Vector2(24,24)).has_point(sp):
		draw_string(ThemeDB.fallback_font,sp+Vector2(-21,3),"SEKOLAH",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
	for d in manager.world.DISTRICTS:
		var c:Vector2=d["center"]
		_box_on_map(Rect2(c-Vector2(38,38),Vector2(76,76)),d["color"].darkened(.45))
	for r in manager.road_rects:
		_box_on_map(r,Color(.39,.44,.48))
	for r in manager.building_rects:
		_box_on_map(r,Color(.60,.68,.69))
	if full_map:
		for d in manager.world.DISTRICTS:
			var c:Vector2=d["center"]
			var text: String=d["name"]
			var font := ThemeDB.fallback_font
			var p := _to_map(c)
			var tw := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
			draw_rect(Rect2(p-Vector2(tw/2+5,13),Vector2(tw+10,20)),Color(.04,.10,.15,.85))
			draw_string(font,p-Vector2(tw/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	if not is_instance_valid(manager.main.daily) or not manager.main.daily.return_home_required():
		for npc in manager.quest_npcs:
			var cp:Vector3=npc.global_position
			_point(Vector2(cp.x,cp.z),4.8 if full_map else 4.3,Color(.32,.9,.45) if npc.quest_completed else Color(1,.76,.2))
			var target:=_to_map(Vector2(cp.x,cp.z))
			if Rect2(Vector2(7,7),size-Vector2(14,14)).has_point(target):
				draw_string(ThemeDB.fallback_font,target+Vector2(-2.1,3.7),"V" if npc.quest_completed else "!",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(.07,.12,.17))
		for npc in manager.side_npcs:
			var cp:Vector3=npc.global_position
			var color:=Color(.32,.9,.45) if npc.side_state==3 else (Color(.78,.49,1) if npc.side_state==2 else Color(.34,.86,1))
			var target:=_to_map(Vector2(cp.x,cp.z))
			_point(Vector2(cp.x,cp.z),5.0 if full_map else 4.2,color)
			if Rect2(Vector2(7,7),size-Vector2(14,14)).has_point(target):
				draw_string(ThemeDB.fallback_font,target+Vector2(-2.5,3.5),"V" if npc.side_state==3 else ("!" if npc.side_state==2 else "?"),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(.07,.12,.17))
		if manager.main.side_manager!=null:
			for obj in manager.main.side_manager.active_objectives():
				var op:Vector3=obj["position"]
				var point:=_to_map(Vector2(op.x,op.z))
				if Rect2(Vector2(8,8),size-Vector2(16,16)).has_point(point):
					draw_arc(point,8,0,TAU,20,Color(.79,.55,1) if obj["ready"] else Color(.36,.92,1),2)

	if is_instance_valid(manager.main.daily):
		var h:Vector3=manager.main.daily.home_entrance
		var hp:=_to_map(Vector2(h.x,h.z))
		if Rect2(Vector2(10,10),size-Vector2(20,20)).has_point(hp):
			draw_circle(hp,7.5,Color("#ffe19b"))
			draw_arc(hp,8.5,0,TAU,20,Color("#fff5d4"),1.5)
			draw_string(ThemeDB.fallback_font,hp+Vector2(-4,4),"H",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#203743"))
	if manager.waypoint_active:
		var wp:Vector3=manager.waypoint
		var target := _to_map(Vector2(wp.x,wp.z))
		var point := target.clamp(Vector2(8,8),size-Vector2(8,8))
		var pp := _to_map(Vector2(manager.player.global_position.x,manager.player.global_position.z))
		draw_line(pp,point,Color(.25,.83,1,.65),2)
		draw_circle(point,6,Color(.25,.83,1))
		draw_arc(point,9,0,TAU,20,Color.WHITE,2)
	var pos:Vector3=manager.player.global_position
	var pp := _to_map(Vector2(pos.x,pos.z))
	var f:Vector3=-manager.player.rig.global_transform.basis.z
	var dir := Vector2(f.x,f.z).normalized()
	var right := Vector2(-dir.y,dir.x)
	var triangle := PackedVector2Array([pp+dir*10,pp-dir*6+right*6,pp-dir*6-right*6])
	draw_colored_polygon(triangle,Color.WHITE)
	draw_polyline(PackedVector2Array([triangle[0],triangle[1],triangle[2],triangle[0]]),Color(.07,.17,.24),2)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.65,.84,.91),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(9,19),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)

func _gui_input(event: InputEvent) -> void:
	if full_map and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = (event.position-size/2)/_scale()+_center_world()
		p=p.clamp(Vector2(-124,-172),Vector2(124,124))
		if p.y< -125:p.x=clampf(p.x,-23,23)
		destination_selected.emit(Vector3(p.x,0,p.y))
		accept_event()

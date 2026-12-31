extends CanvasLayer
## Minimap saat bermain dan peta besar M dengan waypoint klik.
const MapCanvas = preload("res://scripts/map_canvas.gd")
@onready var main = get_parent()
@onready var player = main.get_node("Player")
@onready var world = main.get_node("WorldExpansion")
@onready var ui = main.get_node("UIManager")
var quest_npcs:Array[Node]=[]
var side_npcs:Array[Node]=[]
var tracked_side:int=-1
var tracked_npc:Node3D
var road_rects: Array[Rect2] = []
var building_rects: Array[Rect2] = []
var minimap
var big
var screen: ColorRect
var location_label: Label
var big_info: Label
var waypoint: Vector3
var waypoint_active: bool = false
var map_open: bool = false
var marker: Label3D

func _ready() -> void:
	layer=5
	for npc in get_tree().get_nodes_in_group("npc_citizens"):
		if npc.quest_index>=0:quest_npcs.append(npc)
	road_rects.assign(world.road_rects)
	building_rects.assign(world.building_rects)
	# Tambahkan footprint distrik lama melalui scene kota yang sudah ada.
	for b in main.get_node("City/Buildings").get_children():
		if b.has_meta("kenney_bounds"):
			building_rects.append(b.get_meta("kenney_bounds"))
			continue
		var body: MeshInstance3D=b.get_node("Walls")
		var box: AABB=body.global_transform * body.get_aabb()
		building_rects.append(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)))
	var root := Control.new()
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap = MapCanvas.new()
	minimap.manager=self
	root.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left=-238
	minimap.offset_right=-18
	minimap.offset_top=18
	minimap.offset_bottom=238
	location_label = Label.new()
	location_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	location_label.add_theme_font_size_override("font_size",16)
	location_label.add_theme_constant_override("line_spacing",4)
	location_label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	location_label.add_theme_color_override("font_outline_color",Color(.04,.12,.16))
	location_label.add_theme_constant_override("outline_size",6)
	location_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(location_label)
	location_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	location_label.offset_left=-370
	location_label.offset_right=-18
	location_label.offset_top=246
	location_label.offset_bottom=320
	screen=ColorRect.new()
	screen.color=Color(.025,.055,.09,.95)
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title:=Label.new()
	title.text="PETA KOTA ILMU  |  Klik lokasi untuk tandai tujuan  |  M / Esc: tutup"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",24)
	screen.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.offset_left=-525
	title.offset_right=525
	title.offset_top=10
	title.offset_bottom=44
	big=MapCanvas.new()
	big.manager=self
	big.full_map=true
	screen.add_child(big)
	big.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	big.offset_left=-270
	big.offset_right=270
	big.offset_top=-270
	big.offset_bottom=270
	big.destination_selected.connect(_set_waypoint)
	big_info=Label.new()
	big_info.text="! Utama  |  ? Sampingan  |  H Rumah  |  Hijau Selesai"
	big_info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	big_info.add_theme_font_size_override("font_size",19)
	screen.add_child(big_info)
	big_info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	big_info.offset_left=-555
	big_info.offset_right=555
	big_info.offset_top=-45
	big_info.offset_bottom=-8
	screen.hide()
	marker=Label3D.new()
	marker.text="▼ TUJUAN"
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size=54
	marker.pixel_size=.025
	marker.outline_size=12
	marker.modulate=Color(.25,.85,1)
	marker.no_depth_test=true
	main.call_deferred("add_child",marker)
	marker.hide()

func _process(_delta:float) -> void:
	if main.school_active or (is_instance_valid(main.daily) and main.daily.home_active):
		minimap.hide()
		location_label.hide()
		return
	if tracked_side>=0 and main.side_manager!=null:
		var obj:Dictionary=main.side_manager.objective(tracked_side)
		if not obj.is_empty():waypoint=obj["position"];marker.global_position=waypoint+Vector3(0,4,0)
		else:_clear_waypoint()
	elif is_instance_valid(tracked_npc):
		waypoint=tracked_npc.global_position
		marker.global_position=waypoint+Vector3(0,4,0)
	var show_mini:bool=not ui.modal_active and not map_open
	minimap.visible=show_mini
	location_label.visible=show_mini
	if show_mini:
		var text: String=world.district_at(player.global_position)+("\n[M] Peta  •  [H] Rumah" if main.daily.return_home_required() else "\n[M] Peta  •  [H] Rumah  •  [G] Sekolah")
		if waypoint_active:
			var d:float=Vector2(waypoint.x-player.global_position.x,waypoint.z-player.global_position.z).length()
			text+=("\nPulang • %d m" if main.daily.return_home_required() else "\nTujuan • %d m")%roundi(d)
			if main.daily.commute:marker.visible=d>=12.0
			elif main.daily.return_home_required():marker.visible=d>=2.0
			if d<3.0 and tracked_side<0 and not main.daily.commute and not main.daily.return_home_required(): _clear_waypoint()
		location_label.text=text

func _unhandled_input(event:InputEvent) -> void:
	if main.school_active or (is_instance_valid(main.daily) and main.daily.home_active):return
	if event.is_action_pressed("open_map") and not event.is_echo() and not ui.modal_active:
		_toggle_map()
		get_viewport().set_input_as_handled()
	elif map_open and event.is_action_pressed("ui_cancel"):
		_toggle_map()
		get_viewport().set_input_as_handled()

func _toggle_map() -> void:
	map_open=not map_open
	screen.visible=map_open
	player.controls_enabled=not map_open and not ui.modal_active
	if map_open:
		player.velocity.x=0
		player.velocity.z=0

func _set_waypoint(p:Vector3) -> void:
	if is_instance_valid(main.daily) and main.daily.return_home_required():
		main.daily.track_house()
		return
	tracked_side=-1
	tracked_npc=null
	var nearest_dist:=6.0
	for npc in quest_npcs+side_npcs:
		var dist:float=Vector2(npc.global_position.x-p.x,npc.global_position.z-p.z).length()
		if dist<nearest_dist:
			nearest_dist=dist
			tracked_npc=npc
	waypoint=p if tracked_npc==null else tracked_npc.global_position
	waypoint_active=true
	marker.global_position=waypoint+Vector3(0,4,0)
	marker.show()
	big_info.text="Tujuan: "+tracked_npc.citizen_name+" | M untuk kembali" if tracked_npc!=null else "Tujuan ditandai. Tekan M untuk kembali."

func track_side(id:int) -> void:
	if is_instance_valid(main.daily) and main.daily.return_home_required():
		if not main.daily.home_active:main.daily.track_house()
		return
	if id<0:
		if tracked_side>=0:_clear_waypoint()
		return
	var obj:Dictionary=main.side_manager.objective(id)
	if obj.is_empty():return
	tracked_npc=null
	tracked_side=id
	waypoint=obj["position"]
	waypoint_active=true
	marker.global_position=waypoint+Vector3(0,4,0)
	marker.show()
	big_info.text="Side quest: "+str(obj["label"])

func _clear_waypoint() -> void:
	waypoint_active=false
	tracked_side=-1
	tracked_npc=null
	marker.hide()

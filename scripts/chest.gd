extends StaticBody3D
## Peti hanya bisa dibuka sekali dan memberi tahu Main melalui signal.
signal chest_opened(chest_id: String)
@export var chest_id: String = "peti_1"
@onready var hint: Label3D = $Hint
@onready var area: Area3D = $Area3D
@onready var lid: MeshInstance3D = $Visual/Lid
var opened: bool = false

func _ready() -> void:
	hint.hide()
	$QuestMarker.text = "Peti " + chest_id.get_slice("_", 1)

func is_near(player: Node3D) -> bool:
	return not opened and area.overlaps_body(player)

func set_hint(active: bool) -> void:
	hint.visible = active and not opened
	$QuestMarker.visible = not active and not opened

func open_chest() -> void:
	if opened:
		return
	opened = true
	$QuestMarker.hide()
	hint.hide()
	# Material baru agar warna peti lain tidak ikut berubah.
	var done_material := StandardMaterial3D.new()
	done_material.albedo_color = Color(0.32, 0.85, 0.52)
	lid.material_override = done_material
	var tween := create_tween()
	tween.tween_property(lid, "position:y", 1.03, 0.25).set_trans(Tween.TRANS_BACK)
	chest_opened.emit(chest_id)

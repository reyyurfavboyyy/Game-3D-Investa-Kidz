extends Node3D
## Kamera orbit; kursor tetap terlihat agar UI mudah diklik.
@export var orbit_speed: float = 1.5
@export var sensitivity: float = 0.006
@onready var player = get_parent()
@onready var arm: SpringArm3D = $SpringArm3D

func _process(delta: float) -> void:
	if not player.controls_enabled:
		return
	var turn := float(Input.is_action_pressed("camera_left"))-float(Input.is_action_pressed("camera_right"))
	rotation.y += turn * orbit_speed * delta

func _unhandled_input(event: InputEvent) -> void:
	if not player.controls_enabled:
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * sensitivity
		arm.rotation.x = clampf(arm.rotation.x - event.relative.y * sensitivity, deg_to_rad(-55), deg_to_rad(-8))
		get_viewport().set_input_as_handled()

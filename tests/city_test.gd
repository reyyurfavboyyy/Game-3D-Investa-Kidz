extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(value: bool, message: String) -> void:
	if value:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
func settle(seconds: float = 0.2) -> void:
	await create_timer(seconds).timeout
func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await settle()
	var main = current_scene
	var city = main.get_node("City")
	var player = main.get_node("Player")
	var ui = main.get_node("UIManager")
	var npc = city.get_node("NPCs/Guru")
	var car = city.get_node("Traffic/Car1")
	check(city.get_node("Buildings").get_child_count() == 12, "12 bangunan")
	check(city.get_node("NPCs").get_child_count() == 8, "8 warga")
	check(city.get_node("Traffic").get_child_count() == 3, "3 mobil")
	check(player.get_node("Visual/ModelPivot/InvestaKidz").find_children("*", "MeshInstance3D", true, false).size() > 0, "model FBX dipakai")
	check(not player.get_node("Visual/Capsule").visible and not player.get_node("Visual/FacingMarker").visible, "placeholder disembunyikan")
	var start_npc: Vector3 = npc.position
	var start_car: Vector3 = car.position
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	await settle(1.5)
	check(npc.position.distance_to(start_npc) > 0.1, "NPC bergerak melalui waypoint")
	check(car.position.distance_to(start_car) > 0.1, "mobil bergerak pada rute")
	player.global_position = npc.global_position + Vector3(0, 0.08, 1.2)
	player.velocity = Vector3.ZERO
	await settle()
	check(city.nearest == npc, "warga terdekat terdeteksi")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = true
	Input.parse_input_event(e)
	await settle()
	check(npc.speaking > 0.0 and npc.get_node("Dialogue").visible, "F menampilkan dialog warga")
	e = InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = false
	Input.parse_input_event(e)
	# Gunakan collision test_move dari luar dinding sekolah.
	player.global_position = Vector3(13, 0.05, -8.7)
	player.velocity = Vector3.ZERO
	await settle(0.1)
	check(player.test_move(player.global_transform, Vector3(0, 0, -3)), "dinding sekolah memiliki collision")
	print("HASIL KOTA: %d kegagalan" % failures)
	quit(failures)

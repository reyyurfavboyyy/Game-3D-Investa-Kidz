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
	main.save_manager.path = "user://city-test-" + str(Time.get_ticks_usec()) + ".json"
	var city = main.get_node("City")
	var player = main.get_node("Player")
	var ui = main.get_node("UIManager")
	var npc = city.get_node("NPCs/Guru")
	var car = city.get_node("Traffic/Car1")
	check(city.get_node("Buildings").get_child_count() == 12, "12 bangunan")
	check(city.get_node("NPCs").get_child_count() == 8, "8 warga")
	check(city.get_node("Traffic").get_child_count() == 3, "3 mobil")
	var model: Node3D = player.get_node("Visual/ModelPivot/InvestaKidz")
	check(model.scene_file_path.ends_with("InvestaKidz-Uniform-Rigged.glb") and model.find_children("*", "MeshInstance3D", true, false).size() > 0, "model GLB seragam dipakai")
	check(not player.get_node("Visual/Capsule").visible and not player.get_node("Visual/FacingMarker").visible, "placeholder disembunyikan")
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	var start_npc: Vector3 = npc.position
	var start_car: Vector3 = car.position
	await settle(1.5)
	check(car.position.distance_to(start_car) > 0.1, "mobil bergerak pada rute")
	# Rutinitas warga dimulai dengan jeda aktivitas selama 3-8 detik.
	# Tunggu perpindahan horizontal nyata, bukan perubahan Y akibat gravitasi.
	var moved := false
	for i in range(30):
		var step: Vector3 = npc.position - start_npc
		if Vector2(step.x, step.z).length() > 0.1:
			moved = true
			break
		await settle(0.5)
	check(moved, "NPC berjalan menuju tujuan aktivitas")
	# Cari sisi yang dapat didekati tanpa melewati collider dunia.
	for offset in [Vector3(0, 0.05, 2), Vector3(2, 0.05, 0), Vector3(0, 0.05, -2), Vector3(-2, 0.05, 0)]:
		player.global_position = npc.global_position + offset
		player.reset_motion_state()
		await settle()
		if main.nearest == npc:
			break
	check(main.nearest == npc and npc.get_node("Hint").visible, "warga terdekat terdeteksi")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = true
	Input.parse_input_event(e)
	await settle()
	check(main.active_npc == npc and npc.talking and ui.mode == "dialogue" and ui.panel.is_visible_in_tree() and ui.title.text == npc.citizen_name, "F menampilkan dialog warga")
	check(not player.controls_enabled, "kontrol pemain berhenti saat dialog")
	e = InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = false
	Input.parse_input_event(e)
	ui.options[3].pressed.emit()
	await settle(0.6)
	check(not npc.talking and main.active_npc == null and not ui.modal_active and player.controls_enabled, "dialog ditutup dan kontrol kembali")
	# Gunakan collision test_move dari luar dinding sekolah.
	player.global_position = Vector3(13, 0.05, -8.7)
	player.velocity = Vector3.ZERO
	await settle(0.1)
	check(player.test_move(player.global_transform, Vector3(0, 0, -3)), "dinding sekolah memiliki collision")
	print("HASIL KOTA: %d kegagalan" % failures)
	quit(failures)

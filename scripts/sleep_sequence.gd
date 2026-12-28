extends Node
## Adegan tidur singkat: pose badan di ranjang, gelap, lalu pagi.
## Visual bergerak sendiri. Collider pemain tetap aman di lantai.
const BED_FEET:=Vector3(-2.95,1.11,-1.17)
const SIDE_OF_BED:=Vector3(-1.12,.05,-1.17)
const CAMERA_POS:=Vector3(-.55,2.75,-.35)
const CAMERA_TARGET:=Vector3(-2.88,1.06,-2.08)
var daily:Node
var player:CharacterBody3D
var camera:Camera3D
var curtain:ColorRect
var caption:Label
var layer:CanvasLayer
var visual_transform:Transform3D
var bed_label:Label3D
var physics_was_enabled:=true
var animation:AnimationPlayer
var pose_ready:=false

func configure(cycle:Node) -> void:
	daily=cycle
	player=daily.main.player
	physics_was_enabled=player.is_physics_processing()
	player.set_physics_process(false)
	player.velocity=Vector3.ZERO
	daily._position_player(daily.interior.to_global(SIDE_OF_BED),2.65,PI/2.0)
	visual_transform=player.visual.transform
	# Posisi idle dibekukan agar kaki dan badan tidak mengayun saat berbaring.
	animation=player.animation
	if is_instance_valid(animation) and animation.has_animation("Idle"):
		animation.speed_scale=1.0
		animation.play("Idle",0.0)
		animation.seek(.12,true)
		animation.pause()
		player.current_clip="Idle"
	for child in daily.interior.get_children():
		if child is Label3D and child.text=="TEMPAT TIDUR":
			bed_label=child
			bed_label.hide()
	camera=Camera3D.new()
	camera.name="SleepCamera"
	camera.fov=65.0
	add_child(camera)
	camera.global_position=daily.interior.to_global(CAMERA_POS)
	camera.look_at(daily.interior.to_global(CAMERA_TARGET),Vector3.UP)
	camera.make_current()
	# Lapisan sendiri, supaya bed terlihat tanpa panel dialog yang menutupi adegan.
	var ui:Node=daily.main.ui
	ui.close_modal()
	ui.mode="daily_sleep"
	ui.modal_active=true
	ui.hud.hide()
	ui.prompt.hide()
	layer=CanvasLayer.new()
	layer.name="SleepOverlay"
	layer.layer=20
	add_child(layer)
	curtain=ColorRect.new()
	curtain.color=Color(0.012,.025,.045,0)
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption=Label.new()
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",25)
	caption.add_theme_color_override("font_outline_color",Color(.015,.025,.045))
	caption.add_theme_constant_override("outline_size",7)
	caption.text="Selamat malam..."
	caption.modulate=Color(1,1,1,0)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top=-83
	caption.offset_bottom=-25

func fall_asleep() -> void:
	var feet:Vector3=player.to_local(daily.interior.to_global(BED_FEET))
	# Model menghadap -Z; putaran ini membuat wajah menghadap langit-langit,
	# kepala ke bantal dan kaki ke ujung ranjang.
	var orientation:=Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,PI/2.0)
	var move:=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(player.visual,"position",feet,.53)
	move.tween_property(player.visual,"quaternion",orientation.get_rotation_quaternion(),.53)
	move.tween_property(caption,"modulate:a",1.0,.25)
	await move.finished
	pose_ready=true
	# Beri kesempatan melihat pemain sudah berbaring sebelum layar gelap.
	await get_tree().create_timer(.28,false).timeout
	var fade:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(curtain,"color:a",1.0,.36)
	await fade.finished
	await get_tree().create_timer(.14,false).timeout

func prepare_wake() -> void:
	# Saat tertutup penuh, pulihkan visual, pose berdiri, dan kamera biasa.
	player.visual.transform=visual_transform
	player.visual.rotation=Vector3.ZERO
	if is_instance_valid(animation) and animation.has_animation("Idle"):
		animation.play("Idle",0.0)
		player.current_clip="Idle"
	if is_instance_valid(bed_label):bed_label.show()
	daily._position_player(daily.interior.to_global(daily.HOME_SPAWN),2.65)
	caption.text="Selamat pagi!  •  Hari %d  |  07:00"%daily.day
	pose_ready=false

func wake_up() -> void:
	var light:=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	light.tween_property(curtain,"color:a",0.0,.33)
	light.tween_property(caption,"modulate:a",0.0,.33)
	await light.finished
	player.set_physics_process(physics_was_enabled)
	player.reset_motion_state()
	queue_free()

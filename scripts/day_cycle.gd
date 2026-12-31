extends Node3D
## Satu detik aktif = satu menit game, kecuali istirahat sekolah (09:00–10:00).
## Hari bertambah hanya bila pemain memilih tidur di rumah, bukan reset otomatis.
const HOME_ORIGIN:=Vector3(1600,0,0)
const HOME_SPAWN:=Vector3(0,.05,.15)
const BED_POINT:=Vector3(-1.12,.05,-2.0)
const EXIT_POINT:=Vector3(0,.05,3.18)
const DAY_MAX:=1410.0
const CURFEW:=1260.0 # 21.00
const HOME_BY:=1350.0 # save setelah 22.30: warga sudah di rumah
const CitySchedule=preload("res://scripts/city_schedule.gd")
const SleepSequence=preload("res://scripts/sleep_sequence.gd")
const SCHOOL_CAP:=705.0
var main:Node
var day:=1
var minutes:=420.0
var active:=false
var home_active:=false
var home_entrance:=Vector3(-71,.05,90)
var home_facing:=0.0
var interior:Node3D
var home_marker:Label3D
var sun:DirectionalLight3D
var fill:DirectionalLight3D
var env:Environment
var sky:ShaderMaterial
var last_minute:=-1
var last_light:=-100.0
var saved_location:="city"
var saved_home_position:=HOME_SPAWN
var sleeping:=false
# Opsional: rapor harian ditampilkan setelah pemain mengonfirmasi tidur.
var before_sleep:Callable
var commute:=false
var street_lights:Array[OmniLight3D]=[]
var street_rig:Node3D
var character_fill:OmniLight3D
var night_factor:=0.0
var fill_target:Node3D
const CHARACTER_LAYER:=2
var home_camera_shape:SphereShape3D
var original_arm_shape:Shape3D
var original_arm_margin:=.12
var city_schedule:Node
var curfew_on:=false
var restoring_schedule:=false

func configure(game:Node) -> void:
	main=game
	sun=game.get_node("DirectionalLight3D")
	fill=game.get_node("FillLight")
	env=game.get_node("WorldEnvironment").environment
	sky=env.sky.sky_material as ShaderMaterial
	_locate_house()
	var arm:SpringArm3D=main.player.get_node("CameraRig/SpringArm3D")
	original_arm_shape=arm.shape
	original_arm_margin=arm.margin
	home_camera_shape=SphereShape3D.new()
	home_camera_shape.radius=.23
	_make_street_lights()
	_setup_character_fill()
	city_schedule=CitySchedule.new()
	city_schedule.name="CitySchedule"
	add_child(city_schedule)
	city_schedule.configure(game)

func _locate_house() -> void:
	# Pakai salah satu rumah Kenney yang sudah ada. Tidak menambah bangunan di jalan.
	var district:Node3D=main.get_node("WorldExpansion").district_nodes["Permukiman Ceria"]
	var best:Node3D
	var distance:=INF
	for child in district.get_children():
		if not child is Node3D or not str(child.name).begins_with("Gedung_"):continue
		var d:float=child.position.distance_squared_to(Vector3(13,0,13))
		if d<distance:best=child;distance=d
	if best!=null:
		for c in best.get_children():
			if c.has_meta("local_bounds") and str(c.get_meta("kenney_asset","")).begins_with("building"):
				var b:AABB=c.get_meta("local_bounds")
				home_entrance=best.to_global(Vector3(b.get_center().x,.05,b.position.z-1.45))
				home_facing=best.rotation.y
				break
	home_marker=Label3D.new()
	home_marker.text="RUMAHMU"
	home_marker.font_size=56
	home_marker.pixel_size=.007
	home_marker.modulate=Color("#ffe29c")
	home_marker.outline_size=9
	home_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	home_marker.visibility_range_end=42.0
	home_marker.hide()
	add_child(home_marker)
	home_marker.global_position=home_entrance+Vector3(0,2.65,0)

func _make_street_lights() -> void:
	street_rig=preload("res://scripts/street_lighting.gd").new()
	street_rig.name="StreetLighting"
	add_child(street_rig)
	street_rig.configure(main)
	street_lights=street_rig.lights

func _mark_character(actor:Node3D) -> void:
	# Layer tambahan hanya untuk visual karakter; collider dan material asli tetap.
	if not is_instance_valid(actor):return
	for mesh in actor.find_children("*","MeshInstance3D",true,false):
		mesh.set_layer_mask_value(CHARACTER_LAYER,true)

func _setup_character_fill() -> void:
	_mark_character(main.player.get_node("Visual"))
	for citizen in main.citizens:
		_mark_character(citizen.get_node("Visual"))
	character_fill=OmniLight3D.new()
	character_fill.name="SoftCharacterFill"
	character_fill.light_cull_mask=1<<(CHARACTER_LAYER-1)
	character_fill.light_color=Color("#f3e7da")
	character_fill.light_specular=.15
	character_fill.omni_range=5.8
	character_fill.omni_attenuation=1.15
	character_fill.shadow_enabled=false
	add_child(character_fill)
	character_fill.hide()

func _update_character_fill() -> void:
	if not is_instance_valid(character_fill):return
	if night_factor<.01:
		character_fill.hide()
		return
	var cam:=get_viewport().get_camera_3d()
	if not is_instance_valid(cam):return
	var target:Vector3=main.player.global_position+Vector3(0,1.15,0)
	var npc:Node3D=main.active_npc
	# Posisi cahaya mengikuti kamera agar wajah tidak jadi siluet saat kamera mengorbit.
	if is_instance_valid(npc):
		target=(target+npc.global_position+Vector3(0,1.15,0))*.5
		if fill_target!=npc:
			_mark_character(npc.get_node("Visual"))
			fill_target=npc
	else:fill_target=null
	var toward:=cam.global_position-target
	toward.y=0
	if toward.length()<.05:toward=Vector3.BACK
	character_fill.global_position=target+toward.normalized()*1.8+Vector3(0,.45,0)
	character_fill.light_energy=.92*night_factor
	character_fill.show()

func reset_new() -> void:
	day=1
	commute=false
	active=true
	sleeping=false
	dispose_home()
	set_time(420.0)

func morning() -> void:
	commute=false
	active=true
	dispose_home()
	set_time(420.0)

func dismissal() -> void:
	active=true
	if minutes<720:set_time(720.0)

func city_arrival() -> void:
	commute=false
	active=true
	dispose_home()
	if minutes<720:set_time(720.0)
	_update_display(true)

func set_time(value:float) -> void:
	minutes=clampf(value,420.0,DAY_MAX)
	last_light=-100.0
	_update_display(true)

func _process(delta:float) -> void:
	if not active:return
	# Dialog, kuis, cutscene, peta, pause dan menu tidak menghabiskan waktu.
	if main.player.controls_enabled and not main.ui.modal_active and not main.map.map_open and not sleeping:
		var limit:=465.0 if commute else DAY_MAX
		var advance:=delta
		if main.school_active and not main.school.all_done():
			match main.school.period:
				"morning":limit=535.0
				"recess":
					limit=600.0
					advance=delta*60.0/main.school.RECESS_SECONDS
					main._advance_recess(delta)
				_:limit=SCHOOL_CAP
		if minutes<limit:minutes=minf(limit,minutes+advance)
	home_marker.visible=not home_active and not main.school_active and main.player.global_position.distance_to(home_entrance)>3.0
	_update_display(false)
	_update_character_fill()

func clock_text() -> String:
	var m:=int(minutes)
	return "%02d:%02d"%[int(m/60.0),m%60]

func phase_name() -> String:
	if minutes<660:return "PAGI"
	if minutes<900:return "SIANG"
	if minutes<1080:return "SORE"
	return "MALAM"

func quests_closed() -> bool:
	return active and not commute and minutes>=CURFEW

func return_home_required() -> bool:
	return quests_closed() or (is_instance_valid(main.wardrobe) and main.wardrobe.change_pending)

func _sync_city_schedule(loaded:bool=false) -> void:
	if restoring_schedule or not is_instance_valid(city_schedule):return
	var closed:=quests_closed()
	if loaded:
		city_schedule.reopen()
		curfew_on=false
	if closed==curfew_on:
		if loaded and not closed:
			if is_instance_valid(main.wardrobe):main.wardrobe.sync_gate()
			else:main.side_manager.suspended=false
		return
	curfew_on=closed
	main.side_manager.suspended=closed
	if is_instance_valid(main.wardrobe):main.wardrobe.sync_gate()
	if closed:
		main.nearest=null
		main.ui.set_interact_hint("")
		city_schedule.start(loaded and minutes>=HOME_BY)
		if not home_active and not main.school_active:track_house()
	else:
		city_schedule.reopen()
	main._refresh_hud()

func _update_display(force:bool) -> void:
	_sync_city_schedule()
	if force or int(minutes)!=last_minute:
		last_minute=int(minutes)
		# Hanya jam dan fase di baris pertama; tujuan ada di baris status HUD.
		main.ui.set_day_status("Hari %d • %s • %s"%[day,clock_text(),phase_name().capitalize()])
	if force or absf(minutes-last_light)>=4.0:
		last_light=minutes
		_lighting()

func _lighting() -> void:
	# Langit biru -> senja jingga -> malam berbintang, tanpa membuat anak sulit melihat.
	var dawn:=1.0-smoothstep(420.0,540.0,minutes)
	var sunset:=smoothstep(950.0,1085.0,minutes)*(1.0-smoothstep(1090.0,1185.0,minutes))
	var night:=smoothstep(1080.0,1190.0,minutes)
	night_factor=night
	var zen:=Color("#2778cf").lerp(Color("#5199d9"),dawn).lerp(Color("#8a6fbc"),sunset).lerp(Color("#1d3255"),night)
	var horizon:=Color("#a6d5ee").lerp(Color("#ffdec1"),dawn*.48).lerp(Color("#ffc18b"),sunset).lerp(Color("#3b597d"),night)
	var cloud:=Color("#fafcff").lerp(Color("#ffd4aa"),sunset).lerp(Color("#607a9b"),night)
	var solar:=maxf(9.0,sin(clampf((minutes-360.0)/750.0,0.0,1.0)*PI)*78.0)
	sun.rotation_degrees=Vector3(-solar,lerpf(85.0,265.0,clampf((minutes-420.0)/685.0,0.0,1.0)),0)
	sun.light_color=Color("#fff0d6").lerp(Color("#ffd09a"),sunset).lerp(Color("#b7c9ed"),night)
	sun.light_energy=lerpf(.86,.26,night)
	fill.light_energy=lerpf(.18,.40,night)
	fill.light_color=Color("#c5d6fb").lerp(Color("#c5b3eb"),sunset).lerp(Color("#c5d3f0"),night)
	env.ambient_light_color=Color("#e0e9ff").lerp(Color("#ded6ed"),sunset).lerp(Color("#c4d3eb"),night)
	env.ambient_light_energy=lerpf(.44,.90,night)
	env.adjustment_brightness=lerpf(.99,1.07,night)
	env.adjustment_contrast=lerpf(1.025,.99,night)
	env.adjustment_saturation=lerpf(1.045,1.01,night)
	env.fog_light_color=horizon
	# Depth fog mulai jauh dari kamera; warna mengikuti langit tanpa menggelapkan sekitar pemain.
	env.fog_density=lerpf(.34,.46,night)
	sky.set_shader_parameter("zenith",zen)
	sky.set_shader_parameter("horizon",horizon)
	sky.set_shader_parameter("cloud_tint",cloud)
	sky.set_shader_parameter("sun_direction",sun.global_transform.basis.z.normalized())
	sky.set_shader_parameter("night_amount",night)
	if is_instance_valid(main.visual_style):main.visual_style.apply_phase(sun.global_transform.basis.z.normalized(),night,sunset,dawn)
	if is_instance_valid(street_rig):street_rig.set_clock(minutes)
	_update_character_fill()

func near_house() -> bool:
	return active and not home_active and not main.school_active and main.player.global_position.distance_to(home_entrance)<2.65

func track_house() -> void:
	var map:Node=main.map
	map.tracked_npc=null
	map.tracked_side=-1
	map.waypoint_active=true
	map.waypoint=home_entrance
	map.marker.global_position=home_entrance+Vector3(0,4,0)
	map.marker.show()
	map.big_info.text="Tujuan: Rumahmu | Ganti baju" if main.wardrobe.change_pending else ("Misi kota tutup | Tujuan: Rumahmu" if quests_closed() else "Tujuan: Rumahmu | M untuk kembali")

func track_school() -> void:
	if return_home_required():
		track_house()
		return
	var m:Node=main.map
	m.tracked_npc=null
	m.tracked_side=-1
	m.waypoint_active=true
	m.waypoint=Vector3(0,.05,-130.2)
	m.marker.global_position=m.waypoint+Vector3(0,4,0)
	m.marker.show()
	m.big_info.text="Tujuan: SD Investa | Masuk melalui gerbang"

func context_action() -> String:
	if not home_active:return "F  |  Masuk rumah" if near_house() else ""
	var p:=interior.to_local(main.player.global_position)
	if main.wardrobe.near_wardrobe():return "F  |  Pakai seragam dan tas" if commute else "F  |  Ganti baju di lemari"
	if not commute and p.distance_to(BED_POINT)<2.15 and p.distance_to(BED_POINT)<p.distance_to(EXIT_POINT):return "F  |  Ganti baju dulu di lemari" if main.wardrobe.change_pending else "F  |  Istirahat di tempat tidur"
	if p.distance_to(EXIT_POINT)<1.9:return "F  |  Ganti baju dulu di lemari" if main.wardrobe.change_pending else "F  |  Keluar rumah"
	return ""

func interact() -> bool:
	if not home_active:
		if near_house():
			enter_home()
			return true
		return false
	var action:=context_action()
	if main.wardrobe.near_wardrobe():main.wardrobe.show_menu()
	elif action.contains("Ganti baju dulu"):main.wardrobe.remind()
	elif action.contains("tempat tidur"):show_rest()
	elif action.contains("Keluar"):exit_home()
	return true

func _position_player(p:Vector3,arm:float,yaw:float=0.0) -> void:
	var player=main.player
	player.global_position=p
	player.reset_motion_state()
	player.rig.rotation.y=yaw
	player.visual.rotation.y=yaw
	player.get_node("CameraRig/SpringArm3D").spring_length=arm
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	main.last_grounded_position=p

func enter_home(local_position:Vector3=HOME_SPAWN,keep_ui:bool=false) -> void:
	if not is_instance_valid(interior):_build_interior()
	home_active=true
	var arm:SpringArm3D=main.player.get_node("CameraRig/SpringArm3D")
	arm.shape=home_camera_shape
	arm.margin=.22
	main.nearest=null
	main.nearest_litter=-1
	main.map.map_open=false
	main.map.screen.hide()
	main.map.minimap.hide()
	main.map.location_label.hide()
	main.map.marker.hide()
	_position_player(interior.to_global(local_position),2.65)
	main.player.get_node("CameraRig/SpringArm3D").rotation.x=-.33
	main.wardrobe.on_enter_home()
	if not keep_ui:
		main.ui.close_modal()
		main.player.controls_enabled=true
	_update_display(true)
	main._refresh_hud()

func exit_home() -> void:
	if not main.wardrobe.before_exit_home():return
	dispose_home()
	_position_player(home_entrance,4.9,home_facing)
	main.ui.close_modal()
	main.player.controls_enabled=true
	main._refresh_hud()
	if commute:track_school()
	elif quests_closed():track_house()
	_update_display(true)

func dispose_home() -> void:
	if home_active:
		var arm:SpringArm3D=main.player.get_node("CameraRig/SpringArm3D")
		arm.shape=original_arm_shape
		arm.margin=original_arm_margin
	home_active=false
	if is_instance_valid(interior):
		remove_child(interior)
		interior.queue_free()
	interior=null

func show_rest() -> void:
	if main.wardrobe.change_pending:
		main.wardrobe.remind()
		return
	main.player.controls_enabled=false
	main.player.velocity=Vector3.ZERO
	main.ui.show_day_rest(day,clock_text(),minutes>=1020,main.learning_record.can_finish())

func rest_choice(index:int) -> void:
	if main.ui.mode!="daily_rest" or not home_active or sleeping:return
	if index==1:
		main.ui.close_modal()
		main.player.controls_enabled=true
	elif index==0:
		if minutes<1020:
			set_time(1050)
			show_rest()
		else:_sleep(true)

func cancel_sleep_report() -> void:
	# Tutup aplikasi sebelum tombol "Tidur sampai pagi" ditekan:
	# lepas penantian rapor tanpa mengubah hari atau memulai animasi tidur.
	if not sleeping or main.ui.mode not in ["daily_report","story_end","story_level","story_confirm"]:return
	sleeping=false
	main.ui.close_modal()
	main.player.controls_enabled=true
	main.ui.report_confirmed.emit()

func _sleep(show_report:bool=false) -> void:
	if sleeping or not home_active or not is_instance_valid(interior):return
	sleeping=true
	main.player.controls_enabled=false
	if show_report and before_sleep.is_valid():
		await before_sleep.call()
	if not sleeping or not is_instance_valid(main) or not is_instance_valid(interior):return
	var sequence:Node=SleepSequence.new()
	sequence.name="SleepSequence"
	add_child(sequence)
	sequence.configure(self)
	await sequence.fall_asleep()
	if not is_instance_valid(main):return
	day+=1
	commute=not main.learning_record.free_play
	set_time(420.0)
	main._prepare_commute()
	sequence.prepare_wake()
	await sequence.wake_up()
	sleeping=false
	main.ui.close_modal()
	main.player.controls_enabled=true
	main._refresh_hud()
	# Hari baru, riwayat nilai, baju dan posisi bangun sudah konsisten.
	main._request_autosave()

func snapshot(pos:Vector3) -> Dictionary:
	var data:Dictionary={"day":day,"minute":minutes,"commute":commute,"location":"home" if home_active else ("school" if main.school_active else "city")}
	if home_active:
		var q:=interior.to_local(pos)
		data["home_pos"]=[clampf(q.x,-4.25,4.25),clampf(q.y,.05,2.5),clampf(q.z,-3.25,3.25)]
	return data

func restore(data:Dictionary,in_school:bool) -> void:
	dispose_home()
	active=true
	sleeping=false
	day=int(data.get("day",1))
	commute=bool(data.get("commute",false))
	saved_location=str(data.get("location","school" if in_school else "city"))
	var p:Array=data.get("home_pos",[HOME_SPAWN.x,HOME_SPAWN.y,HOME_SPAWN.z])
	saved_home_position=Vector3(float(p[0]),float(p[1]),float(p[2]))
	restoring_schedule=true
	set_time(float(data.get("minute",420.0 if in_school else 720.0)))
	restoring_schedule=false

func _mat(color:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.82
	return m

func _box(name_text:String,p:Vector3,s:Vector3,c:Color,solid:bool=true) -> Node3D:
	var body:Node3D=StaticBody3D.new() if solid else Node3D.new()
	body.name=name_text
	interior.add_child(body)
	body.position=p
	var box:=BoxMesh.new()
	box.size=s
	box.material=_mat(c)
	var v:=MeshInstance3D.new()
	v.mesh=box
	v.name="Visual"
	body.add_child(v)
	if solid:
		var col:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=s
		col.shape=shape
		body.add_child(col)
	return body

func _label(label_text:String,p:Vector3) -> void:
	var l:=Label3D.new()
	l.text=label_text
	l.font_size=36
	l.pixel_size=.007
	l.outline_size=8
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate=Color("#fff0be")
	interior.add_child(l)
	l.position=p

func _build_interior() -> void:
	interior=Node3D.new()
	interior.name="RumahInterior"
	add_child(interior)
	interior.position=HOME_ORIGIN
	var wall:=Color("#fae5c9")
	var wood:=Color("#b88761")
	var navy:=Color("#4b7392")
	var teal:=Color("#75a8a4")
	_box("HomeFloor",Vector3(0,-.17,0),Vector3(9.5,.34,7.8),wood)
	for x in [-4.65,4.65]:
		_box("SideWall",Vector3(x,1.65,0),Vector3(.25,3.3,7.8),wall)
		_box("Baseboard",Vector3(x,.13,0),Vector3(.28,.22,7.8),navy,false)
	for z in [-3.75,3.75]:
		_box("EndWall",Vector3(0,1.65,z),Vector3(9.3,3.3,.25),wall)
		_box("Baseboard",Vector3(0,.13,z),Vector3(9.3,.22,.28),navy,false)
	_box("Ceiling",Vector3(0,3.35,0),Vector3(9.55,.20,7.9),Color("#f8eee0"),true)
	# Pintu keluar, ranjang dengan bantal/selimut, meja belajar dan peralatan.
	_box("DoorFrame",Vector3(0,1.17,3.59),Vector3(1.72,2.35,.16),navy,false)
	_box("Door",Vector3(0,1.13,3.49),Vector3(1.48,2.16,.12),wood,false)
	_box("DoorHandle",Vector3(.55,1.08,3.39),Vector3(.19,.07,.10),Color("#c7a64d"),false)
	_label("KELUAR",Vector3(0,2.65,3.35))
	_box("BedBase",Vector3(-2.95,.35,-2.07),Vector3(1.8,.55,2.7),navy)
	_box("Headboard",Vector3(-2.95,.83,-3.24),Vector3(1.85,1.12,.16),navy)
	_box("Mattress",Vector3(-2.95,.69,-2.07),Vector3(1.65,.22,2.5),Color("#fff3dc"),false)
	_box("Pillow",Vector3(-2.95,.86,-2.94),Vector3(1.15,.15,.54),Color("#fffef5"),false)
	_box("Blanket",Vector3(-2.95,.83,-1.69),Vector3(1.67,.12,1.57),teal,false)
	_box("BlanketStripe",Vector3(-2.95,.90,-1.18),Vector3(1.67,.02,.22),Color("#f8d26d"),false)
	_label("TEMPAT TIDUR",Vector3(-2.95,1.4,-2.1))
	_box("StudyDesk",Vector3(2.9,.86,-2.75),Vector3(2.4,.16,1.0),wood)
	for x in [1.84,3.96]:
		for z in [-3.12,-2.38]:_box("DeskLeg",Vector3(x,.4,z),Vector3(.13,.8,.13),navy,false)
	_box("DeskChair",Vector3(2.9,.31,-1.60),Vector3(.64,.62,.64),teal)
	_box("ChairBack",Vector3(2.9,.9,-1.29),Vector3(.64,.65,.10),teal)
	_box("StudyBook",Vector3(2.5,.97,-2.75),Vector3(.53,.06,.39),Color("#e5b553"),false)
	_box("PencilCase",Vector3(3.3,.98,-2.7),Vector3(.43,.10,.17),navy,false)
	_box("DeskLamp",Vector3(3.8,1.07,-2.94),Vector3(.27,.23,.28),teal,false)
	_box("Bookcase",Vector3(4.03,1.12,.30),Vector3(.95,2.24,1.27),wood)
	for row in range(3):
		for col in range(4):_box("Book",Vector3(3.51,.45+row*.56,-.10+col*.22),Vector3(.10,.27,.16),[navy,teal,Color("#d49163"),Color("#deb75b")][(row+col)%4],false)
	_box("Rug",Vector3(0,.012,0),Vector3(3.2,.024,3.0),Color("#d7a875"),false)
	_box("RugCenter",Vector3(0,.028,0),Vector3(2.7,.012,2.55),Color("#efcf98"),false)
	_box("SofaBase",Vector3(-3.28,.4,1.64),Vector3(1.8,.8,1.45),teal)
	_box("SofaBack",Vector3(-4.05,.83,1.64),Vector3(.25,1.0,1.45),navy)
	_box("SofaCushion",Vector3(-3.22,.86,1.64),Vector3(1.48,.15,1.3),Color("#c0d8ca"),false)
	_box("WindowFrame",Vector3(0,2.0,-3.57),Vector3(2.0,1.12,.12),navy,false)
	_box("WindowGlass",Vector3(0,2.0,-3.48),Vector3(1.79,.91,.06),Color("#86b2cb"),false)
	_box("WindowBar",Vector3(0,2.0,-3.42),Vector3(.10,.98,.06),navy,false)
	_box("Notice",Vector3(2.75,2.28,-3.55),Vector3(1.35,.75,.09),Color("#f4d58f"),false)
	_label("RUANG BELAJAR",Vector3(2.8,2.5,-3.30))
	var l:=OmniLight3D.new()
	l.position=Vector3(0,2.85,0)
	l.light_energy=1.75
	l.light_color=Color("#ffe9c5")
	l.omni_range=11.0
	l.omni_attenuation=.75
	interior.add_child(l)
	_box("CeilingLamp",Vector3(0,3.16,0),Vector3(.82,.13,.82),Color("#fff2c8"),false)

extends Node3D
const Motion=preload("res://scripts/character_motion.gd")
const NPCHeading=preload("res://scripts/npc_heading.gd")
## Kursi pemain, kamera belajar, dan adegan bel istirahat singkat.
## Jadwal, bank soal, status misi, dan save tetap dikelola oleh Main/SchoolCampus.
const RecessLife=preload("res://scripts/school_recess_life.gd")
const SEAT:=Vector3(-11.8,.035,-8.5)
const APPROACH:=Vector3(-10.48,.05,-8.5)
const RECESS_PLAYER:=Vector3(-12.4,.05,1.8)
const LESSON_CAMERA:=Vector3(-6.90,2.55,-9.75)
const LESSON_TARGET:=Vector3(-10.95,.65,-11.55)
const BELL_CAMERA:=Vector3(-7.8,2.85,1.70)
const BELL_TARGET:=Vector3(-7.8,3.34,-1.0)
const CLASS_CAMERA:=Vector3(-10.0,2.8,-6.15)
const CLASS_TARGET:=Vector3(-10.0,1.0,-12.8)
const SPOTS:Array[Vector3]=[
	Vector3(5.1,.035,4.3),Vector3(10.8,.035,4.3),
	Vector3(10.2,.035,9.7),Vector3(5.2,.035,9.9),
	Vector3(-12.2,.035,5.2),Vector3(-11.8,.035,8.0),
	Vector3(-11.0,.035,9.3),Vector3(-7.8,.035,11.9),
	Vector3(-6.6,.035,11.9),Vector3(1.0,.035,14.1)
]
var campus:Node3D
var main:Node
var player:CharacterBody3D
var lesson_cam:Camera3D
var cut_cam:Camera3D
var seat_label:Label3D
var overlay:CanvasLayer
var curtain:ColorRect
var heading:Label
var caption:Label
var actors:Array[Dictionary]=[]
var recess_life:Node3D
var seated:=false
var transitioning:=false
var recess:=false
var returning:=false
var movement_time:=0.0
var previous_layer:=2
var previous_mask:=13
var previous_physics:=true
var seat_clip:="classroom/SitRead"

func configure(s:Node3D) -> void:
	campus=s
	main=s.get_parent()
	player=main.player
	seat_label=Label3D.new()
	seat_label.name="PlayerSeatLabel"
	seat_label.text="KURSIMU"
	seat_label.font_size=42
	seat_label.pixel_size=.009
	seat_label.modulate=Color("#ffe09a")
	seat_label.outline_size=7
	seat_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(seat_label)
	seat_label.global_position=campus.to_global(SEAT+Vector3(0,1.45,0))
	_relax_seated_arms()
	_prepare_actors()
	recess_life=RecessLife.new()
	recess_life.name="SchoolRecessLife"
	add_child(recess_life)
	recess_life.configure(self)
	_install_sit_clip()
	set_physics_process(false)

func _relax_seated_arms() -> void:
	# Salinan lokal untuk siswa di bangku dan pemain; GLB serta klip berjalan tetap asli.
	var reading:Animation=null
	for student in campus.seated_students:
		var players:Array[Node]=student.find_children("*","AnimationPlayer",true,false)
		if players.is_empty():continue
		var anim:=players[0] as AnimationPlayer
		if not anim.has_animation("SitRead"):continue
		if not reading:
			reading=anim.get_animation("SitRead").duplicate(true) as Animation
			for side in ["L","R"]:
				var path:=NodePath("KidzRig/Skeleton3D:UpperArm_"+side)
				var track:=reading.find_track(path,Animation.TYPE_ROTATION_3D)
				if track<0:continue
				# Ruang Spine: siku kiri berada di +X, kanan di -X.
				# Dekatkan siku ke tubuh dan arahkan tangan sedikit ke depan.
				var roll:=deg_to_rad(-11.0 if side=="L" else 11.0)
				var adjust:=Quaternion(Vector3.RIGHT,deg_to_rad(12.0))*Quaternion(Vector3.BACK,roll)
				for k in reading.track_get_key_count(track):
					var key:Quaternion=reading.track_get_key_value(track,k)
					reading.track_set_key_value(track,k,(adjust*key).normalized())
		var phase:=anim.current_animation_position
		var library:=anim.get_animation_library("")
		library.remove_animation("SitRead")
		library.add_animation("SitRead",reading)
		anim.play("SitRead",0.0)
		anim.seek(phase,true)

func _install_sit_clip() -> void:
	# Kedua GLB mempunyai rig dan path bone identik. Salin klip, bukan ganti mesh.
	if not is_instance_valid(player.animation):return
	if player.animation.has_animation(seat_clip):return
	for a in actors:
		var source:AnimationPlayer=a["anim"]
		if source.has_animation("SitRead"):
			var clip:=source.get_animation("SitRead").duplicate(true) as Animation
			clip.loop_mode=Animation.LOOP_LINEAR
			var library:=AnimationLibrary.new()
			library.add_animation("SitRead",clip)
			player.animation.add_animation_library("classroom",library)
			return

func _prepare_actors() -> void:
	for student in campus.seated_students:
		var p:Vector3=student.position
		# Murid perpustakaan tetap membaca; hanya murid kelas ikut istirahat.
		if p.x>=0:continue
		var model:Node3D=student.get_child(0)
		var clips:=model.find_children("*","AnimationPlayer",true,false)
		if clips.is_empty():continue
		var i:=actors.size()
		var aisle:= -16.0 if p.x< -13.0 else (-10.55 if p.x< -10.0 else (-9.45 if p.x< -7.0 else -4.0))
		var door:= -10.58 if aisle< -10.0 else -9.42
		var target:Vector3=SPOTS[i%SPOTS.size()]
		var route:Array[Vector3]=[
			Vector3(aisle,.035,p.z),Vector3(aisle,.035,-6.45),
			Vector3(door,.035,-6.45),Vector3(door,.035,-2.6),
			Vector3(door,.035,.95)
		]
		# Pelanggan kantin memutar lewat sisi timur pemain, bukan melewati
		# posisi pendaratan pemain (-12.4,1.8) atau teman misi.
		if i in [4,5,6]:
			route.append(Vector3(-9.15,.035,3.65))
			route.append(Vector3(target.x,.035,4.5))
		elif i<4:
			route.append(Vector3(-8.8,.035,2.4))
			route.append(Vector3(target.x,.035,2.7))
		else:route.append(Vector3(target.x,.035,1.5))
		route.append(target)
		actors.append({"node":student,"visual":model,"anim":clips[0],"home":p,"spot":target,
			"outbound":route,"route":[],"index":0,"launch":0.0,"done":true})

func near_seat() -> bool:
	return not seated and not transitioning and player.global_position.distance_to(campus.to_global(APPROACH))<1.70

func set_seat_available(available:bool) -> void:
	if is_instance_valid(seat_label):seat_label.visible=available and not seated and not transitioning

func _normal_camera() -> void:
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()

func _lock_player() -> void:
	player.controls_enabled=false
	player.velocity=Vector3.ZERO
	player.reset_motion_state()
	previous_layer=player.collision_layer
	previous_mask=player.collision_mask
	previous_physics=player.is_physics_processing()
	player.collision_layer=0
	player.collision_mask=0
	player.set_physics_process(false)

func _unlock_physics() -> void:
	# Input tetap di tangan pengelola jadwal; helper hanya memulihkan fisika.
	player.collision_layer=previous_layer
	player.collision_mask=previous_mask
	player.set_physics_process(previous_physics)
	player.reset_motion_state()

func _place_player(p:Vector3) -> void:
	player.global_position=campus.to_global(p)
	player.rig.rotation.y=0.0
	player.visual.rotation.y=0.0
	player.reset_motion_state()
	main.last_grounded_position=player.global_position

func _camera_local(cam:Camera3D,p:Vector3,target:Vector3,fov:float) -> void:
	cam.fov=fov
	cam.global_position=campus.to_global(p)
	cam.look_at(campus.to_global(target),Vector3.UP)

func sit_player() -> void:
	if seated or transitioning:return
	transitioning=true
	seat_label.hide()
	_lock_player()
	var old_cam:=get_viewport().get_camera_3d()
	if player.global_position.distance_to(campus.to_global(APPROACH))>2.2:
		_place_player(APPROACH)
	lesson_cam=Camera3D.new()
	lesson_cam.name="LessonCamera"
	add_child(lesson_cam)
	_camera_local(lesson_cam,LESSON_CAMERA,LESSON_TARGET,65.0)
	var target:=lesson_cam.global_transform
	# Kamera tetap di dalam ruang; tidak melintas dinding jika masuk dari halaman.
	if is_instance_valid(old_cam):
		var local:=campus.to_local(old_cam.global_position)
		if local.x> -16.8 and local.x< -.6 and local.z< -5.65 and local.z> -18.3 and local.y<4.0:
			lesson_cam.global_transform=old_cam.global_transform
	lesson_cam.make_current()
	player.visual.rotation.y=0
	if player.animation.has_animation(seat_clip):
		player.animation.speed_scale=1.0
		player.animation.play(seat_clip,.35)
		player.current_clip=seat_clip
	var tween:=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(lesson_cam,"global_transform",target,.58)
	tween.tween_property(player,"global_position",campus.to_global(SEAT),.5)
	await tween.finished
	seated=true
	transitioning=false

func release_player() -> void:
	if not seated:return
	seated=false
	_place_player(APPROACH)
	if is_instance_valid(player.animation):
		player.animation.play("Idle",.18)
		player.current_clip="Idle"
	_normal_camera()
	if is_instance_valid(lesson_cam):
		lesson_cam.queue_free()
		lesson_cam=null
	_unlock_physics()
	set_seat_available(not recess)

func _make_overlay(caption_text:String,heading_text:String) -> void:
	overlay=CanvasLayer.new()
	overlay.name="SchoolScheduleOverlay"
	overlay.layer=30
	add_child(overlay)
	var root:=Control.new()
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for bottom in [false,true]:
		var bar:=ColorRect.new()
		bar.color=Color(.025,.045,.07,.94)
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
		bar.offset_top=-84 if bottom else 0
		bar.offset_bottom=0 if bottom else 54
	heading=Label.new()
	root.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	heading.offset_top=12
	heading.offset_bottom=48
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",22)
	heading.modulate=Color("#f3cd86")
	heading.text=heading_text
	caption=Label.new()
	root.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=24
	caption.offset_right=-24
	caption.offset_top=-77
	caption.offset_bottom=-9
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",22)
	caption.text=caption_text
	curtain=ColorRect.new()
	curtain.color=Color(.015,.025,.04,0.0)
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP
	root.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _start_bell(title:String,description:String) -> void:
	transitioning=true
	# Modal transisi mencegah input F, Esc, J, maupun klik lain selama cutscene.
	main.ui.begin_return()
	main.ui.hud.hide()
	main.ui.prompt.hide()
	player.controls_enabled=false
	player.velocity=Vector3.ZERO
	player.set_physics_process(false)
	seat_label.hide()
	_make_overlay(description,title)
	cut_cam=Camera3D.new()
	cut_cam.name="LessonBellCamera"
	add_child(cut_cam)
	_camera_local(cut_cam,BELL_CAMERA,BELL_TARGET,40.0)
	cut_cam.make_current()
	campus.play_bell()
	if is_instance_valid(campus.dismissal) and is_instance_valid(campus.dismissal.bell):
		var bell:Node3D=campus.dismissal.bell
		var swing:=create_tween()
		for value in [.38,-.34,.27,-.21,.14,-.08,0.0]:
			swing.tween_property(bell,"rotation:z",value,.13).set_trans(Tween.TRANS_SINE)

func _finish_bell() -> void:
	_normal_camera()
	if is_instance_valid(cut_cam):cut_cam.queue_free()
	if is_instance_valid(overlay):overlay.queue_free()
	player.set_physics_process(true)
	player.reset_motion_state()
	transitioning=false

func _start_walk_out() -> void:
	recess_life.start()
	movement_time=0
	for i in range(actors.size()):
		var a:Dictionary=actors[i]
		a["route"]=a["outbound"].duplicate()
		a["index"]=0
		a["done"]=false
		# Baris dekat pintu berdiri lebih dulu, mengurangi kemacetan di lorong.
		var row:int=clampi(roundi((-float(a["home"].z)-8.5)/2.6),0,2)
		a["launch"]=float(row)*1.2+float(i%4)*.25
		var animation:AnimationPlayer=a["anim"]
		animation.play("Idle",.40)
	set_physics_process(true)

func recess_bell() -> void:
	if transitioning or recess:return
	if seated:release_player()
	recess=true
	_start_bell("ISTIRAHAT   |   SD INVESTA","KRING... KRING!  |  Bel istirahat berbunyi.")
	# Kamera menyorot bel ketika pemain berpindah ke halaman, di luar rute antrean.
	_place_player(RECESS_PLAYER)
	await get_tree().create_timer(1.1,false).timeout
	_camera_local(cut_cam,CLASS_CAMERA,CLASS_TARGET,62.0)
	caption.text="Bu Mirna: Saatnya istirahat! Bantu teman di halaman, ya."
	_start_walk_out()
	var pan:=create_tween()
	pan.tween_property(cut_cam,"position",CLASS_CAMERA+Vector3(.50,0,0),2.35).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.35,false).timeout
	_finish_bell()
	# Anak melanjutkan langkah sampai tempat masing-masing tanpa terlihat menghilang.

func start_walk_back() -> void:
	# Peringatan dan bel memakai rute yang sama. Jangan putar ulang rute saat bel.
	if returning:return
	returning=true
	recess_life.stop()
	movement_time=0
	for i in range(actors.size()):
		var a:Dictionary=actors[i]
		var old:Array=a["outbound"]
		var index:int=mini(int(a["index"]),old.size()-1)
		# Balik ke titik rute yang sudah dilewati, bukan menyeberangi dinding.
		if not a["done"]:index-=1
		var route:Array[Vector3]=[]
		if a["done"]:route.append_array(recess_life.return_route(i))
		for j in range(index,-1,-1):route.append(old[j])
		route.append(a["home"])
		a["route"]=route
		a["index"]=0
		a["launch"]=float(i%4)*.1
		a["done"]=false
	set_physics_process(true)

func lesson_bell() -> void:
	if transitioning:return
	if seated:release_player()
	_start_bell("PELAJARAN KEDUA   |   SD INVESTA","KRING... KRING!  |  Bel masuk berbunyi.")
	start_walk_back()
	await get_tree().create_timer(1.1,false).timeout
	_camera_local(cut_cam,Vector3(-5.1,2.9,10.0),Vector3(-4,.85,-2.0),65.0)
	caption.text="Saatnya kembali ke kelas."
	await get_tree().create_timer(1.6,false).timeout
	# Waktu berjalan dipadatkan dengan fade, sehingga tidak perlu menunggu antrean panjang.
	var fade:=create_tween()
	fade.tween_property(curtain,"color:a",1.0,.30)
	await fade.finished
	_seat_all()
	returning=false
	recess=false
	_place_player(APPROACH)
	_camera_local(cut_cam,LESSON_CAMERA,LESSON_TARGET,65.0)
	caption.text="Bu Mirna: Ayo lanjutkan pelajaran."
	var back:=create_tween()
	back.tween_property(curtain,"color:a",0.0,.30)
	await back.finished
	await get_tree().create_timer(.50,false).timeout
	_finish_bell()
	set_seat_available(true)

func _seat_all() -> void:
	recess_life.stop()
	set_physics_process(false)
	for i in range(actors.size()):_seat_actor(i)

func _seat_actor(i:int) -> void:
	var a:Dictionary=actors[i]
	var node:Node3D=a["node"]
	node.position=a["home"]
	var visual:Node3D=a["visual"]
	visual.rotation.y=0.0
	var anim:AnimationPlayer=a["anim"]
	anim.speed_scale=1.0
	anim.play("SitRead",.18)
	anim.seek(fmod(i*.31,3.9),true)
	a["route"]=[]
	a["index"]=0
	a["done"]=true

func restore_recess() -> void:
	recess=true
	recess_life.start()
	seat_label.hide()
	set_physics_process(false)
	for i in range(actors.size()):
		var a:Dictionary=actors[i]
		var node:Node3D=a["node"]
		node.position=a["spot"]
		var visual:Node3D=a["visual"]
		visual.rotation.y=PI/2.0 if i%2==0 else -PI/2.0
		var anim:AnimationPlayer=a["anim"]
		anim.play("Idle",.12)
		a["route"]=a["outbound"].duplicate()
		a["index"]=a["outbound"].size()
		a["done"]=true
		recess_life.arrive(i)

func _physics_process(delta:float) -> void:
	movement_time+=delta
	var remaining:=0
	for i in range(actors.size()):
		var a:Dictionary=actors[i]
		if a["done"]:continue
		remaining+=1
		if movement_time<float(a["launch"]):continue
		var node:Node3D=a["node"]
		var visual:Node3D=a["visual"]
		var animation:AnimationPlayer=a["anim"]
		var route:Array=a["route"]
		var index:int=a["index"]
		if index>=route.size():
			if returning:
				_seat_actor(i)
				continue
			a["done"]=true
			if recess and recess_life.active:recess_life.arrive(i)
			animation.play("Idle",.20)
			visual.rotation.y=PI/2.0 if i%2==0 else -PI/2.0
			continue
		var target:Vector3=route[index]
		var v:=target-node.position
		v.y=0
		if v.length()<.08:
			a["index"]=index+1
			continue
		var direction:=v.normalized()
		var next:=node.position+direction*minf(v.length(),2.25*delta)
		var blocked:=false
		# Beri ruang saat melewati teman yang sudah lebih dulu berjalan.
		for j in range(i):
			var other:Dictionary=actors[j]
			if other["done"]:continue
			var other_pos:Vector3=other["node"].position
			if Vector2(next.x-other_pos.x,next.z-other_pos.z).length()<.58:
				blocked=true
				break
		if player.controls_enabled:
			var pp:Vector3=campus.to_local(player.global_position)
			if Vector2(next.x-pp.x,next.z-pp.z).length()<.72:blocked=true
		if blocked:
			if animation.current_animation!="Idle":animation.play("Idle",.15)
			continue
		if not NPCHeading.turn_for_step(visual,direction,delta):
			if animation.current_animation!="Idle":animation.play("Idle",.12)
			continue
		node.position=Vector3(next.x,.035,next.z)
		if animation.current_animation!="Walk":animation.play("Walk",.18)
		animation.speed_scale=Motion.pace(minf(v.length()/delta,2.25),false,visual.scale.y)
	if remaining==0:set_physics_process(false)

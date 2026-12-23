extends Node3D
## Quest utama dan sampingan dibagi ke seluruh kota. Nilai sekolah terpisah dari XP.
const DialogueCamera=preload("res://scripts/dialogue_camera.gd")
const SideQuests=preload("res://scripts/side_quest_manager.gd")
const TrafficControl=preload("res://scripts/traffic_control.gd")
const SaveStore=preload("res://scripts/save_manager.gd")
const GameAudio=preload("res://scripts/audio_manager.gd")
const HomeCamera=preload("res://scripts/home_camera.gd")
const VisualStyle=preload("res://scripts/visual_style.gd")
const SchoolScene=preload("res://scenes/school.tscn")
const SchoolCampus=preload("res://scripts/school_campus.gd")
@onready var player=$Player
@onready var quiz=$QuizManager
@onready var ui=$UIManager
@onready var map=$MapManager
var quest_npcs:Array[Node]=[]
var side_npcs:Array[Node]=[]
var citizens:Array[Node]=[]
var nearest:CharacterBody3D
var active_npc:CharacterBody3D
var camera:Camera3D
var home_camera:Camera3D
var visual_style:Node
var school:Node3D
var school_active:=false
var nearest_litter:=-1
var side_manager
var traffic_control
var save_manager=SaveStore.new()
var audio:Node
var last_grounded_position:=Vector3(0,.05,0)
var closing:=false
var main_finished_announced:=false
var profiles:Array=[]

func _read(path:String) -> Variant:
	var f:=FileAccess.open(path,FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else null

func _ready() -> void:
	profiles=_read("res://data/npc_dialogues.json")
	var layout:Dictionary=_read("res://data/quest_layout.json")
	var side_data:Array=_read("res://data/side_quests.json")
	citizens=get_tree().get_nodes_in_group("npc_citizens")
	var ordinary:Array[Node]=[]
	for npc in citizens:
		if npc.quest_index>=0:
			quest_npcs.append(npc)
			if npc.quest_index<profiles.size():npc.configure_profile(profiles[npc.quest_index])
		else:ordinary.append(npc)
	quest_npcs.sort_custom(func(a,b):return a.quest_index<b.quest_index)
	# 12 NPC utama dan 8 NPC side quest punya anchor berbeda; patroli maksimal 2,2 m.
	for i in range(quest_npcs.size()):
		var loc:Array=layout["main"][i]
		quest_npcs[i].relocate(Vector2(float(loc[0]),float(loc[1])))
	for i in range(ordinary.size()):
		var npc=ordinary[i]
		if i<side_data.size():
			side_npcs.append(npc)
			var loc:Array=layout["side"][i]
			npc.relocate(Vector2(float(loc[0]),float(loc[1])))
		else:
			var j:=i-side_data.size()
			var loc:Array=layout["ordinary"][j]
			npc.relocate(Vector2(float(loc[0]),float(loc[1])))
			var district:String=$WorldExpansion.district_at(npc.global_position)
			npc.configure_profile({"name":["Pak Yoga","Kak Aji","Bu Tia","Kak Rere"][j],"role":"Warga "+district,"greeting":"Selamat datang di "+district+"!","about":"Aku tinggal di dekat sini. Senang bertemu petualang baru!","district":"Cari tanda seru emas atau tanda tanya biru pada peta untuk menemukan misi."})
	side_manager=SideQuests.new()
	side_manager.name="SideQuestManager"
	add_child(side_manager)
	side_manager.configure(side_npcs,quest_npcs,side_data)
	side_manager.changed.connect(_on_side_changed)
	map.side_npcs=side_npcs
	traffic_control=TrafficControl.new()
	traffic_control.name="TrafficControl"
	add_child(traffic_control)
	traffic_control.configure($WorldExpansion/RoadNetwork)
	camera=DialogueCamera.new()
	camera.name="DialogueCamera"
	add_child(camera)
	ui.grade_selected.connect(_on_grade_selected)
	ui.dialogue_selected.connect(_on_dialogue_selected)
	ui.answer_selected.connect(_on_answer_selected)
	ui.continue_pressed.connect(_on_continue_pressed)
	ui.restart_pressed.connect(_on_restart_pressed)
	ui.free_roam_pressed.connect(_continue_exploring)
	ui.journal_closed.connect(_close_journal)
	ui.load_requested.connect(_load_game)
	ui.pause_action.connect(_on_pause_action)
	ui.pause_cancel.connect(_on_pause_cancel)
	visual_style=VisualStyle.new()
	visual_style.name="VisualStyle"
	add_child(visual_style)
	visual_style.configure(self)
	audio=GameAudio.new()
	audio.name="GameAudio"
	add_child(audio)
	audio.configure(player,ui)
	_refresh_hud()
	home_camera=HomeCamera.new()
	home_camera.name="HomeCamera"
	add_child(home_camera)
	home_camera.setup(player)
	ui.show_home(not save_manager.read().is_empty(),save_manager.summary())

func _refresh_hud() -> void:
	if school_active and is_instance_valid(school):
		ui.update_school_hud(quiz.grade,school.tasks_done(),school.objective())
		return
	ui.update_hud(quiz.grade,quiz.score,quiz.collected,quest_npcs.size(),side_manager.completed,side_npcs.size(),side_manager.xp)
	var obj:Dictionary=side_manager.objective(side_manager.selected)
	ui.set_side_tracker(str(obj.get("label","")))

func _on_side_changed(id:int) -> void:
	if side_manager.state(id)==SideQuests.COMPLETED and side_manager.selected==id:
		side_manager.selected=-1
		for i in range(side_npcs.size()):
			if side_manager.state(i) in [SideQuests.ACTIVE,SideQuests.READY]:
				side_manager.selected=i
				break
	elif side_manager.state(id)==SideQuests.READY:
		side_manager.selected=id
	if is_instance_valid(audio):
		if side_manager.state(id)==SideQuests.READY:audio.play_effect("quest_ready",.52)
		elif side_manager.state(id)==SideQuests.COMPLETED:audio.play_effect("quest_done",.60)
	_refresh_hud()
	map.track_side(side_manager.selected)

func _physics_process(_delta:float) -> void:
	if school_active:
		var spring:SpringArm3D=player.get_node("CameraRig/SpringArm3D")
		var local_z:float=school.to_local(player.global_position).z
		var target_length:float=3.2 if local_z< -5.30 else 4.9
		spring.spring_length=lerpf(spring.spring_length,target_length,1-exp(-9.0*_delta))
		_school_physics()
		return
	nearest=null
	var best:=2.75*2.75
	if player.controls_enabled and player.is_on_floor() and not closing:
		last_grounded_position=player.global_position
		side_manager.check_visit(player.global_position)
		for npc in citizens:
			var delta:Vector3=npc.global_position-player.global_position
			var distance:=delta.length_squared()
			if distance<best and absf(delta.y)<1.1:
				var q:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3(0,1.1,0),npc.global_position+Vector3(0,1.1,0),1)
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					best=distance
					nearest=npc
	for npc in citizens:npc.set_hint(npc==nearest)
	ui.set_interact_hint(nearest.citizen_name if nearest!=null else "")

func _school_physics() -> void:
	nearest=null
	nearest_litter=-1
	if player.controls_enabled and player.is_on_floor() and not closing:
		last_grounded_position=player.global_position
		if school.can_exit(player.global_position):
			_start_city(true)
			return
		var local:Vector3=school.to_local(player.global_position)
		if absf(local.x)>21.9 or local.z < -21.9 or local.z>23.0:
			player.global_position=school.to_global(SchoolCampus.SPAWN)
			player.reset_motion_state()
		var best:=2.75*2.75
		for npc in school.npcs:
			var delta:Vector3=npc.global_position-player.global_position
			var d:float=delta.length_squared()
			if d<best and absf(delta.y)<1.1:
				var q:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3(0,1.1,0),npc.global_position+Vector3(0,1.1,0),1)
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					best=d
					nearest=npc
		nearest_litter=school.nearest_litter(player.global_position)
	for npc in school.npcs:npc.set_hint(false)
	if nearest_litter>=0:ui.prompt.text="F  |  Ambil kertas sampah"
	else:ui.set_interact_hint(nearest.citizen_name if nearest!=null else "")

func _unhandled_input(event:InputEvent) -> void:
	if event.is_echo():return
	if school_active and player.controls_enabled and not closing:
		if event.is_action_pressed("talk") and nearest_litter>=0:
			get_viewport().set_input_as_handled()
			if school.collect_litter(nearest_litter):
				audio.play_effect("ui_click",.42)
				_refresh_hud()
			return
		if event.is_action_pressed("quest_journal") or event.is_action_pressed("open_map"):
			get_viewport().set_input_as_handled()
			player.controls_enabled=false
			player.velocity.x=0
			player.velocity.z=0
			ui.show_school_journal(school.map_text() if event.is_action_pressed("open_map") else school.journal(),school.tasks_done(),event.is_action_pressed("open_map"))
			return
	if player.controls_enabled and nearest!=null and event.is_action_pressed("talk") and not closing:
		get_viewport().set_input_as_handled()
		_begin_dialogue(nearest)
	elif player.controls_enabled and event.is_action_pressed("quest_journal"):
		get_viewport().set_input_as_handled()
		player.controls_enabled=false
		player.velocity.x=0
		player.velocity.z=0
		ui.show_journal(side_manager.journal_text(),side_manager.completed,side_npcs.size(),side_manager.xp)

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var escape:bool=event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE
		var journal:bool=event.keycode==KEY_J or event.physical_keycode==KEY_J
		if active_npc!=null and not closing and escape:
			get_viewport().set_input_as_handled()
			_end_dialogue()
		elif ui.mode=="journal" and (escape or journal or (school_active and (event.keycode==KEY_M or event.physical_keycode==KEY_M))):
			get_viewport().set_input_as_handled()
			_close_journal()
		elif escape and player.controls_enabled and not ui.modal_active and not map.map_open and not closing:
			get_viewport().set_input_as_handled()
			_pause_game()

func _close_journal() -> void:
	if ui.mode!="journal":return
	ui.close_modal()
	player.controls_enabled=true

func _on_grade_selected(grade:int) -> void:
	if not quiz.start_game(grade,quest_npcs.size()):
		ui.show_error("Bank soal belum lengkap. Periksa data/questions.json.")
		return
	_start_school(grade)

func _dispose_school() -> void:
	if is_instance_valid(school):
		remove_child(school)
		school.queue_free()
	school=null
	school_active=false

func _create_school(grade:int) -> void:
	_dispose_school()
	school=SchoolScene.instantiate()
	add_child(school)
	school.configure(grade,visual_style)
	school_active=true
	map.map_open=false
	map.screen.hide()
	map.mini.hide()
	map.location_label.hide()
	map._clear_waypoint()

func _start_school(grade:int) -> void:
	_create_school(grade)
	player.global_position=school.to_global(SchoolCampus.SPAWN)
	player.get_node("CameraRig/SpringArm3D").spring_length=3.2
	player.rig.rotation.y=0
	player.visual.rotation.y=0
	player.reset_motion_state()
	last_grounded_position=player.global_position
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	ui.close_modal()
	player.controls_enabled=true
	school.play_bell()
	_refresh_hud()

func _start_city(announce:bool=false) -> void:
	# Dipanggil setelah pemain berjalan melewati gerbang; tes regresi kota juga memakai entry ini.
	player.controls_enabled=false
	nearest=null
	nearest_litter=-1
	_dispose_school()
	player.global_position=Vector3(0,.05,0)
	player.get_node("CameraRig/SpringArm3D").spring_length=4.9
	player.rig.rotation.y=0
	player.visual.rotation.y=0
	player.reset_motion_state()
	last_grounded_position=player.global_position
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	map._clear_waypoint()
	map._set_waypoint(quest_npcs[0].global_position)
	_refresh_hud()
	if announce:
		audio.play_effect("quest_done",.62)
		ui.show_city_intro()
	else:
		ui.close_modal()
		player.controls_enabled=true

func _begin_dialogue(npc:CharacterBody3D) -> void:
	if active_npc!=null or closing:return
	active_npc=npc
	player.controls_enabled=false
	player.velocity.x=0
	player.velocity.z=0
	player.begin_conversation(npc.global_position)
	npc.begin_talk(player.global_position)
	camera.begin(player,npc)
	if school_active:
		_show_school_conversation(school.greeting(npc),true)
		return
	var greeting:String=npc.profile.get("greeting",npc.dialogue)
	var delivered:String=side_manager.on_npc_talk(npc)
	if delivered!="":greeting=delivered+"\n"+greeting
	elif npc.quest_completed:greeting="Senang bertemu lagi! Terima kasih sudah menyelesaikan tantangan dariku."
	elif npc.side_index>=0:
		match side_manager.state(npc.side_index):
			SideQuests.ACTIVE:greeting="Misi kita masih berlangsung. Lihat petunjuk tujuan pada jurnal J."
			SideQuests.READY:greeting="Kamu sudah memenuhi tujuan! Silakan laporkan misi kepadaku."
			SideQuests.COMPLETED:greeting="Terima kasih telah menyelesaikan misiku!"
	_show_conversation(greeting,true)

func _show_conversation(message:String,animate:bool=false) -> void:
	if active_npc==null:return
	var npc=active_npc
	var available:bool=npc.quest_index>=0 and not npc.quest_completed
	var completed:bool=npc.quest_completed
	var side_option:String=side_manager.option(npc.side_index) if npc.side_index>=0 else ""
	var side_status:String=side_manager.status_text(npc.side_index) if npc.side_index>=0 else ""
	var ordinary:bool=npc.quest_index<0 and npc.side_index<0
	ui.show_dialogue(npc.citizen_name,npc.profile.get("role","Warga Kota Ilmu"),message,available,completed,animate,side_option,side_status,npc.read_topics,ordinary)
	npc.gesture()
	audio.dialogue_voice(message,npc.citizen_name)

func _show_school_conversation(message:String,animate:bool=false) -> void:
	if active_npc==null:return
	ui.show_school_dialogue(active_npc.citizen_name,active_npc.profile.get("role","Warga sekolah"),message,school.choices(active_npc),animate)
	active_npc.gesture()
	audio.dialogue_voice(message,active_npc.citizen_name)

func _on_dialogue_selected(index:int) -> void:
	if active_npc==null or closing or ui.mode!="dialogue":return
	if school_active:
		if index==3:
			_end_dialogue()
			return
		var before:int=school.tasks_done()
		var action:Dictionary=school.interact(active_npc,index)
		if action.has("question"):
			ui.show_question(action["question"],active_npc.citizen_name)
		elif action.has("message"):
			_show_school_conversation(action["message"])
		if school.tasks_done()>before:
			audio.play_effect("quest_done",.55)
			if school.all_done():_finish_school_dialogue_after(1.25)
		_refresh_hud()
		return
	var npc=active_npc
	match index:
		0:
			if npc.read_topics.has(0):return
			npc.read_topics.append(0)
			_show_conversation(str(npc.profile.get("about","Aku "+npc.citizen_name+". Aku senang menyambut petualang baru.")))
		1:
			if npc.read_topics.has(1):return
			npc.read_topics.append(1)
			_show_conversation(str(npc.profile.get("district",npc.dialogue)))
		2:
			if npc.side_index>=0:
				# Hanya menerima atau melapor; progres aktif terlihat di jurnal J.
				if side_manager.option(npc.side_index).is_empty():return
				_show_conversation(side_manager.interact(npc.side_index))
			elif npc.quest_index<0:
				if npc.read_topics.has(2):return
				npc.read_topics.append(2)
				_show_conversation("Cari tanda seru emas untuk tantangan utama atau tanda tanya biru untuk side quest. Buka peta M, dan jurnal J untuk melihat progres sampingan.")
			elif not npc.quest_completed:
				var question:Dictionary=quiz.question_for_quest(npc.quest_index)
				if not question.is_empty():ui.show_question(question,npc.citizen_name)
		3:_end_dialogue()


func _on_answer_selected(index:int) -> void:
	if active_npc==null or closing or ui.mode!="quiz":return
	if school_active:
		var result:Dictionary=school.submit(index)
		if result.is_empty():return
		ui.show_school_feedback(result)
		audio.play_effect("correct" if result["correct"] else "try_again",.54)
		if school.all_done():_finish_school_dialogue_after(2.15)
		_refresh_hud()
		return
	var result:Dictionary=quiz.submit_answer(index)
	if result.is_empty():return
	active_npc.complete_quest()
	active_npc.gesture()
	ui.show_feedback(result)
	audio.play_effect("correct" if result["correct"] else "try_again",.54)
	_refresh_hud()

func _on_continue_pressed() -> void:
	if ui.mode=="city_intro":
		_continue_exploring()
		return
	if school_active and ui.mode=="feedback" and active_npc!=null:
		if school.all_done() and not school.dismissal.started:_end_dialogue()
		else:_show_school_conversation(school.greeting(active_npc))
		return
	if ui.mode!="feedback" or not quiz.answered:return
	if quiz.collected>=quiz.total_quests and not main_finished_announced:
		_end_dialogue(true)
	else:_show_conversation("Terima kasih sudah mencoba! Kamu boleh bertanya lagi atau melanjutkan petualangan.")

func _finish_school_dialogue_after(seconds:float) -> void:
	# Tampilkan ucapan/feedback, lalu tutup dialog otomatis untuk adegan bel.
	var current_school:=school
	await get_tree().create_timer(seconds,false).timeout
	if school_active and school==current_school and school.all_done() and not school.dismissal.started and active_npc!=null and not closing:_end_dialogue()

func _end_dialogue(finished:bool=false) -> void:
	if active_npc==null or closing:return
	closing=true
	var npc=active_npc
	active_npc=null
	npc.end_talk()
	player.end_conversation()
	ui.begin_return()
	await camera.end(player)
	closing=false
	if school_active:
		school.question_index=-1
		school._refresh()
		ui.close_modal()
		if school.all_done() and not school.dismissal.started:school.dismissal.begin()
		else:player.controls_enabled=true
		return
	if not main_finished_announced and (finished or quiz.collected>=quiz.total_quests):
		main_finished_announced=true
		ui.show_finish(quiz.score,quiz.total_quests*10,side_manager.completed,side_npcs.size(),side_manager.xp)
	else:
		ui.close_modal()
		player.controls_enabled=true

func _continue_exploring() -> void:
	ui.close_modal()
	player.controls_enabled=true

func _on_restart_pressed() -> void:
	_return_main_menu()

func _pause_game() -> void:
	if get_tree().paused or quiz.grade==0 or ui.modal_active or map.map_open or closing:return
	player.controls_enabled=false
	player.velocity.x=0
	player.velocity.z=0
	nearest=null
	ui.set_interact_hint("")
	# Peta berada pada CanvasLayer yang lebih tinggi. Sembunyikan sebelum prosesnya ikut dijeda.
	map.mini.hide()
	map.location_label.hide()
	get_tree().paused=true
	_show_pause()

func _show_pause(notice:String="") -> void:
	ui.show_pause(not save_manager.read().is_empty(),save_manager.summary(),notice)

func _resume_game() -> void:
	if not get_tree().paused:return
	ui.close_modal()
	player.controls_enabled=true
	get_tree().paused=false

func _on_pause_cancel() -> void:
	if ui.mode=="pause":_resume_game()
	elif ui.mode in ["pause_load","pause_menu"]:_show_pause()

func _on_pause_action(index:int) -> void:
	match ui.mode:
		"pause":
			match index:
				0:_resume_game()
				1:
					if _save_game():_show_pause("Game berhasil disimpan.")
					else:
						var err:String=save_manager.last_error
						_show_pause()
						ui.show_error(err)
				2:
					if not save_manager.read().is_empty():ui.show_load_confirm(save_manager.summary())
				3:ui.show_menu_confirm()
		"pause_load":
			if index==0:_load_game()
			else:_show_pause()
		"pause_menu":
			match index:
				0:
					if _save_game():_return_main_menu()
					else:ui.show_error(save_manager.last_error)
				1:_return_main_menu()
				2:_show_pause()

func _npc_key(npc:Node) -> String:
	if npc.quest_index>=0:return "main_"+str(npc.quest_index)
	if npc.side_index>=0:return "side_"+str(npc.side_index)
	return "citizen_"+str(npc.citizen_name)

func _vec(v:Vector3) -> Array:
	return [v.x,v.y,v.z]

func _from_vec(data:Array) -> Vector3:
	return Vector3(float(data[0]),float(data[1]),float(data[2]))

func _save_game() -> bool:
	if quiz.grade not in [4,5,6] or active_npc!=null or closing:
		save_manager.last_error="Simpan saat berada di luar percakapan."
		return false
	var position_to_save:Vector3=player.global_position if player.is_on_floor() else last_grounded_position
	var school_data:Dictionary=school.snapshot(position_to_save) if school_active else {}
	if school_active:position_to_save=Vector3(0,.05,0)
	position_to_save.x=clampf(position_to_save.x,-124.5,124.5)
	position_to_save.z=clampf(position_to_save.z,-124.5,124.5)
	position_to_save.y=clampf(position_to_save.y,.05,18.0)
	var topics:Dictionary={}
	for npc in citizens:topics[_npc_key(npc)]=npc.read_topics.duplicate()
	var track_name:String=_npc_key(map.tracked_npc) if is_instance_valid(map.tracked_npc) else ""
	var data:Dictionary={
		"version":SaveStore.VERSION,
		"saved_at":Time.get_datetime_string_from_system().replace("T"," "),
		"grade":quiz.grade,
		"score":quiz.score,
		"completed_main":quiz.completed_quests.duplicate(),
		"side_states":side_manager.states.duplicate(),
		"side_selected":side_manager.selected,
		"topics":topics,
		"position":_vec(position_to_save),
		"yaw":wrapf(player.rig.rotation.y,-PI,PI),
		"pitch":player.get_node("CameraRig/SpringArm3D").rotation.x,
		"facing":wrapf(player.visual.rotation.y,-PI,PI),
		"finished_announced":main_finished_announced,
		"waypoint":{"active":map.waypoint_active,"position":_vec(map.waypoint),"side":map.tracked_side,"npc":track_name}
	}
	if school_active:data["school"]=school_data
	return save_manager.write(data)

func _safe_spawn(saved:Vector3) -> Vector3:
	# Jika NPC/mobil kebetulan ada di lokasi save, pilih titik kosong terdekat.
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=player.get_node("CollisionShape3D").shape
	q.collision_mask=13
	q.exclude=[player.get_rid()]
	var center:Vector3=player.get_node("CollisionShape3D").position
	for ring in range(0,7):
		for j in range(8 if ring>0 else 1):
			var p:=saved+Vector3(cos(j*TAU/8)*ring*.7,0,sin(j*TAU/8)*ring*.7)
			if absf(p.x)>124.5 or absf(p.z)>124.5:continue
			q.transform=Transform3D(Basis.IDENTITY,p+center)
			if get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return p
	return Vector3(0,.05,0)

func _load_game() -> void:
	var data:Dictionary=save_manager.read()
	if data.is_empty():
		ui.show_error(save_manager.last_error)
		return
	if not quiz.start_game(int(data["grade"]),quest_npcs.size()):
		ui.show_error("Bank soal berubah atau save tidak sesuai dengan versi permainan.")
		return
	player.controls_enabled=false
	quiz.completed_quests.clear()
	for i in data["completed_main"]:quiz.completed_quests.append(int(i))
	quiz.collected=quiz.completed_quests.size()
	quiz.score=int(data["score"])
	for npc in quest_npcs:
		npc.quest_completed=quiz.completed_quests.has(npc.quest_index)
		npc._refresh_marker()
	side_manager.states.clear()
	side_manager.xp=0
	side_manager.completed=0
	for i in range(side_npcs.size()):
		var state:int=int(data["side_states"][i])
		side_manager.states.append(state)
		side_npcs[i].set_side_state(state)
		if state==SideQuests.COMPLETED:
			side_manager.completed+=1
			side_manager.xp+=int(side_manager.definitions[i]["reward"])
	side_manager.selected=int(data["side_selected"])
	for npc in citizens:
		npc.read_topics.clear()
		for id in data["topics"].get(_npc_key(npc),[]):
			if not npc.read_topics.has(int(id)):npc.read_topics.append(int(id))
	main_finished_announced=bool(data["finished_announced"]) or quiz.collected>=quiz.total_quests
	var saved_position:=_from_vec(data["position"])
	saved_position.y=maxf(.05,saved_position.y)
	if data.has("school"):
		_create_school(int(data["grade"]))
		player.global_position=school.restore(data["school"])
		player.get_node("CameraRig/SpringArm3D").spring_length=3.2 if school.to_local(player.global_position).z< -5.3 else 4.9
		# Periksa tempat berpijak saat memuat save sekolah. Lokasi tak aman kembali ke kelas.
		var q:=PhysicsShapeQueryParameters3D.new()
		q.shape=player.get_node("CollisionShape3D").shape
		q.collision_mask=13
		q.exclude=[player.get_rid()]
		q.transform=Transform3D(Basis.IDENTITY,player.global_position+player.get_node("CollisionShape3D").position)
		if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
			player.global_position=school.to_global(SchoolCampus.SPAWN)
	else:
		_dispose_school()
		player.global_position=_safe_spawn(saved_position)
		player.get_node("CameraRig/SpringArm3D").spring_length=4.9
	player.reset_motion_state()
	player.rig.rotation.y=wrapf(float(data["yaw"]),-PI,PI)
	player.visual.rotation.y=wrapf(float(data["facing"]),-PI,PI)
	player.get_node("CameraRig/SpringArm3D").rotation.x=clampf(float(data["pitch"]),deg_to_rad(-55),deg_to_rad(-8))
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	last_grounded_position=player.global_position
	map.map_open=false
	map.screen.hide()
	map._clear_waypoint()
	var wp:Dictionary=data["waypoint"]
	if wp["active"] and not school_active:
		if int(wp["side"])>=0 and not side_manager.objective(int(wp["side"])).is_empty():
			map.track_side(int(wp["side"]))
		else:
			map.waypoint=_from_vec(wp["position"])
			map.waypoint_active=true
			for npc in citizens:
				if _npc_key(npc)==str(wp["npc"]):
					map.tracked_npc=npc
					map.waypoint=npc.global_position
					break
			map.marker.global_position=map.waypoint+Vector3(0,4,0)
			map.marker.show()
	_refresh_hud()
	ui.close_modal()
	get_tree().paused=false
	player.controls_enabled=true
	if school_active and school.all_done() and not school.dismissal.started:school.dismissal.begin()

func _return_main_menu() -> void:
	get_tree().paused=false
	get_tree().reload_current_scene()

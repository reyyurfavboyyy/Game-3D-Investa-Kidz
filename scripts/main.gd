extends Node3D
const Difficulty=preload("res://scripts/difficulty.gd")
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
const DayCycle=preload("res://scripts/day_cycle.gd")
const LearningMinigames=preload("res://scripts/learning_minigames.gd")
const LearningRecord=preload("res://scripts/learning_record.gd")
const WardrobeManager=preload("res://scripts/wardrobe_manager.gd")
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
var daily:Node3D
var nearest_litter:=-1
var side_manager
var traffic_control
var save_manager=SaveStore.new()
var audio:Node
var last_grounded_position:=Vector3(0,.05,0)
var closing:=false
var main_finished_announced:=false
var profiles:Array=[]
var city_history:Array=[]
var restart_grade:=0
var unlock_free_play:=false
var learning:CanvasLayer
var learning_record=LearningRecord.new()
var active_learning_kind:=""
var class_session:=false
var class_transition:=false
var class_token:=0
var wardrobe:Node
const DAILY_ALLOWANCE:=10000
const CANTEEN_PRICES:Dictionary={"roti":3000,"susu":4000,"air":2000,"pisang":2500}
var pocket_money:=DAILY_ALLOWANCE
var canteen_purchases:Dictionary={}
var lunchbox:=preload("res://scripts/lunchbox.gd").new()
# Permintaan otomatis digabung jika masih berada di percakapan atau transisi.
var autosave_pending:=false
var autosave_backgrounded:=false
var close_requested:=false
var leaving_game:=false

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
	for npc in citizens:npc.configure_city_avatar()
	map.side_npcs=side_npcs
	traffic_control=TrafficControl.new()
	traffic_control.name="TrafficControl"
	add_child(traffic_control)
	traffic_control.configure($WorldExpansion/RoadNetwork)
	camera=DialogueCamera.new()
	camera.name="DialogueCamera"
	add_child(camera)
	ui.grade_selected.connect(_on_grade_selected)
	ui.story_action.connect(_story_action)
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
	daily=DayCycle.new()
	daily.name="DayCycle"
	add_child(daily)
	daily.configure(self)
	wardrobe=WardrobeManager.new()
	wardrobe.name="WardrobeManager"
	add_child(wardrobe)
	wardrobe.configure(self)
	lunchbox.name="Lunchbox"
	add_child(lunchbox)
	lunchbox.configure(self)
	ui.wardrobe_selected.connect(wardrobe.choose)
	learning=LearningMinigames.new()
	learning.name="LearningMinigames"
	add_child(learning)
	learning.completed.connect(_on_learning_completed)
	learning.cancelled.connect(_on_learning_cancelled)
	daily.before_sleep=_show_before_sleep
	_extend_school_boundary()
	ui.day_rest_selected.connect(daily.rest_choice)
	_refresh_hud()
	home_camera=HomeCamera.new()
	home_camera.name="HomeCamera"
	add_child(home_camera)
	home_camera.setup(player)
	ui.show_home(not save_manager.read().is_empty(),save_manager.summary())
	# Pegang permintaan tutup jendela agar penyimpanan sempat selesai.
	get_tree().auto_accept_quit=false

func _notification(what:int) -> void:
	if not is_node_ready() or not is_inside_tree():return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_request_window_close()
		NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED:
			# Desktop dapat mengirim fokus hilang dan pause untuk peristiwa yang sama.
			if not autosave_backgrounded:
				autosave_backgrounded=true
				_request_autosave()
		NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED:
			autosave_backgrounded=false
			_flush_autosave()

func _process(_delta:float) -> void:
	if close_requested:_continue_window_close()
	elif autosave_pending:_flush_autosave()

func _has_game_session() -> bool:
	# Menu awal (termasuk pilihan level/pengaturan) tidak boleh menimpa slot.
	return not leaving_game and is_instance_valid(daily) and daily.active and is_instance_valid(quiz) and quiz.grade in [4,5,6] and is_instance_valid(ui) and is_instance_valid(ui.home) and not ui.home.visible

func _can_save_game() -> bool:
	if not _has_game_session() or not is_instance_valid(learning) or not is_instance_valid(wardrobe):return false
	if lunchbox.eating or active_npc!=null or closing or class_session or class_transition or daily.sleeping or learning.active or wardrobe.transitioning:return false
	if daily.home_active and not is_instance_valid(daily.interior):return false
	if school_active:
		if not is_instance_valid(school) or not is_instance_valid(school.dismissal) or school.dismissal.cinematic:return false
	if is_instance_valid(school) and is_instance_valid(school.canteen) and school.canteen.shop_active:return false
	return true

func _request_autosave() -> void:
	if not _has_game_session():return
	autosave_pending=true
	_flush_autosave()

func _flush_autosave() -> void:
	if not autosave_pending or not _can_save_game():return
	# Coba sekali ketika aman; kesalahan disk tidak membuka panel pada pemain.
	# Peristiwa autosave berikutnya dapat mencoba kembali tanpa menulis tiap frame.
	autosave_pending=false
	if not _save_game():push_warning("Penyimpanan otomatis gagal: "+save_manager.last_error)

func _request_window_close() -> void:
	if close_requested:return
	if not _has_game_session():
		get_tree().quit()
		return
	close_requested=true
	_request_autosave()
	# Batas waktu nyata jika ada transisi yang tidak selesai. Jangan paksa snapshot
	# keadaan yang tidak aman; file valid sebelumnya tetap dapat digunakan.
	get_tree().create_timer(18.0,true,false,true).timeout.connect(_close_timeout,CONNECT_ONE_SHOT)
	_continue_window_close()

func _continue_window_close() -> void:
	# Batalkan aktivitas yang belum diselesaikan, tetapi pertahankan progres
	# yang sudah dinilai. Animasi/transisi yang sudah dimulai diberi waktu selesai.
	if learning.active:learning.close_activity()
	if is_instance_valid(school) and is_instance_valid(school.canteen) and school.canteen.shop_active:school.canteen.close_shop()
	if daily.sleeping:daily.cancel_sleep_report()
	if not class_transition and class_session and not learning.active:
		if school.period_finished():_finish_class_period()
		else:_leave_class_session()
	elif active_npc!=null and not closing and not learning.active:_end_dialogue()
	if not _can_save_game():return
	_flush_autosave()
	get_tree().quit()

func _close_timeout() -> void:
	if not close_requested:return
	_flush_autosave()
	if autosave_pending:push_warning("Penutupan saat transisi belum aman; memakai save terakhir.")
	get_tree().quit()

func _extend_school_boundary() -> void:
	# Celah pada pagar utara menghubungkan jalan kota dan kampus pada koordinat dunia yang sama.
	var boundary:StaticBody3D=$Boundary
	boundary.get_node("North").disabled=true
	for x in [-75.5,75.5]:
		_boundary_part(boundary,Vector3(x,7.5,-126),Vector3(101,16,1))
	for x in [-24.5,24.5]:
		_boundary_part(boundary,Vector3(x,7.5,-150),Vector3(1,16,48))
	_boundary_part(boundary,Vector3(0,7.5,-173.5),Vector3(49,16,1))

func _boundary_part(parent:StaticBody3D,p:Vector3,size:Vector3) -> void:
	var c:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	c.shape=shape
	c.position=p
	parent.add_child(c)

func _refresh_hud() -> void:
	if school_active and is_instance_valid(school):
		learning_record.school_done=school.tasks_done()
		learning_record.school_total=school.task_total()
		learning_record.school_side_done=school.side_done()
		var period_label:String=school.period_name()
		var objective:String=school.objective()
		if school.period=="recess":
			var seconds:=ceili(school.recess_left)
			period_label+=" %02d:%02d"%[floori(seconds/60.0),seconds%60]
			objective=objective.trim_prefix("Istirahat • ")
			if school.recess_left<=SchoolCampus.RETURN_NOTICE:
				objective="Sebentar lagi masuk kelas!\n"+objective
		ui.update_school_hud(quiz.grade,school.tasks_done(),objective,period_label,school.side_done(),school.task_total())
		if school.period=="recess":ui.hud_label.text+="\nUang saku "+_rupiah(pocket_money)
		return
	var past:int=0
	for entry in city_history:past+=int(entry.get("score",0))
	ui.update_hud(quiz.grade,quiz.score,quiz.collected,quest_npcs.size(),side_manager.completed,side_npcs.size(),side_manager.xp,past+quiz.score)
	var obj:Dictionary=side_manager.objective(side_manager.selected)
	ui.set_side_tracker(str(obj.get("label","")))
	if learning_record.free_play and obj.is_empty():
		var focus:=learning_record.focus_subject(learning_record.recent_days())
		ui.side_tracker.text="Mode bebas • "+("Jelajahi kota" if focus.is_empty() else "Latihan "+focus)
	if is_instance_valid(daily) and daily.commute and not daily.home_active:
		ui.side_tracker.text="Berangkat ke sekolah • Ikuti arah tujuan"
		ui.side_tracker.show()
	if is_instance_valid(daily) and daily.quests_closed() and not daily.home_active:
		ui.side_tracker.text="Misi tutup • Pulang ke rumah untuk istirahat"
		ui.side_tracker.show()
	if is_instance_valid(wardrobe) and wardrobe.change_pending and not daily.home_active:
		ui.side_tracker.text="Misi tutup • Pulang dan ganti baju" if daily.quests_closed() else "Pulang • Simpan tas dan ganti baju"
		ui.side_tracker.show()
	if is_instance_valid(daily) and daily.home_active:
		ui.side_tracker.text="Rumah • Pakai seragam dan bawa tas" if daily.commute else ("Rumah • Simpan tas dan ganti baju" if wardrobe.change_pending else ("Misi tutup • Istirahat di rumah" if daily.quests_closed() else "Rumah • Jelajahi kota atau istirahat"))
		ui.side_tracker.show()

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
	if lunchbox.eating:return
	if is_instance_valid(daily) and daily.home_active:
		nearest=null
		nearest_litter=-1
		player.get_node("CameraRig/SpringArm3D").spring_length=2.65
		if player.controls_enabled and player.is_on_floor():last_grounded_position=player.global_position
		ui.prompt.text=daily.context_action() if player.controls_enabled else ""
		return
	if school_active:
		var spring:SpringArm3D=player.get_node("CameraRig/SpringArm3D")
		var local_z:float=school.to_local(player.global_position).z
		var target_length:float=3.2 if local_z< -5.30 else 4.9
		spring.spring_length=lerpf(spring.spring_length,target_length,1-exp(-9.0*_delta))
		_school_physics()
		return
	if is_instance_valid(school) and daily.commute and player.controls_enabled:
		var q:Vector3=school.to_local(player.global_position)
		if q.z<20.0 and q.z>17.0 and absf(q.x)<2.8:
			_enter_school_from_city()
			return
	nearest=null
	var best:=2.75*2.75
	if player.controls_enabled and player.is_on_floor() and not closing:
		last_grounded_position=player.global_position
		if not daily.commute and not daily.return_home_required():side_manager.check_visit(player.global_position)
		for npc in citizens:
			if daily.return_home_required() or npc.city_home_state!=0:continue
			var delta:Vector3=npc.global_position-player.global_position
			var distance:=delta.length_squared()
			if distance<best and absf(delta.y)<1.1:
				var q:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3(0,1.1,0),npc.global_position+Vector3(0,1.1,0),1)
				if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					best=distance
					nearest=npc
	for npc in citizens:npc.set_hint(npc==nearest)
	if is_instance_valid(daily) and daily.near_house() and player.controls_enabled:ui.prompt.text=daily.context_action()
	else:ui.set_interact_hint(nearest.citizen_name if nearest!=null else "")

func _school_physics() -> void:
	nearest=null
	nearest_litter=-1
	if player.controls_enabled and player.is_on_floor() and not closing and not class_transition:
		last_grounded_position=player.global_position
		if school.can_exit(player.global_position):
			_start_city(true)
			return
		var local:Vector3=school.to_local(player.global_position)
		if absf(local.x)>21.9 or local.z < -21.9 or local.z>23.0:
			player.global_position=school.to_global(SchoolCampus.SPAWN)
			player.reset_motion_state()
		if school.period=="recess":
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
	if not player.controls_enabled or class_session or class_transition:ui.prompt.text=""
	elif not school.all_done() and school.classroom.near_seat():
		ui.prompt.text="F  |  Duduk dan mulai pelajaran" if school.period!="recess" else "F  |  Akhiri istirahat dan duduk"
	elif lunchbox.quick_ready():ui.prompt.text=lunchbox.prompt()
	elif school.period=="recess" and school.canteen.near_counter(player):ui.prompt.text="F  |  Jajan di kantin"
	elif nearest_litter>=0:ui.prompt.text="F  |  Ambil "+school.item_name
	else:ui.set_interact_hint(nearest.citizen_name if nearest!=null else "")

func _unhandled_input(event:InputEvent) -> void:
	if event.is_echo():return
	if is_instance_valid(daily) and player.controls_enabled and not closing:
		if event.is_action_pressed("talk") and (daily.home_active or daily.near_house()):
			get_viewport().set_input_as_handled()
			daily.interact()
			return
		if not school_active and not daily.home_active and event is InputEventKey and event.pressed and (event.keycode==KEY_G or event.physical_keycode==KEY_G):
			daily.track_school()
			get_viewport().set_input_as_handled()
			return
		if not school_active and not daily.home_active and event is InputEventKey and event.pressed and (event.keycode==KEY_H or event.physical_keycode==KEY_H):
			daily.track_house()
			get_viewport().set_input_as_handled()
			return
	if school_active and player.controls_enabled and not closing:
		if event.is_action_pressed("talk") and lunchbox.quick_ready():
			get_viewport().set_input_as_handled()
			lunchbox.consume(lunchbox.held)
			return
		if event.is_action_pressed("talk") and not class_transition and not school.all_done() and school.classroom.near_seat():
			get_viewport().set_input_as_handled()
			_start_class_session()
			return
		if event.is_action_pressed("talk") and school.period=="recess" and school.canteen.near_counter(player):
			get_viewport().set_input_as_handled()
			_open_canteen()
			return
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
			ui.show_school_journal(school.map_text() if event.is_action_pressed("open_map") else school.journal(),school.tasks_done(),event.is_action_pressed("open_map"),school.task_total())
			return
	if player.controls_enabled and daily.home_active and event.is_action_pressed("quest_journal"):
		get_viewport().set_input_as_handled()
		_show_home_report()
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
	if is_instance_valid(learning) and learning.active:return
	if event is InputEventKey and event.pressed and not event.echo:
		var escape:bool=event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE
		var journal:bool=event.keycode==KEY_J or event.physical_keycode==KEY_J
		var box_key:bool=event.keycode==KEY_B or event.physical_keycode==KEY_B
		if ui.mode=="lunchbox" and (escape or box_key):
			get_viewport().set_input_as_handled()
			lunchbox.choose(-1)
		elif box_key and player.controls_enabled:
			lunchbox.open_box()
			if ui.mode=="lunchbox":get_viewport().set_input_as_handled()
		elif escape and ui.mode in ["story_level","story_confirm","home_confirm"]:
			get_viewport().set_input_as_handled()
			_story_action(3 if ui.mode=="story_level" else 0)
		elif escape and ui.mode=="wardrobe":
			get_viewport().set_input_as_handled()
			wardrobe.cancel_menu()
		elif class_session and not class_transition and escape:
			get_viewport().set_input_as_handled()
			if school.period_finished():_finish_class_period()
			else:_leave_class_session()
		elif escape and ui.mode=="daily_rest":
			get_viewport().set_input_as_handled()
			daily.rest_choice(1)
		elif ui.mode=="learning_report" and (escape or journal):
			get_viewport().set_input_as_handled()
			ui.close_modal()
			player.controls_enabled=true
		elif active_npc!=null and not closing and escape:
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
	if ui.home.has_save and not save_manager.read().is_empty():
		restart_grade=grade
		ui.show_restart_confirm(grade,true)
		return
	_begin_new_game(grade)

func _begin_new_game(grade:int) -> void:
	if not quiz.start_game(grade,quest_npcs.size()):
		ui.show_error("Bank soal belum lengkap. Periksa data/questions.json.")
		return
	# Mulai ulang dari rapor tidak melewati reload scene seperti menu pause.
	if daily.sleeping:daily.cancel_sleep_report()
	unlock_free_play=false
	autosave_pending=false
	main_finished_announced=false
	nearest=null
	side_manager.xp=0
	side_manager.completed=0
	side_manager.selected=-1
	side_manager.states.fill(SideQuests.AVAILABLE)
	for npc in citizens:npc.read_topics.clear()
	for npc in side_npcs:npc.set_side_state(SideQuests.AVAILABLE)
	for npc in quest_npcs:
		npc.quest_completed=false
		npc._refresh_marker()
	city_history.clear()
	_reset_canteen_day()
	learning_record.reset(1,0)
	daily.reset_new()
	_start_school(grade)

func _dispose_school() -> void:
	class_token+=1
	class_session=false
	class_transition=false
	if is_instance_valid(school):
		if is_instance_valid(school.canteen) and school.canteen.shop_active:school.canteen.close_shop()
		if is_instance_valid(school.classroom) and school.classroom.seated:school.classroom.release_player()
		remove_child(school)
		school.queue_free()
	school=null
	school_active=false

func _create_school(grade:int) -> void:
	_dispose_school()
	school=SchoolScene.instantiate()
	add_child(school)
	school.configure(grade,visual_style,daily.day)
	visual_style.apply_school(school)
	school.canteen.purchase.connect(_on_canteen_purchase)
	school.canteen.closed.connect(_on_canteen_closed)
	school_active=true
	wardrobe.sync_props()
	map.map_open=false
	map.screen.hide()
	map.minimap.hide()
	map.location_label.hide()
	map._clear_waypoint()

func _prepare_commute() -> void:
	# Catat hasil kemarin sebelum membuka rangkaian pertanyaan baru.
	learning_record.archive(_current_report())
	if unlock_free_play:
		learning_record.free_play=true
		unlock_free_play=false
		daily.commute=false
	learning_record.next_day(daily.day,side_manager.xp)
	_reset_canteen_day()
	wardrobe.prepare_next_day()
	city_history.append({"round":quiz.round_number,"score":quiz.score,"completed":quiz.completed_quests.duplicate()})
	quiz.start_game(quiz.grade,quest_npcs.size(),daily.day)
	main_finished_announced=false
	for npc in quest_npcs:
		npc.quest_completed=false
		npc._refresh_marker()
	_create_school(quiz.grade)
	school_active=false
	if learning_record.free_play:school.open_after_school()
	else:school.open_for_arrival()
	map._clear_waypoint()
	_refresh_hud()

func _enter_school_from_city() -> void:
	daily.commute=false
	school_active=true
	wardrobe.begin_school_day()
	school.lock_for_class()
	map._clear_waypoint()
	map.minimap.hide()
	map.location_label.hide()
	for npc in citizens:npc.set_hint(false)
	for npc in school.npcs:npc.set_hint(false)
	daily._update_display(true)
	_refresh_hud()

func _start_school(grade:int) -> void:
	daily.morning()
	wardrobe.begin_school_day()
	_create_school(grade)
	player.global_position=school.to_global(school.classroom.APPROACH)
	player.get_node("CameraRig/SpringArm3D").spring_length=3.2
	player.rig.rotation.y=0
	player.visual.rotation.y=0
	player.reset_motion_state()
	last_grounded_position=player.global_position
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	ui.close_modal()
	player.controls_enabled=true
	school.play_bell()
	daily._update_display(true)
	_refresh_hud()

func _start_city(announce:bool=false) -> void:
	# Dipanggil setelah pemain berjalan melewati gerbang; tes regresi kota juga memakai entry ini.
	player.controls_enabled=false
	nearest=null
	nearest_litter=-1
	# Jangan hapus kampus atau teleport saat keluar. Seluruh kota tetap berada pada dunia yang sama.
	school_active=false
	wardrobe.start_city(announce)
	daily.city_arrival()
	if not is_instance_valid(school):
		_create_school(quiz.grade if quiz.grade>0 else 4)
		school_active=false
	if not announce:
		school.open_after_school()
		player.global_position=Vector3(0,.05,0)
	player.get_node("CameraRig/SpringArm3D").spring_length=4.9
	if not announce:
		player.rig.rotation.y=0
		player.visual.rotation.y=0
	player.reset_motion_state()
	last_grounded_position=player.global_position
	player.get_node("CameraRig/SpringArm3D/Camera3D").make_current()
	map._clear_waypoint()
	if daily.return_home_required():daily.track_house()
	elif side_manager.selected>=0:map.track_side(side_manager.selected)
	else:
		for n in quest_npcs:
			if not n.quest_completed:
				map._set_waypoint(n.global_position)
				break
	_refresh_hud()
	if announce:
		audio.play_effect("quest_done",.62)
		ui.show_city_intro(daily.day)
	else:
		ui.close_modal()
		player.controls_enabled=true

func _begin_dialogue(npc:CharacterBody3D) -> void:
	if active_npc!=null or closing:return
	if not school_active and (daily.return_home_required() or npc.city_home_state!=0):return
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
	var delivered:String=side_manager.on_npc_talk(npc) if not daily.commute and not daily.return_home_required() else ""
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
	var available:bool=npc.quest_index>=0 and not npc.quest_completed and not daily.commute and not daily.return_home_required()
	var completed:bool=npc.quest_completed
	var side_option:String=side_manager.option(npc.side_index) if npc.side_index>=0 and not daily.commute and not daily.return_home_required() else ""
	var side_status:String=side_manager.status_text(npc.side_index) if npc.side_index>=0 else ""
	var ordinary:bool=npc.quest_index<0 and npc.side_index<0
	ui.show_dialogue(npc.citizen_name,npc.profile.get("role","Warga Kota Ilmu"),message,available,completed,animate,side_option,side_status,npc.read_topics,ordinary)
	if available and npc.quest_index in [9,10]:ui.options[2].text="Praktik menyeberang" if npc.quest_index==9 else "Praktik belanja di pasar"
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
		var before:int=school.side_done()
		var action:Dictionary=school.interact(active_npc,index)
		if action.has("message"):_show_school_conversation(action["message"])
		if school.side_done()>before:audio.play_effect("quest_done",.55)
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
			if daily.commute or daily.return_home_required():return
			if npc.side_index>=0:
				# Hanya menerima atau melapor; progres aktif terlihat di jurnal J.
				if side_manager.option(npc.side_index).is_empty():return
				_show_conversation(side_manager.interact(npc.side_index))
			elif npc.quest_index<0:
				if npc.read_topics.has(2):return
				npc.read_topics.append(2)
				_show_conversation("Cari tanda seru emas untuk tantangan utama atau tanda tanya biru untuk side quest. Buka peta M, dan jurnal J untuk melihat progres sampingan.")
			elif not npc.quest_completed:
				var practice:String="market" if npc.quest_index==10 else ("crossing" if npc.quest_index==9 else "")
				if practice!="" and _open_learning(practice):return
				var question:Dictionary=quiz.question_for_quest(npc.quest_index)
				if not question.is_empty():ui.show_question(question,npc.citizen_name)
		3:_end_dialogue()


func _on_answer_selected(index:int) -> void:
	if (active_npc==null and not class_session) or closing or class_transition or ui.mode!="quiz":return
	if school_active:
		var school_category:String=str(school.bank[str(quiz.grade)][school.question_index].get("category","IPA")) if school.question_index>=0 else "IPA"
		var school_result:Dictionary=school.submit(index)
		if school_result.is_empty():return
		learning_record.record_answer(school_category,bool(school_result["correct"]))
		ui.show_school_feedback(school_result)
		if class_session:ui.primary.text="Lanjut belajar" if not school.period_finished() else "Lanjut ke bel sekolah"
		audio.play_effect("correct" if school_result["correct"] else "try_again",.54)
		if class_session and school.period_finished():_finish_class_after(2.0)
		_refresh_hud()
		return
	if daily.return_home_required():return
	var category:String=str(quiz.current_question.get("category","Pengetahuan Umum"))
	var result:Dictionary=quiz.submit_answer(index)
	if result.is_empty():return
	learning_record.record_answer(category,bool(result["correct"]))
	active_npc.complete_quest()
	active_npc.gesture()
	ui.show_feedback(result)
	audio.play_effect("correct" if result["correct"] else "try_again",.54)
	_refresh_hud()

func _on_continue_pressed() -> void:
	if class_session and not class_transition and ui.mode=="feedback":
		if school.period_finished():_finish_class_period()
		else:_present_class_question()
		return
	if ui.mode=="learning_report":
		ui.close_modal()
		player.controls_enabled=true
		return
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
		_request_autosave()
		return
	if not main_finished_announced and (finished or quiz.collected>=quiz.total_quests):
		main_finished_announced=true
		ui.show_finish(quiz.score,quiz.total_quests*10,side_manager.completed,side_npcs.size(),side_manager.xp)
	else:
		ui.close_modal()
		player.controls_enabled=true
	_request_autosave()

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
	map.minimap.hide()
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
	if not _can_save_game():
		save_manager.last_error="Simpan saat berada di luar percakapan."
		return false
	var position_to_save:Vector3=player.global_position if player.is_on_floor() else last_grounded_position
	var school_data:Dictionary=school.snapshot(position_to_save) if school_active else {}
	var daily_data:Dictionary=daily.snapshot(position_to_save)
	if daily.home_active:position_to_save=daily.home_entrance
	if school_active:position_to_save=Vector3(0,.05,0)
	position_to_save.x=clampf(position_to_save.x,-124.5,124.5)
	position_to_save.z=clampf(position_to_save.z,-172.5,124.5)
	position_to_save.y=clampf(position_to_save.y,.05,18.0)
	var topics:Dictionary={}
	for npc in citizens:topics[_npc_key(npc)]=npc.read_topics.duplicate()
	var track_name:String=_npc_key(map.tracked_npc) if is_instance_valid(map.tracked_npc) else ""
	var data:Dictionary={
		"version":SaveStore.VERSION,
		"saved_at":Time.get_datetime_string_from_system().replace("T"," "),
		"grade":quiz.grade, # ID bank lama, untuk kompatibilitas save.
		"difficulty":Difficulty.key(quiz.grade),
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
	data["daily"]=daily_data
	data["city_round"]=quiz.round_number
	data["city_history"]=city_history.duplicate(true)
	data["learning"]=learning_record.snapshot()
	data["wardrobe"]=wardrobe.snapshot()
	data["canteen"]={"day":daily.day,"balance":pocket_money,"purchases":canteen_purchases.duplicate(true),"lunchbox":lunchbox.snapshot()}
	var saved:bool=save_manager.write(data)
	if saved:autosave_pending=false
	return saved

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
			if absf(p.x)>124.5 or p.z>124.5 or p.z< -172.5 or (p.z< -125 and absf(p.x)>24):continue
			q.transform=Transform3D(Basis.IDENTITY,p+center)
			if get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return p
	return Vector3(0,.05,0)

func _load_game() -> void:
	var data:Dictionary=save_manager.read()
	if data.is_empty():
		ui.show_error(save_manager.last_error)
		return
	if not quiz.start_game(int(data["grade"]),quest_npcs.size(),int(data.get("city_round",1))):
		ui.show_error("Bank soal berubah atau save tidak sesuai dengan versi permainan.")
		return
	autosave_pending=false
	player.controls_enabled=false
	city_history=data.get("city_history",[]).duplicate(true)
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
	var daily_save:Dictionary=data.get("daily",{})
	if daily_save.is_empty() and data.has("school") and bool(data["school"].get("gate_open",false)):daily_save={"day":1,"minute":720.0,"location":"school"}
	daily.restore(daily_save,data.has("school"))
	_restore_canteen(data.get("canteen",{}))
	wardrobe.restore(data.get("wardrobe",{}),data.has("school"),data.get("school",{}))
	# Data baru bersifat opsional; save lama tetap bisa dimuat tanpa rapor fiktif.
	learning_record.restore(data.get("learning",{}),daily.day,side_manager.xp,0 if daily.commute or data.has("school") else 5,8 if daily.commute or data.has("school") and data["school"].get("schedule_version",0)==1 else 5)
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
		_create_school(int(data["grade"]))
		school_active=false
		if daily.commute:school.open_for_arrival()
		else:school.open_after_school()
		if daily.saved_location=="home":daily.enter_home(daily.saved_home_position,true)
		else:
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
	daily._sync_city_schedule(true)
	if daily.commute and not daily.home_active:daily.track_school()
	elif daily.return_home_required() and not daily.home_active:daily.track_house()
	_refresh_hud()
	ui.close_modal()
	get_tree().paused=false
	player.controls_enabled=true
	daily._update_display(true)
	if school_active and school.all_done() and not school.dismissal.started:school.dismissal.begin()

func _return_main_menu() -> void:
	leaving_game=true
	autosave_pending=false
	get_tree().paused=false
	get_tree().reload_current_scene()

# Dua sesi berisi empat latihan. Praktik IPA dan festival menjadi bagian dari pelajaran.
func _school_activity_kind(index:int) -> String:
	if index==1:return "science"
	if index==7 and daily.day>=4 and learning_record.certificate.is_empty():return "festival"
	return ""

func _open_learning(kind:String) -> bool:
	if (active_npc==null and not class_session) or learning.active or class_transition:return false
	if not school_active and (daily.commute or daily.return_home_required()):return false
	active_learning_kind=kind
	ui.mode="learning_activity"
	ui.overlay.hide()
	if learning.open_activity(kind,quiz.grade,daily.day):return true
	active_learning_kind=""
	return false

func _on_learning_cancelled(kind:String) -> void:
	if kind!=active_learning_kind:return
	active_learning_kind=""
	if class_session:
		_leave_class_session()
		return
	if active_npc==null:return
	if school_active:
		school.question_index=-1
		_show_school_conversation("Tidak apa-apa. Latihan bisa dilanjutkan nanti.")
	else:_show_conversation("Tantangan belum selesai. Kamu boleh mencoba lagi.")

func _on_learning_completed(result:Dictionary) -> void:
	var kind:String=str(result.get("kind",""))
	if (active_npc==null and not class_session) or active_learning_kind!=kind or ui.mode!="learning_activity":return
	active_learning_kind=""
	if school_active:
		if not school.complete_practice():return
	else:
		if daily.return_home_required() or daily.commute:return
		if not quiz.complete_practice(active_npc.quest_index):return
		active_npc.complete_quest()
	learning_record.record_activity(result)
	_refresh_hud()
	audio.play_effect("correct",.58)
	var heading:String="Sertifikat Festival Ilmu" if kind=="festival" else "Praktik selesai!"
	var words:String="Kamu telah menyelesaikan tantangan. Terus gunakan ilmu ini dalam kehidupan sehari-hari."
	if kind=="festival":
		words="Selamat! Kamu berhasil menyelesaikan Festival Ilmu pada level %s, Hari %d. Sertifikatmu tersimpan di rapor. Kamu tetap bisa belajar dan menjelajahi kota setelah sekolah."%[Difficulty.label(quiz.grade),daily.day]
	ui.show_learning_feedback(heading,words,school_active,kind=="festival")
	if class_session and school.period_finished():_finish_class_after(4.0 if kind=="festival" else 2.0)

func _current_report() -> Dictionary:
	return learning_record.report(quiz.grade,quiz.score,quiz.collected,quiz.total_quests,side_manager.xp)

func _show_before_sleep() -> void:
	# Dipanggil saat tombol tidur dikonfirmasi, sebelum cutscene malam.
	var row:Dictionary=_current_report()
	ui.show_learning_report(row,learning_record.report_text(row),true)
	await ui.report_confirmed
	if daily.sleeping and learning_record.can_finish():
		_show_finale()
		# Tidak mengarsipkan dua kali: _prepare_commute tetap satu-satunya pengarsip.
		await ui.report_confirmed

func _show_finale() -> void:
	var row:=_current_report()
	ui.show_story_end(row,learning_record.finale_text(row,side_manager.completed,side_npcs.size(),side_manager.xp),learning_record.recent_days(row).size())

func _story_action(index:int) -> void:
	match ui.mode:
		"story_end":
			if not daily.sleeping:return
			if index==1:ui.show_story_level()
			elif index==0:
				unlock_free_play=true
				ui.report_confirmed.emit()
		"story_level":
			if index==3:_show_finale()
			elif index>=0 and index<Difficulty.IDS.size():
				restart_grade=Difficulty.IDS[index]
				ui.show_restart_confirm(restart_grade,false)
		"story_confirm","home_confirm":
			if index==0:
				if ui.mode=="home_confirm":ui.show_grade_selection(true,save_manager.summary())
				else:_show_finale()
			elif index==1 and restart_grade in Difficulty.IDS:
				_begin_new_game(restart_grade)

# Bila ada materi yang perlu diulang, arahkan ke NPC terkait, bukan memaksa kuis.
func suggested_quest() -> Node:
	var focus:=""
	if learning_record.free_play:focus=learning_record.focus_subject(learning_record.recent_days())
	var pool:Array=quiz.round_pool(quiz.grade,quiz.round_number) if not focus.is_empty() else []
	var first:Node
	for npc in quest_npcs:
		if npc.quest_completed:continue
		if not first:first=npc
		if pool.is_empty():break
		var id:int=npc.quest_index
		var category:String="Keselamatan Jalan" if id==9 else str(pool[id]["category"])
		if category==focus:return npc
	return first

func _show_home_report() -> void:
	var row:Dictionary=_current_report()
	if daily.commute and not learning_record.reports.is_empty():row=learning_record.reports[-1]
	player.controls_enabled=false
	player.velocity=Vector3.ZERO
	ui.show_learning_report(row,learning_record.report_text(row),false)

## Dua sesi belajar dengan bel dan waktu istirahat.
# DayCycle memanggil ini hanya saat pemain bebas menjelajah. Jam di HUD
# bukan pemicu bel: mengatur jam atau memuat save lama tidak memotong istirahat.
func _advance_recess(delta:float) -> void:
	if class_transition or class_session or closing or active_npc!=null or school.classroom.transitioning:return
	var before:=ceili(school.recess_left)
	school.recess_left=maxf(0.0,school.recess_left-delta)
	if school.recess_left<0.00001:
		school.recess_left=0.0
		_start_class_session()
		return
	if before!=ceili(school.recess_left):
		if before>SchoolCampus.RETURN_NOTICE and school.recess_left<=SchoolCampus.RETURN_NOTICE:
			school.classroom.start_walk_back()
		_refresh_hud()

func _start_class_session() -> void:
	if not school_active or class_session or class_transition or school.all_done():return
	if not player.controls_enabled or active_npc!=null:return
	var bell_due:bool=school.period=="recess" and school.recess_left<=0.0
	if not bell_due and not school.classroom.near_seat():return
	class_transition=true
	class_token+=1
	player.controls_enabled=false
	ui.begin_return()
	ui.hud.hide()
	ui.prompt.hide()
	if school.period=="recess":
		lunchbox.held="" # Sisa porsi tetap di kotak bekal sampai pulang.
		school.period="afternoon"
		daily.set_time(600.0)
		school._refresh()
		await school.classroom.lesson_bell()
	wardrobe.store_for_class()
	await school.classroom.sit_player()
	if not is_instance_valid(school) or not school_active:return
	class_session=true
	class_transition=false
	school._refresh()
	_present_class_question()

func _present_class_question() -> void:
	if not class_session or class_transition:return
	if school.period_finished():
		_finish_class_period()
		return
	var question:Dictionary=school.begin_question()
	if question.is_empty():
		_leave_class_session()
		return
	var practice:=_school_activity_kind(school.question_index)
	if practice!="" and _open_learning(practice):return
	ui.show_class_question(question,school.question_index,school.period_name())

func _leave_class_session() -> void:
	if not class_session or class_transition:return
	class_token+=1
	class_session=false
	school.question_index=-1
	school.classroom.release_player()
	ui.close_modal()
	player.controls_enabled=true
	school._refresh()
	_refresh_hud()
	_request_autosave()

func _finish_class_after(delay:float) -> void:
	var token:=class_token
	await get_tree().create_timer(delay,false).timeout
	if class_session and not class_transition and token==class_token and school.period_finished():_finish_class_period()

func _finish_class_period() -> void:
	if not class_session or class_transition or not school.period_finished():return
	class_transition=true
	class_token+=1
	class_session=false
	school.question_index=-1
	school.classroom.release_player()
	player.controls_enabled=false
	ui.begin_return()
	ui.hud.hide()
	ui.prompt.hide()
	if school.period=="morning":
		school.period="recess"
		school.recess_left=SchoolCampus.RECESS_SECONDS
		daily.set_time(540.0)
		school._refresh()
		await school.classroom.recess_bell()
		class_transition=false
		ui.close_modal()
		player.controls_enabled=true
		school._refresh()
		_refresh_hud()
	else:
		school.period="dismissed"
		wardrobe.pack_for_dismissal()
		school._refresh()
		class_transition=false
		school.dismissal.begin()
	_request_autosave()

## Uang saku hanya untuk simulasi kantin. Terpisah dari XP/rapor akademik dan tidak wajib untuk menyelesaikan sekolah.
func _rupiah(value:int) -> String:
	return "Rp%d.%03d"%[floori(float(value)/1000.0),value%1000] if value>=1000 else "Rp%d"%value

func _reset_canteen_day() -> void:
	pocket_money=DAILY_ALLOWANCE
	canteen_purchases.clear()
	lunchbox.reset()

func _restore_canteen(data:Dictionary) -> void:
	_reset_canteen_day()
	if int(data.get("day",0))!=daily.day:return
	pocket_money=clampi(int(data.get("balance",DAILY_ALLOWANCE)),0,DAILY_ALLOWANCE)
	canteen_purchases=data.get("purchases",{}).duplicate(true)
	lunchbox.restore(data.get("lunchbox",{}))

func _open_canteen() -> void:
	if not school_active or school.period!="recess" or class_transition or active_npc!=null or not player.controls_enabled or ui.modal_active:return
	if not school.canteen.near_counter(player):return
	player.controls_enabled=false
	player.velocity=Vector3.ZERO
	ui.begin_return()
	ui.mode="canteen"
	ui.hud.hide()
	ui.prompt.hide()
	if not school.canteen.open_shop(pocket_money):
		ui.close_modal()
		player.controls_enabled=true

func _on_canteen_purchase(item:String,price:int) -> void:
	if not school_active or school.period!="recess" or ui.mode!="canteen" or not school.canteen.shop_active:return
	if not CANTEEN_PRICES.has(item) or int(CANTEEN_PRICES[item])!=price or price>pocket_money:return
	pocket_money-=price
	canteen_purchases[item]=int(canteen_purchases.get(item,0))+1
	lunchbox.held=item
	school.canteen.set_balance(pocket_money)
	audio.play_effect("ui_click",.4)
	_refresh_hud()

func _on_canteen_closed() -> void:
	if ui.mode!="canteen":return
	if school.canteen.session_items>0 and not close_requested:_request_autosave()
	ui.close_modal()
	if not class_transition:player.controls_enabled=true
	_refresh_hud()

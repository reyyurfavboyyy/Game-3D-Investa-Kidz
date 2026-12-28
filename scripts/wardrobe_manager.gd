extends Node
## Tas dan pakaian mengikuti jadwal sekolah, rumah dan eksplorasi.
const Appearance=preload("res://scripts/player_wardrobe_visual.gd")
const Furniture=preload("res://scripts/wardrobe_furniture.gd")
var main:Node
var visual=Appearance.new()
var attire:="uniform_bag"
var school_bag_left:=false
var change_pending:=false
var transitioning:=false

func configure(game:Node) -> void:
	main=game
	if not visual.configure(main.player):push_error("Model karakter belum siap untuk wardrobe.")
	_set_attire("uniform_bag")

func _set_attire(mode:String) -> bool:
	if not visual.apply(mode):
		push_warning("Varian pakaian gagal dimuat: "+mode)
		return false
	attire=mode
	sync_props()
	return true

func sync_props() -> void:
	if not is_instance_valid(main):return
	if is_instance_valid(main.school):
		Furniture.show_school_bag(main.school,school_bag_left)
	if is_instance_valid(main.daily) and is_instance_valid(main.daily.interior):
		Furniture.show_home_bag(main.daily.interior,attire!="uniform_bag" and not school_bag_left)

func sync_gate() -> void:
	if not is_instance_valid(main.daily):return
	main.side_manager.suspended=change_pending or main.daily.quests_closed()
	main.side_manager.suspend_reason="Pulang dan ganti baju di lemari sebelum menjelajah kota." if change_pending else "Misi kota ditutup pukul 21.00. Progres tersimpan; lanjutkan besok."
	for npc in main.citizens:npc.set_quest_accessible(not change_pending)
	if change_pending:
		main.nearest=null
		main.ui.set_interact_hint("")

func begin_school_day() -> void:
	change_pending=false
	school_bag_left=false
	transitioning=false
	_set_attire("uniform_bag")
	sync_gate()

func store_for_class() -> void:
	school_bag_left=true
	_set_attire("uniform")

func pack_for_dismissal() -> void:
	school_bag_left=false
	_set_attire("uniform_bag")

func start_city(normal_dismissal:bool) -> void:
	school_bag_left=false
	change_pending=normal_dismissal
	_set_attire("uniform_bag" if normal_dismissal else "casual")
	sync_gate()

func prepare_next_day() -> void:
	change_pending=false
	school_bag_left=false
	_set_attire("casual")
	sync_gate()

func on_enter_home() -> void:
	Furniture.build_home(main.daily.interior)
	# Tas disimpan di lemari saat kembali dari sekolah; seragam tetap dipakai.
	if change_pending:_set_attire("uniform")
	else:sync_props()

func near_wardrobe() -> bool:
	return main.daily.home_active and is_instance_valid(main.daily.interior) and Furniture.near_wardrobe(main.player,main.daily.interior)

func before_exit_home() -> bool:
	if change_pending:
		remind()
		return false
	if main.daily.commute:
		school_bag_left=false
		if not _set_attire("uniform_bag"):return false
	elif not main.daily.return_home_required() and not main.map.waypoint_active:
		if main.side_manager.selected>=0:main.map.track_side(main.side_manager.selected)
		else:
			for npc in main.quest_npcs:
				if not npc.quest_completed:
					main.map._set_waypoint(npc.global_position)
					break
	return true

func remind() -> void:
	main.ui.side_tracker.text="Simpan tas dan ganti baju di lemari dulu (F)."
	main.ui.side_tracker.show()

func show_menu() -> void:
	if not near_wardrobe() or transitioning or not main.player.controls_enabled:return
	main.player.controls_enabled=false
	main.player.velocity=Vector3.ZERO
	main.ui.show_wardrobe_menu(main.daily.commute,attire,change_pending)

func cancel_menu() -> void:
	if transitioning or main.ui.mode!="wardrobe":return
	main.ui.close_modal()
	main.player.controls_enabled=true
	main._refresh_hud()

func choose(index:int) -> void:
	if transitioning or main.ui.mode!="wardrobe" or not main.daily.home_active:return
	if index!=0:
		cancel_menu()
		return
	var next:="uniform_bag" if main.daily.commute else "casual"
	if next==attire and not change_pending:
		cancel_menu()
		return
	transitioning=true
	main.ui.show_wardrobe_transition(main.daily.commute)
	await get_tree().create_timer(.32,false).timeout
	if not is_instance_valid(main) or not main.daily.home_active:return
	school_bag_left=false
	if not _set_attire(next):
		transitioning=false
		main.ui.show_wardrobe_menu(main.daily.commute,attire,change_pending)
		main.ui.show_error("Model baju belum berhasil dimuat. Coba muat ulang proyek.")
		return
	if not main.daily.commute:
		change_pending=false
		main.map._clear_waypoint()
	sync_gate()
	main.audio.play_effect("quest_done",.4)
	await get_tree().create_timer(.38,false).timeout
	if not is_instance_valid(main):return
	transitioning=false
	main.ui.close_modal()
	main.player.controls_enabled=true
	main._refresh_hud()
	main.daily._update_display(true)

func snapshot() -> Dictionary:
	return {"attire":attire,"school_bag_left":school_bag_left,"change_pending":change_pending}

func restore(data:Dictionary,in_school:bool,school_data:Dictionary) -> void:
	# Save lama tidak dipaksa pulang lagi jika hari sekolahnya telah selesai.
	transitioning=false
	var old:bool=data.is_empty()
	change_pending=bool(data.get("change_pending",false)) and not in_school and not main.daily.commute
	school_bag_left=false
	var loaded:String=str(data.get("attire","casual"))
	if in_school:
		var completed:Array=school_data.get("correct",[])
		var finished:bool=bool(school_data.get("gate_open",false)) or str(school_data.get("period",""))=="dismissed" or bool(school_data.get("legacy_completed",false)) or completed.size()>=8 or (old and completed.size()==3 and int(school_data.get("book_state",0))==3 and int(school_data.get("clean_state",0))==2)
		school_bag_left=not finished and (bool(data.get("school_bag_left",false)) if not old else not completed.is_empty())
		loaded="uniform" if school_bag_left else "uniform_bag"
	elif main.daily.commute:
		loaded="casual" if main.daily.saved_location=="home" and (old or loaded!="uniform_bag") else "uniform_bag"
	elif change_pending:
		loaded="uniform" if main.daily.saved_location=="home" else "uniform_bag"
	else:
		loaded="casual"
	_set_attire(loaded)
	sync_gate()

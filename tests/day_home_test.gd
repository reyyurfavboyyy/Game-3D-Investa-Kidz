extends SceneTree
var failures:=0
func _initialize():call_deferred("_run")
func check(v:bool,msg:String):
	if v:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.25):await create_timer(t,true).timeout
func snap(n:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Day-v21-"+n+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.75)
	var m=current_scene
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	var d=m.daily
	d.set_time(1150)
	m.player.global_position=d.home_entrance
	m.player.rig.rotation.y=d.home_facing+PI
	m.player.reset_motion_state()
	await tick(.25)
	check(d.interact() and d.home_active,"pintu rumah menuju interior")
	await tick(.35)
	await snap("RumahDalam")
	m.player.global_position=d.interior.to_global(d.EXIT_POINT)
	m.player.reset_motion_state()
	await tick(.25)
	check(d.context_action().contains("Keluar") and d.interact(),"pintu keluar bisa digunakan")
	await tick(.25)
	check(not d.home_active and m.player.global_position.distance_to(d.home_entrance)<.8,"kembali ke pintu luar rumah")
	d.day=5
	m._start_school(4)
	await tick(.45)
	var s=m.school
	check(s.day_number==5 and s.bank["4"][0]["id"]=="daily_5_4_math","latihan matematika berganti setelah empat modul")
	var q:Dictionary=s.bank["4"][0]
	check(q["options"].size()==4 and q["options"][q["answer"]].is_valid_int(),"empat jawaban valid")
	var teacher:CharacterBody3D
	for n in s.npcs:
		if s.npc_ids[n]=="teacher":teacher=n
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	m._start_class_session()
	await tick(.9)
	await tick(.45)
	await snap("LatihanBaru")
	print("HASIL RUMAH DAN MODUL: ",failures," kegagalan")
	quit(failures)

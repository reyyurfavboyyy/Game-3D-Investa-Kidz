extends SceneTree
var heading=preload("res://tests/heading_monitor.gd").new()
var failed:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failed+=1;push_error("FAIL: "+msg)
func tick(t:float):await create_timer(t,true).timeout
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://"+label+".png"))
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	m.save_manager.path="user://city-life-test-"+str(Time.get_ticks_usec())+".json"
	heading.start(self)
	print("ISOLATED ",OS.get_user_data_dir())
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	var d=m.daily
	var life=d.city_schedule.life
	check(is_instance_valid(life) and life.records.size()==24,"24 NPC memiliki rutinitas")
	var slots_ok:=0
	for n in m.citizens:
		var r:Dictionary=life.records[n]
		var unique:Dictionary={}
		for cell in r["slots"]:unique[cell]=true
		if unique.size()>=2:slots_ok+=1
	check(slots_ok>=24,"24 NPC punya tujuan berbeda; count "+str(slots_ok))
	check(life.kiosks.size()==2 and life.fountains.size()==2 and life.birds.size()==6,"kios, air mancur dan burung")
	check(life.kiosks.all(func(n):return n.collision_layer==1 and n.get_node_or_null("CollisionShape3D")!=null),"kios memiliki collider")
	await tick(35.0)
	var moved:=0
	var working:=0
	var stationary:=0
	var props:=0
	var states:Dictionary={}
	for n in m.citizens:
		var r:Dictionary=life.records[n]
		if int(r["arrivals"])>0:moved+=1
		if r["route"].is_empty():
			stationary+=1
			states[r["kind"]]=true
			if r["kind"]!="rest":working+=1
		for prop in r["props"].values():
			if prop.visible:props+=1
		print(n.citizen_name," ",r["kind"]," arrivals=",r["arrivals"]," pos=",n.global_position," anchor dist=",n.global_position.distance_to(n.city_day_anchor))
	check(moved>=22,"warga benar-benar tiba ke tujuan aktivitas "+str(moved)+"/24")
	check(stationary>=18 and working>=14 and states.size()>=5 and props>=8,"warga beraktivitas lama dan beragam "+str(stationary)+"/24")
	var npc=m.quest_npcs[10]
	m.player.global_position=npc.global_position+Vector3(0,.05,2)
	m.player.reset_motion_state()
	await tick(.25)
	check(npc.global_position.distance_to(npc.city_day_anchor)<11.2 and npc.marker.visible,"NPC quest tetap dekat distrik dan bertanda")
	m._begin_dialogue(npc)
	await tick(.2)
	check(m.active_npc==npc and npc.talking and not life.records[npc]["label"].visible,"aktivitas berhenti saat dialog")
	check(life.records[npc]["props"].values().all(func(n):return not n.visible),"aksesori aktivitas disembunyikan saat dialog")
	m._end_dialogue()
	await tick(.6)
	m.player.global_position=Vector3(2,.05,102)
	m.player.rig.rotation.y=PI
	m.player.reset_motion_state()
	await tick(.3)
	await snap("CityLife-Market")
	m.player.global_position=Vector3(-102,.05,-91)
	m.player.rig.rotation.y=0
	m.player.reset_motion_state()
	await tick(.3)
	await snap("CityLife-Park")
	d.set_time(1260)
	check(m.citizens.all(func(n):return n.city_home_state==1 and not life.records[n]["label"].visible),"21.00 rutinitas berhenti dan NPC pulang")
	await tick(85.0)
	var count:=0
	for n in m.citizens:
		if n.city_home_state==2:count+=1
		else:print("STALLED ",n.citizen_name," ",n.global_position," path ",n.city_route_index,"/",n.city_route.size()," blocked ",n.city_blocked)
	check(count==24,"24 NPC sampai rumah dari lokasi baru "+str(count))
	d.set_time(420)
	await tick(.3)
	check(m.citizens.all(func(n):return n.city_home_state==0 and n.visible and n.collision_layer==4),"pagi warga kembali")
	print("CITY LIFE FAILURES ",failed)
	check(heading.finish(),"semua perpindahan menghadap arah jalan")
	quit(failed)

extends SceneTree
## Uji integrasi suara menggunakan scene utama dan input asli, tanpa menulis save pengguna.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float):await create_timer(t,true).timeout
func steps(audio:Node) -> int:
	var n:=0
	for i in range(1,5):n+=int(audio.event_counts.get("step_"+str(i),0))
	return n
func voices(audio:Node) -> int:
	var n:=0
	for i in range(1,4):n+=int(audio.event_counts.get("talk_"+str(i),0))
	return n
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.75)
	var main=current_scene
	main.save_manager.path="user://audio-test-"+str(Time.get_ticks_usec())+".json"
	var audio=main.audio
	var p=main.player
	var ui=main.ui
	check(audio.tracks.size()==2 and audio.effects.size()==14 and audio.music.playing,"2 musik dan 14 efek termuat; musik mulai di menu")
	check(ui.home.visible and audio.ambience.stream_paused,"home screen terlihat; ambience belum aktif di menu")
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	p.global_position=Vector3(0,.05,31)
	p.rig.rotation.y=0
	p.reset_motion_state()
	await tick(.5)
	check(not audio.ambience.stream_paused and not ui.audio_controls.is_visible_in_tree(),"ambience aktif saat eksplorasi")
	var n:=steps(audio)
	await tick(.35)
	check(steps(audio)==n,"diam tidak menimbulkan langkah")
	Input.action_press("move_forward")
	await tick(.75)
	var walking:=steps(audio)-n
	check(walking>=2,"jalan memicu langkah")
	Input.action_press("sprint")
	n=steps(audio)
	await tick(.75)
	var running:=steps(audio)-n
	check(running>=walking,"lari memicu langkah lebih cepat")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await tick(.35)
	n=steps(audio)
	var jumps:int=audio.event_counts.get("jump",0)
	var lands:int=audio.event_counts.get("land",0)
	Input.action_press("jump")
	await tick(.045)
	Input.action_release("jump")
	await tick(.95)
	check(int(audio.event_counts.get("jump",0))==jumps+1 and int(audio.event_counts.get("land",0))==lands+1,"lompat dan mendarat masing-masing sekali")
	check(steps(audio)==n,"lompat diam tidak memicu langkah di udara")
	var npc=main.quest_npcs[0]
	npc.waypoints=PackedVector3Array()
	p.global_position=npc.global_position+Vector3(-1.8,.05,0)
	p.reset_motion_state()
	await tick(.25)
	var talk_count:=voices(audio)
	main._begin_dialogue(npc)
	await tick(.55)
	check(ui.mode=="dialogue" and voices(audio)==talk_count+1,"NPC punya efek gumam saat membuka dialog")
	check(audio.music_duck<.60 and audio.music.playing,"musik meredup saat dialog tanpa restart")
	ui.options[0].pressed.emit()
	check(voices(audio)==talk_count+2,"topik baru memicu gumam lagi")
	ui.options[2].pressed.emit()
	var answer:int=main.quiz.current_question["answer"]
	ui.options[answer].pressed.emit()
	check(audio.event_counts.get("correct",0)==1,"satu efek jawaban benar")
	ui.primary.pressed.emit()
	ui.options[3].pressed.emit()
	await tick(.6)
	check(audio.music_duck>.85,"musik naik kembali setelah dialog")
	main._pause_game()
	await tick(.45)
	check(paused and ui.audio_controls.visible and audio.ambience.stream_paused,"menu pause menyediakan volume; ambience berhenti")
	n=steps(audio)
	await tick(.3)
	check(n==steps(audio),"tidak ada langkah baru saat pause")
	check(audio.music_duck<.60,"musik tetap lembut saat pause")
	main._resume_game()
	await tick(.6)
	check(not paused and audio.music_duck>.85 and not audio.ambience.stream_paused,"resume pulihkan ambience dan musik")
	var track:int=audio.current_track
	audio._next_track()
	check(audio.current_track!=track and audio.music.playing,"playlist dapat berganti lagu")
	print("WALK STEPS=",walking," RUN STEPS=",running," EVENTS=",audio.event_counts)
	print("HASIL AUDIO: ",failures," kegagalan")
	quit(failures)

extends SceneTree
## Uji quest percakapan melalui F, pilihan dialog, kamera, tombol kuis dan selesai.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func wait(sec:float=.18):await create_timer(sec).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	Input.parse_input_event(e)
	await wait(.08)
	e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=false
	Input.parse_input_event(e)
	await wait(.08)

func approach(main:Node,npc:CharacterBody3D)->bool:
	var p=main.player
	# Posisi uji bebas objek; NPC berhenti patroli hanya selama uji ini.
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.95,1.52,.95)
	for angle in range(8):
		var pos:Vector3=npc.global_position+Vector3(cos(angle*TAU/8)*1.8,.05,sin(angle*TAU/8)*1.8)
		var q:=PhysicsShapeQueryParameters3D.new()
		q.shape=shape
		q.transform=Transform3D(Basis.IDENTITY,pos+Vector3(0,.8,0))
		q.collision_mask=13
		if not main.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
		p.global_position=pos
		p.velocity=Vector3.ZERO
		await wait(.2)
		if main.nearest==npc:return true
	return false

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await wait(.7)
	var main=current_scene
	main.save_manager.path="user://smoke-test-"+str(Time.get_ticks_usec())+".json"
	var ui=main.ui
	var quiz=main.quiz
	var p=main.player
	var map=main.map
	check(main.get_node_or_null("Chests")==null,"peti tidak ada di scene aktif")
	check(main.citizens.size()==24 and main.quest_npcs.size()==12 and map.quest_npcs.size()==12,"24 NPC dan 12 pemberi quest di map")
	check(p.animation!=null and p.animation.get_animation_list().size()==12,"12 klip animasi GLB")
	for name in ["Idle","Walk","Run","JumpPrep","Jump","Fall","Land","JumpPrepRun","JumpRun","FallRun","LandRun","Talk"]:check(p.animation.has_animation(name),"klip "+name)
	for grade in [4,5,6]:
		check(quiz.start_game(grade,12),"bank soal kelas %d"%grade)
		for i in range(12):
			var q:Dictionary=quiz.question_for_quest(i)
			quiz.submit_answer(int(q["answer"]))
		check(quiz.score==120 and quiz.collected==12,"skor maksimum kelas %d"%grade)
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	await wait(.25)
	check(quiz.grade==4 and p.controls_enabled,"pilihan kelas mengaktifkan kontrol")
	for npc in main.citizens: npc.waypoints=PackedVector3Array()
	var first=main.quest_npcs[0]
	check(await approach(main,first),"berada dekat Bu Rani")
	await key(KEY_F)
	await wait(.45)
	check(main.active_npc==first and first.talking and ui.mode=="dialogue" and not p.controls_enabled,"F membuka kartu dialog dan mengunci kontrol")
	check(main.camera.current and absf(main.camera.fov-49)<1 and p.current_clip=="Talk","kamera zoom dan animasi bicara")
	var greeting:String=ui.body.text
	ui.options[0].pressed.emit()
	check(ui.body.text!=greeting and ui.mode=="dialogue","pilihan Siapa kamu menghasilkan jawaban")
	check(not ui.options[0].visible,"topik Siapa kamu hilang setelah dibaca")
	var about:String=ui.body.text
	ui.options[1].pressed.emit()
	check(ui.body.text!=about,"pilihan lokasi menghasilkan jawaban berbeda")
	check(not ui.options[0].visible and not ui.options[1].visible,"dua topik dibaca tidak muncul lagi")
	ui.options[2].pressed.emit()
	check(ui.mode=="quiz","mulai tantangan melalui pilihan NPC")
	var qid:String=str(quiz.current_question["id"])
	await key(KEY_ESCAPE)
	await wait(.45)
	check(quiz.collected==0 and not first.quest_completed and p.controls_enabled and not main.camera.current,"Esc membatalkan tanpa kehilangan quest, kamera kembali")
	check(await approach(main,first),"NPC tetap bisa diajak bicara")
	await key(KEY_F)
	check(not ui.options[0].visible and not ui.options[1].visible and ui.options[2].visible and ui.options[3].visible,"topik tetap hilang saat bertemu lagi; quest belum selesai tetap ada")
	ui.options[2].pressed.emit()
	check(str(quiz.current_question["id"])==qid,"soal NPC tetap sama setelah batal")
	for i in range(12):
		var npc=main.quest_npcs[i]
		if i>0:
			check(await approach(main,npc),"NPC quest %d dapat dijangkau"%i)
			await key(KEY_F)
			check(ui.options[0].visible and ui.options[1].visible,"NPC baru memiliki topiknya sendiri")
			ui.options[2].pressed.emit()
		var correct:int=0
		if i in [9,10]:
			check(main.learning.active,"quest %d membuka praktik"%i)
			await preload("res://tests/learning_test_helper.gd").solve(main.learning,self)
		else:
			check(ui.mode=="quiz" and not quiz.current_question.is_empty(),"quest %d membuka kuis"%i)
			correct=int(quiz.current_question["answer"])
			ui.options[correct if i!=1 else (correct+1)%4].pressed.emit()
		var count:int=quiz.collected
		check(npc.quest_completed and ui.mode=="feedback" and npc.marker.text=="V","quest %d ditandai selesai"%i)
		ui.options[correct].pressed.emit()
		check(quiz.collected==count,"jawaban quest %d tidak ganda"%i)
		ui.primary.pressed.emit()
		if i<11:
			check(ui.mode=="dialogue","kembali ke dialog")
			check(not ui.options[2].visible,"pilihan quest utama selesai hilang")
			if i==0:check(not ui.options[0].visible and not ui.options[1].visible and ui.options[3].visible,"setelah semua selesai hanya akhiri percakapan")
			ui.options[2].pressed.emit()
			check(ui.mode=="dialogue" and quiz.collected==count,"quest selesai tidak diulang")
			ui.options[3].pressed.emit()
			await wait(.48)
	check(quiz.score==110 and quiz.collected==12 and ui.mode in ["finish","transition"],"semua quest selesai; skor 110/120")
	await wait(.45)
	check(ui.mode=="finish","layar selesai setelah kamera kembali")
	ui.primary.pressed.emit()
	await wait(.35)
	check(main.player.controls_enabled and not ui.modal_active and main.main_finished_announced,"tetap dapat bereksplorasi setelah quest utama selesai")
	print("HASIL QUEST: ",failures," kegagalan")
	quit(failures)

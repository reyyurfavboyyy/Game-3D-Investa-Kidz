extends SceneTree
## Uji prolog dari menu, F, kuis salah/benar, tugas teman, gate collision, save dan open world setelah bel otomatis.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.24):await create_timer(t,true).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.07)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.07)
func npc_for(main:Node,id:String) -> CharacterBody3D:
	for n in main.school.npcs:
		if main.school.npc_ids[n]==id:return n
	return null
func approach(main:Node,id:String)->bool:
	var npc:=npc_for(main,id)
	if npc==null:return false
	var shape:=BoxShape3D.new();shape.size=Vector3(.94,1.5,.94)
	for i in range(8):
		var p:Vector3=npc.global_position+Vector3(cos(i*TAU/8)*1.8,.05,sin(i*TAU/8)*1.8)
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,p+Vector3(0,.8,0));query.collision_mask=13
		query.exclude=[main.player.get_rid()]
		if not main.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():continue
		main.player.global_position=p
		main.player.reset_motion_state()
		await tick(.22)
		if main.nearest==npc:
			await key(KEY_F)
			return main.active_npc==npc
	return false
func close_dialogue(main:Node):
	main.ui.options[3].pressed.emit()
	await tick(.42)
func snap(name:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../School-v20-"+name+".png"))
	print("CAPTURE ",name)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.7)
	var main=current_scene
	var ui=main.ui
	var real_save:Dictionary=main.save_manager.read()
	var slot:="user://school-test-"+str(Time.get_ticks_usec())+".json"
	main.save_manager.path=slot
	ui.show_home(false)
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[0].pressed.emit()
	await tick(.6)
	check(main.school_active and main.quiz.grade==4 and main.player.controls_enabled,"game baru dimulai sebagai siswa di dalam sekolah")
	check(main.school.npcs.size()==12 and main.school.seated_students.size()==12 and main.school.tasks_done()==0 and main.citizens.size()==24,"12 NPC interaktif, 12 murid duduk, terpisah dari 24 NPC kota")
	check(not main.map.minimap.visible and main.school.gate_open==false,"peta kota belum tersedia; gerbang terkunci")
	await snap("Kelas")
	# Gerbang benar-benar menahan pemain, bukan hanya teks.
	main.player.global_position=main.school.to_global(Vector3(0,.05,18.8))
	main.player.reset_motion_state()
	main.player.rig.rotation.y=PI
	Input.action_press("move_forward")
	await tick(1.0)
	Input.action_release("move_forward")
	check(main.school_active and main.school.to_local(main.player.global_position).z<20.7,"collision gerbang mencegah keluar sebelum selesai")
	check(not main.school.gate_open,"gerbang tetap terkunci sebelum pelajaran lengkap")
	var school=main.school
	main.player.global_position=school.to_global(school.classroom.APPROACH)
	main.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(.85)
	check(ui.mode=="quiz" and school.classroom.seated,"duduk di bangku membuka kuis")
	await snap("Kuis")
	var q:Dictionary=school.bank["4"][school.question_index]
	ui.options[(int(q["answer"])+1)%4].pressed.emit()
	check(school.correct.size()==0 and ui.mode=="feedback","jawaban salah memberi feedback, tidak menghitung tugas")
	ui.primary.pressed.emit()
	for i in range(4):
		if main.learning.active:
			await preload("res://tests/learning_test_helper.gd").solve(main.learning,self)
		else:
			var question:Dictionary=school.bank["4"][school.question_index]
			ui.options[int(question["answer"])].pressed.emit()
		ui.primary.pressed.emit()
		await tick(.10)
	await tick(4.0)
	check(school.correct.size()==4 and main.quiz.score==0 and school.period=="recess","empat latihan pagi; bel istirahat; skor kota terpisah")
	check(await approach(main,"friend"),"Raka bisa diajak bicara")
	await snap("Raka")
	ui.options[0].pressed.emit()
	await close_dialogue(main)
	check(school.book_state==1,"Raka memberi misi buku")
	check(await approach(main,"librarian"),"Pak Deni di perpustakaan dapat ditemui")
	ui.options[0].pressed.emit()
	await close_dialogue(main)
	check(school.book_state==2,"buku diambil")
	# Save sekolah memakai koordinat lokal. Load dari slot uji tanpa menyentuh save asli.
	var saved_position:Vector3=school.to_local(main.player.global_position)
	main._pause_game()
	ui.options[1].pressed.emit()
	var data:Dictionary=main.save_manager.read()
	check(data.has("school") and data["school"]["correct"].size()==4 and int(data["school"]["book_state"])==2,"save menyimpan progres sekolah")
	ui.options[0].pressed.emit()
	await tick(.2)
	school.book_state=0
	main._pause_game()
	ui.options[2].pressed.emit()
	ui.options[0].pressed.emit()
	await tick(.6)
	school=main.school
	check(main.school_active and school.book_state==2 and school.correct.size()==4,"load memulihkan sekolah dan tugas")
	check((school.to_local(main.player.global_position)-saved_position).length()<2.0,"posisi sekolah pulih")
	check(await approach(main,"friend"),"kembali ke Raka")
	ui.options[0].pressed.emit()
	await close_dialogue(main)
	check(school.book_state==3 and school.side_done()==1 and school.tasks_done()==4,"buku diserahkan, satu tugas sosial selesai")
	check(await approach(main,"clean"),"Siti dapat diajak bicara")
	ui.options[0].pressed.emit()
	await close_dialogue(main)
	await snap("Halaman")
	check(school.clean_state==1,"piket diterima")
	for i in range(3):
		main.player.global_position=school.litter_nodes[i].global_position+Vector3(0,.05,.7)
		main.player.reset_motion_state()
		await tick(.2)
		check(main.nearest_litter==i,"kertas %d dapat dijangkau"%(i+1))
		await key(KEY_F)
	check(school.collected_litter.size()==3,"3 kertas diambil lewat F")
	check(await approach(main,"clean"),"laporan piket kembali ke Siti")
	ui.options[0].pressed.emit()
	check(not school.all_done() and school.side_done()==2,"dua bantuan opsional selesai; belum waktunya pulang")
	await close_dialogue(main)
	main.player.global_position=school.to_global(school.classroom.APPROACH)
	main.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(5.1)
	for i in range(4):
		var question:Dictionary=school.bank["4"][school.question_index]
		ui.options[int(question["answer"])].pressed.emit()
		if i<3:ui.primary.pressed.emit()
		await tick(.15)
	check(school.all_done() and school.tasks_done()==8,"delapan latihan lengkap tanpa misi izin tambahan")
	await tick(2.2)
	var d=school.dismissal
	check(d.started and d.cinematic and ui.mode=="dismissal" and not main.player.controls_enabled,"cutscene otomatis tanpa menekan tombol tutup dialog")
	check(d.actors.size()==21 and school.school_bell.playing,"21 murid mengikuti bel pulang")
	await snap("Bel")
	await tick(3.9)
	var packed:=0
	var moving:=0
	for actor in d.actors:
		if actor["pack"]:packed+=1
		if actor["walking"]:moving+=1
	print("PACKED=",packed," MOVING=",moving," ELAPSED=",d.elapsed)
	check(packed==21 and moving>=5,"seluruh murid beres-beres serempak lalu mulai berjalan")
	await snap("Beres")
	await tick(3.9)
	check(school.gate_open and school.gate.get_node("Collision").disabled,"gerbang terbuka otomatis setelah animasi")
	await snap("Pulang")
	await tick(5.0)
	check(not d.cinematic and main.player.controls_enabled and ui.mode=="","kamera kembali ke pemain")
	check(school.choices(npc_for(main,"guard"))[0]=="","tidak ada pilihan minta izin pulang")
	await key(KEY_J)
	check(ui.mode=="journal" and not main.player.controls_enabled,"J menampilkan jurnal sekolah")
	await key(KEY_J)
	await key(KEY_M)
	check(ui.mode=="journal" and not main.map.map_open,"M menampilkan denah sekolah bukan peta kota")
	await key(KEY_M)
	# Beri waktu siswa menyelesaikan jalur nyata, tanpa memblokir antrean.
	main.player.global_position=school.to_global(Vector3(-18,.05,12))
	main.player.reset_motion_state()
	var old_scale:=Engine.time_scale
	Engine.time_scale=3.0
	for i in range(50):
		if d.departed==21:break
		await tick(.8)
	Engine.time_scale=old_scale
	print("DEPARTED ",d.departed,"/21; waktu ",d.elapsed)
	for actor in d.actors:
		if not actor["done"]:print("STUCK ",actor["node"].name," p=",actor["node"].position," route=",actor["index"]," ",actor["route"])
	check(d.departed==21,"seluruh 21 murid keluar gerbang, bukan menghilang dalam kelas")
	await snap("Kosong")
	# Simpan sesudah pulang, lalu muat: kelas kosong, gate terbuka, bel tidak terulang.
	main._pause_game()
	ui.options[1].pressed.emit()
	var completed_save:Dictionary=main.save_manager.read()
	check(completed_save["school"]["gate_open"] and completed_save["school"]["correct"].size()==8,"save sekolah lengkap")
	ui.options[0].pressed.emit()
	await tick(.2)
	main._pause_game()
	ui.options[2].pressed.emit()
	ui.options[0].pressed.emit()
	await tick(.8)
	school=main.school
	check(school.gate_open and school.dismissal.started and not school.dismissal.cinematic and school.dismissal.departed==21,"load setelah pulang tidak mengulang bel atau mengisi kelas")
	main.player.global_position=school.to_global(Vector3(0,.05,18.5))
	main.player.rig.rotation.y=PI
	main.player.reset_motion_state()
	await tick(.3)
	await snap("Gerbang")
	Input.action_press("move_forward")
	await tick(1.4)
	Input.action_release("move_forward")
	await tick(.35)
	check(not main.school_active and ui.mode=="city_intro","melewati gerbang membuka Bab 2 Kota Ilmu")
	await snap("OpenWorld")
	ui.primary.pressed.emit()
	await tick(.3)
	check(main.player.controls_enabled and main.quiz.grade==4 and main.quiz.collected==0 and main.map.minimap.visible and main.wardrobe.change_pending,"keluar sekolah menuju rumah; progres quest tetap utuh")
	main.save_manager.path="user://savegame.json"
	check(main.save_manager.read()==real_save,"save asli pengguna tidak diubah")
	for file in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("HASIL SEKOLAH: ",failures," kegagalan")
	quit(failures)

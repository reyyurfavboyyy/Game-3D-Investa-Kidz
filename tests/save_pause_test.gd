extends SceneTree
## Uji pause nyata, save dan load melalui tombol UI. Slot uji unik tidak menyentuh save pengguna.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(t:float=.2):await create_timer(t,true).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.08)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.08)

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.65)
	var main=current_scene
	var ui=main.ui
	var slot:="user://save-test-"+str(Time.get_ticks_usec())+".json"
	main.save_manager.path=slot
	ui.show_home(false)
	check(ui.home.continue_button.disabled,"menu baru tanpa save tidak menawarkan load")
	ui.home.start_button.pressed.emit()
	ui.home.grade_buttons[1].pressed.emit()
	main._start_city() # tes regresi bab kota, prolog diuji terpisah
	await tick(.25)
	check(main.quiz.grade==5 and main.player.controls_enabled,"mulai sesi kelas 5")
	await key(KEY_ESCAPE)
	check(paused and ui.mode=="pause" and ui.options[2].disabled and ui.body.text=="Belum ada save.","pause tanpa save tidak menampilkan angka fiktif")
	await key(KEY_ESCAPE)
	check(not paused,"Esc dari pause tanpa save tetap resume")
	# Selesaikan soal dan baca topik lewat dialog asli.
	var npc=main.quest_npcs[0]
	npc.waypoints=PackedVector3Array()
	main.player.global_position=npc.global_position+Vector3(-1.8,.05,0)
	main.player.velocity=Vector3.ZERO
	await tick(.3)
	await key(KEY_F)
	check(main.active_npc==npc and ui.mode=="dialogue","NPC dapat diajak bicara")
	ui.options[0].pressed.emit()
	ui.options[2].pressed.emit()
	ui.options[int(main.quiz.current_question["answer"])].pressed.emit()
	ui.primary.pressed.emit()
	ui.options[3].pressed.emit()
	await tick(.48)
	check(main.quiz.score==10 and main.quiz.collected==1 and npc.read_topics.has(0),"progres akademik dan topik terbentuk")
	# Satu side selesai, satu aktif, satu siap lapor.
	main.side_manager.interact(0)
	main.side_manager.on_npc_talk(main.quest_npcs[5])
	main.side_manager.interact(0)
	main.side_manager.interact(1)
	main.side_manager.interact(6)
	main.side_manager.on_npc_talk(main.quest_npcs[1])
	main.side_manager.selected=6
	main.map.track_side(6)
	main.player.global_position=Vector3(0,.05,30)
	main.player.velocity=Vector3.ZERO
	main.player.rig.rotation.y=.72
	main.player.get_node("CameraRig/SpringArm3D").rotation.x=-.40
	main.player.visual.rotation.y=1.10
	await tick(.4)
	var pos:Vector3=main.player.global_position
	await key(KEY_ESCAPE)
	check(paused and ui.mode=="pause" and not main.player.controls_enabled,"Esc membuka pause dan menghentikan SceneTree")
	check(not main.map.minimap.visible and not main.map.location_label.visible,"minimap tidak menutupi menu pause")
	check(ui.title.text=="PAUSE" and ui.badge.text=="ESC untuk lanjut" and ui.pause_save_heading.visible and ui.pause_save_heading.text=="SAVE TERAKHIR","header pause ringkas")
	check(ui.options[0].text=="LANJUTKAN" and ui.options[1].text=="SIMPAN" and ui.options[2].text=="MUAT SAVE" and ui.options[3].text=="MENU UTAMA","label tombol kapital, urutan aksi tetap")
	check(ui.body.text==ui.home.format_saved_card(main.save_manager.summary()) and ui.body.text.split("\n").size()==4 and not ui.body.text.contains("Level ") and not ui.body.text.contains("|"),"empat baris save dinamis sama dengan lobi")
	check(ui.music_slider.get_parent().get_child(0).text=="Musik" and ui.sfx_slider.get_parent().get_child(0).text=="SFX" and is_equal_approx(ui.music_slider.global_position.x,ui.sfx_slider.global_position.x) and is_equal_approx(ui.music_slider.size.x,ui.sfx_slider.size.x),"label dan track audio sejajar")
	var clock:float=main.traffic_control.clock
	var car:Node3D=main.get_node("City/Traffic/Car1")
	var car_pos:=car.global_position
	var npc_pos:Vector3=main.quest_npcs[5].global_position
	await tick(.6)
	check(main.traffic_control.clock==clock and car.global_position==car_pos and main.quest_npcs[5].global_position==npc_pos and main.player.global_position==pos,"pemain, NPC, mobil dan lampu berhenti sungguhan")
	check(not ui.options[2].disabled and FileAccess.file_exists(slot),"autosave dialog membuat tombol Muat tersedia")
	ui.options[1].pressed.emit()
	check(FileAccess.file_exists(slot) and ui.feedback.text.contains("berhasil"),"tombol Simpan menyimpan file nyata")
	var data:Dictionary=main.save_manager.read()
	check(not data.is_empty() and int(data["grade"])==5 and int(data["score"])==10 and data["completed_main"].size()==1,"save akademik valid")
	check(int(data["side_states"][0])==3 and int(data["side_states"][1])==1 and int(data["side_states"][6])==2,"tiga status side quest disimpan")
	check(data["topics"]["main_0"].has(0.0) and int(data["waypoint"]["side"])==6,"riwayat topik dan waypoint tersimpan")
	await tick(.1)
	check(ui.body.text.contains("Normal • Skor 10 • 15 XP") and ui.body.text.contains("Utama 1/12 • Side 1/8") and ui.body.text.ends_with(ui.home._format_timestamp(data["saved_at"])),"kartu langsung memperbarui angka dan timestamp setelah simpan")
	check(ui.panel.get_global_rect().encloses(ui.audio_controls.get_global_rect()) and ui.panel.get_global_rect().encloses(ui.feedback.get_global_rect()),"slider dan notifikasi simpan di dalam kartu")
	await key(KEY_ESCAPE)
	check(not paused and main.player.controls_enabled and not ui.modal_active,"Esc melanjutkan permainan")
	await tick(.3)
	check(main.traffic_control.clock>clock and car.global_position!=car_pos,"lalu lintas kembali berjalan")
	main.player.global_position=Vector3(10,.05,0)
	main.player.velocity=Vector3.ZERO
	main.quiz.score=0
	main.side_manager.interact(6)
	npc.read_topics.clear()
	await tick(.2)
	await key(KEY_ESCAPE)
	ui.options[2].pressed.emit()
	check(ui.mode=="pause_load" and paused,"load meminta konfirmasi sebelum mengganti progres")
	check(not ui.pause_save_heading.visible and not ui.audio_controls.visible and ui.body.custom_minimum_size.y==112,"panel konfirmasi kembali ke tata letak semula")
	ui.options[1].pressed.emit()
	check(ui.mode=="pause" and main.quiz.score==0,"batal load tidak mengubah progres")
	ui.options[2].pressed.emit()
	ui.options[0].pressed.emit()
	await tick(.4)
	check(not paused and main.player.controls_enabled and main.quiz.grade==5 and main.quiz.score==10 and main.quiz.collected==1,"load memulihkan kelas, skor dan quest")
	check(npc.quest_completed and npc.read_topics.has(0) and main.side_manager.completed==1 and main.side_manager.xp==15,"status, marker, topik dan XP pulih")
	check(main.side_manager.state(6)==2 and main.side_manager.state(1)==1 and main.map.tracked_side==6,"misi aktif/siap lapor dan waypoint pulih")
	check(main.player.global_position.distance_to(pos)<.8 and absf(main.player.rig.rotation.y-.72)<.02,"posisi dan kamera kembali")
	# Simpan lagi untuk membuat backup. File rusak harus dapat dipulihkan ke backup.
	main.player.global_position=Vector3(0,.05,26)
	main.player.velocity=Vector3.ZERO
	await tick(.3)
	await key(KEY_ESCAPE)
	ui.options[1].pressed.emit()
	check(FileAccess.file_exists(slot+".bak"),"save kedua menyimpan cadangan sebelumnya")
	var b:=FileAccess.open(slot,FileAccess.WRITE)
	b.store_string("{broken")
	b.close()
	check(not main.save_manager.read().is_empty() and main.save_manager.recovered,"save rusak dipulihkan dari backup valid")
	ui.options[3].pressed.emit()
	check(ui.mode=="pause_menu","kembali ke menu membutuhkan pilihan simpan")
	ui.options[2].pressed.emit()
	check(paused and ui.mode=="pause","batal dari konfirmasi menu")
	ui.options[3].pressed.emit()
	ui.options[1].pressed.emit()
	await tick(.7)
	main=current_scene
	ui=main.ui
	main.save_manager.path=slot
	ui.show_home(not main.save_manager.read().is_empty(),main.save_manager.summary())
	check(not paused and ui.mode=="home" and not ui.home.continue_button.disabled,"menu utama menawarkan lanjut save setelah reload scene")
	ui.home.continue_button.pressed.emit()
	await tick(.35)
	check(not ui.modal_active and main.quiz.grade==5 and main.quiz.score==10 and main.side_manager.xp==15 and main.quest_npcs[0].read_topics.has(0),"progres persist antar scene/sesi")
	check(main.player.global_position.distance_to(pos)<.8,"posisi save lama pulih dari backup")
	for file in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("HASIL SAVE PAUSE: ",failures," kegagalan")
	quit(failures)

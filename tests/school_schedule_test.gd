extends SceneTree
## Dua sesi kelas dengan input F, praktik, bel, istirahat & save/load terisolasi.
const Helper=preload("res://tests/learning_test_helper.gd")
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:fails+=1;push_error("FAIL: "+msg)
func tick(t:float=.2):await create_timer(t,true).timeout
func key(code:Key):
	var e:=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e)
	await tick(.10)
	e=InputEventKey.new()
	e.keycode=code;e.physical_keycode=code;e.pressed=false
	Input.parse_input_event(e)
	await tick(.10)
func snap(label:String):
	if DisplayServer.get_name()=="headless":return
	await tick(.35)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../SchoolSchedule-"+label+".png"))
func npc_for(s:Node,id:String)->CharacterBody3D:
	for n in s.npcs:
		if s.npc_ids[n]==id:return n
	return null
func solve(m:Node,advance:bool=true):
	if m.learning.active:await Helper.solve(m.learning,self)
	else:
		var q:Dictionary=m.school.bank[str(m.quiz.grade)][m.school.question_index]
		m.ui.options[int(q["answer"])].pressed.emit()
	await tick(.12)
	if advance:m.ui.primary.pressed.emit()
	await tick(.2)
func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	print("TEST PROFILE: ",OS.get_user_data_dir())
	var slot:="user://school-schedule-test-"+str(Time.get_ticks_usec())+".json"
	m.save_manager.path=slot
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await tick(.5)
	var s=m.school
	check(s.period=="morning" and s.bank["4"].size()==8 and s.task_total()==8,"dua sesi, delapan latihan")
	check(s.classroom.near_seat() and s.classroom.seat_label.visible,"spawn di dekat bangku yang ditandai")
	check(s.choices(npc_for(s,"teacher"))[0]=="" and s.choices(npc_for(s,"friend"))[0]=="","guru tidak punya tombol kuis; bantuan belum terbuka")
	await key(KEY_F)
	await tick(.8)
	check(m.class_session and s.classroom.seated and not m.player.controls_enabled and m.ui.mode=="quiz","F duduk; Bu Mirna otomatis memberi soal")
	check(m.player.current_clip==s.classroom.seat_clip and s.classroom.lesson_cam.current,"pose dan kamera belajar")
	await snap("BelajarPagi")
	var q:Dictionary=s.bank["4"][0]
	m.ui.options[(int(q["answer"])+1)%4].pressed.emit()
	check(s.correct.is_empty() and m.ui.mode=="feedback" and m.class_session,"jawaban salah tetap duduk dan bisa mengulang")
	m.ui.primary.pressed.emit()
	check(s.question_index==0,"ulangan latihan sama")
	await solve(m)
	check(m.learning.active and m.learning.kind=="science" and s.classroom.seated,"praktik IPA otomatis pada latihan kedua")
	await solve(m)
	await solve(m)
	await solve(m,false)
	check(s.correct.size()==4 and s.period=="morning","empat latihan pagi sudah tepat")
	await tick(2.2)
	check(s.period=="recess" and m.class_transition and not s.classroom.seated,"bel istirahat otomatis tanpa mendatangi guru atau klik lanjut")
	await tick(4.0)
	check(s.period=="recess" and m.player.controls_enabled and not m.class_transition and m.daily.minutes>=540 and m.daily.minutes<550 and not s.gate_open,"kontrol pulih saat istirahat 09.00, gerbang tetap terkunci")
	check(s.classroom.recess and s.choices(npc_for(s,"friend"))[0]!="" and s.choices(npc_for(s,"clean"))[0]!="","teman dan piket menawarkan aktivitas hanya saat istirahat")
	await snap("Istirahat")
	var friend:CharacterBody3D=npc_for(s,"friend")
	m.player.global_position=friend.global_position+Vector3(0,.05,1.8)
	m.player.reset_motion_state()
	m._begin_dialogue(friend)
	await tick(.3)
	m.ui.options[0].pressed.emit()
	check(s.book_state==1,"misi bantu teman diterima lewat percakapan")
	m._end_dialogue()
	await tick(.6)
	s.interact(npc_for(s,"librarian"),0)
	s.interact(friend,0)
	check(s.side_done()==1 and s.tasks_done()==4,"bantuan opsional tidak mengganti nilai akademik")
	m._refresh_hud()
	m.daily.set_time(600)
	await tick(.4)
	check(m.daily.minutes==600 and s.period=="recess" and m.player.controls_enabled,"istirahat tidak memaksa atau menghapus tugas saat jam 10.00")
	var saved:bool=m._save_game()
	check(saved,"save saat istirahat dengan 4 latihan + 1 bantuan: "+m.save_manager.last_error)
	if not saved:quit(1);return
	var data:Dictionary=m.save_manager.read()
	check(data["school"]["period"]=="recess" and data["school"]["correct"].size()==4,"fase dan nilai tersimpan")
	m._load_game()
	await tick(.7)
	s=m.school
	check(s.period=="recess" and s.classroom.recess and s.side_done()==1 and s.tasks_done()==4,"load istirahat memulihkan fase, murid dan progres")
	m.player.global_position=s.to_global(s.classroom.APPROACH)
	m.player.reset_motion_state()
	await tick(.25)
	await key(KEY_F)
	await tick(5.1)
	check(m.class_session and s.period=="afternoon" and s.classroom.seated and s.question_index==4 and not s.classroom.recess,"bel masuk dan kelas kedua mulai dari latihan lima")
	await key(KEY_ESCAPE)
	await tick(.3)
	check(not m.class_session and m.player.controls_enabled and m.player.is_physics_processing() and s.correct.size()==4,"Esc berdiri tanpa menghapus nilai")
	await key(KEY_F)
	await tick(.9)
	check(m.class_session and s.question_index==4,"duduk ulang melanjutkan sesi kedua")
	await solve(m)
	await solve(m)
	await solve(m)
	await solve(m,false)
	check(s.correct.size()==8 and s.all_done() and s.side_done()==1,"delapan latihan wajib selesai, piket opsional belum selesai")
	await tick(2.5)
	check(s.period=="dismissed" and s.dismissal.cinematic and m.daily.minutes==720,"bel pulang otomatis jam 12.00")
	Engine.time_scale=3
	await tick(14.0)
	Engine.time_scale=1
	check(s.gate_open and not s.dismissal.cinematic and m.player.controls_enabled,"gerbang terbuka, pemain bebas")
	m.player.global_position=s.to_global(Vector3(0,.05,21.9))
	m.player.reset_motion_state()
	await tick(.45)
	check(not m.school_active and m.ui.mode=="city_intro","open world terbuka walau bantuan opsional belum lengkap")
	m.ui.primary.pressed.emit()
	check(m.learning_record.school_done==8 and m.learning_record.school_total==8 and m.learning_record.school_side_done==1,"rapor delapan latihan dan bantuan terpisah")
	# Hari keempat: festival adalah latihan kedelapan, bukan pengulangan di luar sekolah.
	m.daily.day=4
	m.learning_record.next_day(4,m.side_manager.xp)
	m.quiz.start_game(4,m.quest_npcs.size(),4)
	m._start_school(4)
	s=m.school
	s.correct.assign([0,1,2,3,4,5,6])
	s.period="afternoon"
	s._refresh()
	await tick(.35)
	await key(KEY_F)
	await tick(.9)
	check(m.learning.active and m.learning.kind=="festival","festival pada latihan terakhir Hari 4")
	await Helper.solve(m.learning,self)
	await snap("Festival")
	check(s.tasks_done()==8 and not m.learning_record.certificate.is_empty(),"festival memberi sertifikat dan kredit latihan")
	m.ui.primary.pressed.emit()
	await tick(.5)
	check(s.dismissal.cinematic,"bel pulang setelah festival")
	for f in [slot,slot+".bak",slot+".tmp"]:
		if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("HASIL JADWAL SEKOLAH: ",fails," kegagalan")
	quit(fails)

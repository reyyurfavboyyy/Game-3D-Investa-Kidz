extends SceneTree
## Uji autosave melalui interaksi UI/scene nyata dan proses yang benar-benar berakhir.
## Semua slot uji diberi nama unik; tidak pernah menulis user://savegame.json.
const Store=preload("res://scripts/save_manager.gd")
const Helper=preload("res://tests/learning_test_helper.gd")
var failures:=0

func _initialize():call_deferred("_run")
func tick(t:float=.15):await create_timer(t,true).timeout
func check(ok:bool,message:String):
	if ok:print("PASS: ",message)
	else:failures+=1;push_error("FAIL: "+message)

func _new_scene(slot:String) -> Node:
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	m.save_manager.path=slot
	m.ui.show_home(not m.save_manager.read().is_empty(),m.save_manager.summary())
	return m

func _city(m:Node) -> void:
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	m._start_city()
	await tick(.3)

func _talk(m:Node,npc:Node) -> void:
	m.player.global_position=npc.global_position+Vector3(0,.05,1.8)
	m.player.reset_motion_state()
	m._begin_dialogue(npc)
	await tick(.25)

func _answer(m:Node,index:int,correct:bool) -> void:
	await _talk(m,m.quest_npcs[index])
	m.ui.options[2].pressed.emit()
	var answer:int=int(m.quiz.current_question["answer"])
	m.ui.options[answer if correct else (answer+1)%4].pressed.emit()

func _close_dialogue(m:Node) -> void:
	if m.active_npc!=null:m._end_dialogue()
	await tick(.6)

func _child_case(mode:String,slot:String) -> void:
	var m=await _new_scene(slot)
	if mode=="verify":
		m.ui.home.continue_button.pressed.emit()
		await tick(.45)
		check(m.quiz.score==10 and m.quiz.collected==1 and not m.ui.home.visible,"Lanjutkan dalam proses baru memulihkan hasil autosave")
		quit(failures)
		return
	if mode!="menu":
		await _city(m)
		if mode in ["report","sleep"]:
			m.daily.set_time(1100)
			m.daily.enter_home()
			m.daily.show_rest()
			m.ui.options[0].pressed.emit()
			await tick(.15)
			check(m.ui.mode=="daily_report","fixture rapor belum dikonfirmasi")
			if mode=="sleep":
				m.ui.primary.pressed.emit()
				await tick(.65)
				check(m.daily.sleeping,"tidur sudah dikonfirmasi dan animasi sedang berjalan")
		else:
			await _answer(m,0,true)
			if mode=="safe":
				await _close_dialogue(m)
				m.daily.set_time(925)
				await tick(.1)
	if failures>0:quit(failures);return
	# Headless tidak memiliki tombol X OS, tetapi seluruh scene menerima
	# notifikasi WM_CLOSE_REQUEST yang sama. Main harus menutup proses sendiri.
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await tick(5.0)
	push_error("FAIL: permintaan tutup tidak mengakhiri proses")
	quit(1)

func _close_process(mode:String,slot:String) -> int:
	var args:=PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--rendering-method","gl_compatibility","--fixed-fps","60","--log-file",ProjectSettings.globalize_path(slot+".log"),"--script","res://tests/autosave_test.gd","--","close-case",mode,slot])
	var out:Array=[]
	var code:=OS.execute(OS.get_executable_path(),args,out,true,false)
	if code!=0:print("CLOSE CHILD ",mode,": ",out)
	return code

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()==3 and args[0]=="close-case":
		await _child_case(args[1],args[2])
		return
	var slot:="user://autosave-test-"+str(Time.get_ticks_usec())+".json"
	var m=await _new_scene(slot)
	check(not auto_accept_quit,"Main menangani permintaan penutupan sendiri")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not FileAccess.file_exists(slot),"menu awal tidak membuat save kosong")
	await _city(m)
	check(not FileAccess.file_exists(slot),"mulai kelas baru belum langsung menulis save")
	await _answer(m,0,true)
	check(not FileAccess.file_exists(slot),"feedback belum merupakan keadaan aman")
	await _close_dialogue(m)
	var first:Dictionary=m.save_manager.read()
	check(not first.is_empty() and int(first.get("score",-1))==10 and first.get("completed_main",[]).any(func(v):return int(v)==0),"jawaban benar tersimpan otomatis setelah dialog")
	await _answer(m,1,false)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(m.autosave_pending and m.ui.mode=="feedback" and m.save_manager.read()==first,"latar belakang di tengah dialog menunda save tanpa panel kesalahan")
	await _close_dialogue(m)
	var second:Dictionary=m.save_manager.read()
	check(int(second.get("score",-1))==10 and second.get("completed_main",[]).size()==2 and not m.autosave_pending,"jawaban keliru tetap tersimpan satu kali")
	var attempts:=0
	var mistakes:=0
	for row in second.get("learning",{}).get("subjects",{}).values():
		attempts+=int(row["attempts"])
		mistakes+=int(row["mistakes"])
	check(attempts==2 and mistakes==1,"catatan satu jawaban keliru dari dua percobaan tersimpan")
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	m.daily.set_time(905)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var background:Dictionary=m.save_manager.read()
	check(int(background.get("daily",{}).get("minute",0))==905,"fokus hilang di desktop menyimpan progres sekarang")
	var backup_text:=FileAccess.get_file_as_string(slot+".bak")
	m.daily.set_time(930)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(m.save_manager.read()==background and FileAccess.get_file_as_string(slot+".bak")==backup_text,"notifikasi latar belakang berulang tidak merotasi backup")
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(int(m.save_manager.read().get("daily",{}).get("minute",0))==930,"aplikasi dijeda pada peristiwa berikutnya menyimpan lagi")
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _talk(m,m.side_npcs[0])
	m.ui.options[2].pressed.emit()
	await _close_dialogue(m)
	check(int(m.save_manager.read().get("side_states",[0])[0])==1,"menerima side quest tersimpan setelah dialog")
	await _talk(m,m.quest_npcs[int(m.side_manager.definitions[0]["target_quest"])])
	await _close_dialogue(m)
	await _talk(m,m.side_npcs[0])
	m.ui.options[2].pressed.emit()
	await _close_dialogue(m)
	check(int(m.save_manager.read().get("side_states",[0])[0])==3 and m.side_manager.xp==15,"laporan side quest dan XP tersimpan")
	await _talk(m,m.quest_npcs[10])
	m.ui.options[2].pressed.emit()
	var before_practice:Dictionary=m.save_manager.read()
	check(m.learning.active and paused,"praktik kota aktif")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(m.autosave_pending and m.save_manager.read()==before_practice,"autosave praktik ditunda ketika dunia pause")
	await Helper.solve(m.learning,self)
	await _close_dialogue(m)
	var practice:Dictionary=m.save_manager.read()
	check(practice.get("completed_main",[]).any(func(v):return int(v)==10) and int(practice.get("score",-1))==20 and practice.get("learning",{}).get("activities",{}).has("market"),"praktik dan skor tersimpan setelah aktivitas dan dialog")
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	m.daily.set_time(1100)
	m.daily.enter_home()
	m.daily.show_rest()
	m.ui.options[0].pressed.emit()
	await tick(.15)
	check(m.ui.mode=="daily_report" and m.save_manager.read()==practice,"rapor belum dikonfirmasi tidak mengganti hari")
	m.ui.primary.pressed.emit()
	await tick(2.45)
	var morning:Dictionary=m.save_manager.read()
	check(int(morning.get("daily",{}).get("day",0))==2 and morning.get("daily",{}).get("location","")=="home" and morning.get("daily",{}).get("commute",false),"pagi baru di rumah tersimpan otomatis setelah bangun")
	check(int(morning.get("score",-1))==0 and int(morning.get("city_round",0))==2 and morning.get("city_history",[]).size()==1,"rotasi hari dan riwayat nilai tetap konsisten")
	m._return_main_menu()
	await tick(.75)
	m=current_scene
	m.save_manager.path=slot
	m.ui.show_home(true,m.save_manager.summary())
	var raw:=FileAccess.get_file_as_string(slot)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	m.ui.home.start_button.pressed.emit()
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(FileAccess.get_file_as_string(slot)==raw,"menu lama dan pilihan kelas tidak menimpa save valid")
	m.ui.home.show_page("home")
	m.ui.home.continue_button.pressed.emit()
	await tick(.45)
	check(m.daily.day==2 and m.daily.home_active and m.daily.commute and m.city_history.size()==1 and m.side_manager.xp==15,"Lanjutkan memuat hasil autosave tanpa simpan manual")

	# Menjalankan proses baru: notifikasi tutup harus benar-benar menghentikan
	# proses, kemudian file dibaca lagi dari disk oleh proses penguji ini.
	var close_slot:=slot+".close"
	for mode in ["dialog","safe","report","sleep"]:
		var path:String=close_slot+"-"+mode+".json"
		check(_close_process(mode,path)==0,"proses berakhir melalui notifikasi tutup: "+mode)
		var store=Store.new()
		store.path=path
		var data:Dictionary=store.read()
		match mode:
			"dialog":check(int(data.get("score",-1))==10 and data.get("completed_main",[]).any(func(v):return int(v)==0),"tutup di feedback menyimpan hasil setelah kamera kembali")
			"safe":check(int(data.get("score",-1))==10 and int(data.get("daily",{}).get("minute",0))>=925,"tutup normal menulis keadaan terbaru, bukan hanya autosave dialog sebelumnya")
			"report":check(int(data.get("daily",{}).get("day",0))==1 and data.get("daily",{}).get("location","")=="home","tutup pada rapor yang belum dikonfirmasi tidak mengarang hari baru")
			"sleep":check(int(data.get("daily",{}).get("day",0))==2 and data.get("daily",{}).get("commute",false),"tutup selama tidur terkonfirmasi menunggu hari baru siap disimpan")
	var menu_slot:=close_slot+"-dialog.json"
	var old:=FileAccess.get_file_as_string(menu_slot)
	check(_close_process("menu",menu_slot)==0 and FileAccess.get_file_as_string(menu_slot)==old,"tutup dari menu utama mempertahankan file sebelumnya byte demi byte")
	check(_close_process("verify",menu_slot)==0,"proses baru memulai Lanjutkan dari autosave hasil penutupan")
	print("HASIL AUTOSAVE: ",failures," kegagalan")
	quit(failures)

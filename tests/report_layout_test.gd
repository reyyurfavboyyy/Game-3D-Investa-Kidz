extends SceneTree
## Format dari data LearningRecord dan tata letak rapor; profil uji terisolasi.
const Record=preload("res://scripts/learning_record.gd")
var failures:=0
var checks:=0
var confirmations:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if ok:print("PASS: ",label)
	else:failures+=1;push_error("FAIL: "+label)
func tick(t:float=.25):await create_timer(t,true).timeout
func _run():
	if OS.get_user_data_dir().get_file()=="Game Investa - Petualangan Ilmu":quit(2);return
	var record:=Record.new()
	record.reset(4,120)
	record.school_done=8
	record.school_total=8
	record.school_side_done=2
	record.record_answer("Matematika",false)
	record.record_activity({"kind":"science","attempts":3,"mistakes":0,"score":100,"max_score":100})
	record.record_activity({"kind":"festival","grade":4,"attempts":3,"mistakes":0,"score":100,"max_score":100})
	var row:=record.report(4,0,1,12,120)
	var original:=row.duplicate(true)
	var words:=record.report_text(row)
	check(words=="RINGKASAN\nSekolah: 8/8 • Bantuan teman: 2/2\nNilai kota hari ini: 0/120 • Utama: 1/12\nXP hari ini: +0\n\nKEGIATAN\nPraktik IPA: Selesai • 0 koreksi\nFestival Ilmu: Selesai • 0 koreksi\n\nCATATAN\nUlangi besok: Matematika\nSertifikat Festival • Hari 4","format rapor sesuai contoh, nilai dari record")
	check(row==original and record.report(4,0,1,12,120)==original,"format tidak mengubah record atau sertifikat")
	var empty:=Record.new()
	empty.reset(2,15)
	var empty_row:=empty.report(5,0,0,12,15)
	var no_acts:=empty.report_text(empty_row)
	check(no_acts.contains("Belum ada kegiatan selesai") and no_acts.contains("Belum ada catatan latihan") and not no_acts.contains("Sertifikat Festival"),"tanpa kegiatan, tanpa catatan dan tanpa sertifikat")
	empty.school_total=5
	empty.record_answer("IPA",true)
	var legacy:=empty.report_text(empty.report(5,30,3,12,30))
	check(legacy.contains("Sekolah: 0/5") and not legacy.contains("Bantuan teman") and legacy.contains("Tidak ada koreksi tercatat") and legacy.contains("XP hari ini: +15"),"format lama dan alternatif tanpa koreksi")
	# Kondisi paling panjang: semua empat kegiatan dan semua materi perlu diulang.
	for subject in Record.SUBJECTS:record.record_answer(subject,false)
	record.record_activity({"kind":"market","attempts":4,"mistakes":2,"score":100,"max_score":100})
	record.record_activity({"kind":"crossing","attempts":4,"mistakes":1,"score":100,"max_score":100})
	var stress:=record.report(6,90,9,12,150)
	var stress_text:=record.report_text(stress)
	check(stress_text.contains("Belanja pasar: Selesai • 2 koreksi") and stress_text.contains("Keselamatan jalan: Selesai • 1 koreksi") and stress_text.contains("Festival Ilmu, ")==false and stress_text.contains("Ulangi besok: Matematika, IPA, Pengetahuan Umum, Keselamatan Jalan, Festival Ilmu"),"empat kegiatan dan semua materi tampil dinamis")
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.8)
	var m=current_scene
	var u=m.ui
	m.save_manager.path="user://report-layout-"+str(Time.get_ticks_usec())+".json"
	u.report_confirmed.connect(func():confirmations+=1)
	for sample in [row,empty_row,stress]:
		var text:=record.report_text(sample)
		u.show_learning_report(sample,text,true)
		await tick(.35)
		check(u.title.text=="Rapor Harian" and u.badge.text=="HARI %d • %s"%[int(sample["day"]),preload("res://scripts/difficulty.gd").label(int(sample["grade"])).to_upper()],"judul dan badge dinamis")
		check(u.report_sections.visible and u.report_titles[0].text=="RINGKASAN" and u.report_titles[1].text=="KEGIATAN" and u.report_titles[2].text=="CATATAN" and not u.story_row.visible and not u.feedback.visible,"tiga bagian terpisah, footer hijau disembunyikan")
		check(u.primary.text=="TIDUR" and u.primary.get_parent()==u.report_footer and u.report_footer.visible,"tombol yang sama di kanan bawah")
		check(root.get_visible_rect().encloses(u.panel.get_global_rect()) and u.panel.get_global_rect().encloses(u.report_sections.get_global_rect()) and u.panel.get_global_rect().encloses(u.primary.get_global_rect()),"kartu, data dan tombol utuh di viewport")
		check(u.primary.global_position.y>=u.report_sections.get_global_rect().end.y and u.primary.get_global_rect().end.x>u.panel.get_global_rect().get_center().x,"tombol di bawah isi, sisi kanan")
	u.primary.pressed.emit()
	check(confirmations==1,"TIDUR tetap memancarkan report_confirmed sekali")
	u.show_learning_report(row,words,false)
	await tick(.2)
	check(u.mode=="learning_report" and u.primary.text=="KEMBALI","rapor J hanya untuk dibaca, tidak memicu tidur")
	u.show_pause(false,"")
	await tick(.2)
	check(u.primary.get_parent()==u.modal_actions and u.story_row.visible and not u.report_sections.visible and not u.report_footer.visible and u.options[0].text=="LANJUTKAN","tata letak dialog biasa dipulihkan")
	print("HASIL RAPOR: ",checks-failures,"/",checks," lulus; ",failures," gagal")
	quit(failures)
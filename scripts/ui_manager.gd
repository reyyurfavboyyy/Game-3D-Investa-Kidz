extends CanvasLayer
const Difficulty=preload("res://scripts/difficulty.gd")
const HomeScreen=preload("res://scripts/home_screen.gd")
const LearningIllustrations=preload("res://scripts/learning_illustrations.gd")
## Kartu percakapan RPG: identitas NPC, jawaban bercabang, dan pilihan tindakan.
signal grade_selected(grade:int)
signal dialogue_selected(index:int)
signal answer_selected(index:int)
signal continue_pressed
signal restart_pressed
signal load_requested
signal pause_action(index:int)
signal pause_cancel
signal free_roam_pressed
signal journal_closed
signal audio_levels_changed(music:float,sfx:float)
signal sound_requested(key:String)
signal day_rest_selected(index:int)
signal report_confirmed
signal story_action(index:int)
var story_new:Button
signal wardrobe_selected(index:int)
signal snack_selected(index:int)
var hud:PanelContainer
var hud_label:Label
var day_label:Label
var help_label:Label
var side_tracker:Label
var prompt:Label
var overlay:ColorRect
var panel:PanelContainer
var title:Label
var badge:Label
var body:Label
var quiz_illustration:TextureRect
var feedback:Label
var options:Array[Button]=[]
var primary:Button
var mode:=""
var modal_active:=true
var reveal:Tween
var modal_words:VBoxContainer
var story_row:HBoxContainer
var modal_actions:VBoxContainer
var report_sections:VBoxContainer
var report_titles:Array[Label]=[]
var report_details:Array[Label]=[]
var report_footer:HBoxContainer
var regular_panel_grow_vertical:int
var pause_save_heading:Label
var audio_controls:VBoxContainer
var music_slider:HSlider
var sfx_slider:HSlider
var home:Control
var material_id:int=0 # ID bank lama; label antarmuka berasal dari Difficulty.

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	var root:=Control.new()
	root.name="Root"
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud=PanelContainer.new()
	hud.name="HUD"
	hud.position=Vector2(18,18)
	hud.custom_minimum_size=Vector2(315,0)
	hud.add_theme_stylebox_override("panel",_style(Color(.06,.12,.19,.92),13,Color(.30,.44,.49,.8),1,12))
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var info:=VBoxContainer.new()
	hud.add_child(info)
	info.add_theme_constant_override("separation",4)
	day_label=_label(17)
	day_label.modulate=Color("#ffe09a")
	day_label.hide()
	info.add_child(day_label)
	hud_label=_label(17)
	info.add_child(hud_label)
	side_tracker=_label(15)
	side_tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	side_tracker.custom_minimum_size.x=310
	side_tracker.modulate=Color(.35,.90,1)
	info.add_child(side_tracker)
	side_tracker.hide()
	# Petunjuk umum rendah di kiri; aksi F tetap memakai prompt kontekstual.
	help_label=_label(14)
	help_label.text="WASD/Panah Jalan • Shift Lari • J Jurnal • ESC Pause"
	help_label.modulate=Color(.93,.96,.98)
	help_label.add_theme_color_override("font_outline_color",Color(.04,.08,.12,.90))
	help_label.add_theme_constant_override("outline_size",2)
	# StyleBox pada label yang sama: otomatis tersembunyi saat pause, modal atau peta.
	var pill:=_style(Color(.025,.075,.115,.70),15,Color.TRANSPARENT,0,11)
	pill.content_margin_top=5
	pill.content_margin_bottom=5
	help_label.add_theme_stylebox_override("normal",pill)
	root.add_child(help_label)
	help_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	help_label.offset_left=18
	help_label.offset_right=18+ceilf(help_label.get_combined_minimum_size().x)
	help_label.offset_top=-12-ceilf(help_label.get_combined_minimum_size().y)
	help_label.offset_bottom=-12
	help_label.hide()
	prompt=_label(20,true)
	root.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-265
	prompt.offset_right=265
	prompt.offset_top=-80
	prompt.offset_bottom=-24
	prompt.add_theme_color_override("font_outline_color",Color(.08,.13,.18))
	prompt.add_theme_constant_override("outline_size",9)
	overlay=ColorRect.new()
	overlay.name="Overlay"
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	panel=PanelContainer.new()
	panel.name="DialogueCard"
	panel.add_theme_stylebox_override("panel",_style(Color(.075,.135,.205,.97),19,Color(.92,.76,.42,.92),2,20))
	overlay.add_child(panel)
	regular_panel_grow_vertical=panel.grow_vertical
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	panel.add_child(column)
	var header:=HBoxContainer.new()
	column.add_child(header)
	title=_label(28)
	title.modulate=Color(1,.89,.65)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	badge=_label(15,true)
	badge.modulate=Color(.90,.81,.64)
	header.add_child(badge)
	var divider:=HSeparator.new()
	divider.modulate=Color(.84,.68,.36,.65)
	column.add_child(divider)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",22)
	column.add_child(row)
	modal_words=VBoxContainer.new()
	modal_words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	modal_words.add_theme_constant_override("separation",10)
	row.add_child(modal_words)
	# Label khusus pause; dialog dan konfirmasi lain tidak memakainya.
	pause_save_heading=_label(16)
	pause_save_heading.text="SAVE TERAKHIR"
	pause_save_heading.modulate=Color(.90,.81,.64)
	modal_words.add_child(pause_save_heading)
	pause_save_heading.hide()
	story_row=HBoxContainer.new()
	story_row.add_theme_constant_override("separation",10)
	modal_words.add_child(story_row)
	quiz_illustration=TextureRect.new()
	quiz_illustration.custom_minimum_size=Vector2(86,86)
	quiz_illustration.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	quiz_illustration.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	quiz_illustration.mouse_filter=Control.MOUSE_FILTER_IGNORE
	story_row.add_child(quiz_illustration)
	quiz_illustration.hide()
	body=_label(22)
	body.custom_minimum_size=Vector2(320,112)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story_row.add_child(body)
	# Tiga kelompok informasi rapor terpisah, memakai warna dari kartu yang sama.
	report_sections=VBoxContainer.new()
	report_sections.add_theme_constant_override("separation",12)
	modal_words.add_child(report_sections)
	for i in range(3):
		var group:=VBoxContainer.new()
		group.add_theme_constant_override("separation",3)
		report_sections.add_child(group)
		var group_title:=_label(14)
		group_title.modulate=Color(.90,.81,.64)
		group.add_child(group_title)
		report_titles.append(group_title)
		var detail:=_label(18)
		detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		group.add_child(detail)
		report_details.append(detail)
	report_sections.hide()
	feedback=_label(17)
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	modal_words.add_child(feedback)
	# Pengaturan audio tersedia dari menu awal dan pause tanpa membuka scene baru.
	audio_controls=VBoxContainer.new()
	audio_controls.add_theme_constant_override("separation",7)
	modal_words.add_child(audio_controls)
	music_slider=_audio_slider("Musik",.65)
	sfx_slider=_audio_slider("SFX",.80)
	music_slider.value_changed.connect(_audio_changed)
	sfx_slider.value_changed.connect(_audio_changed)
	audio_controls.hide()
	modal_actions=VBoxContainer.new()
	modal_actions.custom_minimum_size=Vector2(390,0)
	modal_actions.add_theme_constant_override("separation",7)
	row.add_child(modal_actions)
	for i in range(4):
		var option:=_button()
		option.name="Option%d"%(i+1)
		option.pressed.connect(_on_option_pressed.bind(i))
		modal_actions.add_child(option)
		options.append(option)
	primary=_button()
	primary.name="Primary"
	primary.pressed.connect(_on_primary_pressed)
	modal_actions.add_child(primary)
	report_footer=HBoxContainer.new()
	report_footer.alignment=BoxContainer.ALIGNMENT_END
	column.add_child(report_footer)
	report_footer.hide()
	report_footer.add_theme_constant_override("separation",12)
	story_new=_button()
	story_new.text="MAIN BARU"
	story_new.custom_minimum_size.x=170
	story_new.alignment=HORIZONTAL_ALIGNMENT_CENTER
	report_footer.add_child(story_new)
	story_new.hide()
	story_new.pressed.connect(func():
		if mode=="story_end":story_action.emit(1)
	)
	home=HomeScreen.new()
	home.name="HomeScreen"
	root.add_child(home)
	home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home.hide()
	home.page_changed.connect(_home_page_changed)
	home.grade_selected.connect(func(grade:int):grade_selected.emit(grade))
	home.load_requested.connect(func():load_requested.emit())
	home.sound_requested.connect(func(key:String):sound_requested.emit(key))
	home.audio_changed.connect(_home_audio_changed)
	home.quit_requested.connect(func():get_tree().quit())

func _audio_slider(caption:String,initial:float) -> HSlider:
	var line:=HBoxContainer.new()
	line.add_theme_constant_override("separation",10)
	var label:=_label(15)
	label.text=caption
	label.custom_minimum_size.x=76
	line.add_child(label)
	var slider:=HSlider.new()
	slider.min_value=0
	slider.max_value=1
	slider.step=.05
	slider.value=initial
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size=Vector2(150,20)
	line.add_child(slider)
	audio_controls.add_child(line)
	return slider

func set_audio_levels(music:float,sfx:float) -> void:
	music_slider.set_value_no_signal(music)
	sfx_slider.set_value_no_signal(sfx)
	if is_instance_valid(home):home.set_audio_levels(music,sfx)

func _audio_changed(_value:float) -> void:
	if is_instance_valid(home):home.set_audio_levels(music_slider.value,sfx_slider.value)
	audio_levels_changed.emit(music_slider.value,sfx_slider.value)

func _home_audio_changed(music:float,sfx:float) -> void:
	music_slider.set_value_no_signal(music)
	sfx_slider.set_value_no_signal(sfx)
	audio_levels_changed.emit(music,sfx)

func _home_page_changed(page:String) -> void:
	mode=page
	modal_active=true

func _style(color:Color,radius:int,border:Color,width:int,padding:int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.border_color=border
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding*.65
	style.content_margin_bottom=padding*.65
	return style

func _label(font_size:int,centered:bool=false) -> Label:
	var l:=Label.new()
	l.add_theme_font_size_override("font_size",font_size)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func _button() -> Button:
	var b:=Button.new()
	b.custom_minimum_size=Vector2(0,42)
	b.add_theme_font_size_override("font_size",18)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_stylebox_override("normal",_style(Color(.15,.23,.32),10,Color(.42,.52,.57,.75),1,12))
	b.add_theme_stylebox_override("hover",_style(Color(.27,.39,.47),10,Color(.96,.81,.48),2,12))
	b.add_theme_stylebox_override("pressed",_style(Color(.11,.18,.25),10,Color(.96,.81,.48),2,12))
	b.add_theme_stylebox_override("disabled",_style(Color(.13,.16,.21),10,Color(.2,.25,.30),1,12))
	b.focus_mode=Control.FOCUS_NONE
	return b

func _modal(new_mode:String,heading:String,tag:String,message:String,cinematic:bool,animate:bool=false) -> void:
	mode=new_mode
	home.hide()
	var is_pause:=new_mode=="pause"
	var is_report:=new_mode in ["daily_report","learning_report"]
	# Pindahkan tombol yang sama, bukan membuat aksi/signal baru.
	var button_parent:Control=modal_actions
	if is_report:button_parent=report_footer
	if primary.get_parent()!=button_parent:primary.reparent(button_parent,false)
	primary.custom_minimum_size.x=180 if is_report else 0
	primary.alignment=HORIZONTAL_ALIGNMENT_CENTER if is_report else HORIZONTAL_ALIGNMENT_LEFT
	report_footer.visible=is_report
	story_new.hide()
	modal_actions.visible=not is_report
	story_row.visible=not is_report
	report_sections.visible=is_report
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH if is_report else regular_panel_grow_vertical
	audio_controls.visible=is_pause
	pause_save_heading.visible=is_pause
	modal_words.alignment=BoxContainer.ALIGNMENT_CENTER if is_pause else BoxContainer.ALIGNMENT_BEGIN
	modal_active=true
	hud.hide()
	prompt.hide()
	overlay.show()
	overlay.color=Color(.025,.05,.085,.12) if cinematic else Color(.025,.05,.085,.78)
	if cinematic:
		panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		panel.offset_left=30
		panel.offset_right=-30
		panel.offset_top=-307
		panel.offset_bottom=-24
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.offset_left=-480
		panel.offset_right=480
		panel.offset_top=-160 if is_pause else -145
		panel.offset_bottom=160 if is_pause else 145
	title.text=heading
	badge.text=tag
	body.add_theme_font_size_override("font_size",19 if is_pause else 22)
	body.custom_minimum_size.y=0 if is_pause else 112
	body.text=message
	quiz_illustration.hide()
	feedback.text=""
	feedback.hide()
	primary.hide()
	for b in options:
		b.hide()
		b.disabled=false
	if reveal and reveal.is_running():reveal.kill()
	panel.modulate=Color.WHITE
	if animate:
		panel.modulate.a=0
		reveal=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		reveal.tween_property(panel,"modulate:a",1.0,.27)

func _choices(labels:Array) -> void:
	for i in range(labels.size()):
		options[i].text=str(labels[i])
		options[i].visible=options[i].text!=""
		options[i].disabled=options[i].text==""

func show_home(has_save:bool=false,summary:String="") -> void:
	modal_active=true
	overlay.hide()
	hud.hide()
	prompt.hide()
	home.show()
	home.update_save(has_save,summary)
	home.show_page("home",false)

func show_grade_selection(has_save:bool=false,summary:String="") -> void:
	show_home(has_save,summary)
	home.show_page("grade",false)

func show_pause(has_save:bool,summary:String,notice:String="") -> void:
	# Format dan sumber save sama dengan lobi. Tidak menyimpan ulang data.
	var message:String=home.format_saved_card(summary) if has_save else "Belum ada save."
	_modal("pause","PAUSE","ESC untuk lanjut",message,false)
	_choices(["LANJUTKAN","SIMPAN","MUAT SAVE","MENU UTAMA"])
	options[2].disabled=not has_save
	if notice!="":
		feedback.text=notice
		feedback.modulate=Color(.55,.96,.72)
		feedback.show()

func show_load_confirm(summary:String) -> void:
	_modal("pause_load","Muat game terakhir?","KONFIRMASI","Progres yang belum disimpan dalam sesi ini akan diganti oleh save terakhir.\n\n"+summary,false)
	_choices(["Ya, muat game","Batal"])

func show_menu_confirm() -> void:
	_modal("pause_menu","Kembali ke menu utama?","KONFIRMASI","Kamu bisa menyimpan progres dahulu, atau kembali tanpa menyimpan. Save lama tidak dihapus.",false)
	_choices(["Simpan dan kembali","Kembali tanpa menyimpan","Batal"])

func _input(event:InputEvent) -> void:
	# UI harus tetap menerima input ketika SceneTree paused.
	if mode in ["pause","pause_load","pause_menu"] and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause_cancel.emit()


func show_dialogue(npc:String,role:String,message:String,available:bool,completed:bool,animate:bool=false,side_option:String="",side_status:String="",read_topics:Array[int]=[],ordinary_hint:bool=false) -> void:
	var status:="  •  QUEST UTAMA" if available else ("  •  SELESAI" if completed else "  •  DIALOG")
	# Opsi tersembunyi tidak ditampilkan ulang; ID tiap tombol tetap stabil.
	var choice:="Mulai tantangan belajar" if available else ""
	if ordinary_hint and not read_topics.has(2):choice="Bagaimana cara menemukan quest?"
	if side_status!="":
		status="  •  SIDE QUEST / "+side_status.to_upper()
		choice=side_option
	_modal("dialogue",npc,role.to_upper()+status,message,true,animate)
	_choices(["Siapa kamu?" if not read_topics.has(0) else "","Ceritakan tempat ini" if not read_topics.has(1) else "",choice,"Akhiri percakapan"])
	feedback.text="Tidak ada topik baru  •  Esc untuk kembali" if not options[0].visible and not options[1].visible and not options[2].visible else "Pilih topik di sebelah kanan  •  Esc untuk kembali"
	feedback.modulate=Color(.74,.84,.88)
	feedback.show()


func show_school_dialogue(npc:String,role:String,message:String,choices:Array,animate:bool=false) -> void:
	_modal("dialogue",npc,role.to_upper()+"  •  SD INVESTA",message,true,animate)
	_choices(choices)
	feedback.text="Pilih tindakan  |  Esc untuk kembali"
	feedback.modulate=Color(.76,.84,.89)
	feedback.show()

func show_school_feedback(result:Dictionary) -> void:
	show_feedback(result)
	body.text=("Hebat! Latihanmu benar." if result["correct"] else "Belum tepat. Coba lagi, ya!")+"\n\n"+str(result["explanation"])
	feedback.text="Latihan sekolah terpisah dari skor kota. Kamu bisa mencoba lagi."

func show_school_journal(message:String,done:int,is_map:bool,total:int=8) -> void:
	_modal("journal","Denah Sekolah" if is_map else "Jurnal Tugas Sekolah","LEVEL %s | %d / %d"%[Difficulty.label(material_id).to_upper(),done,total],message,false,true)
	body.add_theme_font_size_override("font_size",17)
	panel.offset_top=-218
	panel.offset_bottom=218
	feedback.text="Bantuan teman tersedia saat istirahat. Gerbang terbuka setelah dua sesi pelajaran selesai."
	feedback.modulate=Color(.50,.86,1)
	feedback.show()
	primary.text="Kembali (Esc / J / M)"
	primary.show()

func set_day_status(status:String) -> void:
	day_label.text=status
	day_label.visible=not status.is_empty()
	hud.call_deferred("reset_size")

func show_day_rest(day:int,clock:String,can_sleep:bool,finale:bool=false) -> void:
	var msg:="Sudah sore. Tidur untuk memulai Hari %d. Nilai hari ini dicatat. Besok ada kuis baru; XP dan misi sampingan tetap tersimpan."%(day+1) if can_sleep else "Masih siang. Beristirahat sampai pukul 17:30, atau kembali menjelajahi kota."
	if can_sleep and finale:msg="Festival Ilmu selesai! Baca rapor harian dan lihat hasil petualanganmu sebelum tidur."
	_modal("daily_rest","Rumahmu","HARI %d  |  %s"%[day,clock],msg,false,true)
	_choices(["Tidur sampai besok" if can_sleep else "Istirahat sampai sore","Kembali bermain"])

func show_day_sleep(next_day:int) -> void:
	_modal("daily_sleep","Selamat malam","ISTIRAHAT","Tidur cukup membuat kita siap belajar.\n\nEsok: Hari %d, pukul 07:00."%next_day,false,true)

func show_city_intro(day:int=1) -> void:
	_modal("city_intro","Sepulang sekolah","BAB 2  •  KOTA ILMU","Semua pelajaran selesai! Pulanglah ke rumah, simpan tas sekolah dan ganti baju santai di lemari sebelum memulai petualangan kota.",false,true)
	if day>1:
		badge.text="HARI %d | SIANG"%day
		body.text="Sekolah hari ini selesai. Pulang dan ganti baju santai di rumah. Penunjuk arah menuju rumah sudah aktif; misi kota terbuka setelah berganti baju."
	primary.text="Pulang ke rumah"
	primary.show()

func update_school_hud(grade:int,done:int,objective:String,period:String="PELAJARAN PAGI",side_done:int=0,total:int=8) -> void:
	material_id=grade
	hud_label.text="SD Investa • %s • %s\nPelajaran %d/%d • Bantuan teman %d/2"%[Difficulty.label(grade),period.capitalize(),done,total,side_done]
	side_tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	side_tracker.text=objective
	side_tracker.show()
	hud.call_deferred("reset_size")

func show_question(question:Dictionary,npc:String) -> void:
	_modal("quiz",npc,"LEVEL "+Difficulty.label(material_id).to_upper()+" | "+str(question.get("category","")).to_upper(),str(question["question"]),true)
	quiz_illustration.texture=LearningIllustrations.subject_icon(str(question.get("category","Pengetahuan Umum")))
	quiz_illustration.show()
	var labels:Array=[]
	for i in range(4):labels.append("%s. %s"%[char(65+i),question["options"][i]])
	_choices(labels)
	feedback.text=_quiz_instruction(question,"Pilih jawaban yang paling tepat. | Esc: batal")
	feedback.modulate=Color(.76,.84,.89)
	feedback.show()

func _quiz_instruction(question:Dictionary,base:String) -> String:
	var hint:=Difficulty.hint(material_id,question)
	return base if hint.is_empty() else "Petunjuk: "+hint+"\n"+base

func show_feedback(result:Dictionary) -> void:
	var correct_text:=options[result["correct_index"]].text
	mode="feedback"
	body.text=("Hebat! Jawabanmu benar. +10 poin" if result["correct"] else "Belum tepat. Jawaban benar: "+correct_text)+"\n\n"+str(result["explanation"])
	feedback.text="Tantangan selesai. Terus semangat belajar!"
	feedback.modulate=Color(.57,1,.69) if result["correct"] else Color(1,.84,.48)
	feedback.show()
	badge.text="HASIL TANTANGAN"
	for b in options:b.hide()
	primary.text="Lanjutkan percakapan"
	primary.show()

func show_finish(score:int,maximum:int,side_done:int=0,side_total:int=8,xp:int=0) -> void:
	_modal("finish","Tantangan hari ini selesai!","LEVEL %s | 12 TANTANGAN SELESAI"%Difficulty.label(material_id).to_upper(),"Skor akademik: %d / %d\nSide quest: %d / %d  |  XP: %d\nKamu masih bisa menjelajahi kota dan menyelesaikan misi sampingan. Pulang dan tidur untuk tantangan hari berikutnya."%[score,maximum,side_done,side_total,xp],false,true)
	_choices([])
	primary.text="Lanjut eksplorasi / pulang"
	primary.show()

func show_journal(message:String,done:int,total:int,xp:int) -> void:
	_modal("journal","Jurnal Side Quest","LEVEL %s | %d / %d | XP %d"%[Difficulty.label(material_id).to_upper(),done,total,xp],message,false,true)
	body.add_theme_font_size_override("font_size",17)
	panel.offset_top=-228
	panel.offset_bottom=228
	feedback.text="Terima misi dari NPC bertanda tanya biru. Tujuan aktif muncul di peta."
	feedback.modulate=Color(.50,.86,1)
	feedback.show()
	primary.text="Kembali (J / Esc)"
	primary.show()


func begin_return() -> void:
	mode="transition"
	modal_active=true
	overlay.hide()

func close_modal() -> void:
	home.hide()
	overlay.hide()
	modal_active=false
	mode=""
	hud.show()
	prompt.show()

func update_hud(grade:int,score:int,collected:int,total:int,side_done:int=0,side_total:int=8,xp:int=0,city_total:int=-1) -> void:
	material_id=grade
	var city_value:=city_total if city_total>=0 else score
	side_tracker.autowrap_mode=TextServer.AUTOWRAP_OFF
	hud_label.text="%s • Skor %d • %d XP • Nilai Kota %d\nUtama %d/%d • Side %d/%d"%[Difficulty.label(grade),score,xp,city_value,collected,total,side_done,side_total]
	hud.call_deferred("reset_size")

func set_side_tracker(target:String) -> void:
	side_tracker.text="Misi aktif • "+target if not target.is_empty() else "Jelajahi kota"
	side_tracker.show()
	hud.call_deferred("reset_size")

func _process(_delta:float) -> void:
	if not is_instance_valid(help_label):return
	var game:=get_parent()
	var map_is_open:bool=game!=null and "map" in game and is_instance_valid(game.map) and game.map.map_open
	help_label.visible=hud.is_visible_in_tree() and not modal_active and not map_is_open

func set_interact_hint(npc:String) -> void:
	prompt.text="F  |  Bicara dengan "+npc if npc!="" else ""

func show_error(message:String) -> void:
	if home.visible:
		home.show_error(message)
		return
	feedback.text=message
	feedback.modulate=Color(1,.8,.5)
	feedback.show()

func _on_option_pressed(index:int) -> void:
	if index<0 or index>=options.size() or not options[index].visible or options[index].disabled:return
	if mode!="quiz":sound_requested.emit("ui_click")
	match mode:
		"dialogue":dialogue_selected.emit(index)
		"quiz":answer_selected.emit(index)
		"daily_rest":day_rest_selected.emit(index)
		"story_level","story_confirm","home_confirm":story_action.emit(index)
		"wardrobe":wardrobe_selected.emit(index)
		"lunchbox":snack_selected.emit(index)
		"finish":restart_pressed.emit()
		"pause","pause_load","pause_menu":pause_action.emit(index)

func _on_primary_pressed() -> void:
	sound_requested.emit("ui_click")
	if mode in ["feedback","city_intro","learning_report"]:continue_pressed.emit()
	elif mode=="daily_report":report_confirmed.emit()
	elif mode=="story_end":story_action.emit(0)
	elif mode=="finish":free_roam_pressed.emit()
	elif mode=="journal":journal_closed.emit()
	elif mode=="lunchbox":snack_selected.emit(-1)

func show_learning_feedback(heading:String,words:String,at_school:bool,certificate:bool) -> void:
	_modal("feedback",heading,"PENGHARGAAN" if certificate else "HASIL PRAKTIK",words,true,true)
	feedback.text="Sertifikat tercatat di rapor harian." if certificate else ("Satu latihan sekolah selesai." if at_school else "+10 poin akademik")
	feedback.modulate=Color("#a4f0c3")
	feedback.show()
	primary.text="Lanjutkan"
	primary.show()

func show_learning_report(row:Dictionary,words:String,for_sleep:bool) -> void:
	var header:="HARI %s • %s"%[str(row.get("day","-")),Difficulty.label(int(row.get("grade",0))).to_upper()]
	_modal("daily_report" if for_sleep else "learning_report","Rapor Harian",header,words,false,true)
	panel.offset_left=-355
	panel.offset_right=355
	panel.offset_top=-170
	panel.offset_bottom=170
	var blocks:=words.split("\n\n",false)
	if blocks.size()==report_titles.size():
		for i in range(blocks.size()):
			var heading:=blocks[i].get_slice("\n",0)
			report_titles[i].text=heading
			report_details[i].text=blocks[i].substr(heading.length()+1)
	else:
		# Ringkasan lama atau format lain tetap bisa dibaca tanpa referensi node hilang.
		report_sections.hide()
		story_row.show()
		body.add_theme_font_size_override("font_size",18)
	feedback.hide()
	primary.text="TIDUR" if for_sleep else "KEMBALI"
	primary.show()

func show_story_end(row:Dictionary,words:String,days:int) -> void:
	show_learning_report(row,words,true)
	mode="story_end"
	title.text="Rapor 4 Hari" if days==4 else "Rapor Akhir"
	badge.text="CERITA TAMAT • "+Difficulty.label(int(row.grade)).to_upper()
	panel.offset_left=-380
	panel.offset_right=380
	story_new.show()
	primary.text="LANJUT MAIN"

func show_story_level() -> void:
	_modal("story_level","Main baru","PILIH LEVEL","Pilih tantangan untuk petualangan berikutnya. Progresmu belum berubah.",false)
	_choices(Difficulty.BUTTON_LABELS+["KEMBALI"])

func show_restart_confirm(grade:int,from_home:bool) -> void:
	_modal("home_confirm" if from_home else "story_confirm","Mulai dari Hari 1?",Difficulty.label(grade).to_upper(),"Save lama akan diganti saat permainan baru tersimpan. Skor, XP, misi dan sertifikat dimulai dari awal.",false)
	_choices(["BATAL","YA, MAIN BARU"])

func show_class_question(question:Dictionary,index:int,period:String) -> void:
	show_question(question,"Bu Mirna")
	badge.text="%s | %d/4 | %s | %s"%[period,posmod(index,4)+1,Difficulty.label(material_id).to_upper(),str(question.get("category",""))]
	feedback.text=_quiz_instruction(question,"Jika belum tepat, coba lagi. | Esc: berdiri")

func show_wardrobe_menu(morning:bool,attire:String,pending:bool) -> void:
	var words:="Pakai seragam merah putih dan ambil tas sebelum berangkat sekolah." if morning else "Simpan tas sekolah dan ganti seragam dengan kaus serta celana santai."
	if not pending and attire==("uniform_bag" if morning else "casual"):words="Pakaianmu sudah sesuai kegiatan hari ini."
	_modal("wardrobe","Lemari Pakaian","PERSIAPAN SEKOLAH" if morning else "SELESAI SEKOLAH",words,false,true)
	_choices(["Pakai seragam + tas" if morning else "Ganti baju santai","Kembali"])

func show_wardrobe_transition(morning:bool) -> void:
	_modal("wardrobe_transition","Sebentar...","BERGANTI PAKAIAN","Menyiapkan seragam dan tas." if morning else "Menyimpan tas dan memakai pakaian santai.",false)
	overlay.color=Color(.025,.05,.085,1.0)

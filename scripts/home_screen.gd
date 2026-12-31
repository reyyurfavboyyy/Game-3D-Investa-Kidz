extends Control
const Difficulty=preload("res://scripts/difficulty.gd")
const SaveStore=preload("res://scripts/save_manager.gd")
const SideQuests=preload("res://scripts/side_quest_manager.gd")
const MONTHS_ID:=["Jan","Feb","Mar","Apr","Mei","Jun","Jul","Agu","Sep","Okt","Nov","Des"]
## Menu utama mandiri. Latar adalah kota 3D sungguhan, bukan gambar statis.
signal page_changed(page:String)
signal grade_selected(grade:int)
signal load_requested
signal sound_requested(key:String)
signal audio_changed(music:float,sfx:float)
signal quit_requested
var page:String="home"
var has_save:bool=false
var save_summary:String=""
var start_button:Button
var continue_button:Button
var settings_button:Button
var help_button:Button
var exit_button:Button
var back_button:Button
var grade_buttons:Array[Button]=[]
var home_music:HSlider
var home_sfx:HSlider
var saved_card:PanelContainer
var saved_text:Label
var save_heading:Label
var progress:ProgressBar
var error_label:Label
var home_page:VBoxContainer
var grade_page:VBoxContainer
var settings_page:VBoxContainer
var help_page:VBoxContainer
var exit_page:VBoxContainer
var pages:Dictionary={}
var deck:VBoxContainer
var section_title:Label
var section_subtitle:Label
var wordmark:Label
var footer:Label
var kicker:Label
var location_badge:PanelContainer
var animation:Tween
var bold_font:FontVariation
const INK:=Color("#102332")
const PAPER:=Color("#f5fbf8")
const MINT:=Color("#83dfba")
const GOLD:=Color("#ffc873")
const MUTED:=Color("#a9c4c7")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	bold_font=FontVariation.new()
	bold_font.base_font=ThemeDB.fallback_font
	bold_font.variation_embolden=.8
	# Rona gelap lembut di kiri; sisi kanan tetap menampilkan dunia dan karakter.
	var shade:=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
	void fragment(){
		float left=1.0-smoothstep(0.28,0.78,UV.x);
		float bottom=smoothstep(0.62,1.0,UV.y)*0.38;
		float top=(1.0-smoothstep(0.0,0.19,UV.y))*0.18;
		float a=clamp(0.16+left*0.78+bottom+top,0.0,0.96);
		COLOR=vec4(0.025,0.075,0.105,a);
	}"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	shade.material=mat
	# Bingkai editorial bagian atas dan bawah.
	kicker=_label("I N V E S T A   /   E D U K A S I   3 D",13,MINT,true)
	kicker.position=Vector2(54,28)
	add_child(kicker)
	kicker.hide()
	location_badge=PanelContainer.new()
	location_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	location_badge.add_theme_stylebox_override("panel",_box(Color(.035,.10,.14,.85),Color(.53,.87,.74,.50),10,1,13))
	add_child(location_badge)
	location_badge.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	location_badge.offset_left=-215
	location_badge.offset_right=-44
	location_badge.offset_top=26
	location_badge.offset_bottom=60
	var top_right:=_label("KOTA ILMU   •   LIVE",14,PAPER,true)
	top_right.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	location_badge.add_child(top_right)
	location_badge.hide()
	footer=_label("v1.0 • PKL 2026",13,MUTED,true)
	add_child(footer)
	footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	footer.offset_left=54
	footer.offset_top=-38
	footer.offset_right=420
	footer.offset_bottom=-12
	deck=VBoxContainer.new()
	deck.add_theme_constant_override("separation",9)
	add_child(deck)
	deck.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	deck.position=Vector2(54,52)
	deck.custom_minimum_size=Vector2(435,0)
	deck.size=Vector2(435,0)
	var accent:=ColorRect.new()
	accent.color=GOLD
	accent.custom_minimum_size=Vector2(48,4)
	accent.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	deck.add_child(accent)
	wordmark=_label("Petualangan Kota Ilmu",46,PAPER,true)
	deck.add_child(wordmark)
	section_title=_label("INVESTA KIDZ",20,GOLD,true)
	deck.add_child(section_title)
	section_subtitle=_label("",17,PAPER,false)
	section_subtitle.custom_minimum_size.x=435
	section_subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	deck.add_child(section_subtitle)
	var separator:=Control.new()
	separator.custom_minimum_size.y=2
	deck.add_child(separator)
	home_page=_make_page("home")
	continue_button=_button("LANJUTKAN",true)
	home_page.add_child(continue_button)
	continue_button.pressed.connect(_continue)
	start_button=_button("MAIN BARU",false)
	home_page.add_child(start_button)
	start_button.pressed.connect(_open.bind("grade"))
	settings_button=_button("PENGATURAN",false)
	home_page.add_child(settings_button)
	settings_button.pressed.connect(_open.bind("settings"))
	var bottom_row:=HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation",9)
	home_page.add_child(bottom_row)
	help_button=_button("CARA MAIN",false,true)
	exit_button=_button("KELUAR",false,true)
	for b in [help_button,exit_button]:
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		bottom_row.add_child(b)
	help_button.pressed.connect(_open.bind("help"))
	exit_button.pressed.connect(_open.bind("exit"))
	grade_page=_make_page("grade")
	for i in range(3):
		var b:=_button(Difficulty.BUTTON_LABELS[i],i==0)
		grade_page.add_child(b)
		grade_buttons.append(b)
		b.pressed.connect(_choose_grade.bind(Difficulty.IDS[i]))
	back_button=_button("KEMBALI",false,true)
	grade_page.add_child(back_button)
	back_button.pressed.connect(_open.bind("home"))
	settings_page=_make_page("settings")
	home_music=_slider(settings_page,"Musik latar",.65)
	home_sfx=_slider(settings_page,"Efek suara",.80)
	home_music.value_changed.connect(_level_changed)
	home_sfx.value_changed.connect(_level_changed)
	var close_settings:=_button("KEMBALI",false,true)
	settings_page.add_child(close_settings)
	close_settings.pressed.connect(_open.bind("home"))
	help_page=_make_page("help")
	for line in ["WASD / Panah     Jalan","Shift     Lari        Space     Lompat","Q / E atau klik kanan + geser     Kamera","F     Bicara dengan NPC","M     Peta         J     Jurnal misi","Esc     Pause dan simpan game"]:
		var l:=_label(line,16,PAPER,true)
		help_page.add_child(l)
	var close_help:=_button("KEMBALI",false,true)
	help_page.add_child(close_help)
	close_help.pressed.connect(_open.bind("home"))
	exit_page=_make_page("exit")
	var no:=_button("KEMBALI KE MENU",true)
	exit_page.add_child(no)
	no.pressed.connect(_open.bind("home"))
	var yes:=_button("KELUAR DARI GAME",false)
	exit_page.add_child(yes)
	yes.pressed.connect(func():sound_requested.emit("ui_click");quit_requested.emit())
	error_label=_label("",15,GOLD,true)
	error_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	deck.add_child(error_label)
	error_label.hide()
	# Informasi save ditempatkan di kanan bawah, terpisah dari tombol navigasi.
	saved_card=PanelContainer.new()
	saved_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	saved_card.add_theme_stylebox_override("panel",_box(Color(.035,.10,.14,.87),Color(.53,.87,.74,.48),14,1,15))
	add_child(saved_card)
	saved_card.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	saved_card.offset_left=-294
	saved_card.offset_right=-44
	saved_card.offset_top=-155
	saved_card.offset_bottom=-24
	saved_card.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var save_col:=VBoxContainer.new()
	save_col.add_theme_constant_override("separation",5)
	saved_card.add_child(save_col)
	save_heading=_label("SAVE TERAKHIR",13,MINT,true)
	save_col.add_child(save_heading)
	saved_text=_label("",15,PAPER,false)
	saved_text.autowrap_mode=TextServer.AUTOWRAP_OFF
	saved_text.custom_minimum_size.x=210
	save_col.add_child(saved_text)
	progress=ProgressBar.new()
	progress.max_value=12
	progress.show_percentage=false
	progress.custom_minimum_size.y=7
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	progress.add_theme_stylebox_override("background",_box(Color(.10,.22,.26),Color.TRANSPARENT,4,0,0))
	progress.add_theme_stylebox_override("fill",_box(MINT,Color.TRANSPARENT,4,0,0))
	save_col.add_child(progress)
	progress.hide()
	resized.connect(_layout_menu)
	_layout_menu()
	show_page("home",false)

## Lebar judul dan tombol tetap selaras ketika ukuran jendela berubah.
func _layout_menu() -> void:
	if not is_instance_valid(deck):return
	var margin:=clampf(size.x*.047,28.0,54.0)
	var width:=clampf(size.x*.46,360.0,530.0)
	var title_size:=46
	while title_size>20 and bold_font.get_string_size(wordmark.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>width:
		title_size-=1
	wordmark.add_theme_font_size_override("font_size",title_size)
	deck.position=Vector2(margin,52)
	deck.custom_minimum_size.x=width
	section_subtitle.custom_minimum_size.x=width
	deck.size.x=width
	deck.call_deferred("reset_size")
	kicker.position.x=margin
	footer.offset_left=margin
	location_badge.offset_right=-margin
	location_badge.offset_left=-margin-171
	saved_card.offset_right=-margin
	saved_card.offset_left=-margin-250

func _label(t:String,sz:int,c:Color,strong:bool=false) -> Label:
	var label:=Label.new()
	label.text=t
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",c)
	if strong:label.add_theme_font_override("font",bold_font)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return label

func _box(bg:Color,border:Color,radius:int,width:int,padding:int) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left=padding
	s.content_margin_right=padding
	s.content_margin_top=6
	s.content_margin_bottom=6
	return s

func _button(t:String,main:bool,compact:bool=false) -> Button:
	var b:=Button.new()
	b.text=t
	b.custom_minimum_size=Vector2(0,43 if compact else 50)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font",bold_font)
	b.add_theme_font_size_override("font_size",17 if compact else 19)
	_style_button(b,main)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	return b

func _style_button(b:Button,main:bool) -> void:
	var bg:=MINT if main else Color(.06,.15,.20,.84)
	var fg:=INK if main else PAPER
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,fg)
	b.add_theme_color_override("font_disabled_color",Color(.43,.56,.57))
	b.add_theme_stylebox_override("normal",_box(bg,MINT if main else Color(.41,.65,.66,.65),11,1,17))
	b.add_theme_stylebox_override("hover",_box(Color("#aff4d0") if main else Color(.16,.29,.32,.96),GOLD,11,2,17))
	b.add_theme_stylebox_override("pressed",_box(Color("#56b98f") if main else Color(.09,.20,.25,.96),MINT,11,2,17))
	b.add_theme_stylebox_override("disabled",_box(Color(.06,.12,.16,.72),Color(.2,.32,.36,.70),11,1,17))
	var focus:=_box(Color.TRANSPARENT,GOLD,11,2,17)
	b.add_theme_stylebox_override("focus",focus)

func _make_page(key:String) -> VBoxContainer:
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	deck.add_child(box)
	pages[key]=box
	return box

func _slider(parent:VBoxContainer,caption:String,initial:float) -> HSlider:
	var row:=HBoxContainer.new()
	parent.add_child(row)
	var l:=_label(caption,17,PAPER,true)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var value:=_label("%d%%"%roundi(initial*100),16,MINT,true)
	row.add_child(value)
	var s:=HSlider.new()
	s.min_value=0
	s.max_value=1
	s.step=.05
	s.value=initial
	s.custom_minimum_size=Vector2(0,28)
	s.focus_mode=Control.FOCUS_ALL
	parent.add_child(s)
	s.value_changed.connect(func(v:float):value.text="%d%%"%roundi(v*100))
	s.set_meta("value_label",value)
	return s

func set_audio_levels(music:float,sfx:float) -> void:
	home_music.set_value_no_signal(music)
	home_sfx.set_value_no_signal(sfx)
	home_music.get_meta("value_label").text="%d%%"%roundi(music*100)
	home_sfx.get_meta("value_label").text="%d%%"%roundi(sfx*100)

func _level_changed(_value:float) -> void:
	audio_changed.emit(home_music.value,home_sfx.value)

func update_save(available:bool,summary:String) -> void:
	has_save=available
	save_summary=summary
	continue_button.disabled=not available
	home_page.move_child(continue_button if available else start_button,0)
	_style_button(start_button,not available)
	_style_button(continue_button,available)
	# Hanya tampilan lobi: sumber data tetap save yang telah divalidasi.
	saved_text.text=format_saved_card(summary) if available else "Belum ada save.\nPilih MAIN BARU untuk mulai."
	saved_card.show()
	save_heading.text="SAVE TERAKHIR"
	# Pertahankan node progress untuk kompatibilitas; tidak ditampilkan lagi.
	var in_school:bool=available and "Sekolah " in summary
	var re:=RegEx.new()
	re.compile("Sekolah ([0-9]+)/(5|8)" if in_school else "Utama ([0-9]+)/12")
	var hit:=re.search(summary)
	progress.max_value=int(hit.get_string(2)) if in_school and hit else (8 if in_school else 12)
	progress.value=int(hit.get_string(1)) if hit else 0
	progress.hide()

## Baca slot yang sama seperti Main tanpa mengubah state SaveManager asli.
## Ringkasan lama khusus sekolah tidak menyertakan skor, XP, dan misi kota.
## Kartu membaca data tervalidasi untuk melengkapi empat baris, termasuk save sekolah.
func format_saved_card(summary:String) -> String:
	var game:Node=get_parent()
	while game!=null and not "save_manager" in game:game=game.get_parent()
	if game!=null and game.save_manager is SaveStore:
		var reader:=SaveStore.new()
		reader.path=game.save_manager.path
		var saved:=reader.read()
		if not saved.is_empty() and "quest_npcs" in game and "side_manager" in game and is_instance_valid(game.side_manager):
			var states:Array=saved["side_states"]
			var definitions:Array=game.side_manager.definitions
			var side_done:=0
			var xp:=0
			for i in range(states.size()):
				if int(states[i])==SideQuests.COMPLETED:
					side_done+=1
					if i<definitions.size():xp+=int(definitions[i].get("reward",0))
			var day_text:="Hari — • —"
			if saved.has("daily"):
				var daily:Dictionary=saved["daily"]
				var minute:=int(daily["minute"])
				day_text="Hari %d • %02d:%02d"%[int(daily["day"]),floori(float(minute)/60.0),minute%60]
			return "%s\n%s • Skor %d • %d XP\nUtama %d/%d • Side %d/%d\n%s"%[day_text,Difficulty.label(int(saved["grade"])),int(saved["score"]),xp,saved["completed_main"].size(),game.quest_npcs.size(),side_done,states.size(),_format_timestamp(saved.get("saved_at",""))]
	# Fallback untuk ringkasan lama atau UI yang diuji tanpa scene Main.
	var line:=summary.get_slice("\n",0)
	var fallback_day:="Hari %s • %s"%[_summary_value(line,"Hari ([0-9]+)"),_summary_value(line,"Hari [0-9]+ ([0-9]{2}:[0-9]{2})")]
	return "%s\n%s • Skor %s • %s XP\nUtama %s • Side %s\n%s"%[fallback_day,_summary_value(line,"Level ([^ |:]+)"),_summary_value(line,"Skor ([0-9]+)"),_summary_value(line,"XP ([0-9]+)"),_summary_value(line,"Utama ([0-9]+/[0-9]+)"),_summary_value(line,"Side ([0-9]+/[0-9]+)"),_format_timestamp(summary.get_slice("\n",1))]

func _summary_value(line:String,pattern:String) -> String:
	var re:=RegEx.new()
	re.compile(pattern)
	var hit:=re.search(line)
	return hit.get_string(1) if hit else "—"

## Format tanggal lokal tanpa detik. Tanggal yang hilang/rusak tidak difabrikasi.
func _format_timestamp(value:Variant) -> String:
	var text:=str(value).strip_edges()
	var re:=RegEx.new()
	re.compile("^([0-9]{4})-([0-9]{2})-([0-9]{2})[ T]([0-9]{2}):([0-9]{2})(?::[0-9]{2})?(?:Z|[+-][0-9]{2}:?[0-9]{2})?$")
	var hit:=re.search(text)
	var year:int
	var month:int
	var day:int
	var hour:int
	var minute:int
	if hit:
		year=int(hit.get_string(1));month=int(hit.get_string(2));day=int(hit.get_string(3))
		hour=int(hit.get_string(4));minute=int(hit.get_string(5))
	elif (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and float(value)<=253402300799.0:
		var date:=Time.get_datetime_dict_from_unix_time(int(value))
		year=date["year"];month=date["month"];day=date["day"];hour=date["hour"];minute=date["minute"]
	else:return "Tanggal tidak tersedia"
	if year<1 or month<1 or month>12 or day<1 or hour<0 or hour>23 or minute<0 or minute>59:return "Tanggal tidak tersedia"
	var month_days:=[31,29 if year%4==0 and (year%100!=0 or year%400==0) else 28,31,30,31,30,31,31,30,31,30,31]
	if day>month_days[month-1]:return "Tanggal tidak tersedia"
	return "%02d %s %04d, %02d:%02d"%[day,MONTHS_ID[month-1],year,hour,minute]

func _open(next:String) -> void:
	sound_requested.emit("ui_click")
	show_page(next)

func _continue() -> void:
	if not has_save:return
	sound_requested.emit("ui_click")
	load_requested.emit()

func _choose_grade(grade:int) -> void:
	sound_requested.emit("ui_click")
	grade_selected.emit(grade)

func show_error(message:String) -> void:
	error_label.text=message
	error_label.show()

func show_page(next:String,animate:bool=true) -> void:
	if not pages.has(next):return
	page=next
	for key in pages:pages[key].visible=key==page
	error_label.hide()
	section_subtitle.visible=page!="home"
	match page:
		"home":
			section_title.text="INVESTA KIDZ"
			section_subtitle.text=""
		"grade":
			section_title.text="PILIH LEVEL"
			section_subtitle.text="Pilih tantangan belajarmu. Save lama tetap ada sampai permainan baru disimpan." if has_save else "Pilih level petualanganmu."
		"settings":
			section_title.text="PENGATURAN AUDIO"
			section_subtitle.text="Atur musik dan efek suara sesuai kenyamananmu."
		"help":
			section_title.text="CARA BERMAIN"
			section_subtitle.text="Kenali kontrol sebelum menjelajahi kota."
		"exit":
			section_title.text="SAMPAI JUMPA!"
			section_subtitle.text="Keluar dari Investa Kidz? Save yang tersimpan tidak dihapus."
	if animation and animation.is_running():animation.kill()
	deck.modulate.a=1.0
	if animate:
		deck.modulate.a=.3
		animation=create_tween()
		animation.tween_property(deck,"modulate:a",1.0,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	deck.call_deferred("reset_size")
	page_changed.emit(page)

func _unhandled_key_input(event:InputEvent) -> void:
	if not visible or event.is_echo():return
	if event.is_action_pressed("ui_cancel") and page!="home":
		_open("home")
		get_viewport().set_input_as_handled()

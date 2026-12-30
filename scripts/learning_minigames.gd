extends CanvasLayer
const Difficulty=preload("res://scripts/difficulty.gd")
const Illustrations = preload("res://scripts/learning_illustrations.gd")
## Latihan praktik interaktif. Kemajuan disimpan oleh Main, bukan panel ini.
signal completed(result: Dictionary)
signal cancelled(kind: String)

const INK := Color("#e8f0f3")
const GOLD := Color("#ffe09a")
const MINT := Color("#89edc6")
const ROSE := Color("#ffd0ad")
const TITLES := {"science": "Laboratorium IPA", "market": "Belanja di Pasar", "crossing": "Jalan dengan Aman", "festival": "Festival Ilmu"}
const SUBJECTS := {"science": "IPA", "market": "Matematika", "crossing": "Pengetahuan Umum", "festival": "Gabungan"}
# Empat hari pertama dengan materi berbeda per kelas; sesudahnya topik berulang dalam urutan baru.
const SCIENCE := {
	4: [
		["Wujud benda", ["Padat", "Cair"], [["Batu", 0, "Batu memiliki bentuk tetap."], ["Air minum", 1, "Air mengalir dan mengikuti bentuk wadah."], ["Pensil", 0, "Pensil memiliki bentuk tetap."], ["Minyak goreng", 1, "Minyak mengalir seperti air."]]],
		["Gaya magnet", ["Tertarik magnet", "Tidak tertarik"], [["Paku besi", 0, "Besi tertarik magnet."], ["Sendok kayu", 1, "Kayu tidak tertarik magnet."], ["Peniti baja biasa", 0, "Baja biasa mengandung besi."], ["Penghapus karet", 1, "Karet tidak tertarik magnet."]]],
		["Pelarutan dalam air", ["Larut", "Tidak larut"], [["Gula pasir", 0, "Gula menyatu dengan air saat diaduk."], ["Pasir bersih", 1, "Butiran pasir tetap ada."], ["Garam dapur", 0, "Garam larut dalam jumlah air yang cukup."], ["Kerikil", 1, "Kerikil tetap berbentuk batu."]]],
		["Makhluk hidup", ["Makhluk hidup", "Benda tak hidup"], [["Kupu-kupu", 0, "Kupu-kupu tumbuh dan berkembang biak."], ["Batu bata", 1, "Batu bata tidak tumbuh atau bernapas."], ["Pohon mangga", 0, "Pohon tumbuh dan memerlukan air."], ["Sepeda", 1, "Sepeda bergerak hanya jika digerakkan."]]]
	],
	5: [
		["Perpindahan panas", ["Penghantar panas", "Penghambat panas"], [["Sendok aluminium", 0, "Aluminium menghantarkan panas dengan baik."], ["Gagang kayu kering", 1, "Kayu kering menghambat perpindahan panas."], ["Panci baja", 0, "Logam memindahkan panas ke masakan."], ["Sarung tangan oven tebal", 1, "Kain tebal melindungi tangan dari panas."]]],
		["Cahaya menembus benda", ["Tembus pandang", "Tidak tembus pandang"], [["Kaca bening", 0, "Kita dapat melihat melalui kaca bening."], ["Papan kayu", 1, "Kayu menghalangi cahaya."], ["Air bersih", 0, "Air bersih dapat dilewati cahaya."], ["Lembaran logam", 1, "Logam tidak meneruskan cahaya."]]],
		["Perubahan benda", ["Dapat kembali", "Tidak dapat kembali seperti semula"], [["Es mencair", 0, "Air dapat dibekukan kembali menjadi es."], ["Kertas terbakar", 1, "Abu tidak dapat menjadi kertas semula."], ["Air membeku", 0, "Es dapat dicairkan kembali."], ["Telur direbus", 1, "Telur matang tidak kembali menjadi telur mentah."]]],
		["Rantai makanan", ["Produsen", "Konsumen"], [["Rumput", 0, "Rumput menghasilkan makanan sendiri melalui fotosintesis."], ["Belalang", 1, "Belalang memakan tumbuhan."], ["Pohon jagung", 0, "Jagung menghasilkan makanan sendiri."], ["Katak", 1, "Katak memakan hewan kecil seperti serangga."]]]
	],
	6: [
		["Bahan penghantar listrik", ["Konduktor", "Isolator"], [["Kawat tembaga", 0, "Tembaga menghantarkan listrik dengan baik."], ["Selubung plastik kering", 1, "Plastik kering menghambat arus listrik."], ["Aluminium", 0, "Aluminium merupakan logam konduktor."], ["Karet kering", 1, "Karet kering merupakan isolator."]]],
		["Sumber energi", ["Terbarukan", "Tidak terbarukan"], [["Sinar matahari", 0, "Sinar matahari tersedia terus melalui proses alam."], ["Batu bara", 1, "Batu bara terbentuk sangat lama dan dapat habis."], ["Angin", 0, "Angin diperbarui melalui proses alam."], ["Minyak bumi", 1, "Minyak bumi terbentuk sangat lama."]]],
		["Pemisahan campuran", ["Penyaringan", "Penguapan"], [["Pasir dari air", 0, "Saringan menahan pasir dan melewatkan air."], ["Garam terlarut dari air laut", 1, "Air menguap dan garam tertinggal."], ["Ampas teh dari teh", 0, "Saringan memisahkan ampas teh."], ["Kristal gula dari larutan gula", 1, "Air berkurang saat menguap hingga gula mengkristal."]]],
		["Pengelolaan sampah", ["Mudah terurai alami", "Sulit terurai alami"], [["Kulit pisang", 0, "Kulit pisang dapat diuraikan pengurai."], ["Botol plastik", 1, "Plastik memerlukan waktu sangat lama untuk terurai."], ["Daun kering", 0, "Daun dapat menjadi kompos."], ["Kaca pecah", 1, "Kaca tidak mudah terurai secara biologis."]]]
	]
}
const ITEMS := ["Beras 1 kg", "Telur 1 butir", "Susu kotak", "Roti", "Apel", "Pisang", "Sabun", "Wortel"]
const PRICES := [12000, 2000, 4500, 3500, 3000, 2500, 5000, 1500]
const MARKET_LISTS := [[1, 3, 4], [0, 1, 7], [2, 5, 3], [6, 7, 4]]
const CROSS_SETTINGS := ["Pagi cerah", "Jalan dekat pasar", "Dekat sekolah", "Jalan permukiman"]
var active := false
var kind := ""
var grade := 4
var day := 1
var attempts := 0
var mistakes := 0
var correct := 0
var previous_pause := false
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var phase_kind := ""
var phase_index := 0
var phase_day := 1
var task_index := 0
var total_steps := 0
var science_data: Array = []
var science_order: Array = []
var cart: Dictionary = {}
var required_cart: Dictionary = {}
var item_prices: Dictionary = {}
var market_items: Array = []
var budget := 0
var market_total := 0
var market_stage := 0
var cross_stage := 0
var cross_walk_progress := 0.0
var cross_animation := false
var cross_tween: Tween
var root: Control
var title: Label
var header_icon: TextureRect
var status: Label
var goal: Label
var content: VBoxContainer
var feedback: Label
var footer_action: Button
var close_button: Button
var number_input: LineEdit
var diagram: CrossingDiagram
var progress: ProgressBar
var sub_results: Dictionary = {}
var phase_attempts := 0
var phase_mistakes := 0
var phase_correct := 0

class CrossingDiagram extends Control:
	## Ilustrasi jalan dua arah, trotoar, kendaraan, dan sinyal pejalan kaki.
	var stage := 0
	var walk_progress := 0.0
	var context := ""
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var y1 := h*.25
		var y2 := h*.75
		var mid := h*.5
		var xz := w*.65
		var curb := Color("#d6c6a8")
		draw_rect(Rect2(0,0,w,h),Color("#a4d3a7"))
		draw_rect(Rect2(0,y1-18,w,18),curb)
		draw_rect(Rect2(0,y2,w,18),curb)
		for i in range(ceili(w/23.0)):
			var x := float(i)*23.0
			draw_line(Vector2(x,y1-18),Vector2(x,y1),Color("#b9ae99"),1)
			draw_line(Vector2(x,y2),Vector2(x,y2+18),Color("#b9ae99"),1)
		draw_rect(Rect2(0,y1,w,y2-y1),Color("#485b6d"))
		draw_line(Vector2(0,y1+2),Vector2(w,y1+2),Color("#f6eedc"),2)
		draw_line(Vector2(0,y2-2),Vector2(w,y2-2),Color("#f6eedc"),2)
		for i in range(ceili(w/53.0)):
			var x := float(i)*53+8
			if absf(x-xz)>37:
				draw_rect(Rect2(x,mid-1.5,26,3),Color("#f3d27d"))
		# Marka zebra terlihat jelas tanpa bergantung pada warna saja.
		for i in range(7):
			draw_rect(Rect2(xz-23,y1+6+float(i)*(y2-y1-12)/7,46,(y2-y1-12)/13),Color("#f7efda"))
		draw_line(Vector2(xz-33,y1+6),Vector2(xz-33,mid-5),Color("#f7efda"),3)
		draw_line(Vector2(xz+33,mid+5),Vector2(xz+33,y2-6),Color("#f7efda"),3)
		# Marka arah kiri sesuai jalur Indonesia.
		_arrow(Vector2(w*.13,y1+(mid-y1)*.5),false)
		_arrow(Vector2(w*.13,mid+(y2-mid)*.5),true)
		var ctx_x := minf(w*.22,130)
		_town_prop(Vector2(ctx_x,y1-16),context)
		for x in [w*.06,w*.40,w*.91]:
			_tree(Vector2(x,10))
			_tree(Vector2(x+11,h-9))
		# Kendaraan tetap ada sebelum tindakan aman, dengan tanda gerak pada tahap 2.
		var car_x := w*.31 if stage==3 else w*.47
		var car_x_b := w*.84 if stage==3 else w*.76
		_car(Vector2(car_x,y1+(mid-y1)*.46),false,Color("#ecad68"),stage==2)
		_car(Vector2(car_x_b,mid+(y2-mid)*.54),true,Color("#77b4e5"),stage==2)
		if stage>0:
			_signal(Vector2(xz+42,y2+3),stage>=2)
		var px := w*.24 if stage==0 else xz
		var py := y2+20 if stage!=3 else lerpf(y2+20,y1-20,walk_progress)
		if stage==3:
			for i in range(5):
				var path_y := lerpf(y2-3,y1+3,float(i)/4.0)
				if absf(py-path_y)>12:
					draw_circle(Vector2(xz,path_y),2.2,Color("#f4c169"))
		_pedestrian(Vector2(px,py))
		if stage==3 and walk_progress>0.98:
			_word(Vector2(xz+17,y1-21),"SAMPAI!",Color("#224b42"),13)
		_word(Vector2(xz-34,15),"ZEBRA CROSS",Color("#224b42"),11)
	func _word(p: Vector2, value: String, color: Color, font_size: int) -> void:
		draw_string(ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
	func _arrow(p: Vector2, reverse: bool) -> void:
		var s := -1.0 if reverse else 1.0
		var color := Color("#91a5b6")
		draw_line(p-Vector2(s*12,0),p+Vector2(s*12,0),color,2)
		draw_line(p+Vector2(s*12,0),p+Vector2(s*5,-5),color,2)
		draw_line(p+Vector2(s*12,0),p+Vector2(s*5,5),color,2)
	func _tree(p: Vector2) -> void:
		draw_circle(p+Vector2(2,2),10,Color("#719d79"))
		draw_circle(p,9,Color("#4da977"))
		draw_circle(p-Vector2(3,3),4.8,Color("#85d19b"))
	func _town_prop(p: Vector2, location: String) -> void:
		var roof := Color("#ba7962")
		var wall := Color("#ffdfa3")
		if "pasar" in location:
			wall = Color("#ffd981")
			roof = Color("#d77865")
		elif "sekolah" in location:
			wall = Color("#d9ecf2")
			roof = Color("#648ec3")
		draw_rect(Rect2(p-Vector2(38,20),Vector2(76,20)),wall)
		draw_rect(Rect2(p-Vector2(41,23),Vector2(82,7)),roof)
		draw_rect(Rect2(p-Vector2(9,14),Vector2(18,14)),Color("#759fb5"))
		for x in [-32,18]:
			draw_rect(Rect2(p+Vector2(x,-13),Vector2(14,9)),Color("#eff9f6"))
		if "pasar" in location:
			for i in range(5):
				draw_rect(Rect2(p-Vector2(38-float(i)*15,18),Vector2(15,6)),Color("#f7c979") if i%2==0 else Color("#fff0cf"))
		elif "sekolah" in location:
			draw_line(p+Vector2(48,0),p+Vector2(48,-24),Color("#516773"),2)
			draw_rect(Rect2(p+Vector2(48,-24),Vector2(18,7)),Color("#e36e67"))
			draw_rect(Rect2(p+Vector2(48,-17),Vector2(18,7)),Color("#fff7e8"))
	func _car(p: Vector2, reversed: bool, color: Color, moving: bool) -> void:
		var front := -26.0 if reversed else 26.0
		var s := -1.0 if reversed else 1.0
		if moving:
			for i in range(3):
				draw_line(p+Vector2(-s*36,-7+i*7),p+Vector2(-s*(45+i*2),-7+i*7),Color("#a3c7d5"),2)
		draw_rect(Rect2(p-Vector2(29,9)+Vector2(2,3),Vector2(58,21)),Color("#324451"))
		for x in [-20,17]:
			draw_rect(Rect2(p+Vector2(x,-12),Vector2(9,24)),Color("#20313f"))
		var car_body := StyleBoxFlat.new()
		car_body.bg_color = color
		car_body.border_color = Color("#243d52")
		car_body.set_border_width_all(2)
		car_body.set_corner_radius_all(6)
		draw_style_box(car_body,Rect2(p-Vector2(29,10),Vector2(58,20)))
		draw_rect(Rect2(p-Vector2(12,7),Vector2(24,14)),Color("#36536d"))
		draw_rect(Rect2(p-Vector2(8,6),Vector2(12,12)),color.lightened(.16))
		draw_line(p+Vector2(front, -5),p+Vector2(front,-1),Color("#fff0bc"),2)
		draw_line(p+Vector2(front, 3),p+Vector2(front,7),Color("#fff0bc"),2)
		draw_line(p-Vector2(front,-5),p-Vector2(front,-1),Color("#e66d62"),2)
	func _signal(p: Vector2, allow: bool) -> void:
		draw_rect(Rect2(p,Vector2(78,22)),Color("#253949"))
		draw_circle(p+Vector2(12,11),7.5,Color("#9ce0a6") if allow else Color("#ee8676"))
		if allow:
			draw_line(p+Vector2(8,11),p+Vector2(11,14),Color("#24523e"),2)
			draw_line(p+Vector2(11,14),p+Vector2(17,7),Color("#24523e"),2)
		else:
			draw_line(p+Vector2(8,7),p+Vector2(16,15),Color("#543437"),2)
			draw_line(p+Vector2(8,15),p+Vector2(16,7),Color("#543437"),2)
		_word(p+Vector2(22,15),"HIJAU" if allow else "MERAH",Color("#f4f5ee"),11)
	func _pedestrian(p: Vector2) -> void:
		draw_circle(p,13,Color("#f7d684"))
		draw_circle(p,11,Color("#fff6d6"))
		draw_line(p+Vector2(-3,2),p+Vector2(-6,8),Color("#344e67"),3)
		draw_line(p+Vector2(3,2),p+Vector2(6,8),Color("#344e67"),3)
		draw_line(p+Vector2(-4,-2),p+Vector2(-8,1),Color("#e6b486"),3)
		draw_line(p+Vector2(4,-2),p+Vector2(8,1),Color("#e6b486"),3)
		draw_rect(Rect2(p-Vector2(5,4),Vector2(10,9)),Color("#5699c6"))
		draw_rect(Rect2(p+Vector2(-4,-1),Vector2(8,5)),Color("#e9aa55"))
		draw_circle(p-Vector2(0,5),4.5,Color("#f1c399"))
		draw_arc(p-Vector2(0,6),4.5,PI,TAU,8,Color("#3a4c5d"),2,true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	_build_ui()
	root.hide()

func _build_ui() -> void:
	root = Control.new()
	root.name = "LearningOverlay"
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(.025,.05,.085,.85)
	root.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.anchor_left = .085
	panel.anchor_right = .915
	panel.anchor_top = .035
	panel.anchor_bottom = .965
	panel.add_theme_stylebox_override("panel", _style(Color("#193246"), GOLD, 17, 16, 2))
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_theme_constant_override("separation", 9)
	var header := HBoxContainer.new()
	col.add_child(header)
	header_icon = _art("lab",38)
	header.add_child(header_icon)
	title = _label("", 27, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	close_button = _button("Tutup [Esc]")
	close_button.custom_minimum_size.x = 112
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(close_activity)
	header.add_child(close_button)
	status = _label("", 16, MINT)
	col.add_child(status)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size.y = 7
	progress.add_theme_stylebox_override("background", _style(Color("#314353"),Color.TRANSPARENT,4,0,0))
	progress.add_theme_stylebox_override("fill", _style(MINT,Color.TRANSPARENT,4,0,0))
	col.add_child(progress)
	goal = _label("", 19)
	col.add_child(goal)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	feedback = _label("", 17, MINT)
	col.add_child(feedback)
	footer_action = _button("Lanjut")
	footer_action.pressed.connect(_continue_phase)
	col.add_child(footer_action)

func _style(bg: Color, border: Color, radius: int, pad: int, width: int=1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad*.5
	style.content_margin_bottom = pad*.5
	return style

func _label(t: String, f: int=18, clr: Color=INK) -> Label:
	var label := Label.new()
	label.text = t
	label.add_theme_color_override("font_color",clr)
	label.add_theme_font_size_override("font_size",f)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 37
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal", _style(Color("#253a4d"),Color("#587081"),8,9))
	b.add_theme_stylebox_override("hover", _style(Color("#385970"),GOLD,8,9,2))
	b.add_theme_stylebox_override("pressed", _style(Color("#213547"),MINT,8,9,2))
	b.add_theme_stylebox_override("disabled", _style(Color("#26313d"),Color("#3e4b58"),8,9))
	return b

func _art(key: String, px: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = Illustrations.texture(key)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(px,px)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

func open_activity(activity_kind: String, school_grade: int, current_day: int) -> bool:
	if active or not TITLES.has(activity_kind): return false
	active = true
	close_button.disabled = false
	kind = activity_kind
	grade = clampi(school_grade,4,6)
	day = maxi(current_day,1)
	attempts = 0
	mistakes = 0
	correct = 0
	sub_results.clear()
	phase_index = 0
	phase_kind = "science" if kind == "festival" else kind
	phase_day = day+1 if kind=="festival" else day
	previous_pause = get_tree().paused
	previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	root.show()
	_begin_phase()
	return true

func close_activity() -> void:
	if not active: return
	var old_kind := kind
	_close()
	cancelled.emit(old_kind)

func _close() -> void:
	active = false
	root.hide()
	cross_animation = false
	if cross_tween and cross_tween.is_valid(): cross_tween.kill()
	get_tree().paused = previous_pause
	Input.mouse_mode = previous_mouse_mode
	_clear_content()

func _input(event: InputEvent) -> void:
	if active and event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close_activity()

func _clear_content() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	number_input = null
	diagram = null

func _render_header(step: int, count: int) -> void:
	header_icon.texture = Illustrations.texture("festival" if kind=="festival" else "lab" if phase_kind=="science" else phase_kind)
	title.text = TITLES[phase_kind] if kind!="festival" else "Festival Ilmu  •  "+TITLES[phase_kind]
	var festival_text := "Tahap %d/3   |   " % (phase_index+1) if kind=="festival" else ""
	status.text = "%sLevel %s   |   Hari %d   |   Langkah %d/%d" % [festival_text,Difficulty.label(grade),day,mini(step+1,count),count]
	progress.max_value = count
	progress.value = step
	content.add_theme_constant_override("separation",6 if phase_kind=="crossing" else 9)
	footer_action.hide()

func _begin_phase() -> void:
	phase_attempts = 0
	phase_mistakes = 0
	phase_correct = 0
	feedback.text = "Tidak ada batas waktu. Jika keliru, coba lagi dengan petunjuk!"
	match phase_kind:
		"science":
			science_data = SCIENCE[grade][posmod(phase_day-1,4)]
			science_order = science_data[2].duplicate()
			if posmod(phase_day,2)==0: science_order.reverse()
			if posmod(phase_day-1,4)==2:
				science_order.append(science_order.pop_front())
			task_index = 0
			total_steps = science_order.size()
			_show_science()
		"market":
			_prepare_market()
			_show_market()
		"crossing":
			cross_stage = 0
			total_steps = 4
			cross_walk_progress = 0.0
			_show_crossing()

func _mark(ok: bool, hint: String) -> void:
	attempts += 1
	phase_attempts += 1
	if ok:
		correct += 1
		phase_correct += 1
		feedback.add_theme_color_override("font_color",MINT)
		feedback.text = "Bagus! "+hint
	else:
		mistakes += 1
		phase_mistakes += 1
		feedback.add_theme_color_override("font_color",ROSE)
		feedback.text = "Coba lagi. "+hint

func _show_science() -> void:
	_clear_content()
	_render_header(task_index,total_steps)
	goal.text = "%s: tempatkan setiap benda ke kelompok yang tepat." % science_data[0]
	var row := science_order[task_index] as Array
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",_style(Color("#23465a"),Color("#82bcbe"),14,14,2))
	content.add_child(card)
	var object_row := HBoxContainer.new()
	object_row.add_theme_constant_override("separation",20)
	card.add_child(object_row)
	var image := _art(str(row[0]),160)
	object_row.add_child(image)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	object_row.add_child(words)
	words.add_child(_label("AMATI BENDA INI",15,MINT))
	words.add_child(_label(str(row[0]),29,GOLD))
	words.add_child(_label("Pilih kelompok yang sesuai.",17,INK))
	var choices := HBoxContainer.new()
	content.add_child(choices)
	for i in range(2):
		var b := _button(str(science_data[1][i]))
		b.custom_minimum_size.y = 72
		b.icon = Illustrations.texture("bin_blue" if i==0 else "bin_gold")
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",52)
		b.add_theme_constant_override("h_separation",10)
		b.add_theme_stylebox_override("normal",_style(Color("#254b65") if i==0 else Color("#5a4836"),Color("#85bce1") if i==0 else Color("#e7b967"),10,9,2))
		choices.add_child(b)
		b.pressed.connect(_science_answer.bind(i))
	if task_index>0:
		var sorted := _label("Sudah dikelompokkan: %d dari %d benda." % [task_index,total_steps],16,MINT)
		content.add_child(sorted)

func _science_answer(answer: int) -> void:
	if not active or task_index>=total_steps: return
	var row := science_order[task_index] as Array
	var ok := answer==int(row[1])
	_mark(ok,str(row[2]))
	if ok:
		task_index += 1
		if task_index==total_steps:
			_phase_done()
		else:
			_show_science()

func _prepare_market() -> void:
	cart.clear()
	required_cart.clear()
	item_prices.clear()
	market_items.clear()
	market_stage = 0
	var list: Array = MARKET_LISTS[posmod(phase_day-1,4)]
	var count := 2 if grade==4 else 3
	for i in range(count):
		var id := int(list[i])
		required_cart[id] = 1 if grade==4 else 1+posmod(phase_day+i,2) if grade==5 else 2+posmod(phase_day+i,2)
	for id in list:
		market_items.append(id)
	for i in range(ITEMS.size()):
		if not market_items.has(i) and market_items.size()<5:
			market_items.append(i)
	market_items.sort()
	market_total = 0
	for id in market_items:
		item_prices[id] = PRICES[int(id)]+250*posmod(phase_day-1+int(id),4) if grade>4 else PRICES[int(id)]
		cart[id] = 0
		if required_cart.has(id): market_total += int(required_cart[id])*int(item_prices[id])
	# Uang belanja selalu melebihi total; soal meminta selisih dengan besaran realistis.
	budget = maxi(20000,ceili(float(market_total+1000)/10000.0)*10000)
	total_steps = 3

func _rupiah(value: int) -> String:
	var raw := str(value)
	var out := ""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: out += "."
		out += raw[i]
	return "Rp"+out

func _show_market() -> void:
	_clear_content()
	_render_header(market_stage,total_steps)
	var list: Array[String] = []
	for id in required_cart:
		list.append("%dx %s" % [required_cart[id],ITEMS[int(id)]])
	goal.text = "Uang belanja: %s   |   Daftar: %s" % [_rupiah(budget),", ".join(list)]
	if market_stage==0:
		content.add_child(_label("Pilih jumlah barang di keranjang. Cocokkan dengan daftar belanja.",18))
		var grid := GridContainer.new()
		grid.columns = 2
		content.add_child(grid)
		for id in market_items:
			var item := int(id)
			var box := PanelContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_theme_stylebox_override("panel",_style(Color("#21465a"),Color("#6f9ba9"),10,8))
			grid.add_child(box)
			var item_row := HBoxContainer.new()
			item_row.add_theme_constant_override("separation",9)
			box.add_child(item_row)
			item_row.add_child(_art(ITEMS[item],62))
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation",2)
			item_row.add_child(col)
			col.add_child(_label(ITEMS[item]+"  ·  "+_rupiah(int(item_prices[id])),17,GOLD))
			var row := HBoxContainer.new()
			col.add_child(row)
			var minus := _button("−")
			minus.custom_minimum_size = Vector2(42,30)
			minus.disabled = int(cart[id])<=0
			row.add_child(minus)
			minus.pressed.connect(_change_cart.bind(item,-1))
			var qty := _label(str(cart[id]),20)
			qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(qty)
			var plus := _button("+")
			plus.custom_minimum_size = Vector2(42,30)
			plus.disabled = int(cart[id])>=6
			row.add_child(plus)
			plus.pressed.connect(_change_cart.bind(item,1))
		var check := _button("Periksa keranjang")
		content.add_child(check)
		check.pressed.connect(_check_cart)
	else:
		var list_text := ""
		for id in required_cart:
			list_text += "%dx %s @ %s\n" % [required_cart[id],ITEMS[int(id)],_rupiah(int(item_prices[id]))]
		var receipt := HBoxContainer.new()
		content.add_child(receipt)
		receipt.add_child(_art("receipt",82))
		var receipt_text := _label(list_text.strip_edges(),19,GOLD)
		receipt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		receipt.add_child(receipt_text)
		content.add_child(_label("Hitung total harga semua barang." if market_stage==1 else "Total belanja %s. Berapa uang kembaliannya?" % _rupiah(market_total),21))
		number_input = LineEdit.new()
		number_input.placeholder_text = "Ketik jumlah rupiah (angka)"
		number_input.max_length = 12
		number_input.custom_minimum_size.y = 44
		number_input.add_theme_font_size_override("font_size",20)
		number_input.add_theme_stylebox_override("normal",_style(Color("#263e50"),Color("#779ba7"),8,10))
		number_input.add_theme_stylebox_override("focus",_style(Color("#263e50"),MINT,8,10,2))
		number_input.add_theme_color_override("font_placeholder_color",Color("#afc6cb"))
		content.add_child(number_input)
		number_input.text_submitted.connect(func(_s: String): _market_submit())
		var send := _button("Periksa jawaban")
		content.add_child(send)
		send.pressed.connect(_market_submit)
		number_input.grab_focus()

func _change_cart(id: int, delta: int) -> void:
	if not active or market_stage!=0: return
	cart[id] = clampi(int(cart[id])+delta,0,6)
	_show_market()

func _check_cart() -> void:
	if not active or market_stage!=0: return
	var all_ok := true
	for id in cart:
		if int(cart[id])!=int(required_cart.get(id,0)):
			all_ok = false
			break
	_mark(all_ok, "Keranjang sesuai daftar belanja." if all_ok else "Periksa lagi jenis dan jumlah barang pada daftar, termasuk barang yang tidak diminta.")
	if all_ok:
		market_stage = 1
		_show_market()

func _market_submit() -> void:
	if not is_instance_valid(number_input) or market_stage==0: return
	var raw := number_input.text.strip_edges().replace(".","").replace(" ","")
	if not raw.is_valid_int() or int(raw)<0:
		feedback.text = "Masukkan angka rupiah yang valid, tanpa huruf."
		return
	var answer := int(raw)
	var target := market_total if market_stage==1 else budget-market_total
	var ok := answer==target
	if market_stage==1:
		_mark(ok,"Harga setiap barang dikali jumlah, lalu dijumlahkan." if not ok else "Total belanja %s." % _rupiah(target))
	else:
		_mark(ok,"Kurangi uang yang dibawa dengan total belanja." if not ok else "Kembalian %s. Belanja selesai!" % _rupiah(target))
	if ok:
		market_stage += 1
		if market_stage==total_steps: _phase_done()
		else: _show_market()
	else:
		number_input.select_all()
		number_input.grab_focus()

func _show_crossing() -> void:
	_clear_content()
	_render_header(cross_stage,total_steps)
	var setting: String = CROSS_SETTINGS[posmod(phase_day-1,4)]
	goal.text = "%s — ikuti langkah menyeberang dengan aman." % setting
	diagram = CrossingDiagram.new()
	diagram.stage = cross_stage
	diagram.context = setting
	diagram.custom_minimum_size = Vector2(0,156)
	content.add_child(diagram)
	var scenes := [
		["Kamu akan menyeberang. Tentukan lokasi yang aman.", ["Menyeberang di antara kendaraan", "Berjalan ke zebra cross", "Menerobos di tengah jalan"], 1, "Gunakan penyeberangan yang tersedia."],
		["Sinyal pejalan kaki merah. Apa yang kamu lakukan?", ["Tunggu di trotoar", "Lari sebelum mobil datang", "Berdiri di jalur kendaraan"], 0, "Berhenti di tempat aman hingga sinyal memperbolehkan."],
		["Sinyal pejalan kaki hijau, tetapi kendaraan masih bergerak.", ["Langsung berlari", "Melihat satu arah saja", "Tunggu kendaraan berhenti dan lihat kanan-kiri-kanan"], 2, "Lampu hijau bukan jaminan: pastikan kendaraan benar-benar berhenti."],
		["Kedua arah sudah aman. Bagaimana cara menyeberang?", ["Berjalan di zebra cross sambil tetap waspada", "Berlari sambil melihat ponsel", "Menyeberang menyusuri jalur kendaraan"], 0, "Berjalan, tetap perhatikan lalu lintas dari kedua arah."]
	]
	var row: Array = scenes[cross_stage]
	# Situasi berubah setiap hari, tetapi aturan keselamatan yang dipelajari tetap benar.
	var scenario := posmod(phase_day-1,4)
	if scenario==1:
		match cross_stage:
			0: row = ["Truk parkir menutup pandangan di dekat pasar.", ["Muncul tiba-tiba dari balik truk", "Pilih zebra cross dengan pandangan terbuka", "Lewat di sela mobil parkir"], 1, "Hindari lokasi yang menghalangi pandangan pengemudi."]
			1: row = ["Lampu pejalan kaki merah. Orang lain mulai berjalan.", ["Tetap di trotoar hingga aman", "Ikuti orang lain", "Menunggu di tengah jalan"], 0, "Ikuti sinyal dan kondisi aman, bukan kerumunan."]
			2: row = ["Sinyal hijau, tetapi kendaraan pengantar barang belum berhenti.", ["Jalan tepat di depan kendaraan", "Melambaikan tangan lalu langsung menyeberang", "Tunggu kendaraan berhenti dan periksa kedua arah"], 2, "Sinyal hijau tidak menjamin kendaraan berhenti."]
			3: row = ["Kendaraan berhenti dan pandangan jelas.", ["Berjalan di zebra cross sambil tetap melihat lalu lintas", "Menyeberang sambil memilih barang di ponsel", "Berhenti mengobrol di tengah jalan"], 0, "Selesaikan penyeberangan dengan tenang dan waspada."]
	elif scenario==2:
		match cross_stage:
			0: row = ["Temanmu mengajak menyeberang sembarang di depan sekolah.", ["Ikut teman di jalan", "Ajak teman ke zebra cross", "Berlari ke kendaraan jemputan"], 1, "Gunakan penyeberangan yang tersedia bersama teman."]
			1: row = ["Lampu merah. Temanmu sudah berada di seberang.", ["Tunggu di trotoar", "Lari mengejar teman", "Maju ke jalan supaya terlihat"], 0, "Tidak perlu terburu-buru; tunggu kesempatan aman."]
			2: row = ["Lampu hijau, kendaraan jemputan masih bergerak.", ["Melompat ke jalur kendaraan", "Melihat teman saja", "Tunggu kendaraan berhenti, cek kanan-kiri-kanan"], 2, "Perhatikan semua arah kendaraan."]
			3: row = ["Kendaraan sudah berhenti dan jalur aman.", ["Menyeberang sambil tetap waspada", "Berlomba lari dengan teman", "Berjalan di luar zebra cross"], 0, "Gunakan zebra cross, jangan berlomba di jalan."]
	elif scenario==3:
		match cross_stage:
			0: row = ["Pot bunga dekat permukiman menutup sebagian pandangan.", ["Menyeberang di belakang pot", "Pindah ke zebra cross yang jelas", "Memanjat pembatas jalan"], 1, "Pilih tempat dengan pandangan terbuka."]
			1: row = ["Sinyal merah walaupun jalan tampak lengang.", ["Tunggu di trotoar", "Menyeberang karena jalan sepi", "Berdiri di tengah zebra cross"], 0, "Tetap patuhi sinyal meskipun jalan tampak lengang."]
			2: row = ["Sinyal hijau, ada mobil yang mulai berbelok.", ["Menyeberang tanpa melihat mobil", "Mengira mobil pasti mengalah", "Tunggu mobil lewat atau berhenti, periksa semua arah"], 2, "Waspadai kendaraan yang dapat berbelok ke arahmu."]
			3: row = ["Jalur penyeberangan sudah aman di semua arah.", ["Berjalan di zebra cross dan terus mengamati jalan", "Bertengkar dengan pengemudi", "Berjalan sejajar kendaraan"], 0, "Terus amati kendaraan sampai tiba di trotoar."]
	var prompt: String = row[0]
	if grade>=5 and cross_stage==2: prompt += " Perhatikan kendaraan di kedua arah."
	if grade==6 and cross_stage==3: prompt += " Tetap waspada bila ada kendaraan berbelok."
	content.add_child(_label(prompt,19))
	var opts: Array = row[1].duplicate()
	var expected := int(row[2])
	# Rotasi pilihan agar posisi jawaban tidak tetap antarhari dan kelas.
	var shift := posmod(phase_day+grade+cross_stage,opts.size())
	for i in range(shift):
		opts.append(opts.pop_front())
	expected = posmod(expected-shift,opts.size())
	for i in range(opts.size()):
		var b := _button(str(opts[i]))
		content.add_child(b)
		b.pressed.connect(_cross_answer.bind(i,expected,str(row[3])))

func _cross_answer(answer: int, expected: int, hint: String) -> void:
	if not active or cross_animation or cross_stage>=total_steps: return
	var ok := answer==expected
	_mark(ok,hint)
	if not ok: return
	if cross_stage<3:
		cross_stage += 1
		_show_crossing()
	else:
		# Peragakan karakter berjalan di atas zebra cross sebelum menandai tahap selesai.
		cross_animation = true
		for child in content.get_children():
			if child is Button: child.disabled = true
		cross_tween = create_tween()
		cross_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		cross_tween.tween_method(_cross_move,0.0,1.0,1.05)
		await cross_tween.finished
		if active and cross_animation:
			cross_animation = false
			cross_stage += 1
			_phase_done()

func _cross_move(value: float) -> void:
	if active and is_instance_valid(diagram):
		diagram.walk_progress = value
		diagram.queue_redraw()

func _phase_done() -> void:
	sub_results[phase_kind] = {"subject":SUBJECTS[phase_kind],"attempts":phase_attempts,"mistakes":phase_mistakes,"completed_steps":phase_correct}
	progress.value = progress.max_value
	_clear_content()
	goal.text = "Latihan selesai!"
	var message := "Semua langkah berhasil diselesaikan.\n"
	message += "Percobaan: %d  |  Petunjuk setelah keliru: %d\n" % [attempts if kind=="festival" and phase_index==2 else phase_attempts,mistakes if kind=="festival" and phase_index==2 else phase_mistakes]
	message += "Tetap berlatih. Keliru adalah bagian dari belajar."
	if phase_kind=="science": message += "\nMateri: "+str(science_data[0])
	var celebration := PanelContainer.new()
	celebration.add_theme_stylebox_override("panel",_style(Color("#244a58"),MINT,15,16,2))
	content.add_child(celebration)
	var celebration_row := HBoxContainer.new()
	celebration_row.add_theme_constant_override("separation",16)
	celebration.add_child(celebration_row)
	celebration_row.add_child(_art("festival" if kind=="festival" and phase_index==2 else "star",124))
	var achievement := VBoxContainer.new()
	achievement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievement.alignment = BoxContainer.ALIGNMENT_CENTER
	celebration_row.add_child(achievement)
	achievement.add_child(_label("HEBAT!  •  "+("Festival berhasil!" if kind=="festival" and phase_index==2 else TITLES[phase_kind]+" berhasil!"),24,GOLD))
	achievement.add_child(_label(message,18,INK))
	var stars := HBoxContainer.new()
	achievement.add_child(stars)
	for i in range(3):
		stars.add_child(_art("star",38))
	footer_action.text = "Lanjut ke tantangan berikutnya" if kind=="festival" and phase_index<2 else "Selesai"
	footer_action.show()
	close_button.disabled = true

func _continue_phase() -> void:
	if not active or not footer_action.visible: return
	close_button.disabled = false
	if kind=="festival" and phase_index<2:
		phase_index += 1
		phase_kind = ["science","market","crossing"][phase_index]
		_begin_phase()
		return
	var result := {"kind":kind,"subject":SUBJECTS[kind],"day":day,"grade":grade,"attempts":attempts,"mistakes":mistakes,"score":100,"max_score":100,"accuracy":roundi(float(correct)*100.0/maxi(attempts,1)),"completed":true,"activities":sub_results.duplicate(true)}
	_close()
	completed.emit(result)


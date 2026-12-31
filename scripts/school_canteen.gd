extends Node3D
## Kantin sekolah: dekorasi barang, penjaga, dan pembelian dengan uang saku virtual.
## Main adalah satu-satunya pemilik saldo; pembelian tidak boleh menulis save sendiri.
signal purchase(item: String, price: int)
signal closed
const Characters = preload("res://scripts/school_characters.gd")
const NPC = preload("res://scenes/npc.tscn")
const Illustrations = preload("res://scripts/learning_illustrations.gd")
const COUNTER := Vector3(-16.58,1.52,7.30)
const SERVICE := Vector3(-15.4,.035,7.3)
const ITEMS := {
	"roti":{"name":"Roti","price":3000,"icon":"Roti","note":"Bekal ringan yang mengenyangkan."},
	"susu":{"name":"Susu kotak","price":4000,"icon":"Susu kotak","note":"Minuman bergizi."},
	"air":{"name":"Air minum","price":2000,"icon":"Air minum","note":"Minum agar tidak kehausan."},
	"pisang":{"name":"Pisang","price":2500,"icon":"Pisang","note":"Camilan buah segar."}
}
const PALE := Color("#f5ebd5")
const NAVY := Color("#253c50")
const GOLD := Color("#ffe0a0")
const MINT := Color("#90e1ba")
const WOOD := Color("#a77753")
var campus: Node3D
var is_open := false
var shop_active := false
var balance := 0
var vendor: CharacterBody3D
var goods: Node3D
var shutter: Node3D
var status_sign: Label3D
var modal: CanvasLayer
var overlay: Control
var balance_label: Label
var receipt: Label
var buy_buttons: Dictionary = {}
var material_cache: Dictionary = {}
var previous_pause := false
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var busy := false
var paid_session := 0
var session_items := 0
var gesture_left := 0.0
var idle_phase := 0.0
var configured := false

func configure(school: Node3D) -> void:
	if configured: return
	configured = true
	campus = school
	name = "SchoolCanteen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Placeholder bawaan dibuat visual-only; sembunyikan agar tidak menumpuk barang baru.
	for child in campus.get_children():
		if child is Label3D and child.text=="KANTIN":
			# Ukuran tulisan lama menutupi wajah penjaga dan daftar harga.
			child.pixel_size = .0080
			child.position.y = 2.59
		if child is Node3D and (str(child.name).begins_with("SnackBox") or (absf(child.position.x+16.55)<.03 and absf(child.position.y-1.60)<.035 and absf(child.position.z-7.30)<1.20)):
			child.hide()
	_build_counter()
	_build_vendor()
	_build_modal()
	set_open(false)

func _mat(color: Color) -> StandardMaterial3D:
	if not material_cache.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = .78
		material_cache[color] = mat
	return material_cache[color]

func _mesh(parent: Node3D, mesh_name: String, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = mesh_name
	m.mesh = mesh
	# Mesh dipakai sekali; material bersama menjaga konsistensi.
	m.material_override = _mat(color)
	parent.add_child(m)
	m.position = pos
	return m

func _box(parent: Node3D, n: String, p: Vector3, s: Vector3, col: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = s
	return _mesh(parent,n,mesh,p,col)

func _cylinder(parent: Node3D, n: String, p: Vector3, radius: float, height: float, col: Color, top: float=-1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top<0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	return _mesh(parent,n,mesh,p,col)

func _oval(parent: Node3D, n: String, p: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = .5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 7
	var m := _mesh(parent,n,mesh,p,col)
	m.scale = size
	return m

func _label3d(parent: Node3D, n: String, p: Vector3, text_value: String, px: float, color: Color, font: int=36) -> Label3D:
	var label := Label3D.new()
	label.name = n
	label.text = text_value
	label.font_size = font
	label.pixel_size = px
	label.modulate = color
	label.outline_size = 4
	label.outline_modulate = Color("#263949")
	label.rotation.y = PI/2.0
	label.double_sided = false
	parent.add_child(label)
	label.position = p
	return label

func _build_counter() -> void:
	goods = Node3D.new()
	goods.name = "CanteenGoods"
	add_child(goods)
	# Empat baki di atas meja; tidak menambah collider di jalur antre murid.
	for i in range(4):
		var p := COUNTER+Vector3(.02,.05,-1.11+float(i)*.74)
		_box(goods,"Tray",p,Vector3(.66,.08,.60),Color("#65898b"))
		_box(goods,"TrayMat",p+Vector3(0,.045,0),Vector3(.56,.012,.50),PALE)
		match i:
			0:
				for n in range(2):
					var bread := _oval(goods,"Roti",p+Vector3(-.10+.20*n,.12,0),Vector3(.21,.15,.39),Color("#c78951"))
					_oval(bread,"Topping",Vector3(.02,.18,0),Vector3(.95,.60,.85),Color("#e4b271"))
					for z in [-.06,.06]:
						_box(goods,"ToastLine",p+Vector3(-.10+.20*n,.193,z),Vector3(.13,.012,.012),Color("#f6d89e"))
			1:
				for n in range(2):
					var a := p+Vector3(-.12+.24*n,.16,0)
					_box(goods,"SusuKarton",a,Vector3(.18,.24,.18),Color("#f6f4e4"))
					_box(goods,"SusuLabel",a+Vector3(.095,-.02,0),Vector3(.009,.13,.16),Color("#69b4cc"))
					for side in [-1,1]:
						var roof := _box(goods,"LipatanKarton",a+Vector3(0,.135,.047*side),Vector3(.18,.018,.107),Color("#73b4c8"))
						roof.rotation.x = side*.42
					_cylinder(goods,"TutupSusu",a+Vector3(0,.17,0),.035,.035,Color("#f8eacb"))
			2:
				for n in range(2):
					var a := p+Vector3(-.12+.24*n,.17,0)
					_cylinder(goods,"BotolAir",a,.079,.25,Color("#83c5d3"),.066)
					_cylinder(goods,"LabelAir",a+Vector3(0,-.012,0),.082,.10,Color("#d9eef3"))
					_cylinder(goods,"LeherBotol",a+Vector3(0,.143,0),.037,.06,Color("#8acbd9"))
					_cylinder(goods,"TutupBotol",a+Vector3(0,.18,0),.045,.035,Color("#548fb3"))
			3:
				for n in range(3):
					var a := p+Vector3(-.15+.14*n,.11,-.01*n)
					# Buah melengkung dari segmen oval yang saling bersambung.
					for k in range(5):
						var t := -1.0+float(k)*.5
						var fruit := _oval(goods,"Pisang",a+Vector3(.055*cos(t*PI/2),.035*(1.0-cos(t*PI/2)),t*.155),Vector3(.069,.077,.102),Color("#efd069"))
						fruit.rotation.y = t*.35
					_box(goods,"Tangkai",a+Vector3(.015,.06,-.185),Vector3(.035,.04,.05),Color("#78653e"))
	# Kedua papan menempel di depan konter, tidak tertutup dagangan atau nama Bu Rini.
	var board:=_box(self,"MenuBoard",Vector3(-16.101,.81,6.51),Vector3(.055,1.10,1.44),Color("#324f58"))
	var inset:=_box(self,"MenuBoardInset",Vector3(-16.065,.81,6.51),Vector3(.021,1.006,1.34),Color("#f2e2b7"))
	var prices:=_label3d(self,"MenuPrices",Vector3(-16.041,.81,6.51),"MENU KANTIN\nRoti  3.000\nSusu  4.000\nAir  2.000\nPisang  2.500",.00365,Color("#2e4855"),36)
	prices.outline_size=0
	var plaque:=_box(self,"ShopSignBoard",Vector3(-16.101,.91,8.04),Vector3(.055,.64,1.47),Color("#314d5a"))
	status_sign = _label3d(self,"ShopSign",Vector3(-16.055,.91,8.04),"",.0038,PALE,38)
	status_sign.outline_size=1
	for piece in [board,inset,prices,plaque,status_sign]:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tapak penjaga di belakang meja, tidak mengganggu antrean di depan.
	_box(self,"VendorStep",Vector3(-17.78,.14,7.30),Vector3(.73,.26,.78),WOOD)
	shutter = Node3D.new()
	shutter.name = "ClosedShutter"
	add_child(shutter)
	# Penutup etalase visual, hanya saat tutup. Meja asli tetap memiliki collision.
	for i in range(7):
		_box(shutter,"ShutterSlat",Vector3(-16.56,1.61+float(i)*.14,7.30),Vector3(.055,.125,3.15),Color("#bd986f") if i%2==0 else Color("#c6a57e"))

func _build_vendor() -> void:
	vendor = NPC.instantiate() as CharacterBody3D
	vendor.name = "BuRini"
	vendor.position = Vector3(-17.78,.28,7.30)
	vendor.citizen_name = "Bu Rini"
	vendor.quest_index = -1
	vendor.waypoints = PackedVector3Array()
	vendor.shirt_color = Color("#65a79a")
	add_child(vendor)
	# NPC penjaga bukan NPC misi atau penghuni kota; jumlah siswa tidak berubah.
	vendor.remove_from_group("npc_citizens")
	vendor.configure_profile({"name":"Bu Rini","role":"Penjaga kantin"})
	Characters.teacher(vendor,Color("#65a79a"),1)
	vendor.visual.rotation.y = -PI/2.0
	vendor.visual.set_meta("school_role","female_canteen_vendor")
	_box(vendor.visual,"Apron",Vector3(0,1.10,-.155),Vector3(.31,.44,.032),Color("#f2d5a5"))
	_box(vendor.visual,"ApronPocket",Vector3(0,.99,-.183),Vector3(.17,.12,.023),Color("#ae7e58"))
	for side in [-1,1]:
		_box(vendor.visual,"ApronStrap",Vector3(side*.103,1.36,-.112),Vector3(.040,.16,.04),Color("#f2d5a5")).rotation.z=side*.15
	vendor.get_node("NameLabel").position.y = 1.99
	vendor.get_node("NameLabel").modulate = Color("#fff2c5")
	vendor.get_node("NameLabel").visibility_range_end = 11.0
	vendor.get_node("Hint").hide()
	vendor.marker.hide()
	# Tidak memakai pergerakan warga atau gravitasi; tetap berdiri di panggung.
	vendor.collision_layer = 0
	vendor.collision_mask = 0
	vendor.set_physics_process(false)

func set_open(value: bool) -> void:
	is_open = value
	if not configured: return
	if not value and shop_active: close_shop()
	goods.visible = value
	shutter.visible = not value
	vendor.visible = value
	vendor.collision_layer = 4 if value else 0
	status_sign.text = "BU RINI  •  BUKA\nF untuk beli" if value else "KANTIN TUTUP\nBuka saat istirahat"
	status_sign.modulate = MINT if value else GOLD
	if not value:
		gesture_left = 0.0
		vendor.arms[1].rotation.x = 0.0

func near_counter(player: Node3D) -> bool:
	if not is_open or not is_instance_valid(campus) or not is_instance_valid(player): return false
	var p := campus.to_local(player.global_position)
	return p.x>=-16.05 and p.x<=-13.35 and absf(p.z-SERVICE.z)<=1.30 and p.y>=-.20 and p.y<1.40

func _process(delta: float) -> void:
	if not configured or not is_open or not is_instance_valid(vendor): return
	idle_phase += delta*2.8
	gesture_left = maxf(0.0,gesture_left-delta)
	var amount := sin(gesture_left*PI)*.66 if gesture_left>0 else .03*sin(idle_phase)
	vendor.arms[1].rotation.x = lerpf(vendor.arms[1].rotation.x,-amount,minf(1.0,delta*9.0))
	vendor.arms[0].rotation.x = .035*sin(idle_phase*.67)
	vendor.head_pivot.rotation.z = .018*sin(idle_phase*.5)

func ambient_purchase() -> void:
	# Animasi pelayanan untuk murid antre; bukan transaksi uang pemain.
	if is_open: gesture_left = 1.0

func _style(bg: Color, border: Color, radius: int=10, padding: int=8, width: int=1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = padding*.6
	s.content_margin_bottom = padding*.6
	return s

func _label(text_value: String, font_size: int, color: Color=PALE) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(text_value: String) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size.y = 36
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",_style(Color("#285772"),Color("#83b6c7")))
	b.add_theme_stylebox_override("hover",_style(Color("#3b7791"),GOLD,10,8,2))
	b.add_theme_stylebox_override("pressed",_style(Color("#25445c"),MINT,10,8,2))
	b.add_theme_stylebox_override("disabled",_style(Color("#344654"),Color("#536877")))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

func _art(key: String, px: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = Illustrations.texture(key)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(px,px)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

func _build_modal() -> void:
	modal = CanvasLayer.new()
	modal.layer = 27
	modal.name = "CanteenOverlay"
	add_child(modal)
	overlay = Control.new()
	overlay.name = "ShopPanel"
	modal.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(.02,.045,.075,.84)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	overlay.add_child(panel)
	panel.anchor_left = .085
	panel.anchor_right = .915
	panel.anchor_top = .045
	panel.anchor_bottom = .955
	panel.add_theme_stylebox_override("panel",_style(Color("#193648"),GOLD,17,17,2))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",8)
	panel.add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	header.add_child(_art("market",44))
	var heading := _label("Kantin Bu Rini",27,GOLD)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(heading)
	var quit_btn := _btn("Tutup [Esc]")
	quit_btn.custom_minimum_size = Vector2(116,40)
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	quit_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quit_btn.pressed.connect(close_shop)
	header.add_child(quit_btn)
	var balance_box := PanelContainer.new()
	balance_box.add_theme_stylebox_override("panel",_style(Color("#254e57"),Color("#87c7af"),10,10))
	col.add_child(balance_box)
	balance_label = _label("",20,MINT)
	balance_box.add_child(balance_label)
	col.add_child(_label("Istirahat sudah tiba! Pilih camilan sesuai uang saku hari ini.",17))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	scroll.add_child(grid)
	for id in ITEMS:
		var row_data: Dictionary = ITEMS[id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",_style(Color("#24475a"),Color("#6d99a4"),11,10))
		grid.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",9)
		card.add_child(row)
		row.add_child(_art(str(row_data.icon),78))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation",3)
		row.add_child(info)
		info.add_child(_label(str(row_data.name),22,GOLD))
		info.add_child(_label(str(row_data.note),14,PALE))
		var buy := _btn("Beli "+_rupiah(int(row_data.price)))
		buy.pressed.connect(attempt_purchase.bind(str(id)))
		info.add_child(buy)
		buy_buttons[id] = buy
	receipt = _label("",16,MINT)
	receipt.custom_minimum_size.y = 42
	col.add_child(receipt)
	overlay.hide()

func _rupiah(value: int) -> String:
	var raw := str(maxi(value,0))
	var result := ""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: result+="."
		result+=raw[i]
	return "Rp"+result

func open_shop(amount: int) -> bool:
	if not is_open or shop_active or not configured: return false
	shop_active = true
	busy = false
	paid_session = 0
	session_items = 0
	previous_pause = get_tree().paused
	previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	receipt.text = "Bu Rini: Silakan pilih, Nak. Sisakan uang jika belum perlu membeli."
	receipt.add_theme_color_override("font_color",MINT)
	set_balance(amount)
	overlay.show()
	ambient_purchase()
	return true

func set_balance(amount: int) -> void:
	balance = maxi(amount,0)
	if not configured or not is_instance_valid(balance_label): return
	balance_label.text = "Uang saku "+_rupiah(balance)+"   |   Belanja sesi ini "+_rupiah(paid_session)
	for id in buy_buttons:
		var b: Button = buy_buttons[id]
		b.disabled = balance<int(ITEMS[id].price)
		b.text = "Uang tidak cukup" if b.disabled else "Beli "+_rupiah(int(ITEMS[id].price))

func attempt_purchase(item: String) -> bool:
	if not shop_active or not is_open or busy or not ITEMS.has(item): return false
	var price := int(ITEMS[item].price)
	if balance<price:
		receipt.text = "Uang saku belum cukup. Pilih barang lain atau simpan uangmu."
		receipt.add_theme_color_override("font_color",GOLD)
		return false
	busy = true
	var before := balance
	# Main harus memvalidasi dan mengurangi saldo, kemudian memanggil set_balance.
	purchase.emit(item,price)
	var ok := balance==before-price
	if ok:
		paid_session += price
		session_items += 1
		set_balance(balance)
		receipt.text = "Struk: "+str(ITEMS[item].name)+" • "+_rupiah(price)+". Sisa "+_rupiah(balance)+".\nBu Rini: Terima kasih, selamat menikmati!"
		receipt.add_theme_color_override("font_color",MINT)
		ambient_purchase()
	else:
		receipt.text = "Pembelian belum berhasil. Uang saku tidak mencukupi atau kantin telah tutup."
		receipt.add_theme_color_override("font_color",GOLD)
	busy = false
	return ok

func close_shop() -> void:
	if not shop_active: return
	shop_active = false
	busy = false
	overlay.hide()
	get_tree().paused = previous_pause
	Input.mouse_mode = previous_mouse_mode
	closed.emit()

func _input(event: InputEvent) -> void:
	if shop_active and event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close_shop()

func _exit_tree() -> void:
	# Jika sekolah diganti saat panel aktif, jangan sisakan SceneTree dalam keadaan pause.
	if shop_active:
		var tree := get_tree()
		if tree!=null: tree.paused=previous_pause
		Input.mouse_mode=previous_mouse_mode
		shop_active=false

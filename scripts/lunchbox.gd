extends Node
## Bekal harian. Riwayat belanja tidak berkurang saat barang dikonsumsi.
const Canteen=preload("res://scripts/school_canteen.gd")
const Visual=preload("res://scripts/snack_visual.gd")
const RELIEF:={"roti":45,"pisang":30,"susu":35,"air":50}
var main:Node
var visual:=Visual.new()
var button:Button
var eaten:Dictionary={}
var held:=""
var eating:=false
var hunger:=0.0
var thirst:=0.0
var last_minute:=420.0
var choices:Array[String]=[]
var needs_refresh:=true
var feedback_time:=0.0
var feedback_text:=""

func configure(game:Node) -> void:
	main=game
	add_child(visual)
	visual.configure(main.player)
	button=main.ui._button()
	button.name="Bekal"
	button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size",15)
	button.custom_minimum_size=Vector2(0,34)
	button.hide()
	main.ui.hud_label.get_parent().add_child(button)
	button.pressed.connect(open_box)
	main.ui.snack_selected.connect(choose)

func reset() -> void:
	eaten.clear()
	held=""
	hunger=0
	thirst=0
	last_minute=420.0
	feedback_time=0
	visual.display("")
	button.hide()
	needs_refresh=true

func count(item:String) -> int:
	return maxi(0,int(main.canteen_purchases.get(item,0))-int(eaten.get(item,0)))

func total() -> int:
	if main.canteen_purchases.is_empty():return 0
	var amount:=0
	for item in main.canteen_purchases:amount+=count(item)
	return amount

func _update_needs() -> void:
	# Nilai makin kecil berarti makin kenyang/segar. Tidak memengaruhi nilai atau gerakan.
	var now:float=main.daily.minutes
	var passed:=maxf(0,now-last_minute)
	hunger=minf(100,hunger+passed/3.0)
	thirst=minf(100,thirst+passed*.4)
	last_minute=now

func snapshot() -> Dictionary:
	_update_needs()
	needs_refresh=true
	return {"eaten":eaten.duplicate(),"hunger":hunger,"thirst":thirst,"held":held}

func restore(data:Dictionary) -> void:
	# Save sebelum fitur ini hanya punya jumlah pembelian hari ini.
	if data.is_empty():
		_update_needs()
		return
	hunger=float(data.hunger)
	thirst=float(data.thirst)
	last_minute=main.daily.minutes
	eaten=data.eaten.duplicate()
	held=str(data.held)

func _recess() -> bool:
	return main.school_active and main.school.period=="recess"

func _available() -> bool:
	return not eating and main.daily.active and main.player.controls_enabled and not main.ui.modal_active and not main.map.map_open and not main.closing and not main.class_transition and not main.daily.sleeping and not main.close_requested and (_recess() or not main.school_active or main.school.gate_open)

func _process(delta:float) -> void:
	if eating:return
	var after_school:bool=not main.school_active or main.school.gate_open
	var show_panel:bool=main.daily.active and (_recess() or (after_school and (total()>0 or feedback_time>0)))
	if show_panel!=button.visible:
		needs_refresh=true
		button.visible=show_panel
		main.ui.hud.call_deferred("reset_size")
	var free:=show_panel and _available()
	visual.display(held if free else "")
	if not free:return
	if feedback_time<=0 and int(last_minute)==int(main.daily.minutes) and not needs_refresh:return
	needs_refresh=false
	_update_needs()
	feedback_time=maxf(0,feedback_time-delta)
	var text:="[B] Bekal %d  •  Lapar %d%%  •  Haus %d%%"%[total(),roundi(hunger),roundi(thirst)]
	if feedback_time>0:text=feedback_text
	if button.text!=text:button.text=text

func _action(item:String) -> String:
	if item=="air":return "Minum air putih"
	return ("Minum " if item=="susu" else "Makan ")+str(Canteen.ITEMS[item].name).to_lower()

func quick_ready() -> bool:
	if held=="" or not _recess() or not _available() or not main.player.is_on_floor():return false
	if main.school.classroom.near_seat() or main.nearest_litter>=0:return false
	return main.nearest==null or main.school.canteen.near_counter(main.player)

func prompt() -> String:
	return "F  |  "+_action(held)+"     B  |  Bekal"

func open_box() -> void:
	if not _available() or not main.player.is_on_floor():return
	if not _recess() and main.canteen_purchases.is_empty():return
	_update_needs()
	choices.clear()
	var labels:Array=[]
	for item in Canteen.ITEMS:
		if count(item)>0:
			choices.append(item)
			labels.append("%s  (%d)"%[_action(item),count(item)])
	main.player.controls_enabled=false
	main.player.velocity=Vector3.ZERO
	var msg:="Mau makan atau minum apa?"
	if choices.is_empty():msg="Bekalmu kosong." + (" Kamu bisa jajan di kantin." if _recess() else "")
	main.ui._modal("lunchbox","Kotak Bekal","HARI %d  •  %d PORSI"%[main.daily.day,total()],msg,false)
	var half:=178 if choices.size()>=4 else 152
	main.ui.panel.offset_top=-half
	main.ui.panel.offset_bottom=half
	main.ui.body.custom_minimum_size.y=68
	main.ui.quiz_illustration.texture=Canteen.Illustrations.texture(Canteen.ITEMS[held].icon if held!="" else "market")
	main.ui.quiz_illustration.show()
	main.ui._choices(labels)
	main.ui.feedback.text="Lapar %d%%  •  Haus %d%%\nMakin kecil angkanya, makin kenyang dan segar."%[roundi(hunger),roundi(thirst)]
	main.ui.feedback.modulate=Color(.55,.9,.8)
	main.ui.feedback.show()
	main.ui.primary.text="Simpan bekal" if held!="" else "Kembali"
	main.ui.primary.show()

func choose(index:int) -> void:
	if main.ui.mode!="lunchbox" or index>=choices.size():return
	held=""
	main.ui.close_modal()
	main.player.controls_enabled=true
	if index>=0:consume(choices[index])

func consume(item:String) -> void:
	if not _available() or not main.player.is_on_floor() or not RELIEF.has(item) or count(item)<=0:return
	_update_needs()
	var drink:=item in ["air","susu"]
	button.text="Lapar %d%%  •  Haus %d%%"%[roundi(hunger),roundi(thirst)]
	var before:=thirst if drink else hunger
	eating=true
	held=""
	main.player.controls_enabled=false
	main.player.velocity=Vector3.ZERO
	main.player.set_physics_process(false)
	main.ui.begin_return()
	main.ui.mode="snack"
	main.ui.prompt.text=_action(item)+"..."
	visual.begin(item,drink)
	await get_tree().create_timer(Visual.LENGTH,false).timeout
	# Satu porsi per animasi, walaupun tombol ditekan berkali-kali.
	visual.finish()
	eaten[item]=int(eaten.get(item,0))+1
	if drink:thirst=maxf(0,thirst-int(RELIEF[item]))
	else:hunger=maxf(0,hunger-int(RELIEF[item]))
	feedback_text="%s  %d%% jadi %d%%  •  Bekal %d"%["Haus" if drink else "Lapar",roundi(before),roundi(thirst if drink else hunger),total()]
	feedback_time=2.5
	main.player.reset_motion_state()
	main.player.set_physics_process(true)
	main.ui.close_modal()
	main.ui.prompt.text=""
	main.player.controls_enabled=true
	eating=false
	main._request_autosave()

extends SceneTree
## Uji visual selasar dan ruang bebas dari main.tscn pada profil uji terpisah.
var failures:=0
var checks:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,label:String) -> void:
	checks+=1
	if ok:print("PASS: ",label)
	else:
		failures+=1
		push_error("FAIL: "+label)

func _free(s:Node3D,a:Vector3,b:Vector3) -> bool:
	var space:=s.get_world_3d().direct_space_state
	var probe:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=1.52
	shape.radius=.42
	probe.shape=shape
	probe.collision_mask=1
	for j in range(33):
		probe.transform=Transform3D(Basis.IDENTITY,s.to_global(a.lerp(b,j/32.0)+Vector3(0,.89,0)))
		if not space.intersect_shape(probe,1).is_empty():return false
	return true

func _run() -> void:
	if OS.get_user_data_dir().contains("Game Investa - Petualangan Ilmu"):quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.75,true).timeout
	var m=current_scene
	m.save_manager.path="user://exterior-"+str(Time.get_ticks_usec())+".json"
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await create_timer(.45,true).timeout
	var s=m.school
	var e=s.get_node("SchoolExterior")
	check(s.position==Vector3(0,0,-149) and s.backpacks.rack.position.is_equal_approx(Vector3(13.5,0,-4.15)),"koordinat kampus dan rak tas tetap")
	check(s.classroom.APPROACH==Vector3(-10.48,.05,-8.5) and s.classroom.SEAT==Vector3(-11.8,.035,-8.5),"titik belajar tetap")
	check(s.npcs.size()==12 and s.seated_students.size()==12 and s.backpacks.records.size()==21,"jumlah murid, NPC dan tas tetap")
	check(s.canteen.vendor.position.is_equal_approx(Vector3(-17.78,.28,7.30)),"penjual tidak digeser")
	check(_free(s,Vector3(-10,0,-6.65),Vector3(-10,0,1)),"jalur masuk kelas")
	check(_free(s,Vector3(9,0,-6.65),Vector3(9,0,1)),"jalur masuk perpustakaan")
	check(_free(s,Vector3(-15.4,0,7.30),Vector3(-12,0,7.30)),"jalur konter kantin")
	check(_free(s,Vector3(-10,0,-2.3),Vector3(9,0,-2.3)),"selasar bebas untuk melintas")
	check(_free(s,Vector3(0,0,19),Vector3(0,0,-3.1)),"jalur gerbang bebas")
	check(_free(s,Vector3(5.1,0,4.3),Vector3(10.2,0,9.7)) and _free(s,Vector3(5.2,0,9.9),Vector3(10.8,0,4.3)),"jalur permainan bola bebas")
	var labels:Array=s.find_children("*","Label3D",true,false)
	check(not labels.any(func(l):return l.text.begins_with("LEVEL ")),"tanpa level di fasad")
	check(labels.any(func(l):return l.text.begins_with("SELAMAT PAGI") and l.position.z< -18 and l.visibility_range_end<=13.25),"sapaan statis hanya dekat papan tulis")
	check(e.get_node("SchoolTitle").text=="SD INVESTA • SEKOLAH CERIA" and e.get_node("ClassTitle").position.x==-10 and e.get_node("LibraryTitle").position.x==9,"papan terpusat dan segaris dengan kedua pintu")
	var lines:=["07:00 BELAJAR 1","08:00 ISTIRAHAT","10:00 BELAJAR 2","12:00 PULANG"]
	var last_y:=2.7
	var fit:=true
	for i in range(lines.size()):
		var l:Label3D=e.get_node("Schedule"+str(i))
		var bounds:=ThemeDB.fallback_font.get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.font_size)*l.pixel_size
		if l.text!=lines[i] or bounds.x>2.55 or bounds.y>.32 or l.position.y>last_y-.30:fit=false
		last_y=l.position.y
	check(fit,"empat baris jadwal pas dan tidak bertumpuk")
	check(e.find_children("*","Light3D",true,false).is_empty() and e.find_children("*","GeometryInstance3D",true,false).all(func(item):return item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"tanpa lampu dan shadow caster tambahan")
	var hint:Label=m.ui.help_label
	var box:=hint.get_theme_stylebox("normal") as StyleBoxFlat
	check(hint.visible and box!=null and box.bg_color.a>.5 and box.bg_color.a<.9 and hint.size.x<500,"pil kontrol transparan pas dengan teks")
	var t:float=e.flag_material.get_shader_parameter("phase")
	paused=true
	await create_timer(.22,true).timeout
	check(is_equal_approx(e.flag_material.get_shader_parameter("phase"),t),"kibaran berhenti saat pause")
	paused=false
	await create_timer(.22,true).timeout
	check(float(e.flag_material.get_shader_parameter("phase"))>t,"kibaran lanjut sesudah resume")
	print("HASIL FASAD: ",checks-failures,"/",checks)
	quit(failures)

extends SceneTree
## Pembanding identitas saat peran berganti, bukan hanya menghitung ID yang berbeda.
var failures:=0
var checks:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,label:String) -> void:
	checks+=1
	if ok:print("PASS: ",label)
	else:
		failures+=1
		push_error("FAIL: "+label)

func _profile(model:Node3D) -> Array:
	var hair:=model.find_child("StudentHair",true,false) as MeshInstance3D
	if hair==null:return []
	return [model.get_meta("student_variant"),model.get_meta("student_haircut"),
		hair.mesh.surface_get_array_len(0),hair.get_aabb(),model.find_child("Frame",true,false)!=null]

func _named(crowd:Array) -> Dictionary:
	var result:Dictionary={}
	for n in crowd:
		if is_instance_valid(n.school_avatar):
			result[n.citizen_name]=_profile(n.school_avatar)
	return result

func _run() -> void:
	if OS.get_user_data_dir().contains("Game Investa - Petualangan Ilmu"):
		quit(2)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(.8,true).timeout
	var m=current_scene
	m.save_manager.path="user://student-identity-"+str(Time.get_ticks_usec())+".json"
	var player:=m.player.model_pivot as Node3D
	check(player.find_child("StudentHair",true,false)==null,"model pemain tidak diberi rambut siswa")
	m.ui.home.start_button.pressed.emit()
	m.ui.home.grade_buttons[0].pressed.emit()
	await create_timer(.35,true).timeout
	var profiles:=_named(m.school.npcs)
	var city:=_named(m.citizens)
	var haircuts:Dictionary={}
	var intact:=true
	for row in m.school.backpacks.records:
		var model:Node3D=row["model"]
		var hair:=model.find_child("StudentHair",true,false) as MeshInstance3D
		var part:MeshInstance3D=model.get_meta("student_mesh_instance")
		if hair==null or part.skin==null or part.get_active_material(0).albedo_texture==null:
			intact=false
			continue
		var anchor:=hair.get_parent().get_parent() as BoneAttachment3D
		if anchor==null or anchor.bone_name!="Head":intact=false
		haircuts[model.get_meta("student_haircut")]=true
	check(intact and m.school.backpacks.records.size()==21,"21 siswa berambut terikat ke tulang kepala, rig dan tekstur tetap")
	check(haircuts.size()==8,"delapan siluet rambut di sekolah")
	check(profiles.size()==9 and city.size()==2,"sembilan siswa bernama dan dua teman di kota")
	for who in ["Raka","Dina"]:
		check(profiles[who]==city[who],"identitas sekolah dan kota sama: "+who)
	check(city["Raka"][1]=="curls" and city["Raka"][4],"Raka berambut ikal dan berkacamata")
	check(city["Dina"][1]=="double_bun","Dina berkuncir dua di atas")
	var first_friend:String=m.school.friend_name
	m.daily.day=2
	m._create_school(m.quiz.grade)
	await create_timer(.35,true).timeout
	check(m.school.friend_name!=first_friend and profiles==_named(m.school.npcs),"saat tugas bertukar, profil Raka dan Nisa tidak tertukar")
	m.school.backpacks.finish_day()
	check(profiles==_named(m.school.npcs),"identitas tetap saat tas dibawa pulang")
	m._start_city()
	var fabric:ShaderMaterial=m.wardrobe.visual.fabric_material
	var colors:Array=[]
	for n in m.citizens:
		if not city.has(n.citizen_name):continue
		var part:MeshInstance3D=n.school_avatar.get_meta("student_mesh_instance")
		var cloth:=part.get_active_material(1) as ShaderMaterial
		var shirt:Color=cloth.get_shader_parameter("shirt_color")
		var shorts:Color=cloth.get_shader_parameter("shorts_color")
		check(shirt!=fabric.get_shader_parameter("shirt_color") and shorts!=fabric.get_shader_parameter("shorts_color"),"baju dan bawahan berbeda dari pemain: "+n.citizen_name)
		colors.append(shirt)
		if n.citizen_name=="Raka":check(cloth.get_shader_parameter("striped"),"garis khas kaus Raka")
	check(colors.size()==2 and colors[0]!=colors[1],"kaus kedua teman juga berbeda satu sama lain")
	print("HASIL IDENTITAS SISWA: ",checks-failures,"/",checks)
	quit(failures)


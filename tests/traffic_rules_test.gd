extends SceneTree
## Uji perilaku aktual (bukan hanya warna lampu) menggunakan mobil dan pemain asli.
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
	if ok:print("PASS: ",msg)
	else:failures+=1;push_error("FAIL: "+msg)
func tick(sec:float):await create_timer(sec).timeout
func setup(ctrl:Node,car:CharacterBody3D,a:Vector3,b:Vector3,c:Vector3=Vector3(INF,INF,INF)):
	ctrl.owners.clear()
	car.held_key=Vector2(INF,INF)
	car.approach_key=Vector2(INF,INF)
	car.entered=false
	car.wait_stop=0
	car.current_speed=0
	car.global_position=a
	var parent:=car.get_parent() as Node3D
	var route:=PackedVector3Array([parent.to_local(a),parent.to_local(b)])
	if is_finite(c.x):route.append(parent.to_local(c))
	car.route=route
	car.target_index=1
	var dir:Vector3=(b-a).normalized()
	car.rotation.y=atan2(-dir.x,-dir.z)

func _run():
	change_scene_to_file("res://scenes/main.tscn")
	await tick(.6)
	var main=current_scene
	var ctrl=main.traffic_control
	var all:=get_nodes_in_group("traffic_vehicles")
	check(all.size()==11,"11 mobil mengikuti aturan")
	check(ctrl.junctions.size()==48 and ctrl.sign_counts["signal"]==96 and ctrl.sign_counts["stop"]==68,"48 simpang: 96 kepala lampu, 68 rambu STOP")
	check(ctrl.sign_counts["speed"]>0 and ctrl.sign_counts["zebra"]>0,"rambu batas kecepatan dan penyeberangan tersedia")
	# Isolasi satu mobil, tidak mengubah logika permainan produksi.
	var car:CharacterBody3D=main.get_node("City/Traffic/Car1")
	for other in all:
		if other!=car:
			other.set_physics_process(false)
			other.collision_layer=0
	main.player.controls_enabled=false
	main.player.global_position=Vector3(0,.05,0)
	var key:=Vector2(42,42)
	setup(ctrl,car,Vector3(43.75,0,28.8),Vector3(43.75,0,65))
	ctrl.phase_override[key]="EW_GREEN"
	await tick(3.2)
	var line:float=42-3.4-3.25-1.39-.18
	print("RED STOP ",car.global_position," target ",line," speed ",car.current_speed," reason ",car.stop_reason)
	check(absf(car.global_position.z-line)<.18 and car.current_speed<.10 and car.stop_reason=="MERAH","lampu merah berhenti sebelum garis")
	ctrl.phase_override[key]="NS_YELLOW"
	await tick(.7)
	check(absf(car.global_position.z-line)<.18 and car.current_speed<.1,"kuning tidak memasuki simpang")
	ctrl.phase_override[key]="NS_GREEN"
	await tick(2.3)
	check(car.global_position.z>line+2 and ctrl.owners.get(key)==car,"hijau membuat mobil melaju dan memesan simpang")
	check(car.current_speed<=10.0/3.6+.05,"batas 10 km/j di simpang")
	ctrl.phase_override[key]="ALL_RED"
	await tick(4.3)
	check(car.global_position.z>46.0 and not ctrl.owners.has(key),"mobil yang telanjur masuk menyelesaikan simpang dan melepas reservasi")
	# STOP di pinggir kota; amati mobil benar-benar berhenti selama satu detik.
	var stop_key:=Vector2(118,42)
	setup(ctrl,car,Vector3(106.7,0,40.25),Vector3(116.25,0,40.25),Vector3(116.25,0,58))
	var stop_line:float=118-3.4-3.25-1.39-.18
	var waited:=false
	var before:=false
	for frame in range(260):
		await physics_frame
		if car.wait_stop>.12 and car.current_speed<.1 and absf(car.global_position.x-stop_line)<.18:before=true
		if car.wait_stop>.87 and car.current_speed<.1:waited=true
	check(before and waited,"STOP wajib berhenti penuh sekitar satu detik")
	check(car.global_position.x>stop_line+1.0,"setelah STOP mobil lanjut jika simpang kosong")
	# Pemain menyeberang lajur seberang; walau tak menghalangi bodi secara langsung, mobil harus berhenti.
	setup(ctrl,car,Vector3(43.75,0,28.8),Vector3(43.75,0,65))
	ctrl.phase_override[key]="NS_GREEN"
	main.player.global_position=Vector3(40.25,.05,37.0)
	main.player.velocity=Vector3.ZERO
	await tick(3.2)
	check(car.global_position.z<=line+.14 and car.current_speed<.1 and car.stop_reason=="ZEBRA","hijau tetap berhenti jika ada pejalan kaki di zebra")
	main.player.global_position=Vector3(0,.05,0)
	await tick(1.7)
	check(car.global_position.z>line+1.0,"setelah zebra kosong mobil melanjutkan")
	# Pejalan kaki berdiri di lajur, mobil mempertahankan jarak dan tidak menabrak.
	setup(ctrl,car,Vector3(1.75,0,20),Vector3(1.75,0,37))
	main.player.global_position=Vector3(1.75,.05,25)
	await tick(2.8)
	var gap:float=main.player.global_position.z-car.global_position.z
	check(gap>2.0 and car.current_speed<.12,"berhenti aman untuk pejalan kaki di ruas")
	print("HASIL LALU LINTAS: ",failures," kegagalan")
	quit(failures)

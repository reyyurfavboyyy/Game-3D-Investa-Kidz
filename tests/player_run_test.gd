extends SceneTree
## Sudut diukur dari posisi sendi hasil AnimationPlayer, bukan dari konstanta klip.
const Motion=preload("res://scripts/character_motion.gd")
var errors:=0
var checks:=0
var sk:Skeleton3D

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,msg:String) -> void:
	checks+=1
	if ok:print("PASS: ",msg)
	else:
		errors+=1
		push_error("FAIL: "+msg)

func point(bone:String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone)).origin

func _run() -> void:
	var p:=preload("res://scenes/player.tscn").instantiate()
	root.add_child(p)
	p.set_physics_process(false)
	sk=p.model_pivot.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=p.animation
	var motion:=anim.get_node("CharacterMotion")
	var pupil:=preload("res://assets/models/InvestaStudent-Rigged.glb").instantiate()
	root.add_child(pupil)
	var other:AnimationPlayer=pupil.find_children("*","AnimationPlayer",true,false)[0]
	Motion.install(other,pupil.find_children("*","Skeleton3D",true,false)[0],"40")
	for key in ["Idle","Walk","Run"]:
		check(other.get_animation(key)!=anim.get_animation(key),"Klip terpisah dari NPC: "+key)
	anim.speed_scale=0
	anim.play("Idle",0)
	for side in ["L","R"]:
		var width:=0.0
		for i in 24:
			anim.seek(anim.current_animation_length*i/24.0,true)
			var segment:=point("Forearm_"+side)-point("UpperArm_"+side)
			width=maxf(width,absf(segment.normalized().x))
		check(width<.18,"Lengan idle dekat badan "+side)
	anim.play("Run",0)
	var lift:=[0.0,0.0]
	var low:=INF
	var high:=-INF
	var rise:=PackedFloat32Array()
	var lean_ok:=true
	var elbow_ok:=true
	var opposite:=0
	var knee:=0.0
	for i in 96:
		anim.seek(anim.current_animation_length*i/96.0,true)
		motion._process(1.0/60)
		var spine:=point("Head")-point("Spine")
		var pitch:=rad_to_deg(atan2(-spine.z,spine.y))
		lean_ok=lean_ok and pitch>=8.0 and pitch<=14.0
		rise.append(sk.to_global(point("Hip")).y)
		var heels:=PackedFloat32Array()
		for side in ["L","R"]:
			var upper:=point("Forearm_"+side)-point("UpperArm_"+side)
			var fore:=point("Hand_"+side)-point("Forearm_"+side)
			var flex:=rad_to_deg(upper.angle_to(fore))
			elbow_ok=elbow_ok and flex>=75 and flex<=95
			var thigh:=point("Shin_"+side)-point("Thigh_"+side)
			var shin:=point("Foot_"+side)-point("Shin_"+side)
			knee=maxf(knee,rad_to_deg(thigh.angle_to(shin)))
			if upper.z*thigh.z<0:opposite+=1
			var fi:=sk.find_bone("Foot_"+side)
			var skin:=sk.get_bone_global_pose(fi)*sk.get_bone_global_rest(fi).affine_inverse()
			var x:=.146 if side=="L" else -.146
			heels.append(sk.to_global(skin*Vector3(x,.00297,.01972)).y)
		for j in 2:
			if heels[1-j]<.08:lift[j]=maxf(lift[j],heels[j])
		low=minf(low,rise[i])
		high=maxf(high,rise[i])
	check(lean_ok,"Condong 8-14 derajat")
	check(elbow_ok,"Kedua siku 75-95 derajat")
	check(knee>110.0 and knee<130.0,"Lutut menekuk saat pemulihan")
	check(lift.min()>.32,"Tumit terangkat bergantian")
	check(opposite>134,"Ayunan lengan berlawanan dengan paha")
	var peaks:=0
	for i in rise.size():
		if rise[i]>rise[i-1] and rise[i]>=rise[(i+1)%rise.size()]:peaks+=1
	check(peaks==2 and high-low>.03 and high-low<.07,"Dua tumpuan per putaran")
	var hz:=Motion.player_pace(p.speed,false,p.speed,p.run_speed)/anim.get_animation("Walk").length
	var shift_hz:=Motion.player_pace(p.speed,true,p.speed,p.run_speed)/anim.get_animation("Run").length
	var top_hz:=Motion.player_pace(p.run_speed,true,p.speed,p.run_speed)/anim.get_animation("Run").length
	check(is_equal_approx(hz,shift_hz) and top_hz>hz,"Frekuensi kontinu ketika Shift ditekan")
	for clip in ["Walk","Run"]:_check_stride(anim,motion,clip)
	print("HASIL LARI ",checks-errors,"/",checks)
	quit(errors)

# Ukur hasil akhir di ruang model, bukan Euler lokal Head atau sudut kunci.
func _check_stride(anim:AnimationPlayer,motion:Node,key:String) -> void:
	anim.play(key,0)
	var head:=sk.find_bone("Head")
	var steady:=true
	var upright:=true
	var arm_ok:=true
	var drive:=[false,false]
	var kick:=[false,false]
	var raised:=[false,false]
	var span:=0.0
	var run:=key=="Run"
	for i in 96:
		anim.seek(anim.current_animation_length*i/96.0,true)
		motion._process(1.0/60)
		var face:=sk.get_bone_global_pose(head).basis*sk.get_bone_global_rest(head).basis.inverse()
		var gaze:=face*Vector3.FORWARD
		steady=steady and gaze.z<-.99 and absf(gaze.y)<sin(deg_to_rad(2.5))
		var spine:=point("Head")-point("Spine")
		var lean:=rad_to_deg(atan2(-spine.z,spine.y))
		upright=upright and (lean>=12.0 and lean<=14.0 if run else lean>=2.0 and lean<6.0)
		span=maxf(span,absf(point("Foot_L").z-point("Foot_R").z))
		for j in 2:
			var side:="L" if j==0 else "R"
			var upper:=point("Forearm_"+side)-point("UpperArm_"+side)
			var fore:=point("Hand_"+side)-point("Forearm_"+side)
			var elbow:=rad_to_deg(upper.angle_to(fore))
			arm_ok=arm_ok and (elbow>=80 and elbow<=95 if run else elbow>12 and elbow<45)
			if not run:continue
			if fore.y>.10 and fore.z<-.10 and upper.z<-.08:raised[j]=true
			var thigh:=point("Shin_"+side)-point("Thigh_"+side)
			var shin:=point("Foot_"+side)-point("Shin_"+side)
			var angle:=rad_to_deg(atan2(-thigh.z,-thigh.y))
			var knee:=rad_to_deg(thigh.angle_to(shin))
			if angle>=40 and angle<=55 and knee>=60 and knee<=80:drive[j]=true
			if angle>=-45 and angle<=-30 and knee>=80 and knee<=100 and shin.y>0:kick[j]=true
	check(steady,key+": wajah lurus meski dada condong")
	check(upright,key+": kemiringan badan sesuai tempo")
	check(arm_ok,key+": siku menekuk sesuai mode")
	check(span>(.50 if run else .38),key+": bukaan langkah depan-belakang")
	if run:
		check(not raised.has(false),"Kedua tangan naik bergantian ke depan dada")
		check(not drive.has(false),"Kedua lutut terdorong ke depan")
		check(not kick.has(false),"Kedua betis terangkat ke belakang")

extends Camera3D
## Kamera khusus menu. Pemain tetap di posisi awal, kamera gameplay tidak diubah.
var player:Node3D
var elapsed:=0.0
var fill_light:OmniLight3D
func setup(p:Node3D) -> void:
	player=p
	fov=43.0
	fill_light=OmniLight3D.new()
	fill_light.name="MenuFillLight"
	fill_light.light_color=Color(1.0,.91,.76)
	fill_light.light_energy=.88
	fill_light.omni_range=6.5
	fill_light.omni_attenuation=1.1
	add_child(fill_light)
	fill_light.position=Vector3(-.45,.65,-.4)
	near=.08
	far=310.0
	_update_view()
	make_current()
func _process(delta:float) -> void:
	if is_instance_valid(fill_light):fill_light.visible=current
	if not current or not is_instance_valid(player):return
	elapsed+=delta
	_update_view()
func _update_view() -> void:
	var center:=Vector3(0,.05,0)
	global_position=center+Vector3(2.2+sin(elapsed*.32)*.15,1.55,-4.0)
	look_at(center+Vector3(1.28,.94,0.15),Vector3.UP)

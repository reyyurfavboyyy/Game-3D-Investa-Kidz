extends Node
## Mixer audio: dua musik bergantian, ambience kota, dan efek sesuai aksi.
## Semua aset dibuat orisinal, offline, tanpa lagu pihak ketiga.
const MUSIC:Array[String]=["music_kota_ceria","music_jelajah_sore"]
const EFFECTS:Array[String]=["step_1","step_2","step_3","step_4","jump","land","talk_1","talk_2","talk_3","ui_click","correct","try_again","quest_ready","quest_done"]
const SETTINGS_PATH:="user://audio_settings.cfg"
const SFX_BUS:="SFX"
const DAY_AMBIENCE:="res://assets/audio/ambience_park.wav"
const NIGHT_AMBIENCE:Array[String]=["res://assets/audio/ambience_night.ogg","res://assets/audio/ambience_night.wav"]
const AMBIENCE_FADE_RATE:=.40
var music:AudioStreamPlayer
var ambience:AudioStreamPlayer
var night_ambience:AudioStreamPlayer
var night_mix:=0.0
var effects:Dictionary={}
var tracks:Array[AudioStream]=[]
var current_track:int=0
var music_level:float=.65
var effects_level:float=.80
var step_index:int=0
var music_duck:float=1.0
var ui:CanvasLayer
var player:CharacterBody3D
# Statistik pemicu untuk memastikan audio hanya dimainkan saat aksi yang tepat.
var event_counts:Dictionary={}
var last_effect:String=""

func configure(p:CharacterBody3D, menu:CanvasLayer) -> void:
	player=p
	ui=menu
	process_mode=Node.PROCESS_MODE_ALWAYS
	var cfg:=ConfigFile.new()
	if cfg.load(SETTINGS_PATH)==OK:
		music_level=clampf(float(cfg.get_value("audio","music",music_level)),0,1)
		effects_level=clampf(float(cfg.get_value("audio","effects",effects_level)),0,1)
	music=_new_player("Music")
	for filename in MUSIC:
		var stream:AudioStream=load("res://assets/audio/"+filename+".wav")
		if stream:tracks.append(stream)
	music.finished.connect(_next_track)
	# Bus khusus ambience mengikuti slider SFX; efek lama tetap memakai gain per pemain.
	_setup_ambience_bus()
	ambience=_new_player("CityAmbience")
	night_ambience=_new_player("NightAmbience")
	for node in [ambience,night_ambience]:node.bus=SFX_BUS
	_set_ambience_stream(ambience,[DAY_AMBIENCE])
	# Aset alami malam boleh ditambahkan nanti. Tanpa aset, fade menuju senyap.
	_set_ambience_stream(night_ambience,NIGHT_AMBIENCE)
	for key in EFFECTS:
		var node:=_new_player("Sfx_"+key)
		node.stream=load("res://assets/audio/"+key+".wav")
		node.max_polyphony=2
		effects[key]=node
	ui.set_audio_levels(music_level,effects_level)
	ui.audio_levels_changed.connect(set_levels)
	ui.sound_requested.connect(play_effect)
	player.audio_event.connect(_on_motion_audio)
	_start_track()

func _new_player(node_name:String) -> AudioStreamPlayer:
	var node:=AudioStreamPlayer.new()
	node.name=node_name
	add_child(node)
	return node

func _setup_ambience_bus() -> void:
	var index:=AudioServer.get_bus_index(SFX_BUS)
	if index<0:
		AudioServer.add_bus()
		index=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,SFX_BUS)
		AudioServer.set_bus_send(index,"Master")
	_set_ambience_bus_level()

func _set_ambience_bus_level() -> void:
	var index:=AudioServer.get_bus_index(SFX_BUS)
	if index<0:return
	AudioServer.set_bus_volume_db(index,_db(effects_level))
	AudioServer.set_bus_mute(index,effects_level<=0.0)

func _set_ambience_stream(node:AudioStreamPlayer,paths:Array[String]) -> void:
	node.volume_db=_db(0.0)
	for path in paths:
		# ResourceLoader.exists juga aman untuk hasil ekspor Godot.
		if not ResourceLoader.exists(path,"AudioStream"):continue
		var stream:=load(path) as AudioStream
		if not stream:continue
		stream=stream.duplicate() as AudioStream
		if stream is AudioStreamWAV:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin=0
			stream.loop_end=int(stream.get_length()*stream.mix_rate)
		elif stream is AudioStreamOggVorbis:
			stream.loop=true
		else:continue
		node.stream=stream
		node.play()
		break
	node.stream_paused=true

func _db(gain:float) -> float:
	return linear_to_db(maxf(gain,.0001))

func _start_track() -> void:
	if tracks.is_empty():return
	music.stream=tracks[current_track]
	music.volume_db=_db(music_level*.36*music_duck)
	music.play()

func _next_track() -> void:
	if tracks.is_empty():return
	current_track=(current_track+1)%tracks.size()
	_start_track()

func _process(delta:float) -> void:
	if not is_instance_valid(ui):return
	# Musik tetap menemani menu pause dengan volume turun. Ambience dunia berhenti.
	var quiet:bool=ui.mode in ["dialogue","quiz","feedback","transition","pause","pause_load","pause_menu","journal","finish","city_intro"]
	var menu_active:bool=ui.mode in ["home","grade","settings","help","exit"]
	var target:float=.43 if quiet else (.77 if menu_active else 1.0)
	music_duck=move_toward(music_duck,target,delta*1.6)
	music.volume_db=_db(music_level*.36*music_duck)
	# Kota saja: sekolah memiliki audio halaman sendiri, rumah tidak perlu suara burung.
	var game:=get_parent()
	var daily:=game.get_node_or_null("DayCycle")
	var world_active:bool=not menu_active and not get_tree().paused and is_instance_valid(daily) and daily.active and not game.school_active and not daily.home_active
	if world_active:
		var darkness:float=1.0 if daily.phase_name()=="MALAM" else 0.0
		night_mix=move_toward(night_mix,darkness,delta*AMBIENCE_FADE_RATE)
	var ambience_gain:=.055 if quiet else .095
	# SFX bus menangani slider; jangan kalikan effects_level sekali lagi.
	ambience.volume_db=_db(ambience_gain*(1.0-night_mix))
	night_ambience.volume_db=_db(ambience_gain*night_mix)
	# Hentikan kedua stream dan kemajuan crossfade selama pause atau di luar kota.
	ambience.stream_paused=not world_active or night_mix>=1.0
	night_ambience.stream_paused=not world_active or night_mix<=0.0
	# Jangan biarkan suara kaki tersisa saat pause.
	if get_tree().paused:
		for key in ["step_1","step_2","step_3","step_4","jump","land"]:
			var node:AudioStreamPlayer=effects[key]
			if node.playing:node.stop()

func set_levels(music_value:float,sfx_value:float) -> void:
	music_level=clampf(music_value,0,1)
	effects_level=clampf(sfx_value,0,1)
	_set_ambience_bus_level()
	# Konfigurasi audio terpisah, tidak mengubah save game atau volume Windows.
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","music",music_level)
	cfg.set_value("audio","effects",effects_level)
	cfg.save(SETTINGS_PATH)
	for key in effects:
		var node:AudioStreamPlayer=effects[key]
		if effects_level<=0:node.stop()

func play_effect(key:String,gain:float=.52,pitch:float=1.0) -> void:
	if not effects.has(key):return
	event_counts[key]=int(event_counts.get(key,0))+1
	last_effect=key
	if effects_level<=0:return
	var node:AudioStreamPlayer=effects[key]
	node.volume_db=_db(effects_level*gain)
	node.pitch_scale=pitch
	node.play()

func _on_motion_audio(event:String, strength:float) -> void:
	if get_tree().paused or not player.controls_enabled:return
	match event:
		"step":
			step_index=(step_index%4)+1
			play_effect("step_"+str(step_index),lerpf(.34,.57,strength),lerpf(.94,1.13,strength)+randf_range(-.035,.035))
		"jump":play_effect("jump",.43,1.0+strength*.08)
		"land":play_effect("land",lerpf(.33,.58,strength),1.0)

func dialogue_voice(message:String,npc_name:String) -> void:
	# Suara gumam ringan, bukan sulih suara setiap kalimat.
	var chosen:int=posmod(npc_name.hash()+message.length(),3)+1
	play_effect("talk_"+str(chosen),.30,randf_range(.94,1.06))

func _exit_tree() -> void:
	# Hentikan playback sebelum scene direload agar tidak bocor ke menu berikutnya.
	if is_instance_valid(music):music.stop()
	if is_instance_valid(ambience):ambience.stop()
	if is_instance_valid(night_ambience):night_ambience.stop()
	for key in effects:
		var node:AudioStreamPlayer=effects[key]
		if is_instance_valid(node):node.stop()
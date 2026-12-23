extends RefCounted
## Satu slot save lokal yang berversi; tulis ke temporary lalu rotasi backup.
const VERSION:=1
var path:String="user://savegame.json"
var last_error:=""
var recovered:=false

func _integer(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value)

func _vector(data:Variant,limit:float)->bool:
	if not data is Array or data.size()!=3:return false
	for v in data:
		if not (v is float or v is int) or not is_finite(float(v)) or absf(float(v))>limit:return false
	return true

func validate(data:Variant)->bool:
	if not data is Dictionary:return false
	if not _integer(data.get("version")) or int(data["version"])!=VERSION:return false
	if not _integer(data.get("grade")) or int(data["grade"]) not in [4,5,6]:return false
	if not data.get("completed_main") is Array:return false
	var seen:Dictionary={}
	for id in data["completed_main"]:
		if not _integer(id) or int(id)<0 or int(id)>11 or seen.has(int(id)):return false
		seen[int(id)]=true
	var score:Variant=data.get("score")
	if not _integer(score) or int(score)<0 or int(score)>seen.size()*10 or int(score)%10!=0:return false
	if not data.get("side_states") is Array or data["side_states"].size()!=8:return false
	for state in data["side_states"]:
		if not _integer(state) or int(state)<0 or int(state)>3:return false
	var selected:Variant=data.get("side_selected")
	if not _integer(selected) or int(selected)<-1 or int(selected)>7:return false
	if int(selected)>=0 and int(data["side_states"][int(selected)]) not in [1,2]:return false
	if not data.get("topics") is Dictionary:return false
	for id in data["topics"]:
		var topics:Variant=data["topics"][id]
		if not topics is Array or topics.size()>3:return false
		for topic in topics:
			if not _integer(topic) or int(topic)<0 or int(topic)>2:return false
	if not _vector(data.get("position"),125):return false
	if float(data["position"][1])<0 or float(data["position"][1])>18:return false
	for field in ["yaw","pitch","facing"]:
		var v:Variant=data.get(field)
		if not (v is int or v is float) or not is_finite(float(v)):return false
	if not data.get("waypoint") is Dictionary:return false
	var waypoint:Dictionary=data["waypoint"]
	if not waypoint.get("active") is bool:return false
	if waypoint["active"]:
		if not _vector(waypoint.get("position"),126):return false
		if not _integer(waypoint.get("side")) or int(waypoint["side"])<-1 or int(waypoint["side"])>7:return false
		if not waypoint.get("npc","") is String:return false
	if not data.get("finished_announced") is bool:return false
	if data.has("school"):
		var school=data["school"]
		if not school is Dictionary:return false
		if seen.size()!=0 or int(data["score"])!=0:return false
		for state in data["side_states"]:
			if int(state)!=0:return false
		var answered=school.get("correct")
		var litter=school.get("litter")
		for arr in [answered,litter]:
			if not arr is Array or arr.size()>3:return false
			var unique:Dictionary={}
			for item in arr:
				if not _integer(item) or int(item)<0 or int(item)>2 or unique.has(int(item)):return false
				unique[int(item)]=true
		var book=school.get("book_state")
		var clean=school.get("clean_state")
		if not _integer(book) or int(book)<0 or int(book)>3:return false
		if not _integer(clean) or int(clean)<0 or int(clean)>2:return false
		if int(clean)==0 and not litter.is_empty():return false
		if int(clean)==2 and litter.size()!=3:return false
		if not school.get("gate_open") is bool:return false
		if school["gate_open"] and (answered.size()!=3 or int(book)!=3 or int(clean)!=2):return false
		if not _vector(school.get("position"),22):return false
		if float(school["position"][1])<0 or float(school["position"][1])>4:return false
	return true

func _read_file(source:String)->Dictionary:
	if not FileAccess.file_exists(source):return {}
	var f:=FileAccess.open(source,FileAccess.READ)
	if f==null:return {}
	if f.get_length()>128*1024:return {}
	var parser:=JSON.new()
	if parser.parse(f.get_as_text())!=OK:return {}
	if not validate(parser.data):return {}
	return parser.data

func read()->Dictionary:
	last_error=""
	recovered=false
	var data:=_read_file(path)
	if not data.is_empty():return data
	var backup:=_read_file(path+".bak")
	if not backup.is_empty():
		recovered=true
		return backup
	last_error="Belum ada save yang valid." if not FileAccess.file_exists(path) else "File save tidak valid atau rusak."
	return {}

func summary()->String:
	var saved:=read()
	if saved.is_empty():return "Belum ada data tersimpan."
	var done:=0
	var xp_estimate:=0
	for state in saved["side_states"]:
		if int(state)==3:done+=1;xp_estimate+=15
	var prefix:="Cadangan save" if recovered else "Save terakhir"
	if saved.has("school"):
		var sp:Dictionary=saved["school"]
		var count:int=sp["correct"].size()+(1 if int(sp["book_state"])==3 else 0)+(1 if int(sp["clean_state"])==2 else 0)
		return "%s: Kelas %d | Sekolah %d/5\n%s"%[prefix,int(saved["grade"]),count,str(saved.get("saved_at",""))]
	return "%s: Kelas %d | Skor %d | Utama %d/12 | Side %d/8 | XP %d\n%s"%[prefix,int(saved["grade"]),int(saved["score"]),saved["completed_main"].size(),done,xp_estimate,str(saved.get("saved_at",""))]

func write(data:Dictionary)->bool:
	last_error=""
	if not validate(data):
		last_error="Data progres tidak valid; save lama tidak diubah."
		return false
	var temporary:=path+".tmp"
	var previous:=path+".bak"
	var f:=FileAccess.open(temporary,FileAccess.WRITE)
	if f==null:
		last_error="Tidak dapat menulis file save."
		return false
	f.store_string(JSON.stringify(data,"\t"))
	f.flush()
	f.close()
	if _read_file(temporary).is_empty():
		last_error="Verifikasi file baru gagal; save lama aman."
		return false
	var absolute:=ProjectSettings.globalize_path(path)
	var tmp_absolute:=ProjectSettings.globalize_path(temporary)
	var backup_absolute:=ProjectSettings.globalize_path(previous)
	var had_old:=FileAccess.file_exists(path)
	# Hanya rotasi file yang valid. Jika file utama rusak, pertahankan backup yang valid.
	var rotated:=false
	if had_old:
		if not _read_file(path).is_empty():
			if FileAccess.file_exists(previous) and DirAccess.remove_absolute(backup_absolute)!=OK:
				last_error="Cadangan lama tidak dapat diganti."
				return false
			if DirAccess.rename_absolute(absolute,backup_absolute)!=OK:
				last_error="Safe rotation gagal; save lama aman."
				return false
			rotated=true
		else:
			if DirAccess.remove_absolute(absolute)!=OK:
				last_error="File rusak tidak dapat diganti."
				return false
	if DirAccess.rename_absolute(tmp_absolute,absolute)!=OK:
		if rotated:DirAccess.rename_absolute(backup_absolute,absolute)
		last_error="Penyimpanan gagal; gunakan cadangan sebelumnya."
		return false
	return true

extends RefCounted
const Difficulty=preload("res://scripts/difficulty.gd")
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
	if not _integer(data.get("grade")) or int(data["grade"]) not in Difficulty.IDS:return false
	# Save lama tidak mempunyai difficulty. Jika ada, pastikan cocok dengan ID bank.
	if data.has("difficulty") and (not data["difficulty"] is String or data["difficulty"]!=Difficulty.key(int(data["grade"]))):return false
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
	if not _vector(data.get("position"),173):return false
	if absf(float(data["position"][0]))>125 or float(data["position"][2])>125 or (float(data["position"][2])< -125 and absf(float(data["position"][0]))>24.5):return false
	if float(data["position"][1])<0 or float(data["position"][1])>18:return false
	for field in ["yaw","pitch","facing"]:
		var v:Variant=data.get(field)
		if not (v is int or v is float) or not is_finite(float(v)):return false
	if not data.get("waypoint") is Dictionary:return false
	var waypoint:Dictionary=data["waypoint"]
	if not waypoint.get("active") is bool:return false
	if waypoint["active"]:
		if not _vector(waypoint.get("position"),174):return false
		if not _integer(waypoint.get("side")) or int(waypoint["side"])<-1 or int(waypoint["side"])>7:return false
		if not waypoint.get("npc","") is String:return false
	if not data.get("finished_announced") is bool:return false
	if data.has("wardrobe"):
		var w:Variant=data["wardrobe"]
		if not w is Dictionary or w.get("attire") not in ["uniform_bag","uniform","casual"] or not w.get("school_bag_left") is bool or not w.get("change_pending") is bool:return false
	var day_number:=1
	if data.has("daily"):
		var d=data["daily"]
		if not d is Dictionary:return false
		if not _integer(d.get("day")) or int(d["day"])<1 or int(d["day"])>100000:return false
		day_number=int(d["day"])
		if d.has("commute") and not d["commute"] is bool:return false
		if d.get("commute",false) and data.has("school"):return false
		var minute:Variant=d.get("minute")
		if not (minute is float or minute is int) or not is_finite(float(minute)) or float(minute)<420.0 or float(minute)>1410.0:return false
		var location:Variant=d.get("location")
		if not location is String or location not in ["school","city","home"]:return false
		if (location=="school")!=data.has("school"):return false
		if location=="home":
			if not _vector(d.get("home_pos"),4.5):return false
			if absf(float(d["home_pos"][2]))>3.25 or float(d["home_pos"][1])<0 or float(d["home_pos"][1])>2.5:return false
	if data.has("canteen"):
		var wallet:Variant=data["canteen"]
		if not wallet is Dictionary or not _integer(wallet.get("day")) or int(wallet["day"])!=day_number:return false
		if not _integer(wallet.get("balance")) or int(wallet["balance"])<0 or int(wallet["balance"])>10000 or not wallet.get("purchases") is Dictionary:return false
		var prices:Dictionary={"roti":3000,"susu":4000,"air":2000,"pisang":2500}
		var spent:=0
		for item in wallet["purchases"]:
			var qty:Variant=wallet["purchases"][item]
			if not prices.has(item) or not _integer(qty) or int(qty)<1 or int(qty)>5:return false
			spent+=int(prices[item])*int(qty)
		if spent+int(wallet["balance"])!=10000:return false
		if wallet.has("lunchbox"):
			var box:Variant=wallet["lunchbox"]
			if not box is Dictionary or not box.get("eaten") is Dictionary:return false
			for field in ["hunger","thirst"]:
				var value:Variant=box.get(field)
				if not (value is int or value is float) or not is_finite(float(value)) or float(value)<0 or float(value)>100:return false
			for key in box["eaten"]:
				var amount:Variant=box["eaten"][key]
				if not _integer(amount) or int(amount)<1 or int(amount)>int(wallet["purchases"].get(key,0)):return false
			var held:Variant=box.get("held")
			if not held is String:return false
			if held!="" and int(wallet["purchases"].get(held,0))<=int(box["eaten"].get(held,0)):return false
	if data.has("city_round"):
		if not _integer(data["city_round"]) or int(data["city_round"])<1 or int(data["city_round"])>day_number:return false
	if data.has("city_history"):
		var history=data["city_history"]
		if not history is Array or history.size()>100000:return false
		for entry in history:
			if not entry is Dictionary or not _integer(entry.get("round")) or not _integer(entry.get("score")) or not entry.get("completed") is Array:return false
			if int(entry["round"])<1 or int(entry["round"])>day_number or int(entry["score"])<0 or int(entry["score"])>120:return false
			if entry["completed"].size()>12:return false
	if data.has("school"):
		var school=data["school"]
		if not school is Dictionary:return false
		if day_number==1:
			if seen.size()!=0 or int(data["score"])!=0:return false
			for state in data["side_states"]:
				if int(state)!=0:return false
		var answered=school.get("correct")
		var litter=school.get("litter")
		var scheduled:bool=school.has("schedule_version")
		if scheduled and (not _integer(school.get("schedule_version")) or int(school["schedule_version"])!=1):return false
		var legacy:bool=false
		if scheduled:
			if school.get("period") not in ["morning","recess","afternoon","dismissed"] or not school.get("legacy_completed") is bool:return false
			legacy=school["legacy_completed"]
		var limit:int=8 if scheduled and not legacy else 3
		for list_info in [[answered,limit],[litter,3]]:
			var arr:Variant=list_info[0]
			var maximum:int=list_info[1]
			if not arr is Array or arr.size()>maximum:return false
			var unique:Dictionary={}
			for item in arr:
				if not _integer(item) or int(item)<0 or int(item)>=maximum or unique.has(int(item)):return false
				unique[int(item)]=true
		var book=school.get("book_state")
		var clean=school.get("clean_state")
		if not _integer(book) or int(book)<0 or int(book)>3:return false
		if not _integer(clean) or int(clean)<0 or int(clean)>2:return false
		if int(clean)==0 and not litter.is_empty():return false
		if int(clean)==2 and litter.size()!=3:return false
		if not school.get("gate_open") is bool:return false
		if scheduled and not legacy:
			var phase:String=school["period"]
			if phase in ["recess","afternoon","dismissed"]:
				for i in range(4):
					if not answered.any(func(value):return int(value)==i):return false
			if phase in ["morning","recess"]:
				for value in answered:
					if int(value)>=4:return false
			if phase=="dismissed" and answered.size()!=8:return false
			if school["gate_open"] and (answered.size()!=8 or phase!="dismissed"):return false
		else:
			if (school["gate_open"] or legacy) and (answered.size()!=3 or int(book)!=3 or int(clean)!=2):return false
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
	if saved.has("daily"):
		var d:Dictionary=saved["daily"]
		var minute:=int(d["minute"])
		prefix+=" | Hari %d %02d:%02d"%[int(d["day"]),int(minute/60.0),minute%60]
	if saved.has("school"):
		var sp:Dictionary=saved["school"]
		var scheduled:bool=sp.get("schedule_version",0)==1 and not sp.get("legacy_completed",false)
		var count:int=sp["correct"].size() if scheduled else sp["correct"].size()+(1 if int(sp["book_state"])==3 else 0)+(1 if int(sp["clean_state"])==2 else 0)
		return "%s: Level %s | Sekolah %d/%d\n%s"%[prefix,Difficulty.label(int(saved["grade"])),count,8 if scheduled else 5,str(saved.get("saved_at",""))]
	return "%s: Level %s | Skor %d | Utama %d/12 | Side %d/8 | XP %d\n%s"%[prefix,Difficulty.label(int(saved["grade"])),int(saved["score"]),saved["completed_main"].size(),done,xp_estimate,str(saved.get("saved_at",""))]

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

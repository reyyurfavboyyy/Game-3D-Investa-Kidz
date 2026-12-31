extends RefCounted
## Catatan belajar di dalam save game yang sama. Save lama tetap kompatibel.
const SUBJECTS := ["Matematika", "IPA", "Pengetahuan Umum", "Keselamatan Jalan", "Festival Ilmu"]
const KINDS := ["science", "market", "crossing", "festival"]
var day := 1
var school_done := 0
var school_total := 8
var school_side_done := 0
var xp_start := 0
var subjects: Dictionary = {}
var activities: Dictionary = {}
var reports: Array = []
var certificate: Dictionary = {}
var free_play := false

func reset(new_day: int, baseline: int = 0) -> void:
	day = new_day
	school_done = 0
	school_total = 8
	school_side_done = 0
	xp_start = baseline
	subjects.clear()
	activities.clear()
	reports.clear()
	certificate.clear()
	free_play = false

func next_day(new_day: int, baseline: int) -> void:
	day = new_day
	school_done = 0
	school_total = 8
	school_side_done = 0
	xp_start = baseline
	subjects.clear()
	activities.clear()

func record_answer(subject: String, right: bool) -> void:
	if subject not in SUBJECTS: return
	var row: Dictionary = subjects.get(subject, {"attempts": 0, "mistakes": 0})
	row["attempts"] = mini(10000, int(row["attempts"]) + 1)
	if not right: row["mistakes"] = mini(int(row["attempts"]), int(row["mistakes"]) + 1)
	subjects[subject] = row

func _number(data: Dictionary, key: String, default: int = 0, maximum: int = 10000) -> int:
	var v: Variant = data.get(key, default)
	if not (v is int or v is float) or not is_finite(float(v)): return default
	return clampi(int(v), 0, maximum)

func record_activity(result: Dictionary) -> void:
	var kind: String = str(result.get("kind", ""))
	if kind not in KINDS or activities.has(kind): return
	var row: Dictionary = {
		"attempts": _number(result,"attempts",1),
		"mistakes": _number(result,"mistakes"),
		"score": _number(result,"score"),
		"max_score": _number(result,"max_score",1)
	}
	row["mistakes"] = mini(row["attempts"], row["mistakes"])
	row["score"] = mini(row["score"], row["max_score"])
	activities[kind] = row
	if kind == "festival":
		# Festival mencatat materi masing-masing, bukan sekadar satu nilai gabungan.
		var phases: Variant = result.get("activities",{})
		if phases is Dictionary:
			for phase in ["science","market","crossing"]:
				var part: Variant = phases.get(phase)
				if part is Dictionary:
					_add_attempts(["IPA", "Matematika", "Keselamatan Jalan"][KINDS.find(phase)],_number(part,"attempts"),_number(part,"mistakes"))
		certificate = {"day": day,"grade": _number(result,"grade",4,6),"score": row["score"],"max_score": row["max_score"]}
	else:
		_add_attempts(["IPA", "Matematika", "Keselamatan Jalan"][KINDS.find(kind)],row["attempts"],row["mistakes"])

func _add_attempts(subject: String, attempts: int, mistakes: int) -> void:
	var stat: Dictionary = subjects.get(subject, {"attempts":0,"mistakes":0})
	stat["attempts"] = mini(10000, int(stat["attempts"]) + attempts)
	stat["mistakes"] = mini(int(stat["attempts"]), int(stat["mistakes"]) + mistakes)
	subjects[subject] = stat

func report(grade: int, city_score: int, city_done: int, city_total: int, xp: int) -> Dictionary:
	return {"day":day,"free_play":free_play,"grade":grade,"school_done":school_done,"school_total":school_total,"school_side_done":school_side_done,"city_score":city_score,"city_done":city_done,"city_total":city_total,"xp":maxi(0,xp-xp_start),"subjects":subjects.duplicate(true),"activities":activities.duplicate(true),"certificate":certificate.duplicate(true)}

func archive(row: Dictionary) -> void:
	if not reports.is_empty() and int(reports[-1].get("day",0)) == day: reports[-1] = row.duplicate(true)
	else: reports.append(row.duplicate(true))
	# Rapor terbaru saja disimpan agar ukuran file tidak terus membesar.
	while reports.size() > 14: reports.pop_front()

# Gunakan satu rapor per hari. Save lama mungkin tidak memiliki keempat hari.
func can_finish() -> bool:
	return day >= 4 and not free_play and not certificate.is_empty()

func recent_days(current: Dictionary = {}) -> Array:
	var by_day := {}
	for row in reports:
		by_day[int(row["day"])] = row
	if not current.is_empty(): by_day[int(current["day"])] = current
	var days := by_day.keys()
	days.sort()
	var rows := []
	for n in days.slice(maxi(0,days.size()-4)):
		rows.append(by_day[n])
	return rows

func focus_subject(rows: Array) -> String:
	var best := ""
	var most := 0
	for subject in SUBJECTS:
		var count := 0
		for row in rows:
			count += int(row["subjects"].get(subject,{}).get("mistakes",0))
		if count > most:
			most = count
			best = subject
	return best

func finale_text(current: Dictionary, side_done: int, side_total: int, xp: int) -> String:
	var rows := recent_days(current)
	var school := 0
	var total := 0
	var helped := 0
	var score := 0
	var quests := 0
	var available := 0
	for row in rows:
		school += int(row["school_done"])
		total += int(row["school_total"])
		helped += int(row["school_side_done"])
		score += int(row["city_score"])
		quests += int(row["city_done"])
		available += int(row["city_total"])
	var subject := focus_subject(rows)
	var next := "Pilih sendiri tantangan berikutnya" if subject.is_empty() else "Saran latihan: "+subject
	return "\n\n".join([
		"FESTIVAL ILMU\nKamu meraih Sertifikat Festival pada Hari %d!" % int(certificate["day"]),
		"PENCAPAIAN • %d HARI TERCATAT\nSekolah %d/%d • Membantu teman %d kali\nNilai kota %d • Utama %d/%d • Side %d/%d • %d XP" % [rows.size(),school,total,helped,score,quests,available,side_done,side_total,xp],
		"MODE BEBAS • HARI %d\n%s\nBesok kamu bebas menjelajah dan melanjutkan misi sampingan." % [day+1,next]
	])

func report_text(row: Dictionary) -> String:
	# Format presentasi saja; nilai, arsip, dan syarat sertifikat tetap dari row.
	var school_line := "Sekolah: %d/%d" % [int(row.get("school_done",0)),int(row.get("school_total",5))]
	# Rapor format lama (lima tugas) tidak memiliki bantuan teman terpisah.
	if int(row.get("school_total",5)) == 8: school_line += " • Bantuan teman: %d/2" % int(row.get("school_side_done",0))
	if row.get("free_play",false): school_line = "Mode bebas • Jelajah kota"
	var summary: Array[String] = [
		"RINGKASAN",
		school_line,
		"Nilai kota hari ini: %d/%d • Utama: %d/%d" % [int(row.get("city_score",0)),int(row.get("city_total",12))*10,int(row.get("city_done",0)),int(row.get("city_total",12))],
		"XP hari ini: +%d" % int(row.get("xp",0))
	]
	var activities_text: Array[String] = ["KEGIATAN"]
	var acts: Dictionary = row.get("activities",{})
	var names := ["Praktik IPA","Belanja pasar","Keselamatan jalan","Festival Ilmu"]
	for kind in KINDS:
		if acts.has(kind):
			var activity: Dictionary = acts[kind]
			activities_text.append("%s: Selesai • %d koreksi" % [names[KINDS.find(kind)],int(activity.get("mistakes",0))])
	# Aktivitas yang dibatalkan belum tercatat sebagai hasil selesai.
	if activities_text.size() == 1: activities_text.append("Belum ada kegiatan selesai")
	var notes: Array[String] = ["CATATAN"]
	var stats: Dictionary = row.get("subjects",{})
	var revise: Array[String] = []
	for subject in SUBJECTS:
		if stats.has(subject) and int(stats[subject].get("mistakes",0)) > 0: revise.append(subject)
	if stats.is_empty(): notes.append("Belum ada catatan latihan")
	elif revise.is_empty(): notes.append("Tidak ada koreksi tercatat")
	else: notes.append("Ulangi besok: " + ", ".join(revise))
	var cert: Dictionary = row.get("certificate",{})
	if not cert.is_empty(): notes.append("Sertifikat Festival • Hari %s" % str(int(cert["day"])) if cert.has("day") else "Sertifikat Festival")
	return "\n\n".join(["\n".join(summary),"\n".join(activities_text),"\n".join(notes)])

func snapshot() -> Dictionary:
	return {"day":day,"free_play":free_play,"school_done":school_done,"school_total":school_total,"school_side_done":school_side_done,"xp_start":xp_start,"subjects":subjects.duplicate(true),"activities":activities.duplicate(true),"reports":reports.duplicate(true),"certificate":certificate.duplicate(true)}

func _valid_metrics(value: Variant, keys: Array) -> Dictionary:
	var clean: Dictionary = {}
	if not value is Dictionary: return clean
	for key in keys:
		var item: Variant = value.get(key)
		if not item is Dictionary: continue
		var attempts := _number(item,"attempts")
		var max_score := _number(item,"max_score")
		clean[key] = {"attempts":attempts,"mistakes":mini(attempts,_number(item,"mistakes")),"score":mini(max_score,_number(item,"score")),"max_score":max_score}
	return clean

func _valid_certificate(value: Variant, current_day: int) -> Dictionary:
	if not value is Dictionary or value.is_empty(): return {}
	var cert_day := _number(value,"day",0,100000)
	var cert_grade := _number(value,"grade",0,6)
	if cert_day < 4 or cert_day > current_day or cert_grade not in [4,5,6]: return {}
	var max_score := _number(value,"max_score")
	return {"day":cert_day,"grade":cert_grade,"score":mini(max_score,_number(value,"score")),"max_score":max_score}

func restore(value: Variant, current_day: int, baseline: int, school_tasks: int, default_total:int=5) -> void:
	reset(current_day,baseline)
	school_done = school_tasks
	school_total = default_total
	if not value is Dictionary or _number(value,"day",0,100000) != current_day: return
	xp_start = mini(baseline,_number(value,"xp_start",baseline))
	school_total = _number(value,"school_total",default_total,8)
	if school_total not in [5,8]:school_total=default_total
	school_done = _number(value,"school_done",school_tasks,school_total)
	school_side_done = _number(value,"school_side_done",0,2)
	subjects = _valid_metrics(value.get("subjects"),SUBJECTS)
	activities = _valid_metrics(value.get("activities"),KINDS)
	certificate = _valid_certificate(value.get("certificate"),current_day)
	free_play = current_day > 4 and not certificate.is_empty() and value.get("free_play",false) is bool and value.get("free_play",false)
	var old: Variant = value.get("reports")
	if old is Array:
		for row in old.slice(maxi(0,old.size()-14)):
			if not row is Dictionary: continue
			var n := _number(row,"day",0,100000)
			if n < 1 or n >= current_day: continue
			reports.append({"day":n,"free_play":row.get("free_play",false) is bool and row.get("free_play",false),"grade":_number(row,"grade",4,6),"school_done":_number(row,"school_done",0,8),"school_total":_number(row,"school_total",5,8),"school_side_done":_number(row,"school_side_done",0,2),"city_score":_number(row,"city_score",0,120),"city_done":_number(row,"city_done",0,12),"city_total":_number(row,"city_total",12,12),"xp":_number(row,"xp",0,120),"subjects":_valid_metrics(row.get("subjects"),SUBJECTS),"activities":_valid_metrics(row.get("activities"),KINDS),"certificate":_valid_certificate(row.get("certificate"),n)})

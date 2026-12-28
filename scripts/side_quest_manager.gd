extends Node
## Side quest terpisah dari nilai akademik; status: 0 tersedia, 1 aktif, 2 lapor, 3 selesai.
signal changed(id:int)
const AVAILABLE:=0
const ACTIVE:=1
const READY:=2
const COMPLETED:=3
var definitions:Array=[]
var states:Array[int]=[]
var givers:Array[Node]=[]
var recipients:Array[Node]=[]
var selected:int=-1
var xp:int=0
var completed:int=0
var suspended:=false
var suspend_reason:="Misi kota ditutup pukul 21.00. Progres tersimpan; lanjutkan besok."

func configure(npcs:Array[Node],main_npcs:Array[Node],data:Array) -> void:
	givers=npcs
	recipients=main_npcs
	definitions=data
	states.clear()
	states.resize(definitions.size())
	states.fill(AVAILABLE)
	for i in range(givers.size()):
		givers[i].side_index=i
		givers[i].configure_profile(definitions[i])
		givers[i].set_side_state(AVAILABLE)

func state(id:int) -> int:
	return states[id] if id>=0 and id<states.size() else -1

func title(id:int) -> String:
	return str(definitions[id]["title"])

func status_text(id:int) -> String:
	match state(id):
		AVAILABLE:return "Tersedia"
		ACTIVE:return "Aktif"
		READY:return "Siap dilaporkan"
		COMPLETED:return "Selesai"
	return ""

func option(id:int) -> String:
	if suspended:return ""
	match state(id):
		AVAILABLE:return "Terima misi: "+title(id)
		ACTIVE:return ""
		READY:return "Laporkan misi (+%d XP)"%int(definitions[id]["reward"])
		COMPLETED:return ""
	return ""

func _set_state(id:int,to:int) -> void:
	states[id]=to
	givers[id].set_side_state(to)
	changed.emit(id)

func interact(id:int) -> String:
	if suspended:return suspend_reason
	if id<0 or id>=states.size():return ""
	var q:Dictionary=definitions[id]
	match state(id):
		AVAILABLE:
			selected=id
			_set_state(id,ACTIVE)
			return "Misi diterima: "+title(id)+"\n"+str(q["task"])+"\nHadiah: %d XP."%int(q["reward"])
		ACTIVE:
			selected=id
			changed.emit(id)
			return "Misi masih berlangsung. "+str(q["task"])
		READY:
			xp+=int(q["reward"])
			completed+=1
			_set_state(id,COMPLETED)
			return str(q["return_text"])+"\nMisi selesai! +%d XP."%int(q["reward"])
		COMPLETED:
			return "Misi "+title(id)+" sudah selesai. Terima kasih telah membantu!"
	return ""

func on_npc_talk(npc:Node) -> String:
	if suspended:return ""
	var notices:Array[String]=[]
	for i in range(states.size()):
		var q:Dictionary=definitions[i]
		if states[i]==ACTIVE and q["kind"]=="talk" and int(q["target_quest"])==npc.quest_index:
			_set_state(i,READY)
			notices.append("Pesan untuk "+title(i)+" sudah kuterima! Kembali ke "+givers[i].citizen_name+" untuk melapor.")
	return "\n".join(notices)

func check_visit(pos:Vector3) -> void:
	if suspended:return
	for i in range(states.size()):
		var q:Dictionary=definitions[i]
		if states[i]!=ACTIVE or q["kind"]!="visit":continue
		var p:Array=q["target"]
		if absf(pos.y)<1.6 and Vector2(pos.x-float(p[0]),pos.z-float(p[1])).length()<3.5:
			_set_state(i,READY)

func objective(id:int) -> Dictionary:
	if state(id)==READY:
		return {"id":id,"position":givers[id].global_position,"label":"Lapor ke "+givers[id].citizen_name,"ready":true}
	if state(id)!=ACTIVE:return {}
	var q:Dictionary=definitions[id]
	var pos:Vector3
	if q["kind"]=="talk":pos=recipients[int(q["target_quest"])].global_position
	else:
		var target:Array=q["target"]
		pos=Vector3(float(target[0]),0,float(target[1]))
	return {"id":id,"position":pos,"label":str(q["target_label"]),"ready":false}

func active_objectives() -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for i in range(states.size()):
		var obj:=objective(i)
		if not obj.is_empty():result.append(obj)
	return result

func journal_text() -> String:
	var lines:Array[String]=[]
	if suspended:lines.append(suspend_reason+"\n")
	for i in range(states.size()):
		var line:="%s  |  %s"%[title(i),status_text(i)]
		if state(i)==ACTIVE or state(i)==READY:
			line+=" → "+str(objective(i)["label"])
		lines.append(line)
	return "\n".join(lines)

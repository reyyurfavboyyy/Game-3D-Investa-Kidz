extends Node
## Setiap NPC quest memiliki satu soal tetap per kelas. Membatalkan percakapan tidak menghabiskan soal.
var bank:Dictionary={}
var grade:int=0
var score:int=0
var collected:int=0
var total_quests:int=12
var current_question:Dictionary={}
var completed_quests:Array[int]=[]
var active_index:int=-1
var answered:=false

func _ready() -> void:
	var f:=FileAccess.open("res://data/questions.json",FileAccess.READ)
	if f:
		var parsed:Variant=JSON.parse_string(f.get_as_text())
		if parsed is Dictionary: bank=parsed
	if bank.is_empty():push_error("Bank soal tidak ditemukan atau tidak valid.")

func start_game(selected_grade:int,total:int) -> bool:
	var questions:Variant=bank.get(str(selected_grade),[])
	if not questions is Array or questions.size()<total:return false
	var ids:Array[String]=[]
	for q in questions:
		if not q is Dictionary:return false
		var opts:Variant=q.get("options",[])
		var i:int=int(q.get("answer",-1))
		var id:String=str(q.get("id",""))
		if id.is_empty() or ids.has(id) or not opts is Array or opts.size()!=4 or i<0 or i>=4 or not q.has("question"):return false
		ids.append(id)
	grade=selected_grade
	total_quests=total
	score=0
	collected=0
	completed_quests.clear()
	current_question.clear()
	active_index=-1
	answered=false
	return true

func question_for_quest(index:int) -> Dictionary:
	if index<0 or index>=total_quests or completed_quests.has(index):return {}
	var pool:Array=bank.get(str(grade),[])
	if index>=pool.size():return {}
	current_question=pool[index].duplicate(true)
	active_index=index
	answered=false
	return current_question

func submit_answer(index:int) -> Dictionary:
	if answered or current_question.is_empty() or active_index<0 or completed_quests.has(active_index) or index<0 or index>3:return {}
	answered=true
	completed_quests.append(active_index)
	var correct_index:int=int(current_question["answer"])
	var correct:=index==correct_index
	if correct:score+=10
	collected+=1
	return {"correct":correct,"correct_index":correct_index,"explanation":str(current_question.get("explanation",""))}

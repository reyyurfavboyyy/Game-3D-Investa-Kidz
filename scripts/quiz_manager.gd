extends Node
## Quest kota: kuis tetap per hari dan dua praktik. Membatalkan dialog tidak menghabiskan tantangan.
const MATH_SLOTS:=[0,3,4,7,10]
var bank:Dictionary={}
var grade:int=0
var round_number:=1
var daily_bank:Dictionary={}
var free_bank:Dictionary={}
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
	var f2:=FileAccess.open("res://data/daily_city_questions.json",FileAccess.READ)
	if f2:
		var parsed2=JSON.parse_string(f2.get_as_text())
		if parsed2 is Dictionary:daily_bank=parsed2
	var extra:=FileAccess.open("res://data/free_city_questions.json",FileAccess.READ)
	if extra:
		var content:Variant=JSON.parse_string(extra.get_as_text())
		if content is Dictionary:free_bank=content
	if bank.is_empty():push_error("Bank soal tidak ditemukan atau tidak valid.")

func _shuffle_math_order(order:Array[int],rng:RandomNumberGenerator) -> void:
	# Fisher-Yates lokal agar pool tidak bergantung pada pengacakan global antarmuka.
	for j in range(order.size()-1,0,-1):
		var other:=rng.randi_range(0,j)
		var item:=order[j]
		order[j]=order[other]
		order[other]=item

func round_pool(selected_grade:int,selected_round:int) -> Array:
	# Hari 5–6 memakai dua paket baru, lalu keempat paket dasar bergilir lagi.
	var module:=posmod(selected_round-1,6)+1
	var extra_index:=module-5
	if module>4:module-=4
	var original:Array=bank.get(str(selected_grade),[]) if module==1 else daily_bank.get(str(module),{}).get(str(selected_grade),[])
	if selected_round<=4:return original
	var pool:Array=original.duplicate(true)
	var packs:Array=free_bank.get(str(selected_grade),[])
	if extra_index>=0 and extra_index<packs.size():
		var pack:Dictionary=packs[extra_index]
		for key in pack:
			var index:=int(key)
			if index in [1,2,5,6,8,11] and index<pool.size():pool[index]=pack[key].duplicate(true)
	# Untuk setiap kelas dan blok empat ronde, setiap slot menerima seluruh
	# peringkat angka benar tepat sekali. Permutasi baru per blok tetap acak
	# dan stabil saat pool dipanggil ulang untuk hari yang sama.
	var block:=floori(float(selected_round-5)/4.0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=("math_rank:%d:%d"%[selected_grade,block]).hash()
	var rank_order:Array[int]=[0,1,2,3]
	var day_order:Array[int]=[0,1,2,3]
	_shuffle_math_order(rank_order,rng)
	_shuffle_math_order(day_order,rng)
	var day_shift:int=day_order[posmod(selected_round-5,4)]
	# Empat kuis biasa meliputi semua peringkat setiap ronde; slot praktik
	# pasar mempunyai satu peringkat tambahan yang juga seimbang antar ronde.
	var extra_slot:=rng.randi_range(0,3)
	# Rotasi IPA dan pengetahuan umum, dengan angka matematika yang terus berganti.
	for slot in range(MATH_SLOTS.size()):
		var i:int=MATH_SLOTS[slot]
		if i>=pool.size():continue
		var a:int=7+selected_round+int(i)*2
		var b:=3+posmod(selected_round+i,9)
		var value:int=a*b
		var question:="Ada %d paket berisi %d buku. Berapa buku semuanya?"%[a,b]
		var explanation:="%d × %d = %d."%[a,b,value]
		if selected_grade==5:
			question="Luas taman persegi panjang %d m × %d m adalah berapa m²?"%[a,b]
		elif selected_grade==6:
			question="Jarak %d km ditempuh dalam %d jam. Berapa kecepatan rata-rata (km/jam)?"%[a*b,b]
			value=a
			explanation="%d ÷ %d = %d."%[a*b,b,a]
		# Rank menghitung jumlah distraktor di bawah nilai jawaban benar.
		var rank_offset:=slot if slot<4 else extra_slot
		var rank:int=rank_order[posmod(day_shift+rank_offset,4)]
		var options:Array[String]=[]
		for offset in range(1,rank+1):options.append(str(value-offset*2))
		for offset in range(1,4-rank):options.append(str(value+offset*2))
		var answer:=posmod(selected_round+i,4)
		options.insert(answer,str(value))
		pool[i]={"id":"city_%d_%d_math_%d"%[selected_round,selected_grade,i],"category":"Matematika","question":question,"options":options,"answer":answer,"explanation":explanation}
	return pool

func start_game(selected_grade:int,total:int,selected_round:int=1) -> bool:
	var questions:Variant=round_pool(selected_grade,selected_round)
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
	round_number=selected_round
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
	var pool:Array=round_pool(grade,round_number)
	if index>=pool.size():return {}
	current_question=pool[index].duplicate(true)
	# Acak indeks, bukan isi bank. Kunci mengikuti pilihan asli yang dipindah.
	var order:Array[int]=[0,1,2,3]
	order.shuffle()
	var options:Array=[]
	var correct_index:int=int(current_question["answer"])
	for i in order:options.append(current_question["options"][i])
	current_question["options"]=options
	current_question["answer"]=order.find(correct_index)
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

func complete_practice(index:int) -> bool:
	# Praktik dinilai setelah semua langkah benar; tidak mengirim jawaban soal yang tidak dikerjakan.
	if index not in [9,10] or index>=total_quests or completed_quests.has(index):return false
	active_index=index
	answered=true
	current_question.clear()
	completed_quests.append(index)
	collected+=1
	score+=10
	return true

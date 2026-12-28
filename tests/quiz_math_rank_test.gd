extends SceneTree
## Jawaban angka tidak boleh punya peringkat tetap setelah ronde keempat.
const QuizManager=preload("res://scripts/quiz_manager.gd")
var failures:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,msg:String) -> void:
	if ok:print("PASS: ",msg)
	else:
		failures+=1
		push_error("FAIL: "+msg)

func _run() -> void:
	var quiz:=QuizManager.new()
	root.add_child(quiz)
	var bank:Dictionary=quiz.bank.duplicate(true)
	var daily_bank:Dictionary=quiz.daily_bank.duplicate(true)
	var valid:=true
	var stable:=true
	var total:=0
	var rounds:Array=range(5,65)
	rounds.append(100000) # Batas hari yang diterima SaveManager.
	for grade in [4,5,6]:
		var ranks:Array[int]=[0,0,0,0]
		var ranks_per_quest:Dictionary={}
		for index in [0,3,4,7,10]:ranks_per_quest[index]=[0,0,0,0]
		for round_number in rounds:
			var pool:Array=quiz.round_pool(grade,round_number)
			if pool.size()!=12:
				valid=false
				continue
			stable=stable and pool==quiz.round_pool(grade,round_number)
			for index in [0,3,4,7,10]:
				var q:Dictionary=pool[index]
				var a:int=7+round_number+index*2
				var b:int=3+posmod(round_number+index,9)
				var expected:int=a if grade==6 else a*b
				var options:Array=q["options"]
				var answer:int=q["answer"]
				if options.size()!=4 or answer not in [0,1,2,3]:
					valid=false
					continue
				var seen:Dictionary={}
				var rank:=0
				for option in options:
					var txt:=str(option)
					var number:=int(txt)
					valid=valid and txt.is_valid_int() and number>0 and not seen.has(number)
					seen[number]=true
					if number<expected:rank+=1
				valid=valid and int(options[answer])==expected and q["category"]=="Matematika"
				if rank in [0,1,2,3]:
					ranks[rank]+=1
					ranks_per_quest[index][rank]+=1
				else:valid=false
				total+=1
		check(ranks.all(func(n):return n>0),"kelas "+str(grade)+" semua peringkat benar muncul: "+str(ranks))
		check(ranks_per_quest.values().all(func(counts):return counts.all(func(n):return n>0)),"setiap slot matematika kelas "+str(grade)+" memiliki empat peringkat")
	check(valid and total==915,"915 soal: angka positif, unik dan jawaban tepat")
	check(stable and quiz.bank==bank and quiz.daily_bank==daily_bank,"pool stabil per hari dan bank asli tidak berubah")
	print("HASIL PERINGKAT MATEMATIKA: ",failures," kegagalan")
	quiz.queue_free()
	quit(failures)

extends SceneTree
## Jawaban angka tidak boleh punya peringkat tetap setelah ronde keempat.
const QuizManager=preload("res://scripts/quiz_manager.gd")
const MATH_SLOTS:=[0,3,4,7,10]
const RANK_TOLERANCE:=0.02 # Proporsi 25% +/- 2 poin persentase (23%–27%).
var failures:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,msg:String) -> void:
	if ok:print("PASS: ",msg)
	else:
		failures+=1
		push_error("FAIL: "+msg)

func _within_tolerance(counts:Array) -> bool:
	var total:=0
	for n in counts:total+=int(n)
	if counts.size()!=4 or total<=0:return false
	for n in counts:
		if absf(float(n)/float(total)-0.25)>RANK_TOLERANCE:return false
	return true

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
		var block_counts:Dictionary={}
		var blocks_balanced:=true
		var daily_balanced:=true
		for index in MATH_SLOTS:
			ranks_per_quest[index]=[0,0,0,0]
			block_counts[index]=[0,0,0,0]
		for round_number in rounds:
			var pool:Array=quiz.round_pool(grade,round_number)
			if pool.size()!=12:
				valid=false
				continue
			stable=stable and pool==quiz.round_pool(grade,round_number)
			var ordinary_ranks:Array[int]=[0,0,0,0]
			for index in MATH_SLOTS:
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
					if round_number<65:block_counts[index][rank]+=1
					# Slot 10 digantikan praktik pasar; empat kuis matematika biasa
					# harus mencakup setiap peringkat tepat sekali pada satu ronde.
					if index!=10:ordinary_ranks[rank]+=1
				else:valid=false
				total+=1
			daily_balanced=daily_balanced and ordinary_ranks.all(func(n):return n==1)
			if round_number<65 and posmod(round_number-5,4)==3:
				for index in MATH_SLOTS:
					blocks_balanced=blocks_balanced and block_counts[index].all(func(n):return n==1)
					block_counts[index]=[0,0,0,0]
		check(_within_tolerance(ranks),"kelas "+str(grade)+" proporsi peringkat 23%–27%: "+str(ranks))
		check(ranks_per_quest.values().all(func(counts):return _within_tolerance(counts)),"setiap slot kelas "+str(grade)+" dalam toleransi 23%–27%")
		check(blocks_balanced,"setiap blok empat ronde kelas "+str(grade)+" tepat 25% per slot")
		check(daily_balanced,"empat kuis matematika biasa setiap ronde kelas "+str(grade)+" memakai empat peringkat berbeda")
	check(valid and total==915,"915 soal: angka positif, unik dan jawaban tepat")
	check(stable and quiz.bank==bank and quiz.daily_bank==daily_bank,"pool stabil per hari dan bank asli tidak berubah")
	print("HASIL PERINGKAT MATEMATIKA: ",failures," kegagalan")
	quiz.queue_free()
	quit(failures)

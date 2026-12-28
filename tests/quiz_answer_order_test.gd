extends SceneTree
## Antarmuka menerima salinan pilihan acak, bukan mengubah bank atau kunci asli.
const QuizManager=preload("res://scripts/quiz_manager.gd")
var failures:=0

func _initialize() -> void:call_deferred("_run")

func check(ok:bool,msg:String) -> void:
	if ok:print("PASS: ",msg)
	else:
		failures+=1
		push_error("FAIL: "+msg)

func _run() -> void:
	seed(20261228)
	var quiz:=QuizManager.new()
	root.add_child(quiz)
	var bank:Dictionary=quiz.bank.duplicate(true)
	var daily_bank:Dictionary=quiz.daily_bank.duplicate(true)
	var unchanged:=true
	var grading:=true
	var positions:Array[int]=[0,0,0,0]
	var varied:=0
	var total_questions:=0
	for grade in [4,5,6]:
		for round_number in range(1,6):
			var started:bool=quiz.start_game(grade,12,round_number)
			if not started:
				grading=false
				continue
			var pool:Array=quiz.round_pool(grade,round_number).duplicate(true)
			for index in range(12):
				var original:Dictionary=pool[index]
				var expected:Variant=original["options"][int(original["answer"])]
				var original_options:Array=original["options"].duplicate()
				original_options.sort()
				var shown:Dictionary={}
				var found:Dictionary={}
				for trial in range(48):
					shown=quiz.question_for_quest(index)
					if shown.is_empty():
						unchanged=false
						continue
					var answer:int=int(shown["answer"])
					var sorted_options:Array=shown["options"].duplicate()
					sorted_options.sort()
					unchanged=unchanged and sorted_options==original_options and shown["question"]==original["question"] and shown["id"]==original["id"] and shown["category"]==original["category"] and shown["explanation"]==original["explanation"]
					if answer not in [0,1,2,3]:
						unchanged=false
						continue
					unchanged=unchanged and shown["options"][answer]==expected
					found[answer]=true
					if round_number==1:positions[answer]+=1
				total_questions+=1
				if found.size()==4:varied+=1
				if shown.is_empty():
					grading=false
					continue
				var correct_index:int=shown["answer"]
				var want_correct:bool=index%2==0
				var chosen:int=correct_index if want_correct else (correct_index+1)%4
				var result:Dictionary=quiz.submit_answer(chosen)
				grading=grading and not result.is_empty() and result.get("correct")==want_correct and result.get("correct_index")==correct_index and result.get("explanation")==original["explanation"] and quiz.submit_answer(chosen).is_empty()
			grading=grading and quiz.collected==12 and quiz.score==60 and quiz.completed_quests.size()==12
			unchanged=unchanged and quiz.round_pool(grade,round_number)==pool
	check(varied==total_questions and total_questions==180,"keempat posisi muncul pada "+str(varied)+"/"+str(total_questions)+" soal")
	check(positions.all(func(n):return n>0) and absf(float(positions[1]+positions[2])/maxf(1.0,float(positions.reduce(func(a,b):return a+b,0)))-.5)<.08,"bank awal sesudah acak A/B/C/D: "+str(positions))
	check(unchanged and quiz.bank==bank and quiz.daily_bank==daily_bank,"pilihan, ID, teks, penjelasan, jawaban dan bank asli tetap benar")
	check(grading,"jawaban benar/salah, indeks umpan balik, skor dan pencegahan jawaban ganda benar")
	print("HASIL URUTAN JAWABAN: ",failures," kegagalan")
	quiz.queue_free()
	quit(failures)

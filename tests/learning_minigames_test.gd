extends SceneTree
const Activity = preload("res://scripts/learning_minigames.gd")
var panel: CanvasLayer
var result: Dictionary = {}
var cancellations := 0
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(ok: bool, info: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(info)

func _run() -> void:
	print("ISOLATED ",OS.get_user_data_dir())
	panel = Activity.new()
	root.add_child(panel)
	panel.completed.connect(func(r: Dictionary):result=r)
	panel.cancelled.connect(func(_k: String):cancellations+=1)
	for grade: int in [4,5,6]:
		var science_topics: Dictionary = {}
		var cart_lists: Dictionary = {}
		for day: int in [1,2,3,4]:
			expect(panel.open_activity("science",grade,day),"open science")
			expect(paused and panel.active,"paused")
			science_topics[panel.science_data[0]]=true
			var answer: int = panel.science_order[0][1]
			panel._science_answer(1-answer)
			expect(panel.task_index==0 and panel.mistakes==1,"retry science")
			while panel.task_index<panel.total_steps:
				panel._science_answer(int(panel.science_order[panel.task_index][1]))
			panel.footer_action.pressed.emit()
			expect(result.kind=="science" and result.attempts==5 and result.mistakes==1 and result.accuracy==80 and not paused,"science finish")
			result.clear()
			expect(panel.open_activity("market",grade,day),"open market")
			cart_lists[str(panel.required_cart)]=true
			panel._check_cart()
			expect(panel.mistakes==1 and panel.market_stage==0,"retry cart")
			for item in panel.required_cart:
				for i in range(int(panel.required_cart[item])):
					panel._change_cart(item,1)
			panel._check_cart()
			expect(panel.market_stage==1,"cart complete")
			var independent_total := 0
			for item in panel.required_cart:
				independent_total+=int(panel.required_cart[item])*int(panel.item_prices[item])
			expect(panel.market_total==independent_total and panel.budget>independent_total,"total / budget")
			panel.number_input.text=str(independent_total+1)
			panel._market_submit()
			expect(panel.market_stage==1 and panel.mistakes==2,"retry total")
			panel.number_input.text=str(independent_total)
			panel._market_submit()
			expect(panel.market_stage==2,"total correct")
			panel.number_input.text=str(panel.budget-independent_total)
			panel._market_submit()
			expect(panel.market_stage==3,"change correct")
			panel.footer_action.pressed.emit()
			expect(result.kind=="market" and result.attempts==5 and result.mistakes==2 and result.accuracy==60 and not paused,"market result")
			result.clear()
		expect(science_topics.size()==4,"four science topics per grade")
		expect(cart_lists.size()==4,"four shopping lists per grade")
	for grade: int in [4,5,6]:
		for day: int in [1,2,3,4]:
			expect(panel.open_activity("crossing",grade,day),"open cross")
			for stage in range(4):
				var expected:int=posmod([1,0,2,0][stage]-posmod(day+grade+stage,3),3)
				if stage==1:
					panel._cross_answer((expected+1)%3,expected,"test")
					expect(panel.cross_stage==1 and panel.mistakes==1,"unsafe not accepted")
				panel._cross_answer(expected,expected,"correct")
			while not panel.footer_action.visible:
				await process_frame
			expect(panel.cross_stage==4 and panel.correct==4,"cross animation completed")
			panel.footer_action.pressed.emit()
			expect(result.kind=="crossing" and result.accuracy==80 and not paused,"cross result")
			result.clear()
	expect(panel.open_activity("festival",6,4),"festival")
	expect(panel.kind=="festival" and panel.phase_day==5 and panel.phase_kind=="science","festival different day")
	while panel.task_index<panel.total_steps:
		panel._science_answer(int(panel.science_order[panel.task_index][1]))
	panel.footer_action.pressed.emit()
	expect(panel.phase_kind=="market" and paused,"festival to market")
	for id in panel.required_cart:
		for i in range(panel.required_cart[id]):
			panel._change_cart(id,1)
	panel._check_cart()
	panel.number_input.text=str(panel.market_total)
	panel._market_submit()
	panel.number_input.text=str(panel.budget-panel.market_total)
	panel._market_submit()
	panel.footer_action.pressed.emit()
	expect(panel.phase_kind=="crossing" and paused,"festival to crossing")
	for stage in range(4):
		var expected:int=posmod([1,0,2,0][stage]-posmod(panel.phase_day+panel.grade+stage,3),3)
		panel._cross_answer(expected,expected,"correct")
	while not panel.footer_action.visible:
		await process_frame
	panel.footer_action.pressed.emit()
	expect(result.kind=="festival" and result.activities.size()==3 and result.attempts==11 and result.mistakes==0 and not paused,"festival final")
	result.clear()
	paused=true
	expect(panel.open_activity("science",4,4),"open while paused")
	expect(not panel.open_activity("market",4,4),"prevent double open")
	panel.close_activity()
	expect(paused and cancellations==1 and result.is_empty(),"cancellation restore previous pause")
	paused=false
	print("LEARNING_MINIGAMES ",checks-failures,"/",checks," PASS")
	quit(0 if failures==0 else 1)

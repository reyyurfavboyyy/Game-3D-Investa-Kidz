extends RefCounted
## Jalankan kontrol minigame sebagaimana pemain; setiap tahap tetap memakai validasi produksi.
static func solve(activity:Node,tree:SceneTree) -> void:
	var guard:=0
	while activity.active and guard<3:
		guard+=1
		match activity.phase_kind:
			"science":
				while activity.task_index<activity.total_steps:
					var answer:int=int(activity.science_order[activity.task_index][1])
					activity._science_answer(answer)
			"market":
				for id in activity.required_cart:
					while activity.cart[id]<activity.required_cart[id]:
						activity._change_cart(id,1)
				activity._check_cart()
				activity.number_input.text=str(activity.market_total)
				activity._market_submit()
				activity.number_input.text=str(activity.budget-activity.market_total)
				activity._market_submit()
			"crossing":
				while activity.cross_stage<activity.total_steps:
					var i:int=activity.cross_stage
					var index:int=posmod([1,0,2,0][i]-posmod(activity.phase_day+activity.grade+i,3),3)
					activity._cross_answer(index,index,"Tepat!")
					if activity.cross_animation:await tree.create_timer(1.25,true).timeout
		if activity.footer_action.visible:activity.footer_action.pressed.emit()

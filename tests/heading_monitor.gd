extends RefCounted
var scene_tree:SceneTree
var previous:Dictionary={}
var samples:=0
var wrong:=0
var worst:=1.0
var examples:=0
func start(tree:SceneTree):
	scene_tree=tree
	tree.physics_frame.connect(sample)
func sample():
	var m=scene_tree.current_scene
	if not is_instance_valid(m):return
	var actors:Dictionary={}
	for npc in scene_tree.get_nodes_in_group("npc_citizens"):
		if npc.visible and is_instance_valid(npc.visual):actors[npc]=npc.visual
	if is_instance_valid(m.school):
		var school=m.school
		for a in school.classroom.actors:
			if a["node"].visible:actors[a["node"]]=a["visual"]
		for a in school.dismissal.actors:
			if a["node"].visible:actors[a["node"]]=a["visual"]
	for node in actors:
		var visual:Node3D=actors[node]
		var pos:Vector3=node.global_position
		if previous.has(node):
			var motion:Vector3=pos-previous[node]
			motion.y=0
			if motion.length()>.003 and motion.length()<.30:
				var facing:Vector3=-visual.global_basis.z
				facing.y=0
				var dot:=motion.normalized().dot(facing.normalized())
				samples+=1
				worst=minf(worst,dot)
				if dot<.965:
					wrong+=1
					if examples<10:
						print("HEADING MISMATCH ",node.name," dot=",dot," motion=",motion)
						examples+=1
		previous[node]=pos
func finish()->bool:
	scene_tree.physics_frame.disconnect(sample)
	print("HEADING samples=",samples," misaligned=",wrong," worst=",worst)
	return samples>200 and wrong==0

extends Node3D
## Lapisan luar kota hanya dekorasi. Batas fisika, jalan, NPC dan data peta lama tetap.
const EDGE:=125.5
const EXIT_Z:=0.0
const EXIT_ROAD:=Rect2(121.4,-4,172.6,8)
const LAND:=Color("#668f55")
const WOOD:=Color("#a18559")
const DARK_WOOD:=Color("#695b42")
const STONE:=Color("#b8c0ad")
const RAIL:=Color("#526b70")
const WATER:=Color("#347d91")
var rng:=RandomNumberGenerator.new()
var batches:Dictionary={}
var river_outline:=PackedVector2Array()
var tree_count:=0
var shrub_count:=0
var hill_count:=0
var building_count:=0
var batch_count:=0
var instance_count:=0
var old_fence_visuals:=0
var trees:Dictionary={}
var hill_guards:Array[Transform3D]=[]
var forest_positions:Array[Vector3]=[]

func build(world:Node3D) -> void:
	rng.seed=2026123007
	# Pagar sebelumnya masih mempunyai shape yang sama. Ganti hanya permukaan visualnya.
	for child in world.get_children():
		var label:=String(child.name)
		if child.get_meta("legacy_boundary_fence",false):
			var visual:=child.get_node_or_null("Mesh") as MeshInstance3D
			if visual!=null:
				visual.hide()
				visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				old_fence_visuals+=1
		if label=="SurroundingLand":
			child.get_node("Mesh").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Permukaan tanah naik sampai hampir rata dengan lantai kota, tanpa shape tambahan.
	_box("Land",Vector3(-235.5,-.12,-109.5),Vector3(219,.18,471),LAND)
	_box("Land",Vector3(235.5,-.12,-109.5),Vector3(219,.18,471),LAND)
	_box("Land",Vector3(0,-.12,-235.5),Vector3(252,.18,219),LAND)
	_river()
	# Pagar kayu berlapis dan pagar pengaman tepi air; bukaan utara tetap untuk sekolah.
	_fence("NorthWest",-EDGE,-EDGE,-25.0,true,false)
	_fence("NorthEast",-EDGE,25.0,EDGE,true,false)
	_fence("West",-EDGE,-EDGE,EDGE,false,false)
	_fence("EastNorth",EDGE,-EDGE,-4.2,false,false)
	_fence("EastSouth",EDGE,4.2,EDGE,false,false)
	_fence("South",EDGE,-EDGE,EDGE,true,true)
	_exit_road()
	_hills()
	_vegetation()
	_skyline()
	_flush_boxes()

func _material(color:Color,roughness:float=.86) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=roughness
	mat.disable_receive_shadows=true
	if roughness>=.8:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	return mat

func _instance(label:String,mesh:Mesh,transforms:Array) -> void:
	if transforms.is_empty():return
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=transforms.size()
	for i in range(transforms.size()):multi.set_instance_transform(i,transforms[i])
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=multi
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	batch_count+=1
	instance_count+=transforms.size()

func _transform(p:Vector3,dimensions:Vector3,yaw:float=0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled_local(dimensions),p)

func _box(group:String,p:Vector3,s:Vector3,color:Color,yaw:float=0.0) -> void:
	var key:=group+str(color)
	if not batches.has(key):batches[key]={"name":group,"color":color,"transforms":[]}
	batches[key]["transforms"].append(_transform(p,s,yaw))

func _flush_boxes() -> void:
	for entry in batches.values():
		var mesh:=BoxMesh.new()
		mesh.size=Vector3.ONE
		mesh.material=_material(entry["color"])
		_instance(entry["name"],mesh,entry["transforms"])
	batches.clear()

func _fence_point(edge:float,t:float,y:float,horizontal:bool) -> Vector3:
	return Vector3(t,y,edge) if horizontal else Vector3(edge,y,t)

func _fence(group:String,edge:float,a:float,b:float,horizontal:bool,river:bool) -> void:
	var yaw:=0.0 if horizontal else PI/2
	var mid:=(a+b)*.5
	var length:=b-a
	if river:
		_box(group,_fence_point(edge,mid,.20,horizontal),Vector3(length,.40,.45),STONE,yaw)
		for y in [.68,1.17]:
			_box(group,_fence_point(edge,mid,y,horizontal),Vector3(length,.085,.13),RAIL,yaw)
	else:
		for y in [.35,.92]:
			_box(group,_fence_point(edge,mid,y,horizontal),Vector3(length,.15,.15),DARK_WOOD,yaw)
	var count:=ceili(length/(1.8 if river else 1.0))
	for i in range(count+1):
		var t:=lerpf(a,b,float(i)/count)
		_box(group,_fence_point(edge,t,.73 if river else .60,horizontal),Vector3(.12 if river else .16,1.46 if river else 1.20,.18),RAIL if river else WOOD,yaw)
		if not river and i%4==0:
			_box(group,_fence_point(edge,t,.67,horizontal),Vector3(.24,1.34,.25),DARK_WOOD,yaw)

func river_center(x:float) -> float:
	return 147.5+sin(x*.031)*3.8+pow(absf(x)/300.0,3.0)*37.0

func river_half_width(x:float) -> float:
	return 7.0+sin(x*.043+1.5)*1.4

func _strip(label:String,a:PackedVector3Array,b:PackedVector3Array,color:Color,roughness:float=.86) -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(a.size()-1):
		var vertices:=[a[i],a[i+1],b[i],b[i],a[i+1],b[i+1]]
		for j in range(6):
			var p:Vector3=vertices[j]
			surface.set_normal(Vector3.UP)
			# UV.y menunjuk kedua tepi sungai untuk garis busa; posisi tetap sama.
			surface.set_uv(Vector2(p.x*.1,1.0 if j in [2,3,5] else 0.0))
			surface.add_vertex(p)
	var mesh:=surface.commit()
	var mat:=_material(color,roughness)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	var instance:=MeshInstance3D.new()
	instance.name=label
	instance.mesh=mesh
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

func _river() -> void:
	var inside:=PackedVector3Array()
	var near_top:=PackedVector3Array()
	var near_water:=PackedVector3Array()
	var far_water:=PackedVector3Array()
	var far_top:=PackedVector3Array()
	var outside:=PackedVector3Array()
	var outer_outline:=PackedVector2Array()
	for i in range(61):
		var x:=-300.0+10.0*i
		var center:=river_center(x)
		var width:=river_half_width(x)
		inside.append(Vector3(x,-.03,126))
		near_top.append(Vector3(x,-.03,center-width-3.0))
		near_water.append(Vector3(x,-.49,center-width))
		far_water.append(Vector3(x,-.49,center+width))
		far_top.append(Vector3(x,-.03,center+width+3.0))
		outside.append(Vector3(x,-.03,345))
		river_outline.append(Vector2(x,center-width))
		outer_outline.append(Vector2(x,center+width))
	outer_outline.reverse()
	river_outline.append_array(outer_outline)
	_strip("RiverNearMeadow",inside,near_top,LAND)
	_strip("RiverNearBank",near_top,near_water,Color("#9caa83"))
	_strip("RiverWater",near_water,far_water,WATER,.32)
	_strip("RiverFarBank",far_water,far_top,Color("#9caa83"))
	_strip("RiverFarMeadow",far_top,outside,LAND)
	# Riak dekoratif statis: tidak perlu shader TIME atau pemrosesan tiap frame.
	for i in range(96):
		var x:=rng.randf_range(-285,285)
		var z:=river_center(x)+rng.randf_range(-river_half_width(x)+1.1,river_half_width(x)-1.1)
		_box("RiverRipple",Vector3(x,-.477,z),Vector3(rng.randf_range(1.4,4.4),.012,rng.randf_range(.035,.075)),Color("#65a6b1"),rng.randf_range(-.10,.10))
	var stones:Array=[]
	var reeds:Array=[]
	for i in range(62):
		var x:=rng.randf_range(-280,280)
		var bank_side:float=-1.0 if i%2==0 else 1.0
		var z:=river_center(x)+bank_side*(river_half_width(x)+rng.randf_range(3.1,4.4))
		var rock_height:=rng.randf_range(.35,.75)
		stones.append(_transform(Vector3(x,rock_height*.5-.03,z),Vector3(rng.randf_range(.7,1.9),rock_height,rng.randf_range(.7,1.3)),rng.randf()*TAU))
		for j in range(4):
			var h:=rng.randf_range(.42,.90)
			reeds.append(_transform(Vector3(x+rng.randf_range(-.52,.52),h*.5-.03,z+rng.randf_range(-.4,.4)),Vector3(.055,h,.055)))
	var rock:=SphereMesh.new()
	rock.radius=.5
	rock.height=1
	rock.radial_segments=7
	rock.rings=3
	rock.material=_material(Color("#869493"))
	_instance("RiverStones",rock,stones)
	var reed:=CylinderMesh.new()
	reed.top_radius=.12
	reed.bottom_radius=.5
	reed.height=1
	reed.radial_segments=4
	reed.material=_material(Color("#839456"))
	_instance("RiverReeds",reed,reeds)

func _exit_road() -> void:
	# Hanya jalan visual setelah simpang timur x=118; rute mobil tidak diperpanjang.
	var center:=EXIT_ROAD.get_center()
	_box("ExitRoad",Vector3(center.x,.078,0),Vector3(EXIT_ROAD.size.x,.014,8),Color("#343d42"))
	for side in [-1.0,1.0]:
		_box("Shoulders",Vector3(center.x,.015,side*4.8),Vector3(EXIT_ROAD.size.x,.07,1.6),STONE)
		_box("EdgeMark",Vector3(center.x,.091,side*3.70),Vector3(EXIT_ROAD.size.x,.014,.12),Color("#e8e5cf"))
	for x in range(128,294,7):
		_box("CenterMark",Vector3(x,.091,0),Vector3(3.3,.014,.15),Color("#ecc36b"))
	# Palang berimpit batas lama, bukan collider/rute baru.
	for z in [-4.32,4.32]:
		_box("Gate",Vector3(EDGE,.72,z),Vector3(.43,1.44,.43),RAIL)
		_box("Gate",Vector3(EDGE,1.52,z),Vector3(.55,.18,.55),STONE)
		_box("Gate",Vector3(EDGE+1.0,1.65,z),Vector3(.24,3.3,.24),RAIL)
	for i in range(14):
		_box("Barrier",Vector3(EDGE,.93,-3.9+i*.60),Vector3(.20,.24,.605),Color("#e8e7d9") if i%2==0 else Color("#c85144"))
	_box("Gate",Vector3(EDGE+1.0,3.24,0),Vector3(.22,.64,8.90),Color("#3f695f"))
	_label("KOTA SEBELAH  -  12 KM",Vector3(EDGE+.87,3.24,0),.007)
	_box("Gate",Vector3(EDGE-.15,1.34,0),Vector3(.16,.40,2.9),Color("#7f3d38"))
	_label("JALAN DITUTUP",Vector3(EDGE-.25,1.34,0),.006)
	for z in [-3.1,-1.1,1.1,3.1]:
		_box("ConeFoot",Vector3(EDGE-.15,.045,z),Vector3(.40,.09,.40),Color("#d67242"))
		var cone:=CylinderMesh.new()
		cone.top_radius=.04
		cone.bottom_radius=.18
		cone.height=.46
		cone.radial_segments=8
		cone.material=_material(Color("#e27d42"))
		_instance("TrafficCone",cone,[_transform(Vector3(EDGE-.15,.32,z),Vector3.ONE)])

func _label(caption:String,p:Vector3,pixel:float) -> void:
	var label:=Label3D.new()
	label.text=caption
	label.font_size=64
	label.pixel_size=pixel
	label.outline_size=4
	label.modulate=Color("#fff4d8")
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end=65.0
	add_child(label)
	label.position=p
	label.rotation.y=-PI/2

func _outside_position(side:int,t:float,d:float) -> Vector2:
	match side:
		0:return Vector2(t,-d)
		1:return Vector2(d,t)
		2:return Vector2(t,d)
		_:return Vector2(-d,t)

func _vegetation() -> void:
	var hedge:=SphereMesh.new()
	hedge.radius=.5
	hedge.height=1
	hedge.radial_segments=9
	hedge.rings=4
	for side in range(4):
		var bushes:Array=[]
		var grass:Array=[]
		var small:Array=[]
		var large:Array=[]
		# Semak di balik pagar, dengan ruang pendek untuk memperlihatkan air di selatan.
		for i in range(102):
			var t:=-124.0+2.45*i
			if side==0 and absf(t)<27:continue
			if side==1 and absf(t)<7:continue
			var p:=_outside_position(side,t,128.3+rng.randf_range(0,.65))
			var height:=rng.randf_range(.65,1.35) if side!=2 else rng.randf_range(.30,.65)
			bushes.append(_transform(Vector3(p.x,height*.5-.03,p.y),Vector3(rng.randf_range(2.3,3.0),height,rng.randf_range(1.4,2.0)),rng.randf()*TAU))
			if i%2==0:
				var g:=_outside_position(side,t,130.5+rng.randf_range(.1,1.0))
				if side!=2 or g.y<river_center(g.x)-river_half_width(g.x)-4.0:
					grass.append(_transform(Vector3(g.x,.20,g.y),Vector3(.40,.46,.4),rng.randf()*TAU))
		# Dua hingga tiga baris pohon; sungai dan akses jalan tetap terbuka.
		for row in range(3):
			for i in range(43):
				var t:=-180.0+8.5*i+rng.randf_range(-2.2,2.2)
				var distance:=137.0+row*12.0+rng.randf_range(-2.5,2.5)
				if side==0 and absf(t)<30:distance+=49.0
				if side==1 and absf(t)<17:continue
				if side==2:distance=river_center(t)+river_half_width(t)+8.0+row*12.0+rng.randf_range(-2,2)
				var p:=_outside_position(side,t,distance)
				# Atur sudut agar tidak ada pohon di dalam alur sungai.
				if p.y>125 and absf(p.y-river_center(p.x))<river_half_width(p.x)+4.0:continue
				if _hill_blocks(p):continue
				var h:=rng.randf_range(4.9,8.6)
				forest_positions.append(Vector3(p.x,-.03,p.y))
				var pose:={"p":Vector3(p.x,-.03,p.y),"height":h,"yaw":rng.randf()*TAU,"width":rng.randf_range(3.1,5.1)}
				if (i+row)%3==0:small.append(pose)
				else:large.append(pose)
		var mesh:=hedge.duplicate() as SphereMesh
		mesh.material=_material(Color("#517e4e") if side!=2 else Color("#638e57"))
		_instance("Hedge_"+str(side),mesh,bushes)
		shrub_count+=bushes.size()
		var blade:=CylinderMesh.new()
		blade.top_radius=.02
		blade.bottom_radius=.5
		blade.height=1
		blade.radial_segments=5
		blade.material=_material(Color("#81a059"))
		_instance("Grass_"+str(side),blade,grass)
		_tree_batch("tree-small",small,side)
		_tree_batch("tree-large",large,side)

func _tree_batch(asset:String,poses:Array,side:int) -> void:
	if poses.is_empty():return
	if not trees.has(asset):
		# Ambil mesh Kenney asli sekali. Tidak instansiasi node/collider untuk tiap pohon.
		var model:Node3D=load("res://assets/kenney-suburban/"+asset+".glb").instantiate()
		var parts:Array=[]
		var model_bounds:=AABB()
		for part in model.find_children("*","MeshInstance3D",true,false):
			var t:Transform3D=part.transform
			var parent:=part.get_parent()
			while parent!=model:
				t=parent.transform*t
				parent=parent.get_parent()
			t=model.transform*t
			var box:AABB=t*part.get_aabb()
			model_bounds=box if parts.is_empty() else model_bounds.merge(box)
			parts.append({"mesh":_tree_mesh(part.mesh),"transform":t})
		if model is MeshInstance3D:
			var box:AABB=model.transform*model.get_aabb()
			model_bounds=box if parts.is_empty() else model_bounds.merge(box)
			parts.append({"mesh":_tree_mesh(model.mesh),"transform":model.transform})
		trees[asset]={"parts":parts,"bounds":model_bounds}
		model.free()
	var data:Dictionary=trees[asset]
	var bounds:AABB=data["bounds"]
	if data["parts"].is_empty() or bounds.size.x<=0 or bounds.size.y<=0 or bounds.size.z<=0:return
	var offset:=Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z)
	for part in data["parts"]:
		var transforms:Array=[]
		for pose in poses:
			var factor:=Vector3(pose["width"],pose["height"],pose["width"])/bounds.size
			var normalize:=Transform3D(Basis.from_scale(factor),offset*factor)
			var plant:=Transform3D(Basis(Vector3.UP,pose["yaw"]),pose["p"])
			transforms.append(plant*normalize*part["transform"])
		_instance("Forest_"+asset+"_"+str(side),part["mesh"],transforms)
	tree_count+=poses.size()

func _tree_mesh(original:Mesh) -> Mesh:
	# Hanya salinan material latar yang ringan, material Kenney di kota tidak berubah.
	var mesh:=original.duplicate() as Mesh
	for i in range(mesh.get_surface_count()):
		var old:=mesh.surface_get_material(i)
		if old is StandardMaterial3D:
			var mat:=old.duplicate() as StandardMaterial3D
			mat.disable_receive_shadows=true
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
			mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
			mesh.surface_set_material(i,mat)
	return mesh

func _hill_blocks(p:Vector2) -> bool:
	for hill in hill_guards:
		var local:=hill.affine_inverse()*Vector3(p.x,-1,p.y)
		if Vector2(local.x,local.z).length()<.61:return true
	return false

func _hills() -> void:
	# Bentuk bukit sederhana, disusun menyambung pada empat sisi; bukaan di timur menuju skyline.
	for side in range(4):
		var near_hills:Array=[]
		var distant_hills:Array=[]
		for i in range(11):
			var t:=-250.0+50*i
			for row in range(2):
				var distance:=251.0+row*79.0+rng.randf_range(-7,7)
				if side==1 and row==0 and absf(t)<110:continue
				if side==0 and absf(t)<50:distance+=38
				var p:=_outside_position(side,t+rng.randf_range(-9,9),distance)
				if side==2 and row==0:p.y=maxf(p.y,river_center(p.x)+104)
				var width:=rng.randf_range(85,119)
				var h:=rng.randf_range(24,47)+row*12
				var hill_transform:=_transform(Vector3(p.x,-1,p.y),Vector3(width,h,rng.randf_range(76,110)),rng.randf()*TAU)
				hill_guards.append(hill_transform)
				if row==0:near_hills.append(hill_transform)
				else:distant_hills.append(hill_transform)
		for row in range(2):
			var mesh:=_hill_mesh(Color("#6e926c") if row==0 else Color("#799b9a"))
			var transforms:=near_hills if row==0 else distant_hills
			_instance("Hill_"+str(side)+"_"+str(row),mesh,transforms)
			hill_count+=transforms.size()

func _hill_mesh(color:Color) -> ArrayMesh:
	# Tiga kontur tidak rata dan puncak asimetris untuk siluet berbukit, bukan bola.
	var rings:Array=[]
	var count:=12
	for row in range(3):
		var points:=PackedVector3Array()
		for i in range(count):
			var a:=TAU*float(i)/count
			var radius:float=[.54,.34,.14][row]*(.96+.11*sin(a*3.0+row))
			var y:float=[0.0,.38,.77][row]+(.045*sin(a*2.0+row) if row>0 else 0.0)
			points.append(Vector3(cos(a)*radius+row*.035,y,sin(a)*radius-row*.02))
		rings.append(points)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for row in range(2):
		for i in range(count):
			var j:=(i+1)%count
			for vertex in [rings[row][i],rings[row][j],rings[row+1][i],rings[row+1][i],rings[row][j],rings[row+1][j]]:
				st.add_vertex(vertex)
	for i in range(count):
		for vertex in [rings[2][i],rings[2][(i+1)%count],Vector3(.10,1.0,-.05)]:
			st.add_vertex(vertex)
	st.generate_normals()
	var mesh:=st.commit()
	var mat:=_material(color)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	return mesh

func _skyline() -> void:
	# Siluet jauh, di kedua sisi ujung jalan visual, bukan distrik atau gedung yang dapat dimasuki.
	for i in range(20):
		var x:=242.0+18.0*floorf(float(i)/10.0)
		var z:float=(-1.0 if i%2==0 else 1.0)*(14.0+float(posmod(i,10))*4.9)
		var h:=rng.randf_range(10,27)
		var w:=rng.randf_range(6.5,10.5)
		var d:=rng.randf_range(5.8,9.6)
		_box("DistantCity",Vector3(x,h*.5-.03,z),Vector3(w,h,d),[Color("#8fa2a8"),Color("#9ba9b4"),Color("#849ba2")][i%3])
		_box("DistantRoofs",Vector3(x,h+.20,z),Vector3(w*.75,.46,d*.75),Color("#809598"))
		building_count+=1

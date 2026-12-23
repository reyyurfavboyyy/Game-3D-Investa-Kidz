extends Node3D
## Satu jaringan jalan untuk seluruh kota, bukan potongan jalan tiap distrik.
## X/Z adalah koordinat pusat ruas. Jalan arteri lebih lebar; kolektor membatasi blok.
const AXES = [-118.0, -84.0, -42.0, 0.0, 42.0, 84.0, 118.0]
const WALK := 2.2
const ASPHALT := Color(0.18,0.22,0.26)
const WALK_COLOR := Color(0.55,0.58,0.57)
const CURB := Color(0.76,0.79,0.75)
const WHITE := Color(0.98,0.97,0.91)
const YELLOW := Color(0.98,0.77,0.24)
var road_rects: Array[Rect2] = []
var junction_rects: Array[Rect2] = []
var markings: Array[Rect2] = []
var crossings: Array[Rect2] = []
var batches: Dictionary = {}

func width(axis: float) -> float:
	return 8.0 if axis in [-84.0,0.0,84.0] else 6.8

func _ready() -> void:
	# Simpang dibuat satu kali; semua ruas berhenti tepat pada sisinya.
	for x in AXES:
		for z in AXES:
			if x == 0.0 and z == 0.0: continue # plaza pejalan kaki
			var size := Vector2(width(x),width(z))
			var r := Rect2(Vector2(x,z)-size/2,size)
			road_rects.append(r)
			junction_rects.append(r)
			_tile(r,.035,ASPHALT)
			# Sudut trotoar: sisakan mulut persimpangan terbuka.
			for sx in [-1.0,1.0]:
				for sz in [-1.0,1.0]:
					var p := Vector2(x+sx*(size.x/2+WALK/2),z+sz*(size.y/2+WALK/2))
					_tile(Rect2(p-Vector2.ONE*WALK/2,Vector2.ONE*WALK),.075,WALK_COLOR)
			# Pada tepian kota tidak ada jalan keluar, jadi sambungkan trotoar luar.
			if x == AXES[0] or x == AXES[-1]:
				var side:float=-1 if x==AXES[0] else 1
				var p:=Vector2(x+side*(size.x/2+WALK/2),z)
				_tile(Rect2(p-Vector2(WALK,size.y)/2,Vector2(WALK,size.y)),.075,WALK_COLOR)
			if z == AXES[0] or z == AXES[-1]:
				var side:float=-1 if z==AXES[0] else 1
				var p:=Vector2(x,z+side*(size.y/2+WALK/2))
				_tile(Rect2(p-Vector2(size.x,WALK)/2,Vector2(size.x,WALK)),.075,WALK_COLOR)
	# Penghubung pejalan kaki dari ujung empat boulevard ke plaza lama.
	for side in [-1.0,1.0]:
		_tile(Rect2(Vector2(side*8.0,0)-Vector2(2,8)/2,Vector2(2,8)),.075,WALK_COLOR)
		_tile(Rect2(Vector2(0,side*8.0)-Vector2(8,2)/2,Vector2(8,2)),.075,WALK_COLOR)
	for axis in AXES:
		for i in range(AXES.size()-1):
			var a:float=AXES[i]
			var b:float=AXES[i+1]
			# Plaza pusat tetap bebas lalu lintas; akses dari 4 sisi.
			var start:float=a+width(a)/2
			var end:float=b-width(b)/2
			var cap_a:bool=axis==0.0 and a==0.0
			var cap_b:bool=axis==0.0 and b==0.0
			if cap_a: start=9.0
			if cap_b: end=-9.0
			_segment(axis,start,end,true,cap_a,cap_b)
			_segment(axis,start,end,false,cap_a,cap_b)
	_flush()

func _rect(axis:float, along:float, across:float, length:float, breadth:float, horizontal:bool) -> Rect2:
	var center := Vector2(along,axis+across) if horizontal else Vector2(axis+across,along)
	var size := Vector2(length,breadth) if horizontal else Vector2(breadth,length)
	return Rect2(center-size/2,size)

func _segment(axis:float,a:float,b:float,horizontal:bool,cap_a:bool,cap_b:bool) -> void:
	var w:=width(axis)
	var length:=b-a
	var middle:=(a+b)/2
	var road:=_rect(axis,middle,0,length,w,horizontal)
	road_rects.append(road)
	_tile(road,.035,ASPHALT)
	# Trotoar berkesinambungan, tidak melintang di tengah jalan.
	for side in [-1.0,1.0]:
		var walk_a:=a if cap_a else a+WALK
		var walk_b:=b if cap_b else b-WALK
		_tile(_rect(axis,(walk_a+walk_b)/2,side*(w/2+WALK/2),walk_b-walk_a,WALK,horizontal),.075,WALK_COLOR)
		_tile(_rect(axis,(walk_a+walk_b)/2,side*(w/2+.09),walk_b-walk_a,.18,horizontal),.083,CURB)
		# Garis tepi hanya di ruas, tidak di area zebra.
		_mark(_rect(axis,middle,side*(w/2-.30),length-7.6,.10,horizontal),WHITE)
	# Marka putus-putus terpusat, tidak menyeberangi simpang.
	var t:=a+5.6
	while t+1.25<=b-4.0:
		_mark(_rect(axis,t,0,2.5,.12,horizontal),YELLOW if w==8.0 else WHITE)
		t+=5.0
	# Zebra dan garis henti: arah masuk kiri sesuai lalu lintas Indonesia.
	for end_sign in [-1.0,1.0]:
		var zebra:float=a+1.6 if end_sign<0 else b-1.6
		var crossing:=_rect(axis,zebra,0,1.7,w-.8,horizontal)
		crossings.append(crossing)
		var across:float=-w/2+.62
		while across<w/2-.45:
			_mark(_rect(axis,zebra,across,1.7,.46,horizontal),WHITE)
			across+=.92
		var stop:float=a+3.25 if end_sign<0 else b-3.25
		var lane_side:float=-end_sign if horizontal else end_sign
		_mark(_rect(axis,stop,lane_side*w/4,.20,w/2-.5,horizontal),WHITE)

func _mark(r:Rect2,color:Color) -> void:
	markings.append(r)
	_tile(r,.046,color)

func _tile(rect:Rect2,top:float,color:Color) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0: return
	var center:=rect.get_center()
	# Permukaan datar dibagi material dan dibatch agar ringan; collider lantai tetap solid.
	var transform3d:=Transform3D(Basis.from_scale(Vector3(rect.size.x,.014,rect.size.y)),Vector3(center.x,top-.007,center.y))
	if not batches.has(color): batches[color]=[]
	batches[color].append(transform3d)

func _flush() -> void:
	var idx:=0
	for color in batches:
		var mesh:=BoxMesh.new()
		mesh.size=Vector3.ONE
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.roughness=.92
		mesh.material=mat
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=mesh
		multi.instance_count=batches[color].size()
		for i in range(multi.instance_count): multi.set_instance_transform(i,batches[color][i])
		var instance:=MultiMeshInstance3D.new()
		instance.name="SurfaceBatch_"+str(idx)
		instance.multimesh=multi
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		idx+=1

## Mobil mengitari batas distrik, bukan memotong permukiman.
## Orientasi putaran menempatkan mobil di jalur kiri (Indonesia).
static func district_loop(center:Vector2) -> PackedVector3Array:
	var left:=maxf(-118,center.x-42)+1.75-center.x
	var right:=minf(118,center.x+42)-1.75-center.x
	var north:=maxf(-118,center.y-42)+1.75-center.y
	var south:=minf(118,center.y+42)-1.75-center.y
	return PackedVector3Array([Vector3(left,0,north),Vector3(left,0,south),Vector3(right,0,south),Vector3(right,0,north)])

extends RefCounted
# Original botanical geometry, native-only. Two surfaces/meshes per species,
# compatible with the original instance colours and world placement.
const LIMIT: int=14000
static var cached: Dictionary={}

static func _rng(species: String,variant: int) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=417921+variant*7321+(49111 if species=="pine" else 0)
	return rng

static func _vertex(s: SurfaceTool,p: Vector3,n: Vector3,uv: Vector2,col: Color) -> void:
	s.set_normal(n)
	s.set_uv(uv)
	s.set_color(col)
	s.add_vertex(p)

static func _tube(s: SurfaceTool,points: Array[Vector3],radii: Array[float],sides: int,seed: float) -> void:
	if points.size()<2: return
	var rings: Array=[]
	var distance: float=0.0
	for j in range(points.size()):
		if j>0: distance+=points[j].distance_to(points[j-1])
		var direction: Vector3=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		var right: Vector3=direction.cross(Vector3.BACK if absf(direction.z)<0.92 else Vector3.RIGHT).normalized()
		var back: Vector3=right.cross(direction).normalized()
		var ring: Array=[]
		for i in range(sides+1):
			var angle: float=TAU*float(i)/float(sides)
			var radial: Vector3=right*cos(angle)+back*sin(angle)
			var irregular: float=1.0+0.075*sin(angle*5.0+seed+float(j)*0.27)+0.045*cos(angle*9.0-seed)
			if j==0 and radii[j]>0.15: irregular+=0.12*pow(maxf(0.0,cos(angle*5.0+seed)),3.0)
			var value: float=0.87+0.13*(0.5+0.5*sin(angle*5.0+seed+float(j)*0.7))
			ring.append([points[j]+radial*radii[j]*irregular,radial,Vector2(float(i)/float(sides),distance*1.35),Color(value,value,value,1)])
		rings.append(ring)
	for j in range(rings.size()-1):
		for i in range(sides):
			var a: Array=rings[j][i]
			var b: Array=rings[j][i+1]
			var c: Array=rings[j+1][i+1]
			var d: Array=rings[j+1][i]
			for v in [a,b,c,a,c,d]: _vertex(s,v[0],v[1],v[2],v[3])

static func _branch(s: SurfaceTool,a: Vector3,b: Vector3,curve: Vector3,r1: float,r2: float,sides: int,seed: float,segments: int=4) -> void:
	var points: Array[Vector3]=[]
	var radii: Array[float]=[]
	for i in range(segments+1):
		var t: float=float(i)/float(segments)
		points.append(a.lerp(b,t)+curve*sin(t*PI))
		radii.append(lerpf(r1,r2,pow(t,0.82)))
	_tube(s,points,radii,sides,seed)

static func _triangle(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,uv_a: Vector2,uv_b: Vector2,uv_c: Vector2,col: Color) -> void:
	var normal: Vector3=(c-a).cross(b-a).normalized()
	if normal.length_squared()<0.5: return
	_vertex(s,a,normal,uv_a,col)
	_vertex(s,b,normal,uv_b,col)
	_vertex(s,c,normal,uv_c,col)

static func _leaf(s: SurfaceTool,base: Vector3,dir: Vector3,length: float,width: float,roll: float,col: Color) -> void:
	var axis: Vector3=dir.normalized()
	var right: Vector3=axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized().rotated(axis,roll)
	var up: Vector3=right.cross(axis).normalized()
	var mid: Vector3=base+axis*length*0.48+up*length*0.10
	var tip: Vector3=base+axis*length-up*length*0.065
	var left: Vector3=mid-right*width-up*width*0.28
	var right_edge: Vector3=mid+right*width-up*width*0.28
	_triangle(s,base,left,mid,Vector2(0.5,0),Vector2(0,0.48),Vector2(0.5,0.48),col.darkened(0.045))
	_triangle(s,left,tip,mid,Vector2(0,0.48),Vector2(0.5,1),Vector2(0.5,0.48),col.darkened(0.045))
	_triangle(s,base,mid,right_edge,Vector2(0.5,0),Vector2(0.5,0.48),Vector2(1,0.48),col)
	_triangle(s,mid,tip,right_edge,Vector2(0.5,0.48),Vector2(0.5,1),Vector2(1,0.48),col)

static func _oak_cluster(s: SurfaceTool,center: Vector3,rad: float,rng: RandomNumberGenerator,amount: int) -> void:
	for i in range(amount):
		# A porous three-dimensional cloud of individual leaves. No large
		# billboards, crossed planes or solid foliage spheres in this LOD.
		var a: float=float(i)*2.399963+rng.randf_range(-0.4,0.4)
		var y: float=rng.randf_range(-1,1)
		var radius: float=rad*pow(rng.randf(),0.42)
		var horizontal: float=sqrt(maxf(0.0,1.0-y*y))
		var direction:=Vector3(cos(a)*horizontal,y,sin(a)*horizontal)
		var start: Vector3=center+direction*radius*Vector3(1.0,0.67,1.0)
		var outward: Vector3=(direction+Vector3(rng.randf_range(-0.7,0.7),rng.randf_range(-0.48,0.55),rng.randf_range(-0.7,0.7))).normalized()
		if outward.length_squared()<0.5: outward=Vector3.RIGHT
		var length: float=rng.randf_range(0.13,0.24)
		var tone: float=rng.randf_range(0.68,1.0)
		var tint:=Color(tone*rng.randf_range(0.92,1.0),tone,tone*rng.randf_range(0.79,0.96),1.0)
		_leaf(s,start,outward,length,length*rng.randf_range(0.32,0.46),rng.randf_range(-1.0,1.0),tint)

static func _oak(wood: SurfaceTool,foliage: SurfaceTool,variant: int,rng: RandomNumberGenerator) -> void:
	var h: float=2.65+float(variant)*0.19
	var spine: Array[Vector3]=[Vector3(0,-0.08,0),Vector3(0.01,0.16,0),Vector3(0.045,0.55,-0.015),Vector3(0.08,1.05,-0.04),Vector3(-0.035,1.65,0.03),Vector3(-0.12,2.18,0.06),Vector3(-0.10,h,0.02),Vector3(-0.08,h+0.27,0.01)]
	var radii: Array[float]=[0.29,0.235,0.185,0.15,0.12,0.091,0.055,0.012]
	_tube(wood,spine,radii,18,float(variant)*0.8)
	for i in range(6):
		var angle: float=float(i)*TAU/6.0+float(variant)*0.23
		var end:=Vector3(cos(angle)*rng.randf_range(0.34,0.45),-0.045,sin(angle)*rng.randf_range(0.34,0.45))
		_branch(wood,Vector3(0,0.30,0),end,Vector3(0,0.045,0),0.105,0.015,7,angle)
	for i in range(10):
		var angle: float=float(i)*2.399963+float(variant)*0.7
		var y: float=1.12+float(i)*0.14+rng.randf_range(-0.10,0.10)
		var reach: float=lerpf(1.06,0.52,float(i)/9.0)*rng.randf_range(0.85,1.17)
		var radial:=Vector3(cos(angle),0,sin(angle))
		var base:=Vector3(-0.02,y,0.02)
		var end: Vector3=radial*reach+Vector3.UP*(y+rng.randf_range(0.37,0.63))
		_branch(wood,base,end,radial*0.10-Vector3.UP*0.11,lerpf(0.083,0.040,float(i)/9.0),0.014,9,angle)
		for j in range(3):
			var side: float=(float(j)-1.0)*0.76
			var fork: Vector3=radial.rotated(Vector3.UP,side)
			var tip: Vector3=end+fork*rng.randf_range(0.26,0.49)+Vector3.UP*rng.randf_range(0.16,0.42)
			var start: Vector3=base.lerp(end,0.65+float(j)*0.13)
			_branch(wood,start,tip,Vector3.UP*0.045,0.027,0.0045,6,angle+side)
			_oak_cluster(foliage,tip,0.32+rng.randf()*0.16,rng,38)
		_oak_cluster(foliage,end+Vector3.UP*0.10,0.31,rng,30)
	for i in range(8):
		var angle: float=float(i)*2.399963
		var center:=Vector3(cos(angle)*0.32,h+0.28+rng.randf_range(-0.05,0.24),sin(angle)*0.32)
		_branch(wood,spine[6],center,Vector3.UP*0.035,0.019,0.004,5,angle)
		_oak_cluster(foliage,center,0.30,rng,35)

static func _needle(s: SurfaceTool,base: Vector3,dir: Vector3,length: float,width: float,col: Color) -> void:
	var axis: Vector3=dir.normalized()
	var right: Vector3=axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()*width
	var tip: Vector3=base+axis*length
	var middle: Vector3=base+axis*length*0.45
	_triangle(s,base,middle-right,tip,Vector2(0.5,0),Vector2(0,0.45),Vector2(0.5,1),col)
	_triangle(s,base,tip,middle+right,Vector2(0.5,0),Vector2(0.5,1),Vector2(1,0.45),col)

static func _pine(wood: SurfaceTool,foliage: SurfaceTool,variant: int,rng: RandomNumberGenerator) -> void:
	var spine: Array[Vector3]=[]
	var radii: Array[float]=[]
	for i in range(10):
		var t: float=float(i)/9.0
		spine.append(Vector3(sin(t*4.4+variant)*0.045*t,lerpf(-0.07,3.83,t),sin(t*5.0)*0.065*t))
		radii.append(lerpf(0.22,0.018,pow(t,0.62)))
	_tube(wood,spine,radii,15,float(variant)*0.7)
	for tier in range(8):
		var y: float=0.76+float(tier)*0.38
		var rad: float=(1.03-float(tier)*0.116)*(1.0+float(variant)*0.04)
		var branches: int=7 if tier<5 else 5
		for i in range(branches):
			var a: float=float(i)*TAU/float(branches)+float(tier)*0.63+float(variant)*0.5+rng.randf_range(-0.16,0.16)
			var radial:=Vector3(cos(a),0,sin(a))
			var base:=Vector3(0,y+0.18,0)
			var end: Vector3=radial*rad*rng.randf_range(0.88,1.10)+Vector3.UP*(y-0.09+rng.randf_range(-0.06,0.08))
			_branch(wood,base,end,-Vector3.UP*0.12,0.043,0.005,7,a)
			for twig in range(4):
				var side: float=-1.0 if twig%2==0 else 1.0
				var start: Vector3=base.lerp(end,0.32+float(twig)*0.18)-Vector3.UP*0.07
				var direction: Vector3=radial.rotated(Vector3.UP,side*0.63)
				var tip: Vector3=start+direction*rad*0.43+Vector3.UP*rng.randf_range(0.035,0.16)
				_branch(wood,start,tip,Vector3.UP*0.025,0.012,0.0025,4,a+side,2)
				for k in range(18):
					var along: float=(float(k)+0.5)/18.0
					var around: float=float(k)*2.399963
					var crosswise: Vector3=direction.cross(Vector3.UP).normalized()
					var needle_dir: Vector3=(direction*0.48+crosswise*cos(around)*0.85+Vector3.UP*sin(around)*0.67).normalized()
					var tone: float=rng.randf_range(0.62,1.0)
					var tint:=Color(tone*0.80,tone,tone*0.86,1)
					_needle(foliage,start.lerp(tip,along),needle_dir,rng.randf_range(0.10,0.19)*(1.0-float(tier)*0.055),rng.randf_range(0.008,0.014),tint)
	for i in range(70):
		var a: float=float(i)*2.399963
		var t: float=float(i)/70.0
		_needle(foliage,Vector3(0,3.28+t*0.48,0),Vector3(cos(a),0.50,sin(a)),0.24*(1.0-t*0.65),0.012,Color(0.82,0.96,0.84))

static func eligible(key: String) -> bool:
	var kind: String=key.get_slice(":",0)
	return kind in ["oak","pine"] and key.get_slice(":",1).is_valid_int() and int(key.get_slice(":",1)) in [0,1,2]

static func is_cached(key: String) -> bool:
	return cached.has(key.get_slice(":",0)+":"+key.get_slice(":",1))

static func geometry(key: String) -> Array:
	var kind: String=key.get_slice(":",0)
	var variant: int=int(key.get_slice(":",1))
	var id: String=kind+":"+str(variant)
	if cached.has(id): return cached[id]
	if not eligible(key): return []
	var wood:=SurfaceTool.new()
	var foliage:=SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: RandomNumberGenerator=_rng(kind,variant)
	if kind=="oak": _oak(wood,foliage,variant,rng)
	else: _pine(wood,foliage,variant,rng)
	wood.generate_tangents()
	var trunk: ArrayMesh=wood.commit()
	var canopy: ArrayMesh=foliage.commit()
	if trunk==null or canopy==null: return []
	var triangles: int=(trunk.surface_get_array_len(0)+canopy.surface_get_array_len(0))/3
	if triangles>LIMIT: return []
	cached[id]=[trunk,canopy]
	return cached[id]

static func lod(key: String,quality: String,meters: float,was_hero: bool) -> bool:
	if not eligible(key) or quality not in ["high","ultra","cinematic"]: return false
	var radius: float=17.0 if quality=="high" else 25.0
	return meters<radius+(2.0 if was_hero else -2.0)

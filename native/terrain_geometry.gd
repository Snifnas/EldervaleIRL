extends RefCounted
# I3 native-only ground geometry. The original source remains the authority for
# all horizontal coordinates, water, structures, collision footprints and gates.
# One immutable, triangulated height field is shared by the mesh and actors.
const MAX_ADDED_GRADE: float=0.24
const WATER_LEVEL: float=-0.16
const HILLS=[
	[-47.0,-15.0,17.0,20.0,2.4],[-54.0,25.0,17.0,18.0,3.2],
	[-76.0,-39.0,20.0,18.0,4.0],[-76.0,48.0,19.0,20.0,3.2],
	[-37.0,-67.0,17.0,22.0,3.4],[13.0,-72.0,19.0,18.0,3.8],
	[49.0,-48.0,20.0,19.0,2.6],[72.0,22.0,21.0,19.0,2.7],
	[75.0,-48.0,18.0,17.0,2.8],[-43.0,62.0,18.0,22.0,2.3],
	[26.0,75.0,18.0,20.0,2.5],[-5.0,49.0,17.0,15.0,-0.65],
	[6.0,13.0,10.0,9.0,0.65],[-14.0,3.0,10.0,10.0,0.85],
	[-10.0,-31.0,10.0,10.0,0.85],[45.0,8.0,12.0,16.0,0.90],
	[13.0,25.0,10.0,8.0,0.65],[-10.0,27.0,10.0,9.0,0.65]
]
var edge: float=98.0
var scale_factor: float=1.75
var river_width: float=5.25
var bridge_z: float=-2.625
var step: float=0.4375
var size: int=449
var original_step: float=0.5
var original_size: int=393
var original: PackedFloat32Array
var heights: PackedFloat32Array
var offsets: PackedFloat32Array
var foundation_mask: PackedFloat32Array
var road_mask: PackedFloat32Array
var build_ms: float=0.0
var max_raise: float=0.0
var min_raise: float=0.0
var max_added_grade: float=0.0
var ready: bool=false

static func sample_grid(values: PackedFloat32Array,n: int,spacing: float,bound: float,x: float,z: float,triangular: bool) -> float:
	var u: float=clampf((x+bound)/spacing,0.0,float(n-1))
	var v: float=clampf((z+bound)/spacing,0.0,float(n-1))
	var i: int=mini(n-2,floori(u))
	var j: int=mini(n-2,floori(v))
	var fx: float=u-float(i)
	var fz: float=v-float(j)
	var a: float=values[j*n+i]
	var b: float=values[j*n+i+1]
	var c: float=values[(j+1)*n+i]
	var d: float=values[(j+1)*n+i+1]
	if triangular:
		# Same SW–NE diagonal as the exported ground tile and its four children.
		return a+(b-a)*fx+(d-b)*fz if fx>=fz else a+(c-a)*fz+(d-c)*fx
	return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fz)

func base_height(x: float,z: float) -> float:
	return sample_grid(original,original_size,original_step,edge,x,z,false)

func river_x(z: float) -> float:
	return scale_factor*(15.0+1.25*sin(z/scale_factor*0.105))

func height(x: float,z: float) -> float:
	if absf(x-river_x(z))<=river_width: return WATER_LEVEL
	return sample_grid(heights,size,step,edge,x,z,true)

func offset(x: float,z: float) -> float:
	return height(x,z)-base_height(x,z)

func normal_at(x: float,z: float) -> Vector3:
	var d: float=step*0.5
	var dx: float=height(x+d,z)-height(x-d,z)
	var dz: float=height(x,z+d)-height(x,z-d)
	return Vector3(-dx,d*2.0,-dz).normalized()

func _stamp(center: Vector2,half_extent: Vector2,fade: float,road: bool=false) -> void:
	if not center.is_finite() or not half_extent.is_finite(): return
	var reach: Vector2=half_extent+Vector2.ONE*fade
	var lo: Vector2i=Vector2i(((center-reach+Vector2.ONE*edge)/step).floor())
	var hi: Vector2i=Vector2i(((center+reach+Vector2.ONE*edge)/step).ceil())
	for j in range(maxi(0,lo.y),mini(size-1,hi.y)+1):
		var z: float=float(j)*step-edge
		var dz: float=maxf(0.0,absf(z-center.y)-half_extent.y)
		for i in range(maxi(0,lo.x),mini(size-1,hi.x)+1):
			var x: float=float(i)*step-edge
			var dx: float=maxf(0.0,absf(x-center.x)-half_extent.x)
			var weight: float=smoothstep(0.0,fade,Vector2(dx,dz).length())
			var k: int=j*size+i
			if road: road_mask[k]=minf(road_mask[k],weight)
			else: foundation_mask[k]=minf(foundation_mask[k],weight)

func _protect_row(row: Dictionary,half_dimensions: bool,padding: float,minimum: float,factor: float=1.0) -> void:
	if not row.has("x") or not row.has("z"): return
	var radius: float=float(row.get("r",0.0))
	var multiplier: float=1.0 if half_dimensions else 0.5
	var half_extent:=Vector2(maxf(minimum,maxf(radius,float(row.get("w",0))*multiplier)),maxf(minimum,maxf(radius,float(row.get("d",0))*multiplier)))
	_stamp(Vector2(float(row["x"]),float(row["z"]))*factor,half_extent+Vector2.ONE*padding,3.8)

func _protect(data: Dictionary,catalog: Dictionary) -> void:
	# Map objects contain full extents; solid colliders contain half extents.
	# These pads are kept at their original elevation, including their margins.
	for row in data.get("mapObjects",[]): _protect_row(row,false,0.85,0.38)
	for row in data.get("colliders",[]): _protect_row(row,true,0.75,0.38)
	for row in data.get("rooms",[]): _protect_row(row,false,1.35,1.0)
	for row in data.get("hubStructures",[]): _protect_row(row,false,0.80,2.4)
	for row in data.get("frontierLandmarks",[]): _protect_row(row,false,1.0,2.7)
	for row in data.get("frontier",[]): _protect_row(row,false,0.8,2.5)
	for row in data.get("curiosities",[]): _protect_row(row,false,0.55,0.65)
	for row in data.get("fountains",[]): _protect_row(row,false,0.8,0.7)
	for row in data.get("lanterns",[]): _protect_row(row,false,0.45,0.35)
	for row in data.get("chimneys",[]): _protect_row(row,false,0.45,0.35)
	for row in data.get("artisanSites",[]):
		_protect_row(row,false,0.75,0.9,scale_factor if row.get("pre",false) else 1.0)
	for row in data.get("artisanBunting",[]):
		var ax: float=float(row["ax"])
		var bx: float=float(row["bx"])
		_stamp(Vector2((ax+bx)*0.5,float(row["z"])),Vector2(absf(bx-ax)*0.5+0.65,0.65),3.8)
	for row in data.get("accessGates",[]):
		if row.size()>=3: _stamp(Vector2(float(row[1]),float(row[2])),Vector2(2.6,2.6),3.8)
	for row in preload("res://quest_footprints.gd").unique(data.get("questSites",[])):
		_protect_row(row,false,0.25,0.55)
	for row in data.get("people",[]): _protect_row(row,false,0.15,0.45)
	# Restored lore monuments use authored world-space vertices rather than
	# height queries. Protect their actual footprint before they appear.
	for row in catalog.get("lore",{}).get("restorations",[]):
		var raw: Array=row.get("vertices",[])
		var lo:=Vector2(INF,INF)
		var hi:=Vector2(-INF,-INF)
		for i in range(0,raw.size()-5,6):
			var point:=Vector2(float(raw[i]),float(raw[i+2]))
			lo=lo.min(point)
			hi=hi.max(point)
		if lo.is_finite() and hi.is_finite(): _stamp((lo+hi)*0.5,(hi-lo)*0.5+Vector2.ONE*0.85,3.8)
	var boss: Dictionary=data.get("boss",{})
	_protect_row(boss,false,0.9,2.5)
	# Keep the entire bridge and its approaches level with the original deck.
	_stamp(Vector2(river_x(bridge_z),bridge_z),Vector2(5.1*scale_factor,2.5*scale_factor),5.0)
	_stamp(Vector2.ZERO,Vector2(1.2,1.2),3.8)

func _roads(data: Dictionary) -> void:
	# Road masks suppress short-wavelength ruts without flattening the broad hills.
	_stamp(Vector2.ZERO,Vector2(2.0*scale_factor,edge),1.25,true)
	_stamp(Vector2(0,-1.5*scale_factor),Vector2(edge,1.65*scale_factor),1.25,true)
	for side in [-1.0,1.0]:
		_stamp(Vector2(float(side)*47.0*scale_factor,0),Vector2(1.1*scale_factor,edge),1.25,true)
		_stamp(Vector2(0,float(side)*47.0*scale_factor),Vector2(edge,1.1*scale_factor),1.25,true)
	# Original local trails, in logical (pre-expansion) coordinates.
	for row in [[-3.5,-9.0,11.5,1.15],[-11.0,-32.0,1.2,24.0],[-0.5,12.0,12.5,1.0],[-15.2,-0.6,0.60,18.1],[-2.2,-16.8,13.0,0.65],[-3.35,16.5,11.85,0.65],[10.7,-6.9,0.52,9.9],[-20.1,12.25,0.55,6.75],[-19.85,9.2,4.65,0.55],[-19.85,-12.6,4.65,0.55],[-16.9,20.1,0.55,3.6],[-13.35,22.9,3.65,0.55],[5.8,-20.7,0.55,3.9]]:
		_stamp(Vector2(float(row[0]),float(row[1]))*scale_factor,Vector2(float(row[2]),float(row[3]))*scale_factor,1.25,true)
	for link in data.get("groundLinks",[]):
		var a:=Vector2(float(link["ax"]),float(link["az"]))
		var b:=Vector2(float(link["bx"]),float(link["bz"]))
		var radius: float=float(link["width"])+0.25
		# Sample the actual segment rather than masking its entire bounding box.
		var count: int=maxi(1,ceili(a.distance_to(b)/0.9))
		for i in range(count+1): _stamp(a.lerp(b,float(i)/float(count)),Vector2.ONE*radius,0.85,true)

func _add_hill(row: Array) -> void:
	var factor: float=scale_factor/1.75
	var center:=Vector2(float(row[0]),float(row[1]))*factor
	var radius:=Vector2(float(row[2]),float(row[3]))*factor
	var reach: Vector2=radius*2.1
	var lo:=Vector2i(((center-reach+Vector2.ONE*edge)/step).floor())
	var hi:=Vector2i(((center+reach+Vector2.ONE*edge)/step).ceil())
	for j in range(maxi(0,lo.y),mini(size-1,hi.y)+1):
		var dz: float=(float(j)*step-edge-center.y)/radius.y
		for i in range(maxi(0,lo.x),mini(size-1,hi.x)+1):
			var dx: float=(float(i)*step-edge-center.x)/radius.x
			var r2: float=dx*dx+dz*dz
			if r2>=4.41: continue
			offsets[j*size+i]+=float(row[4])*exp(-r2)*(1.0-smoothstep(3.1,4.41,r2))

func _limit_against(k: int,neighbor: int,limit: float) -> void:
	var value: float=offsets[k]
	var other: float=offsets[neighbor]
	# Reduce only the deformation, never change the original terrain or raise a pad.
	if value>0.0: offsets[k]=minf(value,maxf(0.0,other+limit))
	elif value<0.0: offsets[k]=maxf(value,minf(0.0,other-limit))

func _limit_grades() -> void:
	var limit: float=MAX_ADDED_GRADE*step
	var diagonal: float=limit*sqrt(2.0)
	# Bidirectional distance-envelope sweeps. Fixed zero pads remain fixed.
	for _pass_index in range(2):
		for z in range(size):
			for x in range(size):
				var k: int=z*size+x
				if x>0: _limit_against(k,k-1,limit)
				if z>0:
					_limit_against(k,k-size,limit)
					if x>0: _limit_against(k,k-size-1,diagonal)
					if x<size-1: _limit_against(k,k-size+1,diagonal)
		for z in range(size-1,-1,-1):
			for x in range(size-1,-1,-1):
				var k: int=z*size+x
				if x<size-1: _limit_against(k,k+1,limit)
				if z<size-1:
					_limit_against(k,k+size,limit)
					if x>0: _limit_against(k,k+size-1,diagonal)
					if x<size-1: _limit_against(k,k+size+1,diagonal)

# Metre-scale ridge and erosion detail, evaluated on the same immutable field
# as actors and mesh vertices. Domain warping breaks periodic straight lines.
static func relief_detail(x: float,z: float,road: float) -> float:
	var u: float=x+1.6*sin(z*0.17)+0.75*cos(x*0.31+z*0.14)
	var v: float=z+1.3*cos(x*0.13)-0.6*sin(z*0.27-x*0.22)
	var ridge: float=1.0-absf(sin(u*0.32+v*0.13+0.65*sin(v*0.24)))
	var strata: float=sin(u*0.64-v*0.28+0.8*sin(u*0.16+v*0.32))
	var gulley: float=pow(1.0-absf(sin(v*0.23-u*0.11+0.9*sin(u*0.17))),5.0)
	var erosion: float=(ridge*ridge-0.34)*0.43+strata*0.10-gulley*0.23
	var grain: float=sin(u*2.35+v*1.07)*cos(v*1.76-u*0.61)*0.042
	var shoulder: float=sin(road*PI)*0.065
	return (erosion+grain)*road+shoulder

func build(data: Dictionary,source: PackedFloat32Array,catalog: Dictionary={}) -> bool:
	var began: int=Time.get_ticks_msec()
	edge=float(data["edge"])
	scale_factor=float(data["scale"])
	river_width=float(data["riverWidth"])
	bridge_z=float(data["bridgeZ"])
	original_step=float(data["gridStep"])
	original_size=int(data["gridSize"])
	original=source
	if original_size<2 or original_step<=0.0 or source.size()!=original_size*original_size: return false
	# Browser land triangles use a 0.5 logical-unit grid. Refine them once at
	# their midpoints; no LOD cracks or renderer-specific height displacement.
	step=scale_factor*0.25
	size=roundi(edge*2.0/step)+1
	if size<2 or size>1025: return false
	heights.resize(size*size)
	offsets.resize(size*size)
	offsets.fill(0.0)
	foundation_mask.resize(size*size)
	foundation_mask.fill(1.0)
	road_mask.resize(size*size)
	road_mask.fill(1.0)
	_protect(data,catalog)
	_roads(data)
	for row in HILLS: _add_hill(row)
	for j in range(size):
		var z: float=float(j)*step-edge
		var center: float=river_x(z)
		for i in range(size):
			var x: float=float(i)*step-edge
			var k: int=j*size+i
			var bank: float=absf(x-center)-river_width
			var dry: float=smoothstep(0.15,4.5,bank)
			var outskirts: float=smoothstep(22.0,65.0,Vector2(x,z).length())
			var rolling: float=(sin(x*0.105+z*0.065)*cos(z*0.113-x*0.045)*0.36+sin(x*0.21-z*0.125)*0.17)*(0.35+outskirts*0.65)
			var micro: float=(sin(x*1.12+z*0.71)*cos(z*0.91-x*0.46)*0.075+sin(x*0.48-z*0.77)*0.055)*lerpf(0.14,1.0,road_mask[k])
			# Raised flood terraces with a gentle toe at the unchanged waterline.
			var terrace: float=smoothstep(0.35,3.5,bank)*(1.0-smoothstep(3.5,9.0,bank))*(0.50+0.24*sin(z*0.12))
			var road_crown: float=(1.0-road_mask[k])*0.028*sin(x*0.83+z*0.66)
			var erosion: float=relief_detail(x,z,road_mask[k])
			offsets[k]=0.0 if foundation_mask[k]<=0.00001 else (offsets[k]+rolling+micro+terrace+road_crown+erosion)*dry*foundation_mask[k]
	_limit_grades()
	max_raise=0.0
	min_raise=0.0
	max_added_grade=0.0
	for j in range(size):
		var z: float=float(j)*step-edge
		for i in range(size):
			var x: float=float(i)*step-edge
			var k: int=j*size+i
			var delta: float=offsets[k]
			heights[k]=base_height(x,z)+delta
			max_raise=maxf(max_raise,delta)
			min_raise=minf(min_raise,delta)
			if i>0: max_added_grade=maxf(max_added_grade,absf(delta-offsets[k-1])/step)
			if j>0: max_added_grade=maxf(max_added_grade,absf(delta-offsets[k-size])/step)
	ready=true
	build_ms=float(Time.get_ticks_msec()-began)
	return true

func _vertex(point: Vector3,cache: Dictionary) -> Array:
	var key:=Vector2(point.x,point.z)
	if cache.has(key): return cache[key]
	var y: float=height(point.x,point.z)
	# Preserve the exact clipped shoreline edge from the source mesh. Both
	# neighbouring land/water triangles share its original -0.16 elevation.
	if absf(point.x-river_x(point.z))<=river_width+0.025 and absf(point.y-WATER_LEVEL)<0.012: y=WATER_LEVEL
	var result: Array=[Vector3(point.x,y,point.z),normal_at(point.x,point.z)]
	cache[key]=result
	return result

func refine(positions: PackedVector3Array,colors: PackedColorArray,semantic: PackedVector2Array) -> Dictionary:
	var count: int=positions.size()*4
	var out:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tint:=PackedColorArray()
	var uv:=PackedVector2Array()
	var tags:=PackedVector2Array()
	out.resize(count)
	normals.resize(count)
	tint.resize(count)
	uv.resize(count)
	tags.resize(count)
	var cache: Dictionary={}
	var written: int=0
	var order: Array[int]=[0,3,5,3,1,4,5,4,2,3,4,5]
	for i in range(0,positions.size(),3):
		var a: Vector3=positions[i]
		var b: Vector3=positions[i+1]
		var c: Vector3=positions[i+2]
		var points: Array[Vector3]=[a,b,c,(a+b)*0.5,(b+c)*0.5,(c+a)*0.5]
		var ca: Color=colors[i]
		var cb: Color=colors[i+1]
		var cc: Color=colors[i+2]
		var tints: Array[Color]=[ca,cb,cc,ca.lerp(cb,0.5),cb.lerp(cc,0.5),cc.lerp(ca,0.5)]
		var vertices: Array=[]
		for point in points: vertices.append(_vertex(point,cache))
		for k in order:
			var v: Vector3=vertices[k][0]
			out[written]=v
			normals[written]=vertices[k][1]
			tint[written]=tints[k]
			uv[written]=Vector2((v.x-river_x(v.z))*0.35,v.z*0.35)
			tags[written]=semantic[i]
			written+=1
	return {"positions":out,"normals":normals,"colors":tint,"uvs":uv,"semantic":tags}

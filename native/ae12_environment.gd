extends RefCounted
## AE12 — single global creek lattice, no account state or alternate weather.
const TERRAIN=preload("res://ae_annex_terrain.gd")
const STEP: float=TERRAIN.STEP
const CELL: float=16.0
const CREEK_DEPTH: float=0.36
const RINGS=[0.0,6.0,18.0,38.0,70.0,115.0,175.0]
const DISTRICT_MIX={
	"scholars_rise":Vector3(0.94,0.64,0.50),
	"eastbank":Vector3(0.78,0.63,0.75),
	"greenfields":Vector3(1.06,0.52,0.68),
	"artisans_hollow":Vector3(0.85,0.42,0.40),
	"elderwood":Vector3(0.72,0.78,0.65),
	"watchers_ridge":Vector3(1.18,0.42,0.35)
}
var land: RefCounted
var world: Node3D
var rows: Array[Dictionary]=[]
var chunks: Dictionary={}
var roads: Dictionary={}
var districts: Array=[]
var ready: bool=false
var river_choice: String="legacy"

func configure(source: Node3D) -> bool:
	ready=false
	world=source
	rows.clear()
	chunks.clear()
	roads.clear()
	districts.clear()
	river_choice="legacy"
	land=source.get("annex")
	if not land.get("ready"): return false
	var plan: RefCounted=source.get("district_plan")
	if plan.get("ready"): districts=plan.get("districts").values()
	var infra: RefCounted=source.get("infrastructure")
	var paths: Array=infra.get("links").values()
	paths.append_array(plan.get("access"))
	paths.append_array(source.get("annex_exploration").call("trails"))
	for path in paths:
		if path.kind!="road": continue
		var points: PackedVector2Array=path.points
		for i in range(points.size()-1):
			var a: Vector2=points[i]
			var b: Vector2=points[i+1]
			var radius: float=float(path.width)+3.0
			var rect:=Rect2(a,Vector2.ZERO).expand(b).grow(radius)
			var lo:=Vector2i((rect.position/CELL).floor())
			var hi:=Vector2i((rect.end/CELL).floor())
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var key:=Vector2i(x,z)
					if not roads.has(key): roads[key]=[]
					roads[key].append({"a":a,"b":b,"width":path.width})
	for j in range(TERRAIN.NZ+1):
		var z: float=TERRAIN.MIN_Z+float(j)*STEP
		var x: float=land.call("creek_x",z)
		var y: float=float(land.call("height",Vector2(x,z)))+CREEK_DEPTH
		var left: float=_bank(x,z,y,-1.0)
		var right: float=_bank(x,z,y,1.0)
		if not is_finite(y) or left>=x or right<=x or right-left>9.0: return false
		rows.append({"z":z,"x":x,"y":y,"left":left,"right":right})
	for j in range(rows.size()-1):
		var a: Dictionary=rows[j]
		var b: Dictionary=rows[j+1]
		var at:=Vector2i((Vector2((a.x+b.x)*0.5,(a.z+b.z)*0.5)/CELL).floor())
		if not chunks.has(at): chunks[at]=[]
		chunks[at].append(j)
	ready=rows.size()==TERRAIN.NZ+1
	return ready

func _bank(x: float,z: float,y: float,side: float) -> float:
	var previous: float=x
	for i in range(1,13):
		var edge: float=x+side*float(i)*STEP
		var h: float=land.call("height",Vector2(edge,z))
		if h>=y:
			var low: float=previous
			var high: float=edge
			for j in range(5):
				var mid: float=(low+high)*0.5
				if float(land.call("height",Vector2(mid,z)))<y: low=mid
				else: high=mid
			# Slight overlap under the banks avoids a disconnected water seam.
			return high
		previous=edge
	return x

func cross_section(z: float) -> Dictionary:
	if not ready or not is_finite(z) or z<TERRAIN.MIN_Z or z>TERRAIN.MAX_Z: return {}
	var index: float=(z-TERRAIN.MIN_Z)/STEP
	var i: int=clampi(floori(index),0,rows.size()-2)
	var a: Dictionary=rows[i]
	var b: Dictionary=rows[i+1]
	var t: float=clampf(index-float(i),0.0,1.0)
	return {"x":lerpf(a.x,b.x,t),"y":lerpf(a.y,b.y,t),"left":lerpf(a.left,b.left,t),"right":lerpf(a.right,b.right,t)}

func wet_surface(p: Vector2) -> bool:
	if not ready or not p.is_finite() or p.x< -170.0 or p.x> -144.0: return false
	var row: Dictionary=cross_section(p.y)
	return not row.is_empty() and p.x>float(row.left)-0.25 and p.x<float(row.right)+0.25

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if not ready: return out
	for cell in chunks:
		out.append({"key":"ae12_creek_%d_%d"%[cell.x,cell.y],"x":cell.x,"z":cell.y,"ae12_creek":true,"segments":chunks[cell]})
	return out

func creek_mesh(record: Dictionary) -> ArrayMesh:
	if not ready: return null
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in record.segments:
		var a: Dictionary=rows[i]
		var b: Dictionary=rows[i+1]
		var p0:=Vector3(a.left,a.y,a.z)
		var p1:=Vector3(a.right,a.y,a.z)
		var p2:=Vector3(b.right,b.y,b.z)
		var p3:=Vector3(b.left,b.y,b.z)
		for p in [p0,p1,p2,p0,p2,p3]:
			var mid: Dictionary=cross_section(p.z)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(-0.7 if p.x<mid.x else 0.7,p.z*0.35))
			st.add_vertex(p)
	return st.commit()

func horizon_mesh() -> ArrayMesh:
	if not ready: return null
	# U-shaped boundary, exact original lattice. Miter at the two west
	# corners creates a continuous ring with no overlapping corner strips.
	var edge: PackedVector2Array=PackedVector2Array()
	var outward: PackedVector2Array=PackedVector2Array()
	for i in range(TERRAIN.NX,-1,-1):
		edge.append(land.call("point",i,0))
		outward.append(Vector2(-1,-1) if i==0 else Vector2(0,-1))
	for j in range(1,TERRAIN.NZ+1):
		edge.append(land.call("point",0,j))
		outward.append(Vector2(-1,1) if j==TERRAIN.NZ else Vector2(-1,0))
	for i in range(1,TERRAIN.NX+1):
		edge.append(land.call("point",i,TERRAIN.NZ))
		outward.append(Vector2(0,1))
	var bases: PackedFloat32Array=PackedFloat32Array()
	for p in edge: bases.append(float(land.call("height",p)))
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for radius in RINGS:
		var d: float=radius
		for i in range(edge.size()):
			var p: Vector2=edge[i]+outward[i]*d
			var broad: float=sin(p.x*0.027+p.y*0.014)*0.58+cos(p.y*0.031-p.x*0.013)*0.42
			var distant: float=5.0+10.0*broad+7.0*exp(-pow((p.x+290.0)/55.0,2.0))
			var h: float=lerpf(bases[i],distant,smoothstep(0.0,80.0,d))
			var tint: Color=Color("#77845e").lerp(Color("#697b65"),smoothstep(15.0,130.0,d))
			vertices.append(Vector3(p.x,h,p.y))
			colors.append(tint.lerp(Color("#9a9c70"),0.25+0.15*broad))
	var stride: int=edge.size()
	for ring in range(RINGS.size()-1):
		for i in range(stride-1):
			var a: int=ring*stride+i
			var b: int=a+1
			var c: int=a+stride
			var d: int=c+1
			# The boundary runs north-east -> west -> south-east.
			indices.append_array(PackedInt32Array([a,b,d,a,d,c]))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		st.set_color(colors[index])
		st.add_vertex(vertices[index])
	st.index()
	st.generate_normals()
	return st.commit()

func water_anchor(listener: Vector3,legacy: Vector3) -> Vector3:
	if not ready: return legacy
	var row: Dictionary=cross_section(clampf(listener.z,TERRAIN.MIN_Z,TERRAIN.MAX_Z))
	if row.is_empty(): return legacy
	var creek:=Vector3(row.x,row.y,clampf(listener.z,TERRAIN.MIN_Z,TERRAIN.MAX_Z))
	var cd: float=listener.distance_to(creek)
	var ld: float=listener.distance_to(legacy)
	# Both voices would be inaudible at the switching boundary. Hysteresis
	# avoids repeatedly jumping the existing spatial voice on the crossing.
	if river_choice=="legacy" and cd+4.0<ld: river_choice="creek"
	elif river_choice=="creek" and ld+4.0<cd: river_choice="legacy"
	return creek if river_choice=="creek" else legacy

func road_distance(p: Vector2) -> float:
	var distance: float=3.0
	for row in roads.get(Vector2i((p/CELL).floor()),[]):
		var q: Vector2=Geometry2D.get_closest_point_to_segment(p,row.a,row.b)
		distance=minf(distance,p.distance_to(q)-float(row.width))
	return distance

func district_mix(p: Vector2,season: Vector4) -> Vector3:
	var total:=Vector3.ZERO
	var weight: float=0.0
	for row in districts:
		var rect: Rect2=row.rect
		var closest: Vector2=p.clamp(rect.position,rect.end)
		var w: float=1.0-smoothstep(0.0,12.0,p.distance_to(closest))
		if w<=0.0: continue
		var profile: Vector3=DISTRICT_MIX.get(row.id,Vector3.ONE)
		total+=profile*w
		weight+=w
	var value: Vector3=total/maxf(1.0,weight)+Vector3.ONE*maxf(0.0,1.0-weight)
	var seam: float=smoothstep(0.0,12.0,-98.0-p.x)
	value=Vector3.ONE.lerp(value,seam)
	value.y*=lerpf(1.0,0.40,season.z*seam)
	value.z*=lerpf(1.0,0.22,season.z*seam)
	return value.clamp(Vector3.ZERO,Vector3(1.3,1.0,1.0))

func surface(p: Vector2,wet: float,snow: float) -> String:
	if snow>0.45 and road_distance(p)>0.25: return "snow"
	if road_distance(p)<0.42: return "dirt"
	if wet>0.6 and absf(p.x-float(land.call("creek_x",p.y)))<5.0: return "mud"
	return "grass"

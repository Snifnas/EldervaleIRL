extends RefCounted
## Deterministic native annex landscape. Catalogue is independent of streaming;
## actor collision and plot/road clearance are authoritative even unloaded.
const DATA="res://data/ae8_landscape.json"
const HF=preload("res://hf1_ground_models.gd")
const PLANTS=preload("res://hf1_trees.gd")
const CELL: float=16.0
const INDEX: float=4.0
const WIND_MARGIN: float=0.25
var ready: bool=false
var land: RefCounted
var districts: RefCounted
var profiles: Dictionary={}
var rows: Dictionary={}
var blockers: Dictionary={}
var protected: Dictionary={}
var spacing: Dictionary={}
var assets: Dictionary={}
var errors: Array[String]=[]
var plant_bank: RefCounted
var total: int=0
var counts: Dictionary={}
var seed_value: int=8126
var limits: Dictionary={}
var glades: Array=[]
var palettes: Dictionary={}

static func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))

static func _cell(p: Vector2,step: float) -> Vector2i:
	return Vector2i((p/step).floor())

func _rand(x: int,z: int,salt: int) -> float:
	var n: int=posmod(x*73856093 ^ z*19349663 ^ (salt+seed_value)*83492791,2147483647)
	n=posmod(n*48271+17,2147483647)
	return float(n)/2147483647.0

func configure(terrain: RefCounted,plan: RefCounted,roads: RefCounted,bank: RefCounted) -> bool:
	ready=false
	land=terrain
	districts=plan
	plant_bank=bank
	rows.clear()
	blockers.clear()
	protected.clear()
	spacing.clear()
	assets.clear()
	errors.clear()
	counts.clear()
	total=0
	if not terrain.get("ready") or not plan.get("ready") or not roads.get("ready"): return false
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1: return false
	seed_value=int(raw.seed)
	limits=raw.limits
	palettes=raw.palettes
	glades=raw.glades
	for kind in raw.families:
		var spec: Dictionary=raw.families[kind]
		var dim:=Vector3(float(spec.size[0]),float(spec.size[1]),float(spec.size[2]))
		var target:=AABB(Vector3(-dim.x*0.5,0,-dim.z*0.5),dim)
		var near: ArrayMesh
		var far: ArrayMesh
		if spec.bank=="scan":
			near=HF.fit(str(spec.id),target)
			far=near
		else:
			var box:=BoxMesh.new()
			box.size=dim
			var shape:=ArrayMesh.new()
			# Only an AABB reference for the artist fitter; never rendered.
			var arrays: Array=box.surface_get_arrays(0)
			var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for i in range(points.size()): points[i].y+=dim.y*0.5
			arrays[Mesh.ARRAY_VERTEX]=points
			shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			near=plant_bank.call("fit",str(spec.id)+":ae8",[shape],false)
			far=plant_bank.call("fit",str(spec.id)+":ae8",[shape],true)
		if near==null or far==null:
			errors.append("missing artist family "+str(kind))
			continue
		var bounds: AABB=near.get_aabb().merge(far.get_aabb())
		var radius: float=Vector2(maxf(absf(bounds.position.x),absf(bounds.end.x)),maxf(absf(bounds.position.z),absf(bounds.end.z))).length()
		var trunk: float=0.0
		if spec["class"]=="tree":
			# Derive trunk/low branch obstacle from actual fitted geometry.
			for i in range(near.get_surface_count()):
				for v in near.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					if v.y<=bounds.position.y+0.9: trunk=maxf(trunk,Vector2(v.x,v.z).length())
			trunk=clampf(trunk,0.12,radius)
		elif spec["class"]=="rock": trunk=radius
		assets[kind]={"near":near,"far":far,"bounds":bounds,"radius":radius,"collision":trunk,"class":spec["class"],"key":str(kind)+":0"}
	# Required core families: fail closed rather than show procedural substitutes.
	for key in ["oak","birch","willow","pine","rock","grass","fern","flowers"]:
		if not assets.has(key): return false
	for row in roads.get("links").values(): _protect_path(row)
	for row in plan.get("access"): _protect_path(row)
	# Reserve the entire precinct, including its canopy clearance and access.
	for plot in plan.get("plots").values():
		var extent: float=float(plot.reserve)
		_protect({"kind":"plot","plot":plot},Rect2(plot.point-Vector2.ONE*extent,Vector2.ONE*extent*2.0).grow(6.5))
	for cx in range(-12,-6):
		for cz in range(-7,7):
			var cell:=Vector2i(cx,cz)
			_populate(cell)
	ready=total>0 and total<=int(limits.global) and counts.get("tree",0)>30 and counts.get("cover",0)>150
	if not ready: errors.append("empty or over-budget annex catalogue")
	spacing.clear()
	return ready

func _protect(row: Dictionary,rect: Rect2) -> void:
	var lo: Vector2i=_cell(rect.position,INDEX)
	var hi: Vector2i=_cell(rect.end,INDEX)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not protected.has(key): protected[key]=[]
			protected[key].append(row)

func _protect_path(row: Dictionary) -> void:
	var points: PackedVector2Array=row.points
	for i in range(points.size()-1):
		var a: Vector2=points[i]
		var b: Vector2=points[i+1]
		var width: float=float(row.width)
		var rect:=Rect2(a,Vector2.ZERO)
		rect=rect.expand(b).grow(width+7.0)
		_protect({"kind":"path","a":a,"b":b,"width":width},rect)

func clearance(p: Vector2,radius: float,cover: bool=false) -> bool:
	if not p.is_finite() or not land.call("contains",p): return false
	if p.x-radius<-191.625+0.45 or p.x+radius>-105.0 or absf(p.y)+radius>97.5: return false
	if p.distance_to(Vector2(-110,32.5))<7.0+radius: return false
	var creek: float=absf(p.x-float(land.call("creek_x",p.y)))
	if creek<1.6+radius: return false
	for row in protected.get(_cell(p,INDEX),[]):
		if row.kind=="path":
			var q: Vector2=Geometry2D.get_closest_point_to_segment(p,row.a,row.b)
			if p.distance_to(q)<float(row.width)+radius+(0.22 if cover else 0.75): return false
		else:
			var plot: Dictionary=row.plot
			if plot.state=="precinct":
				var d: Vector2=p-plot.point
				var half: Vector2=plot.size*0.5+Vector2.ONE*0.85
				var distance: float=Vector2(maxf(0,absf(d.dot(plot.right))-half.x),maxf(0,absf(d.dot(plot.facing))-half.y)).length()
				if distance<radius+0.35: return false
			elif p.distance_to(plot.point)<float(plot.reserve)+radius+0.35: return false
	if not cover:
		for glade in glades:
			if p.distance_to(_v(glade.point))<float(glade.radius)+radius: return false
	return true

func _palette(p: Vector2) -> Dictionary:
	var district: Dictionary=districts.call("district_at",p)
	var d: float=absf(p.x-float(land.call("creek_x",p.y)))
	if d<5.0: return palettes.bank
	return palettes.get(str(district.get("id","wild")),palettes.wild)

func _populate(cell: Vector2i) -> void:
	var amount: Dictionary={"tree":0,"rock":0,"cover":0}
	var origin: Vector2=Vector2(cell)*CELL
	# Broad continuous density gradient; avoid aligned plantation rows.
	for pass_id in range(3):
		var category: String=["tree","rock","cover"][pass_id]
		var limit: int=int(limits[category+"s"] if category!="cover" else limits.cover)
		var grid: int=5 if pass_id==0 else 4 if pass_id==1 else 12
		var step: float=CELL/float(grid)
		for j in range(grid):
			for i in range(grid):
				if amount[category]>=limit or total>=int(limits.global): break
				var x: int=cell.x*grid+i
				var z: int=cell.y*grid+j
				var p: Vector2=origin+Vector2((i+0.12+0.76*_rand(x,z,pass_id*19+1))*step,(j+0.12+0.76*_rand(x,z,pass_id*19+2))*step)
				var palette: Dictionary=_palette(p)
				var noise: float=0.66+0.34*sin(p.x*0.23+p.y*0.12)*cos(p.y*0.20-p.x*0.11)
				if _rand(x,z,pass_id*19+3)>float(palette[category])*noise: continue
				var choices: Array=palette.trees if category=="tree" else palette.plants if category=="cover" else ["rock"]
				var kind: String=str(choices[mini(choices.size()-1,floori(_rand(x,z,pass_id*19+4)*choices.size()))])
				if not assets.has(kind): continue
				if kind=="reed" and absf(p.x-float(land.call("creek_x",p.y)))>6.0: continue
				var scale_value: float=lerpf(0.75,1.15,_rand(x,z,pass_id*19+5))
				var asset: Dictionary=assets[kind]
				var radius: float=float(asset.radius)*scale_value+(WIND_MARGIN if category=="tree" else 0.06)
				if not clearance(p,radius,category=="cover") or not land.call("candidate_walkable",p): continue
				if not _spaced(p,radius,category): continue
				var h: float=land.call("height",p)
				if not is_finite(h): continue
				var angle: float=_rand(x,z,pass_id*19+6)*TAU
				var basis:=Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale_value)
				var xf:=Transform3D(basis,Vector3(p.x,h-float(asset.bounds.position.y)*scale_value,p.y))
				var row: Dictionary={"kind":kind,"class":category,"point":p,"transform":xf,"radius":radius,"collision":float(asset.collision)*scale_value,"height":h}
				if not rows.has(cell): rows[cell]=[]
				rows[cell].append(row)
				amount[category]+=1
				counts[category]=int(counts.get(category,0))+1
				total+=1
				if category!="cover": _index_obstacle(row)
				_index_spacing(row)

func _spaced(p: Vector2,radius: float,category: String) -> bool:
	var c: Vector2i=_cell(p,INDEX)
	for z in range(c.y-2,c.y+3):
		for x in range(c.x-2,c.x+3):
			for row in spacing.get(Vector2i(x,z),[]):
				if category=="cover" and row["class"]!="cover":
					if p.distance_to(row.point)<float(row.collision)+radius+0.12: return false
				elif category=="cover" and row["class"]=="cover":
					if p.distance_to(row.point)<(float(row.radius)+radius)*0.45: return false
				elif row["class"]!="cover" and p.distance_to(row.point)<(float(row.radius)+radius)*0.72: return false
	return true

func _index_spacing(row: Dictionary) -> void:
	var key: Vector2i=_cell(row.point,INDEX)
	if not spacing.has(key): spacing[key]=[]
	spacing[key].append(row)

func _index_obstacle(row: Dictionary) -> void:
	var p: Vector2=row.point
	var radius: float=float(row.collision)+0.29
	var lo: Vector2i=_cell(p-Vector2.ONE*radius,INDEX)
	var hi: Vector2i=_cell(p+Vector2.ONE*radius,INDEX)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not blockers.has(key): blockers[key]=[]
			blockers[key].append(row)

func blocked(p: Vector2) -> bool:
	if not ready or not p.is_finite(): return false
	for row in blockers.get(_cell(p,INDEX),[]):
		var radius: float=float(row.collision)+0.29
		if p.distance_squared_to(row.point)<radius*radius: return true
	return false

func litter_allowed(p: Vector2) -> bool:
	return ready and clearance(p,0.15,true) and not blocked(p)

func cells_for_stream() -> Array:
	return rows.keys() if ready else []

func rows_for(cell: Vector2i) -> Array:
	return rows.get(cell,[]) if ready else []

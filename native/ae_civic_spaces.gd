extends RefCounted
## AE5: protected civic clearings on the existing terrain. No changes to
## exported anchors, gameplay gates, collision, elevation or route graph.
const DATA = "res://data/ae_civic_spaces.json"
const CELL: float = 4.0
const MAX_AREAS: int = 12
const MIN_RADIUS: float = 1.2
const STEP: float = 0.35
const GROUND_KEYS = ["rooms","mapObjects","people","questSites","curiosities","fountains","hubStructures","artisanSites","publicGreens"]
var areas: Array[Dictionary] = []
var rejected: Array[String] = []
var cells: Dictionary = {}
var revision_key: String = "ae5-none"
var protected_rows: Array[Dictionary] = []
var ready: bool = false

func configure(world: Node3D) -> bool:
	areas.clear()
	rejected.clear()
	cells.clear()
	protected_rows.clear()
	ready = false
	revision_key = "ae5-none"
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1: return false
	var definitions: Array = raw.get("areas",[])
	if definitions.is_empty() or definitions.size()>MAX_AREAS: return false
	var source: Dictionary=world.get("data")
	for key in GROUND_KEYS:
		var source_rows: Array=source.get(key,[])
		if key=="questSites": source_rows=preload("res://quest_footprints.gd").unique(source_rows)
		for row in source_rows:
			if not row is Dictionary or not row.has("x") or not row.has("z"): continue
			var p:=Vector2(float(row.x),float(row.z))
			if key=="artisanSites" and row.get("pre",false): p*=float(world.get("scale_factor"))
			var margin: float=0.5
			var half:=Vector2(float(row.get("w",0.0)),float(row.get("d",0.0)))*0.5
			var radius: float=float(row.get("r",0.6))
			protected_rows.append({"point":p,"half":half,"radius":radius,"margin":margin})
	var used: Dictionary={}
	for definition in definitions:
		var id: String=str(definition.get("id",""))
		var surface: String=str(definition.get("surface",""))
		if id.is_empty() or used.has(id) or surface not in ["cobble","gravel"]: return false
		used[id]=true
		var found: bool=false
		for candidate in definition.get("candidates",[]):
			if not candidate is Array or candidate.size()!=3: continue
			var center:=Vector2(float(candidate[0]),float(candidate[1]))
			var radius: float=float(candidate[2])
			# Small, deterministic reductions are permitted; no random search
			# or relocation of a protected feature to force a court to fit.
			for reduction in [0.0,0.2,0.4]:
				var r: float=radius-float(reduction)
				if not clear_area(world,center,r): continue
				var entry: Dictionary={"id":id,"district":str(definition.get("district","")),"surface":surface,"point":center,"radius":r}
				areas.append(entry)
				_index(entry)
				found=true
				break
			if found: break
		if not found: rejected.append(id)
	var signatures:=PackedStringArray()
	for area in areas:
		signatures.append("%s:%s:%0.2f:%0.2f:%0.2f"%[area.id,area.surface,area.point.x,area.point.y,area.radius])
	revision_key=str(raw.get("revision","ae5"))+":"+"|".join(signatures).sha256_text()
	ready=true
	return true

func clear_area(world: Node3D,center: Vector2,radius: float,check_overlap: bool=true) -> bool:
	if not center.is_finite() or not is_finite(radius) or radius<MIN_RADIUS or radius>3.0: return false
	# Openings must touch an existing authored path, not form isolated
	# plazas or cross into an adjacent progression-locked district.
	if float(world.call("road_distance",center.x,center.y))>radius-0.2: return false
	for row in protected_rows:
		var delta: Vector2=(row.point-center).abs()
		var half: Vector2=row.half
		var margin: float=float(row.margin)
		if half.x>0.0 and half.y>0.0:
			var outside:=Vector2(maxf(0.0,delta.x-half.x),maxf(0.0,delta.y-half.y))
			if outside.length()<radius+margin: return false
		elif delta.length()<radius+float(row.radius)+margin: return false
	if check_overlap:
		for area in areas:
			if center.distance_to(area.point)<radius+float(area.radius)+0.4: return false
	var field: RefCounted=world.get("terrain_geometry")
	if field==null: return false
	# Sample the interior and a complete circular perimeter, including
	# the player clearance margin. Never repaint water or a gated strip.
	var count: int=ceili(radius/STEP)
	for z in range(-count,count+1):
		for x in range(-count,count+1):
			var offset:=Vector2(x,z)*STEP
			if offset.length_squared()>radius*radius: continue
			if not _safe(world,field,center+offset): return false
	var perimeter: int=maxi(24,ceili(TAU*radius/STEP))
	for i in range(perimeter):
		var q: Vector2=center+Vector2.from_angle(TAU*float(i)/perimeter)*(radius+0.12)
		if not _safe(world,field,q): return false
	return true

static func _safe(world: Node3D,field: RefCounted,p: Vector2) -> bool:
	if world.call("gate",p)!="alderwick" or not world.call("physical_walkable",p): return false
	var bank: float=absf(p.x-float(world.call("river_x",p.y)))-float(world.get("river_width"))
	if bank<0.7: return false
	var normal: Vector3=field.call("normal_at",p.x,p.y)
	return normal.is_finite() and normal.y>=0.94

func _index(area: Dictionary) -> void:
	var p: Vector2=area.point
	var margin:=Vector2.ONE*float(area.radius)
	var lo:=Vector2i(((p-margin)/CELL).floor())
	var hi:=Vector2i(((p+margin)/CELL).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not cells.has(key): cells[key]=[]
			cells[key].append(area)

func at(p: Vector2) -> Dictionary:
	if not ready or not p.is_finite(): return {}
	var key:=Vector2i((p/CELL).floor())
	for area in cells.get(key,[]):
		if p.distance_squared_to(area.point)<=float(area.radius)*float(area.radius): return area
	return {}

func suppress_nature(kind: String,p: Vector2) -> bool:
	# Trees, roots, saplings, rocks and bushes may have solid footprints.
	# Preserve them and their exact artist models/seasonal transforms.
	return kind in ["grass","flowers"] and not at(p).is_empty()

func suppress_detail(kind: String,p: Vector2) -> bool:
	return kind in ["grass","twigs","moss","shale"] and not at(p).is_empty()

func apply_field(image: Image,edge: float) -> void:
	if not ready or image==null or edge<=0.0: return
	var width: int=image.get_width()
	var height: int=image.get_height()
	var pixel:=Vector2(2.0*edge/width,2.0*edge/height)
	var origin:=Vector2(-edge,-edge)
	# Paint only small bounded pixel rectangles into the EXISTING I4
	# material field. No additional sampler, mesh or per-frame shader work.
	for area in areas:
		var center: Vector2=area.point
		var r: float=float(area.radius)
		var lo:=Vector2i(((center-Vector2.ONE*r-origin)/pixel).floor())
		var hi:=Vector2i(((center+Vector2.ONE*r-origin)/pixel).ceil())
		for z in range(maxi(0,lo.y),mini(height-1,hi.y)+1):
			for x in range(maxi(0,lo.x),mini(width-1,hi.x)+1):
				var p: Vector2=origin+(Vector2(x,z)+Vector2.ONE*0.5)*pixel
				var d: float=p.distance_to(center)-r
				if d>=0.0: continue
				var previous: Color=image.get_pixel(x,z)
				var amount: float=1.0-smoothstep(-0.65,0.0,d)
				var target: float=clampf(0.5+d/4.0,0.0,1.0)
				var road: float=lerpf(previous.r,minf(previous.r,target),amount)
				# Only add cobble to the new court, never unpave existing roads.
				var paved: float=maxf(previous.g,amount) if area.surface=="cobble" else previous.g
				image.set_pixel(x,z,Color(road,paved,previous.b,previous.a))

func area_m2() -> float:
	var total: float=0.0
	for area in areas: total+=PI*float(area.radius)*float(area.radius)
	return total

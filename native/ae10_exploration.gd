extends RefCounted
## AE10: artist-only hidden compositions, local field notes and walkable trails.
## Separate from EX's persistent milestones; no gameplay or account writes.
const ART=preload("res://world_art.gd")
const HF=preload("res://hf_artist_models.gd")
const CELL=16.0
const INDEX=4.0
const SITES=[
	{"id":"ae10:survey_refuge","thread":"shelter","name":"The Unnumbered Refuge","anchor":Vector2(-178,-47),"radius":7.0,"hint":"A worn track leaves the western road near the southern ridge.","detail":"A cold hearth and a supply box mark a small shelter. A field note compares this arrangement with earlier frontier inventories, but the route and occupants remain uncertain.","props":[["FrontierHearth",1.3],["Crate",0.58]]},
	{"id":"ae10:woodland_boundary","thread":"boundaries","name":"The Broken Boundary","anchor":Vector2(-174,53),"radius":6.0,"hint":"Follow the quiet northern track beyond the woodland road.","detail":"A fragment of old masonry stands apart from the modern boundary. A sealed cask suggests the place was used for storage after its original purpose ended. Nothing here establishes why the boundary moved.","props":[["FrontierWall",1.65],["Barrel",0.55]]},
	{"id":"ae10:keepers_garden","thread":"stewards","name":"The Garden Without Names","anchor":Vector2(-132,58),"radius":8.0,"hint":"A small track turns away from the northern eastern-bank road.","detail":"A surviving stone gateway and a bench face the open grass rather than the road. The arrangement recalls the keepers' quiet resting places. No surviving inscription identifies who sat here.","props":[["FrontierGate",1.5],["Bench_1",1.15]]},
	{"id":"ae10:observation_station","thread":"alignment","name":"The Silent Meridian","anchor":Vector2(-122,-60),"radius":5.0,"hint":"A faint path branches from the southern eastern-bank road.","detail":"A bench and a weathered instrument crate face the hillside. Its placement recalls the older observation records. The alignment is not sufficient evidence of a signal.","props":[["Bench_1",1.15],["Crate",0.6]]}
]
var world: Node3D
var infra: RefCounted
var terrain: RefCounted
var plants: RefCounted
var districts: RefCounted
var ready: bool=false
var records: Dictionary={}
var cells: Dictionary={}
var obstacles: Dictionary={}
var errors: Array[String]=[]
var assets: Dictionary={}
var discovered: Dictionary={}
var roads: Array=[]

static func cell(p: Vector2,step: float=CELL) -> Vector2i:
	return Vector2i((p/step).floor())

func configure(source: Node3D) -> bool:
	ready=false
	records.clear()
	cells.clear()
	obstacles.clear()
	errors.clear()
	assets.clear()
	discovered.clear()
	roads.clear()
	world=source
	if not is_instance_valid(world): return false
	infra=world.get("infrastructure")
	terrain=world.get("annex")
	plants=world.get("annex_landscape")
	districts=world.get("district_plan")
	if not infra.get("ready") or not plants.get("ready") or not districts.get("ready"): return false
	for row in infra.get("links").values():
		if row.kind=="road": roads.append(row)
	for spec in SITES:
		var row: Dictionary=_locate(spec)
		if row.is_empty():
			errors.append(str(spec.id)+": missing safe artist composition or road approach")
			continue
		records[row.id]=row
		var key: Vector2i=cell(row.point)
		if not cells.has(key): cells[key]=[]
		cells[key].append(row.id)
		for prop in row.props: _index(prop)
	ready=not records.is_empty()
	return ready

func _asset(id: String,width: float) -> Dictionary:
	var key: String=id+":"+str(width)
	if assets.has(key): return assets[key]
	var bounds: AABB
	if ART.FRONTIER_ARCH.has(id):
		var mesh: ArrayMesh=ART.frontier_mesh(id)
		if mesh==null: return {}
		bounds=mesh.get_aabb()
	else:
		var packed: PackedScene=HF.for_prop(id)
		if packed==null: return {}
		var root: Node3D=packed.instantiate() as Node3D
		if root==null: return {}
		bounds=HF.bounds(root,true)
		root.free()
	if not HF.valid_box(bounds): return {}
	var factor: float=width/maxf(bounds.size.x,bounds.size.z)
	var dims: Vector3=bounds.size*factor
	var radius: float=Vector2(dims.x,dims.z).length()*0.5
	if not is_finite(radius) or radius<=0.0 or dims.y>4.0: return {}
	var row: Dictionary={"radius":radius,"size":dims}
	assets[key]=row
	return row

func _walk(p: Vector2) -> bool:
	if not p.is_finite() or absf(p.x-float(terrain.call("creek_x",p.y)))<2.6: return false
	if districts.call("reserved",p): return false
	if _blocked(p): return false
	for offset in [Vector2.ZERO,Vector2(0.25,0),Vector2(-0.25,0),Vector2(0,0.25),Vector2(0,-0.25)]:
		if infra.call("layer_pose","annex",p+offset).is_empty(): return false
	return true

func _prop(spec: Array,p: Vector2,angle: float,site: Dictionary,prior: Array) -> Dictionary:
	var id: String=spec[0]
	var width: float=spec[1]
	var asset: Dictionary=_asset(id,width)
	if asset.is_empty(): return {}
	var radius: float=asset.radius
	if p.distance_to(site.anchor)+radius>float(site.radius): return {}
	if not plants.call("clearance",p,radius+0.25,true): return {}
	if not _walk(p): return {}
	var y: float=terrain.call("height",p)
	for i in range(8):
		var edge: Vector2=p+Vector2.from_angle(float(i)*TAU/8.0)*(radius+0.12)
		if not _walk(edge) or absf(float(terrain.call("height",edge))-y)>0.26: return {}
	for old in prior:
		if p.distance_to(old.point)<radius+float(old.radius)+0.35: return {}
	return {"model":id,"point":p,"height":y,"width":width,"angle":angle,"radius":radius}

func route_safe(path: PackedVector2Array,props: Array) -> bool:
	if path.size()<2: return false
	for i in range(path.size()-1):
		var a: Vector2=path[i]
		var b: Vector2=path[i+1]
		var n: int=maxi(1,ceili(a.distance_to(b)/0.25))
		for j in range(n+1):
			var p: Vector2=a.lerp(b,float(j)/n)
			if not _walk(p): return false
			for prop in props:
				if p.distance_to(prop.point)<float(prop.radius)+0.45: return false
	return true

func _road_points(p: Vector2) -> Array:
	var result: Array=[]
	for road in roads:
		var points: PackedVector2Array=road.points
		for i in range(points.size()-1):
			var q: Vector2=Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1])
			var d: float=p.distance_to(q)
			if d<2.5 or d>21.0: continue
			result.append({"point":q,"distance":d,"road":road.id})
	result.sort_custom(func(a: Dictionary,b: Dictionary):return float(a.distance)<float(b.distance))
	return result

func _locate(spec: Dictionary) -> Dictionary:
	for item in spec.props:
		if _asset(str(item[0]),float(item[1])).is_empty(): return {}
	# Fixed finite search: favour glade centre, then evenly spaced candidates.
	for radius in [0.0,1.5,2.7,3.8]:
		if float(radius)>float(spec.radius)-1.0: continue
		for i in range(1 if radius==0.0 else 16):
			var p: Vector2=spec.anchor+Vector2.from_angle(float(i)*TAU/16.0)*float(radius)
			if not _walk(p) or not plants.call("clearance",p,0.35,true): continue
			for road in _road_points(p):
				var road_point: Vector2=road.point
				var direction: Vector2=(road_point-p).normalized()
				var side: Vector2=direction.orthogonal()
				for flip in [1.0,-1.0]:
					var props: Array=[]
					var a: Dictionary=_prop(spec.props[0],p-direction*1.65+side*float(flip)*0.75,atan2(direction.x,direction.y),spec,props)
					if a.is_empty(): continue
					props.append(a)
					var b: Dictionary=_prop(spec.props[1],p-direction*0.85-side*float(flip)*1.25,atan2(direction.x,direction.y)+0.35,spec,props)
					if b.is_empty(): continue
					props.append(b)
					var path:=PackedVector2Array([road_point,p])
					if not route_safe(path,props):
						# One bounded bend; no unverified teleport or gate bypass.
						var found: bool=false
						for bend in [2.0,-2.0,4.0,-4.0]:
							path=PackedVector2Array([road_point,(road_point+p)*0.5+side*float(bend),p])
							if route_safe(path,props):
								found=true
								break
						if not found: continue
					return {"id":spec.id,"thread":spec.thread,"name":spec.name,"hint":spec.hint,"detail":spec.detail,"point":p,"height":float(terrain.call("height",p)),"road":road.road,"route":path,"props":props}
	return {}

func _index(prop: Dictionary) -> void:
	var radius: float=float(prop.radius)+0.29
	var p: Vector2=prop.point
	var lo: Vector2i=cell(p-Vector2.ONE*radius,INDEX)
	var hi: Vector2i=cell(p+Vector2.ONE*radius,INDEX)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not obstacles.has(key): obstacles[key]=[]
			obstacles[key].append(prop)

func _blocked(p: Vector2) -> bool:
	for prop in obstacles.get(cell(p,INDEX),[]):
		var radius: float=float(prop.radius)+0.29
		if p.distance_squared_to(prop.point)<radius*radius: return true
	return false

func blocked(p: Vector2) -> bool:
	return ready and p.is_finite() and _blocked(p)

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if not ready: return out
	for row in records.values():
		var at: Vector2i=cell(row.point)
		out.append({"id":row.id,"key":"ae10_"+str(row.id),"x":at.x,"z":at.y,"ae10":true})
	return out

func trails() -> Array:
	var out: Array=[]
	if ready:
		for row in records.values(): out.append({"id":row.id,"kind":"road","points":row.route,"width":0.28})
	return out

func build(id: String) -> Node3D:
	if not ready or not records.has(id): return null
	var row: Dictionary=records[id]
	var group:=Node3D.new()
	group.name="AE10_"+id.replace(":","_")
	group.position=Vector3(row.point.x,row.height,row.point.y)
	for prop in row.props:
		var p: Vector2=prop.point
		var art: Node3D=ART.place(group,prop.model,Vector3(p.x-row.point.x,float(prop.height)-float(row.height),p.y-row.point.y),prop.width,prop.angle,Color.WHITE)
		if art.get_child_count()==0:
			group.free()
			return null
	group.set_meta("ae10_site",id)
	return group

func nearest(p: Vector2,loaded: Dictionary) -> Dictionary:
	if not ready: return {}
	var at: Vector2i=cell(p)
	var best: Dictionary={}
	var distance: float=2.65
	for z in range(-1,2):
		for x in range(-1,2):
			for id in cells.get(at+Vector2i(x,z),[]):
				if not loaded.has("ae10_"+str(id)): continue
				var row: Dictionary=records[id]
				var d: float=p.distance_to(row.point)
				if d<distance and route_safe(PackedVector2Array([p,row.point]),[]):
					best=row
					distance=d
	return best

func inspect(id: String) -> bool:
	if not ready or not records.has(id): return false
	discovered[id]=true
	return true

# AE9 flavour only: no hub offers, new milestones, or state writes.
func resident_hint(id: String) -> String:
	var mapping: Dictionary={"ae9:lodge_warden":"ae10:survey_refuge","ae9:harvest_steward":"ae10:keepers_garden","ae9:observatory_keeper":"ae10:woodland_boundary","ae9:collegium_keeper":"ae10:observation_station"}
	var site: String=str(mapping.get(id,""))
	if not ready or not records.has(site) or discovered.has(site): return ""
	return str(records[site].hint)

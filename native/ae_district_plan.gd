extends RefCounted
## AE6: spatial reservations, not new gameplay regions or occupied buildings.
## Shared coordinates for future architecture, vegetation, routes and atlas.
const DATA="res://data/ae_districts.json"
const CELL: float=16.0
const SETBACK: float=0.85
const ACCESS_HALF: float=0.55
const MAX_RELIEF: float=1.15
const MAX_PLOTS: int=40
const MAX_DISTRICTS: int=12
var ready: bool=false
var districts: Dictionary={}
var plots: Dictionary={}
var cells: Dictionary={}
var access: Array[Dictionary]=[]
var errors: Array[String]=[]
var revision: String=""

func configure(land: RefCounted,roads: RefCounted) -> bool:
	ready=false
	districts.clear()
	plots.clear()
	cells.clear()
	access.clear()
	errors.clear()
	if land==null or roads==null or not land.get("ready") or not roads.get("ready"): return false
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("sector")!="western_annex" or raw.get("state")!="reserved": return false
	revision=str(raw.get("revision",""))
	if not raw.get("districts") is Array or raw.districts.size()<1 or raw.districts.size()>MAX_DISTRICTS: return false
	var road_links: Dictionary=roads.get("links")
	for row in raw.get("districts",[]):
		var id: String=str(row.get("id",""))
		var bounds: Array=row.get("bounds",[])
		if id.is_empty() or districts.has(id) or bounds.size()!=4: return false
		var rect:=Rect2(Vector2(float(bounds[0]),float(bounds[1])),Vector2(float(bounds[2])-float(bounds[0]),float(bounds[3])-float(bounds[1])))
		if not rect.has_area() or not land.call("contains",rect.position) or not land.call("contains",rect.end): return false
		for other in districts.values():
			if rect.intersects(other.rect): return false
		var district: Dictionary={"id":id,"name":str(row.name),"style":str(row.style),"rect":rect,"plots":[],"roads":row.roads}
		for link in row.roads:
			if not road_links.has(link) or road_links[link].kind!="road": return false
		districts[id]=district
		for definition in row.plots:
			if plots.size()>=MAX_PLOTS: return false
			var plot: Dictionary=_resolve_plot(definition,district,land,road_links)
			if plot.is_empty():
				errors.append(str(definition.get("id","unknown")))
				continue
			if plots.has(plot.id): return false
			plots[plot.id]=plot
			district.plots.append(plot.id)
	# Validate all pairwise reservation and frontage interactions before
	# exposing any plan. Empty lots remain walkable, never phantom colliders.
	var records: Array=plots.values()
	for i in range(records.size()):
		var p: Dictionary=records[i]
		for j in range(i+1,records.size()):
			var q: Dictionary=records[j]
			if p.point.distance_to(q.point)<float(p.reserve)+float(q.reserve)+1.0-0.001:
				errors.append("overlap:"+p.id+"/"+q.id)
			if p.point.distance_to(Geometry2D.get_closest_point_to_segment(p.point,q.door,q.frontage))<float(p.reserve)+0.4-0.001 or q.point.distance_to(Geometry2D.get_closest_point_to_segment(q.point,p.door,p.frontage))<float(q.reserve)+0.4-0.001:
				errors.append("frontage:"+p.id+"/"+q.id)
	if not errors.is_empty() or districts.size()!=raw.districts.size() or plots.size()<1: return false
	for p in records:
		_index(p)
		access.append({"id":p.id,"kind":"road","points":PackedVector2Array([p.door,p.frontage]),"width":ACCESS_HALF})
	ready=true
	return true

func adopt_complete(survey: RefCounted) -> bool:
	# Atomic offline substitution after the independent CB1/CB2 checks. The
	# original district file remains the rollback and legacy release plan.
	if not ready or survey==null or not survey.get("ready"): return false
	var next: Dictionary=survey.get("lots").duplicate(true)
	var sites: Dictionary=survey.get("sites")
	if next.size()+sites.size()!=plots.size(): return false
	for site in sites.values():
		if not plots.has(site.id) or next.has(site.id): return false
		var old: Dictionary=plots[site.id]
		var row: Dictionary=site.duplicate(true)
		row.merge({"state":"precinct","use":old.use,"style":old.style,"reserve":site.size.length()*0.5+SETBACK,"door":site.entry,"foundation_y":site.base,"yaw":atan2(site.facing.x,site.facing.y)},true)
		next[site.id]=row
	for id in plots:
		if not next.has(id): return false
	plots=next
	cells.clear()
	access.clear()
	for p in plots.values():
		_index(p)
		var path:=PackedVector2Array([p.door,p.frontage])
		if p.state=="precinct": path=PackedVector2Array([p.door,p.outside,p.frontage])
		access.append({"id":p.id,"kind":"road","points":path,"width":ACCESS_HALF})
	revision+=":cb2"
	return true

func _resolve_plot(row: Dictionary,district: Dictionary,land: RefCounted,roads: Dictionary) -> Dictionary:
	var id: String=str(row.get("id",""))
	if not id.begins_with(str(district.id)+"_") or str(row.get("use","")).is_empty(): return {}
	var center: Array=row.get("center",[])
	var dims: Array=row.get("size",[])
	if center.size()!=2 or dims.size()!=2: return {}
	var p:=Vector2(float(center[0]),float(center[1]))
	var size:=Vector2(float(dims[0]),float(dims[1]))
	if not p.is_finite() or not size.is_finite() or minf(size.x,size.y)<3.0 or maxf(size.x,size.y)>8.0: return {}
	var reserve: float=size.length()*0.5+SETBACK
	var rect: Rect2=district.rect
	if not rect.grow(-reserve).has_point(p): return {}
	if p.distance_to(Vector2(-110,32.5))<reserve+5.0: return {}
	var nearest: Dictionary={}
	var distance: float=INF
	for link in roads.values():
		var points: PackedVector2Array=link.points
		for i in range(points.size()-1):
			var q: Vector2=Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1])
			var d: float=p.distance_to(q)-float(link.width)
			if d<distance:
				distance=d
				nearest={"id":link.id,"point":q}
	if nearest.is_empty() or nearest.id not in district.roads or distance<reserve+0.4-0.001: return {}
	var frontage: Vector2=nearest.point
	if p.distance_to(frontage)>15.001: return {}
	var facing: Vector2=(frontage-p).normalized()
	var right:=Vector2(-facing.y,facing.x)
	var lo: float=INF
	var hi: float=-INF
	# Sample the complete padded footprint, including both far edges.
	var samples_x: int=ceili((size.x+1.2)/0.40)
	var samples_z: int=ceili((size.y+1.2)/0.40)
	for z in range(samples_z+1):
		for x in range(samples_x+1):
			var u: float=lerpf(-size.x*0.5-0.6,size.x*0.5+0.6,float(x)/samples_x)
			var v: float=lerpf(-size.y*0.5-0.6,size.y*0.5+0.6,float(z)/samples_z)
			var q: Vector2=p+right*u+facing*v
			if not _safe(land,q,7.0): return {}
			var y: float=float(land.call("height",q))
			if not is_finite(y): return {}
			lo=minf(lo,y)
			hi=maxf(hi,y)
	if hi-lo>MAX_RELIEF: return {}
	var door: Vector2=p+facing*(size.y*0.5+0.4)
	var count: int=ceili(door.distance_to(frontage)/0.22)
	for i in range(count+1):
		var q: Vector2=door.lerp(frontage,float(i)/maxi(1,count))
		for offset in [-ACCESS_HALF,0.0,ACCESS_HALF]:
			if not _safe(land,q+right*float(offset),5.0): return {}
	return {"id":id,"district":district.id,"style":district.style,"use":str(row.use),"state":"vacant","point":p,"size":size,"reserve":reserve,"facing":facing,"yaw":atan2(facing.x,facing.y),"door":door,"frontage":frontage,"road":nearest.id,"foundation_y":(lo+hi)*0.5,"relief":hi-lo}

static func _safe(land: RefCounted,p: Vector2,creek_buffer: float) -> bool:
	if not land.call("candidate_walkable",p): return false
	var creek: float=-157.0+5.0*sin(p.y*0.043)+2.0*sin(p.y*0.091)
	return absf(p.x-creek)>=creek_buffer

func _index(plot: Dictionary) -> void:
	var p: Vector2=plot.point
	var r:=Vector2.ONE*float(plot.reserve)
	var lo:=Vector2i(((p-r)/CELL).floor())
	var hi:=Vector2i(((p+r)/CELL).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not cells.has(key): cells[key]=[]
			cells[key].append(plot.id)

func district_at(p: Vector2) -> Dictionary:
	if not ready or not p.is_finite(): return {}
	for district in districts.values():
		if district.rect.has_point(p): return district
	return {}

func plot_at(p: Vector2) -> Dictionary:
	if not ready or not p.is_finite(): return {}
	var cell:=Vector2i((p/CELL).floor())
	for id in cells.get(cell,[]):
		var plot: Dictionary=plots[id]
		if plot.state=="precinct":
			var delta: Vector2=p-plot.point
			var extent: Vector2=plot.size*0.5+Vector2.ONE*SETBACK
			if absf(delta.dot(plot.right))<=extent.x and absf(delta.dot(plot.facing))<=extent.y: return plot
		elif p.distance_squared_to(plot.point)<=float(plot.reserve)*float(plot.reserve): return plot
	return {}

func reserved(p: Vector2) -> bool:
	return not plot_at(p).is_empty()

func footprint_area() -> float:
	var area: float=0.0
	for plot in plots.values(): area+=plot.size.x*plot.size.y
	return area

func access_length() -> float:
	var length: float=0.0
	for row in access:
		for j in range(row.points.size()-1): length+=row.points[j].distance_to(row.points[j+1])
	return length

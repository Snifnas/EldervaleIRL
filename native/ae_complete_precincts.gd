extends RefCounted
## CB1 staging only. CB2 must explicitly adopt this survey.
const SITE_DATA="res://data/ae7b_precincts.json"
const GEOMETRY_DATA="res://data/ae7b_complete_geometry.json"
const SOURCE_MANIFEST="res://assets/ae7b_complete/manifest.json"
const SETBACK: float=0.85
var ready: bool=false
var sites: Dictionary={}
var lots: Dictionary={}
var geometry: Dictionary={}
var errors: Array[String]=[]

static func v2(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))

static func v3(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func configure(land: RefCounted,district_plan: RefCounted,infra: RefCounted) -> bool:
	ready=false
	sites.clear()
	lots.clear()
	geometry.clear()
	errors.clear()
	if land==null or district_plan==null or infra==null or not district_plan.get("ready") or not infra.get("ready"): return false
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(SITE_DATA))
	var geom: Variant=JSON.parse_string(FileAccess.get_file_as_string(GEOMETRY_DATA))
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(SOURCE_MANIFEST))
	if not raw is Dictionary or not geom is Dictionary or not manifest is Dictionary: return false
	if raw.get("state")!="survey-only" or geom.get("state")!="survey-only" or manifest.get("state")!="selected-source-bank" or manifest.get("license")!="CC0-1.0": return false
	geometry=geom.get("models",{})
	var source: Dictionary={}
	for row in manifest.get("models",[]): source[row.id]=row
	var original: Dictionary=district_plan.get("plots")
	var districts: Dictionary=district_plan.get("districts")
	var roads: Dictionary=infra.get("links")
	lots=original.duplicate(true)
	var occupied: Dictionary={}
	var building_data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/ae_buildings.json"))
	if not building_data is Dictionary: return false
	for row in building_data.get("buildings",[]): occupied[row.plot]=true
	for row in raw.get("sites",[]):
		var id: String=str(row.id)
		var model: String=str(row.model)
		if not lots.has(id) or not geometry.has(model) or not source.has(model) or sites.has(id): return false
		if source[model].get("sha256")!=geometry[model].get("sha256") or source[model].get("license")!="CC0-1.0": return false
		if lots[id].district!=row.district: return false
		var resolved: Dictionary=_resolve(row,geometry[model],districts[row.district],land,roads)
		if resolved.is_empty():
			errors.append("precinct:"+id)
			return false
		sites[id]=resolved
		lots.erase(id)
	# Relocate only specified vacant reservations, using the authoritative AE6 resolver.
	for row in raw.get("relocations",[]):
		var id: String=str(row.id)
		if not lots.has(id) or occupied.has(id) or lots[id].point.distance_to(v2(row.from))>0.001: return false
		var old: Dictionary=lots[id]
		var moved: Dictionary=district_plan.call("_resolve_plot",{"id":id,"center":row.to,"size":[old.size.x,old.size.y],"use":old.use},districts[old.district],land,roads)
		if moved.is_empty():
			errors.append("relocation:"+id)
			return false
		lots[id]=moved
	var records: Array=lots.values()
	for i in range(records.size()):
		var p: Dictionary=records[i]
		for j in range(i+1,records.size()):
			var q: Dictionary=records[j]
			if p.point.distance_to(q.point)<float(p.reserve)+float(q.reserve)+1.0-0.001 or _segment_distance(p.point,q.door,q.frontage)<float(p.reserve)+0.4-0.001 or _segment_distance(q.point,p.door,p.frontage)<float(q.reserve)+0.4-0.001:
				errors.append("ordinary overlap:"+p.id+"/"+q.id)
		for site in sites.values():
			if rect_distance(p.point,site)<float(p.reserve)+1.0-0.001 or _segment_distance(p.point,site.entry,site.outside)<float(p.reserve)+0.4-0.001 or _segment_distance(p.point,site.outside,site.frontage)<float(p.reserve)+0.4-0.001:
				errors.append("precinct overlap:"+site.id+"/"+p.id)
			var n: int=maxi(1,ceili(p.door.distance_to(p.frontage)/0.22))
			for j in range(n+1):
				if rect_distance(p.door.lerp(p.frontage,float(j)/n),site)<0.4-0.001:
					errors.append("precinct frontage:"+site.id+"/"+p.id)
					break
	if not errors.is_empty() or sites.size()!=2 or lots.size()+sites.size()!=original.size(): return false
	if sites.values()[0].district==sites.values()[1].district: return false
	ready=true
	return true

static func _segment_distance(p: Vector2,a: Vector2,b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

static func nearest_road(p: Vector2,roads: Dictionary) -> Dictionary:
	var best: Dictionary={}
	var distance: float=INF
	for road in roads.values():
		var points: PackedVector2Array=road.points
		for i in range(points.size()-1):
			var q: Vector2=Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1])
			var d: float=p.distance_to(q)-float(road.width)
			if d<distance:
				distance=d
				best={"id":road.id,"kind":road.kind,"point":q,"distance":d}
	return best

static func rect_distance(p: Vector2,site: Dictionary) -> float:
	var d: Vector2=p-site.point
	var half: Vector2=site.size*0.5+Vector2.ONE*SETBACK
	return Vector2(maxf(0.0,absf(d.dot(site.right))-half.x),maxf(0.0,absf(d.dot(site.facing))-half.y)).length()

static func _safe(land: RefCounted,p: Vector2,buffer: float) -> bool:
	return land.call("candidate_walkable",p) and absf(p.x-(-157.0+5.0*sin(p.y*0.043)+2.0*sin(p.y*0.091)))>=buffer

static func source_point(site: Dictionary,p: Vector2) -> Vector2:
	var delta: Vector2=p-site.source_center
	return site.point+site.right*delta.dot(site.source_right)+site.facing*delta.dot(site.source_normal)

func _resolve(row: Dictionary,model: Dictionary,district: Dictionary,land: RefCounted,roads: Dictionary) -> Dictionary:
	if float(row.get("scale",0.0))!=1.0: return {}
	var center: Vector2=v2(row.center)
	var forward: Vector2=v2(row.facing).normalized()
	var right:=Vector2(forward.y,-forward.x)
	var lo: Vector3=v3(model.bounds[0])
	var hi: Vector3=v3(model.bounds[1])
	var dims: Vector3=hi-lo
	var normal: Vector2=v2(model.normal)
	if not center.is_finite() or not is_equal_approx(normal.length(),1.0) or not dims.is_finite(): return {}
	var size:=Vector2(dims.z,dims.x)
	var rect: Rect2=district.rect
	for u in [-1.0,1.0]:
		for v in [-1.0,1.0]:
			var q: Vector2=center+right*float(u)*(size.x*0.5+SETBACK)+forward*float(v)*(size.y*0.5+SETBACK)
			if not rect.has_point(q): return {}
	var item: Dictionary={"id":row.id,"model":row.model,"district":row.district,"room":row.room,"name":row.name,"point":center,"size":size,"facing":forward,"right":right,"source_center":Vector2((lo.x+hi.x)*0.5,(lo.z+hi.z)*0.5),"source_normal":normal,"source_right":Vector2(normal.y,-normal.x),"source_bounds":AABB(lo,dims)}
	if rect_distance(Vector2(-110,32.5),item)<5.0: return {}
	var low: float=INF
	var high: float=-INF
	var nx: int=ceili((size.x+1.2)/0.4)
	var nz: int=ceili((size.y+1.2)/0.4)
	for z in range(nz+1):
		for x in range(nx+1):
			var p: Vector2=center+right*lerpf(-size.x*0.5-0.6,size.x*0.5+0.6,float(x)/nx)+forward*lerpf(-size.y*0.5-0.6,size.y*0.5+0.6,float(z)/nz)
			if not _safe(land,p,7.0) or float(nearest_road(p,roads).distance)<0.4: return {}
			var y: float=float(land.call("height",p))
			if not is_finite(y): return {}
			low=minf(low,y)
			high=maxf(high,y)
	if high-low>float(row.maxRelief): return {}
	var entry: Vector2=source_point(item,v2(model.entry))
	var lateral: float=(entry-center).dot(right)
	var outside: Vector2=center+right*lateral+forward*(size.y*0.5+0.8)
	var road: Dictionary=nearest_road(outside,roads)
	if road.id!=row.road or road.id not in district.roads or road.kind!="road": return {}
	var frontage: Vector2=road.point
	var length: float=entry.distance_to(outside)+outside.distance_to(frontage)
	if length<1.0 or length>float(model.checkedCorridorLength)+0.15: return {}
	var base: float=high+0.035
	var road_y: float=float(land.call("height",frontage))
	var grade: float=absf(base-road_y)/length
	if not is_finite(grade) or grade>0.30: return {}
	var points: Array[Vector2]=[entry,outside,frontage]
	var max_rise: float=0.0
	var traveled: float=0.0
	for j in range(2):
		var a: Vector2=points[j]
		var b: Vector2=points[j+1]
		var n: int=maxi(1,ceili(a.distance_to(b)/0.22))
		var lateral_axis: Vector2=(b-a).normalized().orthogonal()
		for i in range(n+1):
			var t: float=float(i)/n
			var height: float=lerpf(base,road_y,(traveled+a.distance_to(b)*t)/length)
			for offset in [-0.55,0.0,0.55]:
				var p: Vector2=a.lerp(b,t)+lateral_axis*float(offset)
				if not _safe(land,p,5.0): return {}
				max_rise=maxf(max_rise,height-float(land.call("height",p)))
		traveled+=a.distance_to(b)
	item.merge({"entry":entry,"outside":outside,"frontage":frontage,"road":row.road,"base":base,"bottom":low-0.18,"relief":high-low,"approach_length":length,"approach_grade":grade,"max_approach_rise":max_rise},true)
	return item

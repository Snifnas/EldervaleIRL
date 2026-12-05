extends RefCounted
## CB2: full-size original CC0 scenes, exact source-derived support and
## collision polygons. Only explicit offline Practice may activate.
const SURVEY=preload("res://ae_complete_precincts.gd")
const ROOM=preload("res://ae_complete_room.gd")
const HD=preload("res://architecture_hd.gd")
const DATA="res://data/ae7b_exterior_geometry.json"
const HALF: float=0.43
const RAIL_GAP: float=0.29
const MAX_GRADE: float=0.30
const CELL: float=16.0
var ready: bool=false
var survey:=SURVEY.new()
var records: Dictionary={}
var failed: Dictionary={}
var errors: Array[String]=[]
var land: RefCounted
var stone: Material
var timber: Material

func configure(terrain: RefCounted,districts: RefCounted,infra: RefCounted) -> bool:
	ready=false
	records.clear()
	failed.clear()
	errors.clear()
	land=terrain
	if not survey.configure(terrain,districts,infra):
		errors.append_array(survey.errors)
		return false
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("state")!="practice-exterior": return false
	var shapes: Dictionary=raw.get("models",{})
	for site in survey.sites.values():
		var id: String=str(site.model)
		var shape: Dictionary=shapes.get(id,{})
		if shape.get("sha256")!=survey.geometry[id].sha256 or not ResourceLoader.exists("res://assets/ae7b_complete/"+id+".glb"): return false
		var record: Dictionary=site.duplicate(true)
		record["supports"]=_polygons(shape.get("supports",[]))
		record["blockers"]=_polygons(shape.get("blockers",[]))
		record["blocker_bounds"]=_bounds(record.blockers)
		var radius: float=record.size.length()*0.5+5.0
		record["near_radius_squared"]=radius*radius
		if record.supports.is_empty() or record.blockers.is_empty(): return false
		record["source_floor_y"]=float(shape.floorY)
		record["approach_entry"]=site.entry+site.facing*float(shape.entryOffset)
		var room: Dictionary=ROOM.record_for(record,survey.geometry[id])
		record["room_record"]=room
		record["entry_ready"]=not room.is_empty()
		record["profile"]=_profile(record)
		if record.profile.is_empty():
			errors.append("approach profile:"+id)
			return false
		for point in record.profile.points:
			if point.distance_to(site.entry)<float(shape.entryOffset)-0.02: continue
			if _source_blocked(record,point):
				errors.append("source collision:"+id)
				return false
		records[site.room]=record
	ready=records.size()==2
	return ready

static func _polygons(rows: Array) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array]=[]
	for row in rows:
		var polygon:=PackedVector2Array()
		for value in row:
			var p:=SURVEY.v2(value)
			if not p.is_finite(): return []
			polygon.append(p)
		if polygon.size()<3 or polygon.size()>180 or Geometry2D.triangulate_polygon(polygon).is_empty(): return []
		result.append(polygon)
	return result

static func _bounds(polygons: Array) -> Array[Rect2]:
	var out: Array[Rect2]=[]
	for polygon in polygons:
		var bounds:=Rect2(polygon[0],Vector2.ZERO)
		for point in polygon: bounds=bounds.expand(point)
		out.append(bounds.grow(0.001))
	return out

static func _source(record: Dictionary,p: Vector2) -> Vector2:
	var delta: Vector2=p-record.point
	return record.source_center+record.source_right*delta.dot(record.right)+record.source_normal*delta.dot(record.facing)

static func _source_blocked(record: Dictionary,p: Vector2) -> bool:
	var q: Vector2=_source(record,p)
	for k in range(record.blockers.size()):
		if record.blocker_bounds[k].has_point(q) and Geometry2D.is_point_in_polygon(q,record.blockers[k]): return true
	return false

static func _path_point(record: Dictionary,distance: float) -> Vector2:
	var a: Vector2=record.entry
	var b: Vector2=record.outside
	var c: Vector2=record.frontage
	var first: float=a.distance_to(b)
	if distance<=first: return a.lerp(b,clampf(distance/maxf(first,0.001),0,1))
	return b.lerp(c,clampf((distance-first)/maxf(b.distance_to(c),0.001),0,1))

func _profile(record: Dictionary) -> Dictionary:
	var length: float=record.approach_length
	var count: int=ceili(length/0.24)
	var step: float=length/count
	var points:=PackedVector2Array()
	var heights:=PackedFloat32Array()
	var ground:=PackedFloat32Array()
	for i in range(count+1):
		var p: Vector2=_path_point(record,i*step)
		var side: Vector2=record.facing.orthogonal()
		var high: float=-INF
		for offset in [-HALF,0.0,HALF]:
			var q: Vector2=p+side*float(offset)
			var h: float=land.call("height",q)
			if not is_finite(h): return {}
			high=maxf(high,h)
		points.append(p)
		ground.append(high)
		heights.append(maxf(high+0.025,lerpf(float(record.base),float(land.call("height",record.frontage))+0.025,float(i)/count)))
	# Preserve the doorway threshold, ground support and smooth maximum grade.
	var road_y: float=float(land.call("height",record.frontage))+0.025
	heights[0]=maxf(heights[0],float(record.base))
	heights[count]=maxf(heights[count],road_y)
	for i in range(1,count+1): heights[i]=maxf(heights[i],heights[i-1]-MAX_GRADE*step)
	for i in range(count-1,-1,-1): heights[i]=maxf(heights[i],heights[i+1]-MAX_GRADE*step)
	if absf(heights[0]-float(record.base))>0.06 or absf(heights[count]-road_y)>0.14: return {}
	var rails:=PackedByteArray()
	rails.resize(count)
	for i in range(count):
		if absf(heights[i+1]-heights[i])>MAX_GRADE*step+0.001: return {}
		if maxf(heights[i]-ground[i],heights[i+1]-ground[i+1])>1.65: return {}
		rails[i]=1 if maxf(heights[i]-ground[i],heights[i+1]-ground[i+1])>0.43 and i*step>0.60 else 0
	return {"points":points,"heights":heights,"ground":ground,"rails":rails,"step":step,"length":length}

static func _near(record: Dictionary,p: Vector2) -> bool:
	return p.distance_squared_to(record.point)<float(record.near_radius_squared)

static func path_pose(record: Dictionary,p: Vector2) -> Dictionary:
	var best: float=INF
	var along: float=0.0
	var a: Vector2=record.entry
	var b: Vector2=record.outside
	var c: Vector2=record.frontage
	for i in range(2):
		var start: Vector2=a if i==0 else b
		var end: Vector2=b if i==0 else c
		var q: Vector2=Geometry2D.get_closest_point_to_segment(p,start,end)
		var d: float=p.distance_to(q)
		if d<best:
			best=d
			along=(a.distance_to(b) if i==1 else 0.0)+start.distance_to(q)
	var profile: Dictionary=record.profile
	var heights: PackedFloat32Array=profile.heights
	var step: float=profile.step
	var index: int=clampi(floori(along/step),0,heights.size()-2)
	var t: float=clampf(along/step-index,0,1)
	return {"distance":best,"along":along,"height":lerpf(heights[index],heights[index+1],t),"rail":bool(profile.rails[index])}

func blocked(p: Vector2) -> bool:
	if not ready or not p.is_finite(): return false
	for record in records.values():
		if failed.has(record.room) or not _near(record,p): continue
		if _source_blocked(record,p): return true
		var pose: Dictionary=path_pose(record,p)
		if pose.rail and pose.distance>HALF-RAIL_GAP and pose.distance<HALF+RAIL_GAP: return true
	return false

func surface_height(p: Vector2,ground_y: float) -> float:
	if not ready: return ground_y
	for record in records.values():
		if failed.has(record.room) or not _near(record,p): continue
		var pose: Dictionary=path_pose(record,p)
		if pose.distance<=HALF: return maxf(ground_y,float(pose.height))
	return ground_y

func pending_entry(p: Vector2,loaded: Dictionary) -> Dictionary:
	if not ready: return {}
	for record in records.values():
		if failed.has(record.room) or record.entry_ready or not loaded.has("ae7_"+str(record.id)): continue
		if p.distance_to(record.approach_entry)<1.65 and not blocked(p):
			return {"name":record.name,"point":record.approach_entry,"ready":false}
	return {}

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if not ready: return out
	for row in records.values():
		var cell:=Vector2i((row.point/CELL).floor())
		out.append({"key":"ae7_"+str(row.id),"x":cell.x,"z":cell.y,"kind":"annex_building","ae7":true,"id":row.room})
	return out

static func _local(record: Dictionary,p: Vector2,y: float) -> Vector3:
	var d: Vector2=p-record.point
	return Vector3(d.x,y-float(record.base),d.y)

static func _v(st: SurfaceTool,p: Vector3) -> void:
	st.set_uv(Vector2(p.x+p.y*0.43,p.z+p.y*0.43)*0.7)
	st.add_vertex(p)

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	_v(st,a);_v(st,b);_v(st,c)

static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_tri(st,a,b,c);_tri(st,a,c,d)

func _materials() -> bool:
	if stone==null: stone=HD.surface_material("stone_wall",Color("#81796a"),0.94)
	if timber==null: timber=HD.surface_material("timber",Color("#715438"),0.88)
	return stone!=null and timber!=null

func _foundation(root: Node3D,record: Dictionary) -> bool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for polygon in record.supports:
		var indices: PackedInt32Array=Geometry2D.triangulate_polygon(polygon)
		if indices.is_empty(): return false
		var top:=PackedVector3Array()
		var bottom:=PackedVector3Array()
		for q in polygon:
			var p: Vector2=SURVEY.source_point(record,q)
			top.append(_local(record,p,float(record.base)-0.015))
			bottom.append(_local(record,p,minf(float(record.bottom),float(land.call("height",p))-0.12)))
		for j in range(0,indices.size(),3):
			_tri(st,top[indices[j]],top[indices[j+1]],top[indices[j+2]])
		for j in range(top.size()):
			var k: int=(j+1)%top.size()
			_quad(st,top[j],top[k],bottom[k],bottom[j])
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.name="CB2_ArtistFootprintFoundation"
	node.mesh=st.commit()
	node.material_override=stone
	root.add_child(node)
	return node.mesh!=null

static func _rail_box(st: SurfaceTool,mesh: BoxMesh,a: Vector3,b: Vector3,width: float) -> void:
	var direction: Vector3=b-a
	if direction.length()<0.001: return
	var y: Vector3=direction.normalized()
	var seed: Vector3=Vector3.RIGHT if absf(y.dot(Vector3.RIGHT))<0.92 else Vector3.FORWARD
	var x: Vector3=seed.cross(y).normalized()
	var z: Vector3=x.cross(y).normalized()
	var basis:=Basis(x*width,y*direction.length(),z*width)
	st.append_from(mesh,0,Transform3D(basis,(a+b)*0.5))

func _approach(root: Node3D,record: Dictionary) -> bool:
	var profile: Dictionary=record.profile
	var points: PackedVector2Array=profile.points
	var heights: PackedFloat32Array=profile.heights
	var rails: PackedByteArray=profile.rails
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail:=SurfaceTool.new()
	rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	var rail_count: int=0
	for i in range(points.size()-1):
		var side: Vector2=(points[i+1]-points[i]).normalized().orthogonal()*HALF
		var a: Vector3=_local(record,points[i]-side,heights[i])
		var b: Vector3=_local(record,points[i]+side,heights[i])
		var c: Vector3=_local(record,points[i+1]+side,heights[i+1])
		var d: Vector3=_local(record,points[i+1]-side,heights[i+1])
		_quad(st,a,b,c,d)
		var bottom_y: float=float(record.bottom)-float(record.base)
		_quad(st,a,d,Vector3(d.x,bottom_y,d.z),Vector3(a.x,bottom_y,a.z))
		_quad(st,c,b,Vector3(b.x,bottom_y,b.z),Vector3(c.x,bottom_y,c.z))
		if rails[i]==1:
			for edge in [[a,d],[b,c]]:
				_rail_box(rail,box,edge[0]+Vector3.UP*0.84,edge[1]+Vector3.UP*0.84,0.075)
				if i%5==0 or i==0 or rails[i-1]==0:
					_rail_box(rail,box,edge[0],edge[0]+Vector3.UP*0.88,0.085)
				if i==rails.size()-1 or rails[i+1]==0:
					_rail_box(rail,box,edge[1],edge[1]+Vector3.UP*0.88,0.085)
				rail_count+=1
	st.generate_normals()
	var approach:=MeshInstance3D.new()
	approach.name="CB2_GradeAdaptedApproach"
	approach.mesh=st.commit()
	approach.material_override=stone
	root.add_child(approach)
	if rail_count>0:
		var railing:=MeshInstance3D.new()
		railing.name="CB2_ApproachRails"
		railing.mesh=rail.commit()
		railing.material_override=timber
		root.add_child(railing)
	return approach.mesh!=null

func build(id: String) -> Node3D:
	if not ready or not records.has(id) or failed.has(id): return null
	var record: Dictionary=records[id]
	var packed: PackedScene=load("res://assets/ae7b_complete/"+str(record.model)+".glb") as PackedScene
	if packed==null or not _materials():
		failed[id]=true
		return null
	var model: Node3D=packed.instantiate() as Node3D
	if model==null:
		failed[id]=true
		return null
	var root:=Node3D.new()
	root.name="CB2_"+str(record.id)
	root.position=Vector3(record.point.x,float(record.base),record.point.y)
	var x: Vector2=record.right*record.source_right.x+record.facing*record.source_normal.x
	var z: Vector2=record.right*record.source_right.y+record.facing*record.source_normal.y
	var basis:=Basis(Vector3(x.x,0,x.y),Vector3.UP,Vector3(z.x,0,z.y))
	var center: Vector2=record.source_center
	var holder:=Node3D.new()
	holder.name="CB2_OriginalArtistScene"
	holder.transform=Transform3D(basis,-(basis*Vector3(center.x,float(record.source_floor_y),center.y)))
	root.add_child(holder)
	holder.add_child(model)
	if not _foundation(root,record) or not _approach(root,record):
		root.free()
		failed[id]=true
		return null
	root.set_meta("ae7_artist",true)
	root.set_meta("cb2_complete_artist",true)
	root.set_meta("cb2_source",record.model)
	root.set_meta("ae7_plot",record.id)
	return root

func room_record(id: String) -> Dictionary:
	if not ready or not records.has(id) or failed.has(id) or not records[id].entry_ready: return {}
	return records[id].room_record

func nearest(p: Vector2,loaded: Dictionary) -> Dictionary:
	if not ready or not p.is_finite() or blocked(p): return {}
	for record in records.values():
		if not record.entry_ready or failed.has(record.room) or not loaded.has("ae7_"+str(record.id)): continue
		var pose: Dictionary=path_pose(record,p)
		if pose.distance<=HALF and pose.along>=0.48 and p.distance_to(record.approach_entry)<1.65:
			return {"name":record.name,"point":record.approach_entry,"room":room_record(record.room)}
	return {}

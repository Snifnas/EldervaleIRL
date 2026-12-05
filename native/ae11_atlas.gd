extends RefCounted
## AE11 expanded atlas and checked road routing. No gate or progression mutation.
const CELL: float=16.0
const TILE_RES: int=20
const MAX_TILES: int=84
const WEST:=Rect2(-191.625,-98.0,93.625,196.0)
const LEGACY:=Rect2(-98.0,-98.0,196.0,196.0)
const WORLD_EDGE: float=192.0
const WORLD_CENTER:=Vector2(-46.8125,0.0)
var world: Node3D
var infra: RefCounted
var land: RefCounted
var tiles: Dictionary={}
var tile_bounds: Dictionary={}
var graph:=AStar2D.new()
var graph_meta: Dictionary={}
var graph_built: bool=false
var graph_cells: Dictionary={}
var attachment_checks: int=0

static func available(source: Node3D) -> bool:
	return is_instance_valid(source) and source.has_method("ae4_live_available") and (bool(source.call("ae4_live_available")) or (bool(source.get("annex_practice")) and bool(source.get("infrastructure").call("preview_available"))))

func configure(source: Node3D) -> bool:
	if not available(source): return false
	if world==source and not tile_bounds.is_empty(): return true
	world=source
	infra=source.get("infrastructure")
	land=source.get("annex")
	tiles.clear()
	tile_bounds.clear()
	graph.clear()
	graph_meta.clear()
	graph_cells.clear()
	attachment_checks=0
	graph_built=false
	for z in range(-7,7):
		for x in range(-12,-6):
			var key:=Vector2i(x,z)
			var rect:=Rect2(Vector2(key)*CELL,Vector2.ONE*CELL).intersection(WEST)
			if rect.has_area(): tile_bounds[key]=rect
	return tile_bounds.size()<=MAX_TILES

func tile(key: Vector2i) -> Texture2D:
	if tiles.has(key): return tiles[key]
	if not tile_bounds.has(key): return null
	var rect: Rect2=tile_bounds[key]
	var image:=Image.create_empty(TILE_RES,TILE_RES,false,Image.FORMAT_RGBA8)
	for z in range(TILE_RES):
		for x in range(TILE_RES):
			var p: Vector2=rect.position+(Vector2(x,z)+Vector2.ONE*0.5)*rect.size/float(TILE_RES)
			var h: float=land.call("height",p)
			var creek: float=absf(p.x-float(land.call("creek_x",p.y)))
			var tint: Color=Color("#57704e").lerp(Color("#9c9b70"),clampf((h+1.0)/10.0,0.0,1.0))
			if creek<1.6: tint=Color("#657f7a")
			elif creek<3.0: tint=tint.lerp(Color("#807c60"),0.5)
			if fposmod(h,1.5)<0.13: tint=tint.darkened(0.13)
			image.set_pixel(x,z,tint)
	var texture:=ImageTexture.create_from_image(image)
	tiles[key]=texture
	return texture

static func goal_layer(source: Node3D,p: Vector2) -> String:
	if not p.is_finite() or not is_instance_valid(source): return ""
	if source.call("walkable",p): return "legacy"
	if available(source) and not source.get("infrastructure").call("layer_pose","annex",p).is_empty(): return "annex"
	return ""

static func destination(source: Node3D,p: Vector2) -> Variant:
	if not available(source) or not p.is_finite(): return null
	if p.x>=-98.0: return preload("res://navigation_preferences.gd").destination(source,p,float(source.get("play_edge")))
	if not WEST.has_point(p): return null
	var roads: RefCounted=source.get("infrastructure")
	if not roads.call("layer_pose","annex",p).is_empty(): return p
	for radius in [0.5,1.0,2.0,3.0]:
		for i in range(16):
			var q: Vector2=p+Vector2.from_angle(float(i)*TAU/16.0)*float(radius)
			if WEST.has_point(q) and not roads.call("layer_pose","annex",q).is_empty(): return q
	return null

func segment(a: Vector2,b: Vector2,layer: String) -> bool:
	if a.distance_to(b)>35.0: return false
	var count: int=maxi(1,ceili(a.distance_to(b)/0.28))
	var previous: Dictionary={}
	for i in range(count+1):
		var p: Vector2=a.lerp(b,float(i)/count)
		if layer=="annex" and absf(p.x-float(land.call("creek_x",p.y)))<2.6: return false
		var pose: Dictionary=infra.call("layer_pose",layer,p)
		if pose.is_empty(): return false
		if not previous.is_empty() and absf(float(pose.position.y)-float(previous.position.y))>0.32: return false
		previous=pose
	return true

func _node(p: Vector2,layer: String) -> int:
	var id: int=graph.get_available_point_id()
	graph.add_point(id,p)
	graph_meta[id]={"point":p,"layer":layer}
	var cell:=Vector2i((p/CELL).floor())
	if not graph_cells.has(cell): graph_cells[cell]=[]
	graph_cells[cell].append(id)
	return id

func _build_graph() -> void:
	if graph_built: return
	graph_built=true
	var portals: Dictionary={}
	var links: Dictionary=infra.get("links")
	for node_id in infra.get("nodes"):
		var row: Dictionary=infra.get("nodes")[node_id]
		portals[node_id]=_node(row.point,row.layer)
	for row in links.values():
		var layer: String=str(row.id) if row.kind=="deck" else "annex"
		if row.kind=="deck" and not infra.get("diagnostics").get(row.id,{}).get("portals_fit",false): continue
		var points: PackedVector2Array=row.points
		var previous: int=int(portals[row.a])
		for i in range(points.size()-1):
			var a: Vector2=points[i]
			var b: Vector2=points[i+1]
			var count: int=maxi(1,ceili(a.distance_to(b)/3.0))
			for j in range(1,count+1):
				var p: Vector2=a.lerp(b,float(j)/count)
				var endpoint: bool=i==points.size()-2 and j==count
				var next: int=int(portals[row.b]) if endpoint else _node(p,layer)
				if segment(graph.get_point_position(previous),p,layer): graph.connect_points(previous,next,true)
				previous=next
	# The shared endpoint is the only graph transition between layers.

func _attachments(p: Vector2,layer: String) -> Array:
	var result: Array=[]
	var centre:=Vector2i((p/CELL).floor())
	for z in range(-2,3):
		for x in range(-2,3):
			for id in graph_cells.get(centre+Vector2i(x,z),[]):
				var row: Dictionary=graph_meta[id]
				if row.layer!=layer: continue
				var d: float=p.distance_to(row.point)
				if d<=30.0: result.append({"id":id,"distance":d})
	result.sort_custom(func(a: Dictionary,b: Dictionary):return float(a.distance)<float(b.distance))
	var good: Array=[]
	for row in result:
		if good.size()>=4: break
		attachment_checks+=1
		if segment(p,graph.get_point_position(row.id),layer): good.append(row)
	return good

func route(start: Vector2,start_layer: String,goal: Vector2,end_layer: String) -> PackedVector2Array:
	var empty:=PackedVector2Array()
	if not is_instance_valid(world) or start_layer.is_empty() or end_layer.is_empty(): return empty
	if start_layer=="legacy" and end_layer=="legacy": return world.call("route",start,goal)
	if start_layer==end_layer and segment(start,goal,start_layer): return PackedVector2Array([start,goal])
	_build_graph()
	var rook: Vector2=infra.get("nodes").rookgate.point
	var a: Vector2=rook if start_layer=="legacy" else start
	var b: Vector2=rook if end_layer=="legacy" else goal
	var lead:=PackedVector2Array()
	var tail:=PackedVector2Array()
	if start_layer=="legacy":
		lead=world.call("route",start,rook)
		if lead.size()<2 and start.distance_to(rook)>0.25: return empty
	if end_layer=="legacy":
		tail=world.call("route",rook,goal)
		if tail.size()<2 and goal.distance_to(rook)>0.25: return empty
	var aid: int=graph.get_available_point_id()
	graph.add_point(aid,a)
	var bid: int=graph.get_available_point_id()
	graph.add_point(bid,b)
	for row in _attachments(a,start_layer): graph.connect_points(aid,int(row.id),true)
	for row in _attachments(b,end_layer): graph.connect_points(bid,int(row.id),true)
	var middle: PackedVector2Array=graph.get_point_path(aid,bid)
	graph.remove_point(aid)
	graph.remove_point(bid)
	if middle.size()<2: return empty
	var result:=PackedVector2Array()
	for part in [lead,middle,tail]:
		for point in part:
			if result.is_empty() or result[-1].distance_to(point)>0.01: result.append(point)
	return result

static func discovery_markers(source: Node3D) -> Array:
	var out: Array=[]
	if not available(source): return out
	var exploration: RefCounted=source.get("annex_exploration")
	for id in exploration.get("discovered"):
		var row: Dictionary=exploration.get("records").get(id,{})
		if not row.is_empty(): out.append(row)
	return out

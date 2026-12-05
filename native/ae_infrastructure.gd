extends RefCounted
## AE4 staged infrastructure. Raised and surface layers are explicit.
## Do not authorize gameplay using this survey graph. Live gate, position,
## collision and presence APIs remain unchanged until release acceptance.
const DATA = "res://data/ae_roads.json"
const SAMPLE: float = 0.45
const MAX_GRADE: float = 0.35
const CHUNK: float = 16.0
const POSE_CELL: float = 2.0
const ROAD_RES := Vector2i(256,512)
const ROAD_ORIGIN := Vector2(-191.625,-98.0)
const ROAD_SIZE := Vector2(93.625,196.0)
var world: Node3D
var annex: RefCounted
var nodes: Dictionary = {}
var links: Dictionary = {}
var indices: Dictionary = {}
var graph := AStar2D.new()
var ready: bool = false
var release_requested: bool = false
var diagnostics: Dictionary = {}
var bridge_material: StandardMaterial3D

func configure(source: Node3D,land: RefCounted) -> bool:
	world = source
	annex = land
	ready = false
	release_requested = false
	nodes.clear()
	links.clear()
	indices.clear()
	graph.clear()
	diagnostics.clear()
	if annex == null or not annex.get("ready"): return false
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("state")!="reserved": return false
	var policy: Dictionary = raw.get("liveRelease",{})
	release_requested = policy.get("enabled",false)==true and policy.get("revision")==1
	for row in raw.get("nodes",[]):
		var id: String = str(row.get("id",""))
		var p := Vector2(float(row.point[0]),float(row.point[1]))
		if id.is_empty() or nodes.has(id) or not p.is_finite(): return false
		if row.layer=="annex" and not annex.call("candidate_walkable",p): return false
		if row.layer=="legacy" and (world.call("gate",p)!="alderwick" or not world.call("physical_walkable",p)): return false
		if row.layer not in ["legacy","annex"]: return false
		var index: int = nodes.size()
		nodes[id] = {"point":p,"layer":row.layer}
		indices[id] = index
		graph.add_point(index,p)
	for row in raw.get("links",[]):
		var id: String = str(row.get("id",""))
		var a: String = str(row.get("a",""))
		var b: String = str(row.get("b",""))
		if id.is_empty() or links.has(id) or a==b or not nodes.has(a) or not nodes.has(b): return false
		var points := PackedVector2Array()
		for q in row.points:
			var p := Vector2(float(q[0]),float(q[1]))
			if not p.is_finite(): return false
			points.append(p)
		if points.size()<2 or points[0]!=nodes[a].point or points[-1]!=nodes[b].point: return false
		var width: float = float(row.halfWidth)
		if width<0.7 or width>1.3: return false
		var kind: String = str(row.kind)
		if kind not in ["road","deck"]: return false
		if kind=="road" and (nodes[a].layer!="annex" or nodes[b].layer!="annex"): return false
		var samples: Array[Dictionary] = _sample(points)
		if samples.size()<2: return false
		var record: Dictionary = {"id":id,"a":a,"b":b,"kind":kind,"width":width,"samples":samples,"points":points,"length":samples[-1].s}
		if kind=="road":
			if not _validate_road(record): return false
		else:
			if not _profile(record): return false
			_index_deck(record)
		links[id] = record
		graph.connect_points(indices[a],indices[b],true)
	if nodes.size()<2 or links.size()<1: return false
	for id in nodes:
		if graph.get_id_path(indices["rookgate"],indices[id]).is_empty(): return false
	ready = true
	return true

func _sample(points: PackedVector2Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var station: float = 0.0
	for j in range(points.size()-1):
		var a: Vector2 = points[j]
		var b: Vector2 = points[j+1]
		var length: float = a.distance_to(b)
		if length<0.1: return []
		var direction: Vector2 = (b-a)/length
		var count: int = ceili(length/SAMPLE)
		for k in range(count):
			var t: float = float(k)/count
			var p: Vector2 = a.lerp(b,t)
			var tangent: Vector2 = direction
			if k==0 and j>0: tangent = ((a-points[j-1]).normalized()+direction).normalized()
			if tangent.length_squared()<0.5: return []
			out.append({"p":p,"s":station+length*t,"side":Vector2(-tangent.y,tangent.x)})
		station += length
	var last: Vector2 = (points[-1]-points[-2]).normalized()
	out.append({"p":points[-1],"s":station,"side":Vector2(-last.y,last.x)})
	return out

func _ground(p: Vector2) -> float:
	if annex.call("contains",p): return float(annex.call("height",p))
	if world.get("sectors").contains_rendered(p): return float(world.call("height",p.x,p.y))
	return NAN

func _validate_road(row: Dictionary) -> bool:
	for sample in row.samples:
		for offset in [-1.0,0.0,1.0]:
			var p: Vector2 = sample.p+sample.side*float(offset)*float(row.width)
			if not annex.call("candidate_walkable",p): return false
	return true

func _profile(row: Dictionary) -> bool:
	var samples: Array = row.samples
	var total: float = float(row.length)
	var y := PackedFloat32Array()
	y.resize(samples.size())
	# Required deck heights are a clearance envelope over all three cross-
	# section samples. Ramp ends meet their authored portals; leave no
	# implicit fall-through between raised and surface layers.
	for i in range(samples.size()):
		var sample: Dictionary = samples[i]
		var p: Vector2 = sample.p
		var h: float = _ground(p)
		if not is_finite(h): return false
		var t: float = minf(float(sample.s),total-float(sample.s))
		var clearance: float = 0.08+0.80*smoothstep(0.0,9.0,t)
		var required: float = h+clearance
		for side in [-1.0,1.0]:
			var edge: float = _ground(p+sample.side*float(side)*float(row.width))
			if not is_finite(edge): return false
			# The threshold is raised only gradually in the ramp apron.
			required = maxf(required,lerpf(h,edge,smoothstep(0.0,2.0,t))+clearance)
		y[i] = required
	# Two linear sweeps construct the minimal Lipschitz majorant. This
	# avoids a sawtooth ramp and avoids any unbounded optimization loop.
	var grade: float = 0.30
	for i in range(1,y.size()):
		y[i] = maxf(y[i],y[i-1]-grade*(float(samples[i].s)-float(samples[i-1].s)))
	for i in range(y.size()-2,-1,-1):
		y[i] = maxf(y[i],y[i+1]-grade*(float(samples[i+1].s)-float(samples[i].s)))
	var start_delta: float = y[0]-_ground(samples[0].p)
	var end_delta: float = y[-1]-_ground(samples[-1].p)
	var max_slope: float = 0.0
	for i in range(y.size()):
		samples[i]["height"] = float(y[i])
		if i>0: max_slope = maxf(max_slope,absf(y[i]-y[i-1])/(float(samples[i].s)-float(samples[i-1].s)))
	# Expose clearance/portal feasibility separately. The staged geometry
	# may be inspected even if a portal needs a longer ramp; never silently
	# release an elevated endpoint or claim actual tree/asset clearance.
	diagnostics[row.id] = {"length":total,"max_grade":max_slope,"start_delta":start_delta,"end_delta":end_delta,"portals_fit":start_delta<=0.18 and end_delta<=0.18,"released":false}
	return max_slope<=MAX_GRADE

func route_between(start: String,goal: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not ready or not indices.has(start) or not indices.has(goal): return out
	var path: PackedInt64Array = graph.get_id_path(indices[start],indices[goal])
	for i in range(path.size()-1):
		var a: String = str(indices.find_key(path[i]))
		var b: String = str(indices.find_key(path[i+1]))
		var found: bool = false
		for row in links.values():
			if (row.a==a and row.b==b) or (row.a==b and row.b==a):
				out.append({"link":row.id,"from":a,"to":b,"layer":row.id if row.kind=="deck" else "annex","reverse":row.a!=a})
				found = true
				break
		if not found: return []
	return out

func _index_deck(row: Dictionary) -> void:
	var cells: Dictionary = {}
	var margin: Vector2 = Vector2.ONE*(float(row.width)+0.3)
	for i in range(row.samples.size()-1):
		var a: Vector2 = row.samples[i].p
		var b: Vector2 = row.samples[i+1].p
		var lo := Vector2i(((Vector2(minf(a.x,b.x),minf(a.y,b.y))-margin)/POSE_CELL).floor())
		var hi := Vector2i(((Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+margin)/POSE_CELL).floor())
		for z in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var key := Vector2i(x,z)
				if not cells.has(key): cells[key]=[]
				cells[key].append(i)
	row["pose_cells"] = cells

func deck_pose(id: String,p: Vector2) -> Dictionary:
	if not ready or not links.has(id) or not p.is_finite(): return {}
	var row: Dictionary = links[id]
	if row.kind!="deck": return {}
	var first: Vector2 = row.samples[0].p
	var last: Vector2 = row.samples[-1].p
	var begin_direction: Vector2 = row.samples[1].p-first
	var end_direction: Vector2 = last-row.samples[-2].p
	if (p-first).dot(begin_direction)<-0.00001 or (p-last).dot(end_direction)>0.00001: return {}
	var best: float = INF
	var result: Dictionary = {}
	var key := Vector2i((p/POSE_CELL).floor())
	for i in row.pose_cells.get(key,[]):
		var a: Dictionary = row.samples[i]
		var b: Dictionary = row.samples[i+1]
		var delta: Vector2 = b.p-a.p
		var t: float = (p-a.p).dot(delta)/delta.length_squared()
		if t<0.0 and i==0 or t>1.0 and i==row.samples.size()-2: continue
		t = clampf(t,0.0,1.0)
		var q: Vector2 = a.p+delta*t
		var d: float = p.distance_squared_to(q)
		if d<best:
			best = d
			result = {"height":lerpf(float(a.height),float(b.height),t),"station":lerpf(float(a.s),float(b.s),t)}
	if best>pow(float(row.width)-0.25,2.0): return {}
	return result

func portal_transition(node_id: String,deck_id: String,from_layer: String,to_layer: String,p: Vector2) -> bool:
	# The caller must additionally authorize the account and movement
	# segment. This geometric check never confers gameplay authorization.
	if not ready or not nodes.has(node_id) or not links.has(deck_id): return false
	var node: Dictionary = nodes[node_id]
	var row: Dictionary = links[deck_id]
	if row.kind!="deck" or node_id not in [row.a,row.b]: return false
	if not ((from_layer==node.layer and to_layer==deck_id) or (from_layer==deck_id and to_layer==node.layer)): return false
	if not diagnostics.get(deck_id,{}).get("portals_fit",false): return false
	return p.is_finite() and p.distance_to(node.point)<=0.55

static func release_requested_on_disk() -> bool:
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary: return false
	var policy: Dictionary=raw.get("liveRelease",{})
	return policy.get("enabled",false)==true and policy.get("revision")==1

func live_available() -> bool:
	return release_requested and preview_available() and diagnostics.get("creek_walk",{}).get("portals_fit",false)

func layer_pose(layer: String,p: Vector2) -> Dictionary:
	# Absolute metre coordinates, reconstructed locally; no client-supplied Y.
	if not ready or not p.is_finite(): return {}
	if layer in ["legacy","annex"]: return _surface_pose(layer,p)
	if layer not in ["rookgate_walk","creek_walk"]: return {}
	var deck: Dictionary=deck_pose(layer,p)
	if deck.is_empty() or not diagnostics.get(layer,{}).get("portals_fit",false): return {}
	return {"layer":layer,"position":Vector3(p.x,float(deck.height),p.y)}

func preview_available() -> bool:
	return ready and diagnostics.get("rookgate_walk",{}).get("portals_fit",false)

func _surface_pose(layer: String,p: Vector2) -> Dictionary:
	if layer=="legacy":
		if not world.call("walkable",p): return {}
		return {"layer":layer,"position":Vector3(p.x,float(world.call("walk_height",p)),p.y)}
	if layer=="annex" and annex.call("candidate_walkable",p):
		var environment: RefCounted=world.get("annex_environment")
		if environment!=null and environment.call("wet_surface",p): return {}
		var discoveries: RefCounted=world.get("annex_exploration")
		if discoveries!=null and discoveries.call("blocked",p): return {}
		var landscape: RefCounted=world.get("annex_landscape")
		if landscape!=null and landscape.get("ready") and landscape.call("blocked",p): return {}
		var buildings: RefCounted=world.get("annex_buildings")
		if buildings!=null and buildings.get("ready"):
			if buildings.call("blocked",p): return {}
			return {"layer":layer,"position":Vector3(p.x,float(buildings.call("surface_height",p)),p.y)}
		return {"layer":layer,"position":Vector3(p.x,float(annex.call("height",p)),p.y)}
	return {}

func preview_step(layer: String,from: Vector3,to: Vector2) -> Dictionary:
	# Player-only geometry. Callers must enforce either offline practice or
	# the checked-in live release policy; NPC/combat ground queries stay legacy.
	if not preview_available() or not from.is_finite() or not to.is_finite(): return {}
	var p := Vector2(from.x,from.z)
	if p.distance_to(to)>0.35: return {}
	if layer in ["legacy","annex"]:
		var old: Dictionary = _surface_pose(layer,p)
		if old.is_empty() or absf(from.y-float(old.position.y))>0.25: return {}
		for id in ["rookgate_walk","creek_walk"]:
			var row: Dictionary = links[id]
			for node_id in [row.a,row.b]:
				if not portal_transition(node_id,id,layer,id,p): continue
				var node: Dictionary = nodes[node_id]
				var entering: Vector2 = (row.samples[1].p-node.point).normalized() if node_id==row.a else (row.samples[-2].p-node.point).normalized()
				if (to-p).dot(entering)<=0.01 or to.distance_to(node.point)>0.85: continue
				var deck: Dictionary = deck_pose(id,to)
				if not deck.is_empty() and absf(float(deck.height)-from.y)<=0.32:
					return {"layer":id,"position":Vector3(to.x,float(deck.height),to.y)}
		var result: Dictionary = _surface_pose(layer,to)
		if result.is_empty() or _surface_pose(layer,p.lerp(to,0.5)).is_empty() or absf(float(result.position.y)-from.y)>0.35: return {}
		return result
	if layer not in ["rookgate_walk","creek_walk"]: return {}
	var current: Dictionary = deck_pose(layer,p)
	if current.is_empty() or absf(float(current.height)-from.y)>0.25: return {}
	var deck: Dictionary = deck_pose(layer,to)
	if not deck.is_empty() and not deck_pose(layer,p.lerp(to,0.5)).is_empty():
		return {"layer":layer,"position":Vector3(to.x,float(deck.height),to.y)}
	var row: Dictionary = links[layer]
	for node_id in [row.a,row.b]:
		var node: Dictionary = nodes[node_id]
		if not portal_transition(node_id,layer,layer,node.layer,p): continue
		var outward: Vector2 = (node.point-row.samples[1].p).normalized() if node_id==row.a else (node.point-row.samples[-2].p).normalized()
		if (to-p).dot(outward)<=0.01 or to.distance_to(node.point)>0.85: continue
		var surface: Dictionary = _surface_pose(node.layer,to)
		if not surface.is_empty() and absf(float(surface.position.y)-from.y)<=0.32: return surface
	return {}

func preview_height(layer: String,p: Vector2,fallback: float) -> float:
	if layer=="annex":
		var buildings: RefCounted=world.get("annex_buildings")
		var h: float=float(buildings.call("surface_height",p)) if buildings!=null and buildings.get("ready") else float(annex.call("height",p))
		return h if is_finite(h) else fallback
	var pose: Dictionary = deck_pose(layer,p)
	return float(pose.height) if not pose.is_empty() else fallback

func road_texture(extra: Array=[] ) -> ImageTexture:
	if not ready: return null
	var image := Image.create_empty(ROAD_RES.x,ROAD_RES.y,false,Image.FORMAT_R8)
	image.fill(Color(1.0,0.0,0.0))
	var pixel := ROAD_SIZE/Vector2(ROAD_RES)
	var rows: Array=links.values()
	rows.append_array(extra)
	for row in rows:
		if row.kind!="road": continue
		# Rasterize each short segment into its bounded pixel rectangle.
		for i in range(row.points.size()-1):
			var a: Vector2 = row.points[i]
			var b: Vector2 = row.points[i+1]
			var pad := Vector2.ONE*(float(row.width)+2.0)
			var lo := Vector2i(((Vector2(minf(a.x,b.x),minf(a.y,b.y))-pad-ROAD_ORIGIN)/pixel).floor())
			var hi := Vector2i(((Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+pad-ROAD_ORIGIN)/pixel).ceil())
			for z in range(maxi(0,lo.y),mini(ROAD_RES.y-1,hi.y)+1):
				for x in range(maxi(0,lo.x),mini(ROAD_RES.x-1,hi.x)+1):
					var p: Vector2 = ROAD_ORIGIN+(Vector2(x,z)+Vector2.ONE*0.5)*pixel
					var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-float(row.width)
					var v: float = clampf(0.5+d/4.0,0.0,1.0)
					if v<image.get_pixel(x,z).r: image.set_pixel(x,z,Color(v,0.0,0.0))
	return ImageTexture.create_from_image(image)

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not ready: return out
	var by_cell: Dictionary = {}
	for row in links.values():
		if row.kind!="deck": continue
		for i in range(row.samples.size()-1):
			var p: Vector2 = (row.samples[i].p+row.samples[i+1].p)*0.5
			var cell := Vector2i(floori(p.x/CHUNK),floori(p.y/CHUNK))
			if not by_cell.has(cell): by_cell[cell]=[]
			by_cell[cell].append([row.id,i])
	for cell in by_cell:
		out.append({"key":"ae4_crossing_%d_%d"%[cell.x,cell.y],"x":cell.x,"z":cell.y,"kind":"infrastructure","ae4":true,"pieces":by_cell[cell]})
	return out

static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	st.set_color(color)
	for v in [a,b,c,a,c,d]: st.add_vertex(v)

static func _beam(st: SurfaceTool,a: Vector3,b: Vector3,width: float,depth: float,color: Color) -> void:
	var direction: Vector3 = (b-a).normalized()
	if direction.length_squared()<0.5: return
	var side: Vector3 = direction.cross(Vector3.UP).normalized()
	if side.length_squared()<0.5: side=Vector3.RIGHT
	var up: Vector3 = side.cross(direction).normalized()
	side *= width*0.5
	up *= depth*0.5
	var p: Array[Vector3] = [a-side-up,a+side-up,a+side+up,a-side+up,b-side-up,b+side-up,b+side+up,b-side+up]
	_quad(st,p[0],p[1],p[2],p[3],color)
	_quad(st,p[7],p[6],p[5],p[4],color)
	_quad(st,p[0],p[4],p[5],p[1],color)
	_quad(st,p[1],p[5],p[6],p[2],color)
	_quad(st,p[2],p[6],p[7],p[3],color)
	_quad(st,p[3],p[7],p[4],p[0],color)

static func _edge(sample: Dictionary,side: float,width: float) -> Vector3:
	var p: Vector2 = sample.p+sample.side*side*width
	return Vector3(p.x,float(sample.height),p.y)

func mesh_for(record: Dictionary) -> ArrayMesh:
	if not ready: return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece in record.pieces:
		var row: Dictionary = links[piece[0]]
		var i: int = int(piece[1])
		var a: Dictionary = row.samples[i]
		var b: Dictionary = row.samples[i+1]
		var width: float = row.width
		var al: Vector3 = _edge(a,-1.0,width)
		var ar: Vector3 = _edge(a,1.0,width)
		var bl: Vector3 = _edge(b,-1.0,width)
		var br: Vector3 = _edge(b,1.0,width)
		var shade: float = 0.94+0.06*sin(float(a.s)*7.0)
		var timber: Color = Color("#8d7457")*shade
		var rim := Color("#564737")
		var down := Vector3.DOWN*0.18
		_quad(st,al,bl,br,ar,timber)
		_quad(st,ar+down,br+down,bl+down,al+down,rim)
		_quad(st,al+down,bl+down,bl,al,rim)
		_quad(st,ar,br,br+down,ar+down,rim)
		for edge in [[al,bl],[ar,br]]:
			var p: Vector3 = edge[0]
			var q: Vector3 = edge[1]
			_beam(st,p+Vector3.UP*0.95,q+Vector3.UP*0.95,0.10,0.13,rim)
			_beam(st,p+Vector3.UP*0.43,q+Vector3.UP*0.43,0.06,0.08,timber)
			if i==0 or floori(float(a.s)/2.0)!=floori(float(b.s)/2.0):
				_beam(st,p+down,p+Vector3.UP*1.04,0.13,0.13,rim)
		# Stage pillars at widely spaced points, not on old road/prop
		# footprints. Actual vegetation/mesh clearance still requires QA.
		if i>0 and floori(float(a.s)/6.0)!=floori(float(b.s)/6.0):
			var p: Vector2 = a.p
			var h: float = _ground(p)
			var deck: float = a.height
			if deck-h>0.6 and (annex.call("contains",p) or (not world.call("blocked",p) and float(world.call("road_distance",p.x,p.y))>1.5)):
				_beam(st,Vector3(p.x,h-0.1,p.y),Vector3(p.x,deck-0.1,p.y),0.38,0.38,Color("#70695c"))
	st.generate_normals()
	return st.commit()

func material() -> StandardMaterial3D:
	if bridge_material==null:
		bridge_material=StandardMaterial3D.new()
		bridge_material.vertex_color_use_as_albedo=true
		bridge_material.vertex_color_is_srgb=true
		bridge_material.roughness=0.88
		bridge_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	return bridge_material

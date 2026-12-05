extends Node3D
## AE9: offline annex residents. Spatial catalogue is separate from legacy quest actors.
const AVATAR=preload("res://modular_avatar.gd")
const LOOK=preload("res://npc_appearance.gd")
const CELL=16.0
const MAX_ACTIVE=6
const SPAWN=19.0
const EVICT=26.0
const TALK=3.0
const PEOPLE=[
	["ae9:collegium_keeper","scholars_rise_01","Maelis Thorn","Collegium librarian","The west road has brought us more books than shelves. Take your time in the reading hall.","#756b91"],
	["ae9:silverreed_host","eastbank_02","Tessa Reed","Innkeeper","The creek is quiet this morning. Travellers usually arrive by the western road.","#9e7653"],
	["ae9:harvest_steward","greenfields_01","Gareth Fen","Field steward","Good soil and patient hands keep the hall supplied. The fields change with every season.","#78835a"],
	["ae9:studio_keeper","artisans_hollow_01","Ione Bell","Instrument maker","Listen closely to the hollow. Every workshop has its own rhythm.","#795f87"],
	["ae9:lodge_warden","elderwood_01","Bren Alder","Woodland warden","Follow the paths through Elderwood. The glades are worth a quiet moment.","#567666"],
	["ae9:observatory_keeper","watchers_ridge_02","Soren Vale","Observatory keeper","The ridge has a clear view of the changing sky. Come back after dark.","#687b9b"]
]
var world: Node3D
var infra: RefCounted
var records: Dictionary={}
var cells: Dictionary={}
var active: Dictionary={}
var failed: Dictionary={}
var errors: Array[String]=[]
var population_ready: bool=false
var clock: float=0.0

static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p/CELL).floor())

func configure(source: Node3D) -> bool:
	clear_actors()
	records.clear()
	cells.clear()
	errors.clear()
	failed.clear()
	population_ready=false
	world=source
	if not is_instance_valid(world): return false
	infra=world.get("infrastructure")
	var plan: RefCounted=world.get("district_plan")
	var buildings: RefCounted=world.get("annex_buildings")
	var plants: RefCounted=world.get("annex_landscape")
	if not infra.get("ready") or not plan.get("ready") or not buildings.get("ready") or not plants.get("ready"): return false
	var lots: Dictionary=plan.get("plots")
	var paths: Array=plan.get("access")
	for spec in PEOPLE:
		var id: String=spec[0]
		var plot: String=spec[1]
		var building: String="ae7:"+plot
		if not lots.has(plot) or buildings.call("room_record",building).is_empty():
			errors.append(id+": missing building")
			continue
		var lot: Dictionary=lots[plot]
		var access: Dictionary={}
		for path in paths:
			if path.id==plot:
				access=path
				break
		if access.is_empty():
			errors.append(id+": missing access")
			continue
		var route: PackedVector2Array=_route(access)
		if route.size()!=2:
			errors.append(id+": no safe routine")
			continue
		var data: Dictionary={"id":id,"name":spec[2],"role":spec[3],"intro":spec[4],"color":spec[5],"gate":"alderwick"}
		var row: Dictionary={"data":data,"id":id,"building":building,"plot":plot,"district":lot.district,"home":route[0],"rest":route[1]}
		records[id]=row
		var key: Vector2i=cell(route[0])
		if not cells.has(key): cells[key]=[]
		cells[key].append(id)
	population_ready=not records.is_empty()
	return population_ready

func _off_paths(p: Vector2) -> bool:
	var paths: Array=infra.get("links").values()
	paths.append_array(world.get("district_plan").get("access"))
	for path in paths:
		var points: PackedVector2Array=path.points
		for i in range(points.size()-1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1]))<float(path.width)+0.45: return false
	return true

func geometry_safe(p: Vector2) -> bool:
	if not p.is_finite() or not _off_paths(p): return false
	for offset in [Vector2.ZERO,Vector2(0.28,0),Vector2(-0.28,0),Vector2(0,0.28),Vector2(0,-0.28)]:
		if infra.call("layer_pose","annex",p+offset).is_empty(): return false
	return true

func safe(p: Vector2) -> bool:
	if not geometry_safe(p): return false
	for row in records.values():
		if Geometry2D.get_closest_point_to_segment(p,row.home,row.rest).distance_to(p)<2.0: return false
	return true

func _segment(a: Vector2,b: Vector2) -> bool:
	var n: int=maxi(1,ceili(a.distance_to(b)/0.2))
	for i in range(n+1):
		if not safe(a.lerp(b,float(i)/n)): return false
	return true

func _route(access: Dictionary) -> PackedVector2Array:
	var pts: PackedVector2Array=access.points
	for j in range(pts.size()-1):
		var a: Vector2=pts[j]
		var b: Vector2=pts[j+1]
		if a.distance_to(b)<0.6: continue
		var direction: Vector2=(b-a).normalized()
		for t in [0.55,0.35,0.75,0.15,0.9]:
			for side in [1.0,-1.0]:
				for offset in [1.35,1.8,2.4,3.0,3.6]:
					var home: Vector2=a.lerp(b,t)+direction.orthogonal()*side*offset
					if not safe(home): continue
					for sign_value in [1.0,-1.0]:
						var rest: Vector2=home+direction*sign_value*1.25
						if _segment(home,rest): return PackedVector2Array([home,rest])
	return PackedVector2Array()

func nearby(p: Vector2,radius: float) -> Array:
	var result: Array=[]
	var centre: Vector2i=cell(p)
	var span: int=ceili((radius+1.25)/CELL)
	for z in range(-span,span+1):
		for x in range(-span,span+1):
			for id in cells.get(centre+Vector2i(x,z),[]):
				if p.distance_to(records[id].home)<=radius+1.25: result.append(id)
	return result

func clear_actors() -> void:
	for row in active.values():
		var actor: Node3D=row.node
		if is_instance_valid(actor):
			actor.hide()
			actor.queue_free()
	active.clear()

func tick(here: Vector2,delta: float,hour: int,catalog: Dictionary,quality: String,reduce: bool,paused: bool) -> void:
	if not population_ready or paused: return
	for id in active.keys():
		var row: Dictionary=active[id]
		if here.distance_to(row.point)>EVICT:
			row.node.hide()
			row.node.queue_free()
			active.erase(id)
			failed.erase(id)
	for id in nearby(here,SPAWN):
		if active.size()>=MAX_ACTIVE: break
		if active.has(id) or failed.has(id) or here.distance_to(records[id].home)>SPAWN: continue
		var home: Vector2=records[id].home
		var chunk: Vector2i=cell(home)
		if not world.get("loaded").has("ae3_west_%d_%d"%[chunk.x,chunk.y]): continue
		if int(world.get("defer_stream_frame"))==Engine.get_process_frames(): break
		_spawn(id,catalog)
		world.set("defer_stream_frame",Engine.get_process_frames())
		break
	clock+=delta
	var refresh: bool=clock>=0.2
	if refresh: clock=0.0
	for id in active:
		var row: Dictionary=active[id]
		var record: Dictionary=records[id]
		var point: Vector2=row.point
		var target: Vector2=record.home if hour>=7 and hour<18 else record.rest
		var distance: float=here.distance_to(point)
		var next: Vector2=point.move_toward(target,minf(delta,0.05)*0.85) if distance>TALK else point
		var motion: Vector2=next-point
		var pose: Dictionary=infra.call("layer_pose","annex",next) if motion.length_squared()>0.000001 else {}
		if not pose.is_empty() and motion.length_squared()>0.000001:
			row.point=next
			row.node.position=pose.position
			row.node.rotation.y=atan2(motion.x,motion.y)
			row.rig.call("move_animation","walk",0.85)
		elif refresh:
			row.rig.call("move_animation","idle",0.0)
		if refresh:
			row.label.visible=distance<9.0
			row.rig.call("cloth_quality",quality,reduce,Vector2.ZERO)
			row.rig.call("set_animation_lod",0 if distance<10.0 else 1)

func _spawn(id: String,catalog: Dictionary) -> void:
	var record: Dictionary=records[id]
	var pose: Dictionary=infra.call("layer_pose","annex",record.home)
	if pose.is_empty(): return
	var node:=Node3D.new()
	add_child(node)
	node.position=pose.position
	var rig: Node3D=AVATAR.new()
	node.add_child(rig)
	if not bool(rig.call("build",LOOK.equipment(record.data,catalog))):
		node.hide()
		node.queue_free()
		failed[id]=true
		return
	var tag:=Label3D.new()
	tag.text=record.data.name
	tag.font_size=29
	tag.pixel_size=0.0075
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate=Color("#e4c88a")
	tag.outline_size=3
	tag.position=Vector3(0,2.1,0)
	tag.hide()
	node.add_child(tag)
	active[id]={"node":node,"rig":rig,"label":tag,"point":record.home}

func nearest(here: Vector2) -> Dictionary:
	var best: Dictionary={}
	var distance: float=TALK
	for id in active:
		var point: Vector2=active[id].point
		var d: float=here.distance_to(point)
		if d<distance and _visible_route(here,point):
			distance=d
			best=records[id].duplicate()
			best["point"]=point
	return best

func _visible_route(a: Vector2,b: Vector2) -> bool:
	var n: int=maxi(1,ceili(a.distance_to(b)/0.25))
	for i in range(n+1):
		if infra.call("layer_pose","annex",a.lerp(b,float(i)/n)).is_empty(): return false
	return true

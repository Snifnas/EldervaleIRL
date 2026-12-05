extends SceneTree
const SOURCE=preload("res://source_world.gd")
const SURVEY=preload("res://ae_complete_precincts.gd")
const DISTRICTS=preload("res://ae_district_plan.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("CB1: "+error)
		quit(1)
		return
	print("AE7B_CB1_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var baseline:=DISTRICTS.new()
	if not baseline.configure(world.get("annex"),world.get("infrastructure")): return "original district plan unavailable"
	var survey:=SURVEY.new()
	if not survey.configure(world.get("annex"),baseline,world.get("infrastructure")): return "precinct resolution failed "+str(survey.errors)
	if survey.sites.size()!=2 or survey.lots.size()!=33: return "plot count"
	var original: Dictionary=baseline.get("plots")
	if original["eastbank_02"].point==survey.sites["eastbank_02"].point: return "survey mutated baseline lots"
	for site in survey.sites.values():
		var model: Dictionary=survey.geometry[site.model]
		var path: String="res://assets/ae7b_complete/"+str(site.model)+".glb"
		var packed: PackedScene=load(path) as PackedScene
		if packed==null: return "source model import"
		var node: Node3D=packed.instantiate() as Node3D
		if node==null: return "source scene"
		world.add_child(node)
		# Compare true transformed vertices, not inflated rotated mesh AABBs.
		var bounds:=AABB()
		var count: int=0
		var parts: Array=node.find_children("*","MeshInstance3D",true,false)
		if node is MeshInstance3D: parts.append(node)
		for part in parts:
			if part.mesh==null: continue
			for v in part.mesh.get_faces():
				var p: Vector3=part.global_transform*v
				bounds=AABB(p,Vector3.ZERO) if count==0 else bounds.expand(p)
				count+=1
		node.free()
		var expected: AABB=site.source_bounds
		if count==0 or bounds.position.distance_to(expected.position)>0.08 or bounds.size.distance_to(expected.size)>0.08: return "actual vertex extents differ "+str(site.model)+" "+str(bounds)
		if site.approach_grade>0.30 or not is_finite(float(site.base)): return "approach profile"
		if world.gate(site.point)!="" or world.walkable(site.point): return "reserved gate unlocked"
		for floor in model.floors:
			var width: int=int(floor.width)
			var depth: int=int(floor.depth)
			var rows: Array=floor.rows
			if rows.size()!=depth or width<=0 or depth<=0 or width*depth>10000: return "floor grid extent"
			var cells: Dictionary={}
			for z in range(depth):
				for span in rows[z]:
					var a: int=int(span[0])
					var b: int=int(span[1])
					var h: int=int(span[2])
					if a<0 or b>=width or a>b or h<int(floor.heightCmRange[0]) or h>int(floor.heightCmRange[1]): return "invalid floor span"
					for x in range(a,b+1):
						var key:=Vector2i(x,z)
						if cells.has(key): return "overlap"
						cells[key]=h
			if cells.size()!=int(floor.cells) or absf(cells.size()*0.04-float(floor.cellArea))>0.01: return "floor coverage"
			var seed: Vector2i=cells.keys()[0]
			var queue: Array[Vector2i]=[seed]
			var visited: Dictionary={}
			visited[seed]=true
			var cursor: int=0
			while cursor<queue.size():
				var p: Vector2i=queue[cursor]
				cursor+=1
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var q: Vector2i=p+d
					if cells.has(q) and not visited.has(q) and absi(int(cells[q])-int(cells[p]))<=12:
						visited[q]=true
						queue.append(q)
			if visited.size()!=cells.size(): return "disconnected floor support"
			for field in ["stairSurveyPoint","entrySpawn"]:
				if not floor.has(field): continue
				var q: Vector2=SURVEY.v2(floor[field])
				var idx:=Vector2i(((q-SURVEY.v2(floor.origin))/0.2).floor())
				if not cells.has(idx): return "anchor outside clear grid"
		print("CB1 ",site.model," footprint ",site.size," relief ",site.relief," approach ",site.approach_length," grade ",site.approach_grade," max above ground ",site.max_approach_rise)
	return ""

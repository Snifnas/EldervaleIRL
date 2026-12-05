extends SceneTree
const SOURCE=preload("res://source_world.gd")
const PLAN=preload("res://ae_landscape_plan.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE8: "+error)
		quit(1)
		return
	print("AE8_LANDSCAPE_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var plan: RefCounted=world.get("annex_landscape")
	var nature: Node3D=world.get("nature")
	if not plan.get("ready"): return "artist catalogue unavailable "+str(plan.get("errors"))
	var total: int=0
	var trees: int=0
	var rocks: int=0
	var cover: int=0
	var districts: Dictionary={}
	var sample:=Vector2i(999,999)
	var land: RefCounted=world.get("annex")
	var infra: RefCounted=world.get("infrastructure")
	for cell in plan.call("cells_for_stream"):
		var rows: Array=plan.call("rows_for",cell)
		var count: Dictionary={"tree":0,"rock":0,"cover":0}
		for row in rows:
			total+=1
			count[row["class"]]+=1
			var p: Vector2=row.point
			if Vector2i((p/16.0).floor())!=cell: return "cell assignment"
			if not plan.call("clearance",p,row.radius,row["class"]=="cover"): return "protected route or plot encroachment"
			if absf(float(land.call("height",p))-float(row.height))>0.001: return "terrain placement"
			if not row.transform.origin.is_finite(): return "invalid transform"
			if world.gate(p)!="" or world.walkable(p): return "legacy gate changed"
			var district: Dictionary=world.get("district_plan").call("district_at",p)
			if not district.is_empty(): districts[district.id]=true
			if row["class"]!="cover":
				if not plan.call("blocked",p) or not infra.call("layer_pose","annex",p).is_empty(): return "unloaded tree/rock collision"
				sample=cell
		if count.tree>9 or count.rock>5 or count.cover>52: return "cell budget"
		trees+=int(count.tree)
		rocks+=int(count.rock)
		cover+=int(count.cover)
	if total!=int(plan.get("total")) or total>5500 or trees<30 or rocks<10 or cover<150 or districts.size()!=6: return "density or district variety"
	var again:=PLAN.new()
	if not again.configure(land,world.get("district_plan"),infra,nature.get("hf1")): return "repeat configure"
	if again.get("rows")!=plan.get("rows"): return "nondeterministic planting"
	# Every road/access centreline remains free of actual vegetation collision.
	var paths: Array=infra.get("links").values()
	paths.append_array(world.get("district_plan").get("access"))
	for row in paths:
		for j in range(row.points.size()-1):
			var a: Vector2=row.points[j]
			var b: Vector2=row.points[j+1]
			var n: int=maxi(1,ceili(a.distance_to(b)/0.2))
			for k in range(n+1):
				if plan.call("blocked",a.lerp(b,float(k)/n)): return "route obstructed"
	if sample==Vector2i(999,999): return "no fixture cell"
	nature.call("_load_cell",sample)
	var live: Dictionary=nature.get("live")
	if not live.has(sample): return "streamed cell missing"
	var holder: Node3D=live[sample]
	if not holder.get_meta("ae8_artist_cell",false): return "wrong stream source"
	var instances: int=0
	for group in holder.get_children():
		if not group.get_meta("ae8_artist_group",false): continue
		var batch: MultiMeshInstance3D=group.get_node_or_null("HF1Authored")
		if batch==null or batch.multimesh.mesh==null: return "not artist multimesh"
		instances+=batch.multimesh.instance_count
	if instances!=plan.call("rows_for",sample).size(): return "instance count"
	# The shared western legacy/annex cell must retain both sources.
	for cell in plan.call("cells_for_stream"):
		if not nature.get("cells").has(cell): continue
		nature.call("_load_cell",cell)
		var shared: Node3D=nature.get("live").get(cell)
		if shared==null or not shared.get_meta("ae8_artist_cell",false): return "shared seam cell unavailable"
		var legacy_count: int=0
		var annex_count: int=0
		for group in shared.get_children():
			if group.get_meta("ae8_artist_group",false): annex_count+=1
			else: legacy_count+=1
		if annex_count==0 or legacy_count==0: return "shared seam lost legacy or annex instances"
		break
	nature.call("set_season_preview","2026-11-15")
	nature.call("presentation",Vector3((sample.x+0.5)*16,2,(sample.y+0.5)*16),true,"high")
	if nature.get("season_state").x<0.5: return "season state missing"
	nature.call("stream_at",Vector2i.ZERO,true)
	if nature.get("live").has(sample): return "cell not evicted"
	print("AE8 catalogue ",total," trees ",trees," rocks ",rocks," cover ",cover," cells ",plan.call("cells_for_stream").size())
	return ""

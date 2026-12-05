extends SceneTree
const SOURCE=preload("res://source_world.gd")
const DISTRICTS=preload("res://ae_district_plan.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE6: "+error)
		quit(1)
		return
	print("AE6_DISTRICTS_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var plan: RefCounted=world.get("district_plan")
	if plan==null or not plan.get("ready"): return "district survey failed: "+str(plan.get("errors") if plan!=null else [])
	var districts: Dictionary=plan.get("districts")
	var plots: Dictionary=plan.get("plots")
	var expected: Dictionary={"scholars_rise":8,"eastbank":7,"greenfields":7,"artisans_hollow":6,"elderwood":4,"watchers_ridge":3}
	if districts.size()!=6 or plots.size()!=35 or plan.get("access").size()!=35: return "district/lot count"
	var infra: RefCounted=world.get("infrastructure")
	var roads: Dictionary=infra.get("links")
	var land: RefCounted=world.get("annex")
	for id in expected:
		if not districts.has(id) or districts[id].plots.size()!=expected[id]: return "district programme"
		for plot_id in districts[id].plots:
			var p: Dictionary=plots[plot_id]
			if p.state not in ["vacant","precinct"] or p.district!=id or not is_finite(float(p.foundation_y)) or p.relief>(1.5 if p.state=="precinct" else DISTRICTS.MAX_RELIEF): return "foundation metadata"
			if plan.call("district_at",p.point).get("id")!=id or plan.call("plot_at",p.point).get("id")!=plot_id: return "spatial index"
			var road: Dictionary=roads[p.road]
			if infra.call("route_between","rookgate",road.a).is_empty() or road.kind!="road": return "plot not connected to backbone"
			var path:=PackedVector2Array([p.door,p.frontage])
			if p.state=="precinct": path=PackedVector2Array([p.door,p.outside,p.frontage])
			for j in range(path.size()-1):
				var n: int=maxi(1,ceili(path[j].distance_to(path[j+1])/0.22))
				for k in range(n+1):
					if not land.call("candidate_walkable",path[j].lerp(path[j+1],float(k)/n)): return "unwalkable frontage"
			if world.walkable(p.point) or world.gate(p.point)!="": return "reservation accidentally unlocked legacy gate"
			if not is_equal_approx(p.facing.length(),1.0): return "invalid frontage orientation"
	var again:=DISTRICTS.new()
	if not again.configure(land,infra): return "baseline reservations"
	if world.get("annex_buildings").complete.ready:
		if not again.adopt_complete(world.get("annex_buildings").complete.survey): return "precinct repeat adoption"
	if again.get("plots")!=plots: return "nondeterministic reservations"
	if not plan.call("district_at",Vector2.ZERO).is_empty() or not plan.call("plot_at",Vector2.INF).is_empty(): return "invalid spatial query"
	var texture: ImageTexture=infra.call("road_texture",plan.get("access"))
	if texture==null or texture.get_width()!=256 or texture.get_height()!=512: return "access path mask"
	var im: Image=texture.get_image()
	for p in plots.values():
		var q: Vector2=p.door.lerp(p.outside if p.state=="precinct" else p.frontage,0.5)
		var uv: Vector2=(q-Vector2(-191.625,-98))/Vector2(93.625,196)
		var px:=Vector2i(uv*Vector2(im.get_width(),im.get_height()))
		if im.get_pixel(px.x,px.y).r>=0.5: return "frontage not rendered"
	print("AE6 ",plots.size()," vacant plots, ",plan.call("footprint_area")," m2, ",plan.call("access_length")," m access paths")
	return ""

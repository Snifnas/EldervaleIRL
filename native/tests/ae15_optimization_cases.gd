extends SceneTree
# Real world geometry/streaming stress, not a GPU benchmark.
const SOURCE=preload("res://source_world.gd")
const ANNEX=preload("res://ae_annex_terrain.gd")
const POP=preload("res://ae9_population.gd")
const BUDGET=preload("res://frame_budget.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var started: int=Time.get_ticks_usec()
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	print("AE15_HEADLESS_CPU_ELAPSED_MS=",float(Time.get_ticks_usec()-started)/1000.0)
	world.free()
	if not error.is_empty():
		push_error("AE15: "+error)
		quit(1)
		return
	print("AE15_OPTIMIZATION_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var land: RefCounted=world.get("annex")
	var cache: Dictionary=world.call("ae15_metrics")
	if cache.terrain_cache_bytes!=(ANNEX.NX+1)*(ANNEX.NZ+1)*9 or cache.terrain_cache_bytes>1048576: return "terrain cache allocation"
	# Sample the actual analytic reference and cached lattice across the whole annex.
	var began: int=Time.get_ticks_usec()
	for j in range(0,ANNEX.NZ+1,7):
		for i in range(0,ANNEX.NX+1,5):
			var p: Vector2=land.call("point",i,j)
			if absf(float(land.call("sample_vertex",p))-float(land.call("grid_height",i,j)))>0.0000000001: return "cached height differs"
	var cold_ms: float=float(Time.get_ticks_usec()-began)/1000.0
	var misses: int=land.get("cache_misses")
	var hits: int=land.get("cache_hits")
	began=Time.get_ticks_usec()
	for repeat in range(4):
		for j in range(0,ANNEX.NZ+1,7):
			for i in range(0,ANNEX.NX+1,5):
				if not is_finite(float(land.call("grid_height",i,j))): return "cached nonfinite height"
	var hot_ms: float=float(Time.get_ticks_usec()-began)/1000.0
	if land.get("cache_misses")!=misses or land.get("cache_hits")-hits!=4*65*43: return "cache reuse"
	print("AE15_LATTICE ",JSON.stringify({"reference_plus_cache_ms":cold_ms,"four_cached_passes_ms":hot_ms,"hits":land.get("cache_hits"),"misses":misses,"bytes":cache.terrain_cache_bytes}))
	if world.get("annex_people").is_empty(): return "validated population unavailable"
	var pop:=POP.new()
	if not pop.configure(world) or pop.survey_queries!=0 or pop.records!=world.get("annex_people"):
		pop.free()
		return "duplicate population survey"
	pop.free()
	var atlas: RefCounted=world.get("annex_atlas")
	if not atlas.call("configure",world): return "atlas unavailable"
	var key: Vector2i=atlas.get("tile_bounds").keys()[0]
	var tile: Texture2D=atlas.call("tile",key)
	if not atlas.call("configure",world) or atlas.call("tile",key)!=tile: return "atlas cache lost on reopen"
	var peak_loaded: int=0
	var peak_pending: int=0
	# Traversal across legacy, both crossing approaches and each annex district.
	# Streaming focus positions are survey probes, not a teleport or movement authorization.
	for cycle in range(2):
		for p in [Vector2.ZERO,Vector2(-36,32.5),Vector2(-70,40),Vector2(-110,32.5),Vector2(-125,-64),Vector2(-125,0),Vector2(-148,0),Vector2(-166,0),Vector2(-174,0),Vector2(-176,-65),Vector2(-180,65),Vector2(-126,64),Vector2(-110,32.5),Vector2.ZERO]:
			world.stream_at(p,false)
			var queue: Array=world.get("queue")
			var cell:=Vector2i((p/16.0).floor())
			var keys: Dictionary={}
			var previous_ring: int=-1
			var previous_priority: int=-1
			for job in queue:
				if keys.has(job.key): return "duplicate pending chunk"
				keys[job.key]=true
				var ring: int=maxi(absi(int(job.x)-cell.x),absi(int(job.z)-cell.y))
				var priority: int=SOURCE._ae15_stream_priority(job)
				if ring<previous_ring or (ring==previous_ring and priority<previous_priority): return "stream priority ordering"
				previous_ring=ring
				previous_priority=priority
			peak_pending=maxi(peak_pending,queue.size())
			# Execute bounded jobs, never drain everything synchronously in live play.
			for i in range(mini(4,queue.size())): world.call("_load_chunk",queue[i])
			peak_loaded=maxi(peak_loaded,world.get("loaded").size())
			for entry in world.get("loaded").values():
				var at: Vector2i=entry.cell
				if maxi(absi(at.x-cell.x),absi(at.y-cell.y))>2: return "retained out-of-range chunk"
			if peak_pending>250 or peak_loaded>250: return "chunk budget"
			for climate in [[0.0,1.0,0.0],[0.8,0.15,0.0],[0.4,0.4,0.75]]:
				world.call("presentation",Vector3(p.x,2,p.y),climate[0],true,"balanced",Vector2(0.35,0.12),climate[1],climate[0],{"snow":climate[2],"effect_mode":"off"})
			world.call("set_outdoor_active",false)
			if world.visible: return "indoor exterior not hidden"
			world.call("set_outdoor_active",true)
	print("AE15_STREAM ",JSON.stringify({"peak_loaded":peak_loaded,"peak_pending":peak_pending,"metrics":world.call("ae15_metrics")}))
	var report: Dictionary=BUDGET.summarize([10.0,16.0,40.0,75.0,120.0])
	if report.over_100ms!=1 or report.over_50ms!=2: return "stall reporting"
	return ""

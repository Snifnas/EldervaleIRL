extends RefCounted
# Pure presentation policies, independent of gameplay and the renderer.
static func next_lane(available: Array,previous: int,urgent_geometry: bool=false) -> int:
	if urgent_geometry and available.size()>0 and available[0]: return 0
	for offset in range(1,available.size()+1):
		var lane: int=posmod(previous+offset,available.size())
		if available[lane]: return lane
	return -1

static func resolution_step(scale: float,ceiling: float,frame_seconds: float,target: int,slow_windows: int,fast_windows: int) -> float:
	var goal: float=1.0/float(clampi(target,30,144))
	var floor_scale: float=minf(ceiling,0.70)
	if slow_windows>=2 and frame_seconds>goal*1.12: return clampf(scale-0.05,floor_scale,ceiling)
	if fast_windows>=3 and frame_seconds<=goal*1.03: return clampf(scale+0.025,floor_scale,ceiling)
	return clampf(scale,floor_scale,ceiling)

static func percentile(sorted: Array,q: float) -> float:
	if sorted.is_empty(): return 0.0
	return float(sorted[clampi(ceili(float(sorted.size())*clampf(q,0.0,1.0))-1,0,sorted.size()-1)])

static func summarize(samples: Array) -> Dictionary:
	if samples.is_empty(): return {"frames":0,"mean_ms":0.0,"fps":0.0,"p50_ms":0.0,"p95_ms":0.0,"p99_ms":0.0,"worst_ms":0.0,"over_33ms":0,"over_50ms":0,"over_100ms":0}
	var sorted: Array=samples.duplicate()
	sorted.sort()
	var total: float=0.0
	var over33: int=0
	var over50: int=0
	var over100: int=0
	for ms in sorted:
		total+=float(ms)
		if float(ms)>33.333: over33+=1
		if float(ms)>50.0: over50+=1
		if float(ms)>100.0: over100+=1
	var mean: float=total/float(sorted.size())
	return {"frames":sorted.size(),"mean_ms":mean,"fps":1000.0/maxf(0.001,mean),"p50_ms":percentile(sorted,0.5),"p95_ms":percentile(sorted,0.95),"p99_ms":percentile(sorted,0.99),"worst_ms":float(sorted[-1]),"over_33ms":over33,"over_50ms":over50,"over_100ms":over100}

extends RefCounted
# Map presentation helpers; coordinates remain in the original x/z world space.
const COLORS={"Landmarks":Color("#efd198"),"Buildings":Color("#e9ac82"),"Quest keepers":Color("#a8e7ae"),"Quest sites":Color("#9ec7f5"),"Curiosities":Color("#d6b1f5"),"Discoveries":Color("#ead28e"),"Regional gates":Color("#f0a18a"),"Encounters":Color("#e9a29a"),"Bookmarks":Color("#c6a9ec")}
const LABEL_PRIORITY={"Regional gates":80,"Landmarks":70,"Curiosities":65,"Discoveries":68,"Buildings":55,"Quest keepers":50,"Encounters":45,"Quest sites":30,"Bookmarks":90}

static func project(p: Vector2,center: Vector2,viewport: Vector2,span: float,edge: float) -> Vector2:
	return viewport*0.5+(p-center)*(span/maxf(edge*2.0,0.001))

static func unproject(p: Vector2,center: Vector2,viewport: Vector2,span: float,edge: float) -> Vector2:
	return center+(p-viewport*0.5)*(edge*2.0/maxf(span,0.001))

static func nice_scale(meters: float) -> float:
	var safe: float=maxf(0.001,meters)
	var decade: float=pow(10.0,floorf(log(safe)/log(10.0)))
	var factor: float=safe/decade
	return decade*(5.0 if factor>=5.0 else 2.0 if factor>=2.0 else 1.0)

static func match_marker(marker: Dictionary,query: String) -> bool:
	var term: String=query.strip_edges().to_lower()
	if term.is_empty(): return true
	return term in str(marker.get("name","")).to_lower() or term in str(marker.get("kind","")).to_lower()

static func label_rect(point: Vector2,text_size: Vector2,canvas: Vector2,occupied: Array) -> Rect2:
	# Four placements, clipped to viewport; return empty rather than overlap.
	for offset in [Vector2(9,-text_size.y-4),Vector2(9,4),Vector2(-text_size.x-15,-text_size.y-4),Vector2(-text_size.x-15,4)]:
		var r:=Rect2(point+offset,text_size+Vector2(6,4))
		if not Rect2(Vector2(4,4),canvas-Vector2(8,8)).encloses(r): continue
		var free: bool=true
		for other in occupied:
			if r.grow(2).intersects(other):
				free=false
				break
		if free: return r
	return Rect2()

static func sorted_markers(entries: Array) -> Array:
	var result: Array=entries.duplicate()
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var ap: int=int(a.get("priority",0))
		var bp: int=int(b.get("priority",0))
		if ap!=bp: return ap>bp
		return str(a.get("name",""))<str(b.get("name","")))
	return result

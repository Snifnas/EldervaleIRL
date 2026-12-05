extends RefCounted
## Compact preflighted floor cells, in original source XZ coordinates.
## No rectangular fallback, no movement over unsupported surfaces.
const VOID: int=-10000
const STEP: float=0.2
const BODY_RADIUS: float=0.29
const MAX_RISE_CM: int=12
const CLEARANCE="res://data/ae7b_room_clearance.json"

static func point(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))

static func cell(g: Dictionary,p: Vector2) -> Vector2i:
	return Vector2i(((p-Vector2(g.origin))/STEP).floor())

static func value(g: Dictionary,q: Vector2i) -> int:
	if q.x<0 or q.y<0 or q.x>=int(g.width) or q.y>=int(g.depth): return VOID
	return g.heights[q.y*int(g.width)+q.x]

static func height(g: Dictionary,p: Vector2) -> int:
	return value(g,cell(g,p)) if p.is_finite() else VOID

static func center(g: Dictionary,q: Vector2i) -> Vector2:
	return Vector2(g.origin)+(Vector2(q)+Vector2.ONE*0.5)*STEP

static func count(g: Dictionary) -> int:
	var n: int=0
	for h in g.heights:
		if h!=VOID: n+=1
	return n

static func connected(g: Dictionary) -> bool:
	var w: int=g.width
	var d: int=g.depth
	var heights: PackedInt32Array=g.heights
	var seed: int=-1
	var total: int=0
	for i in range(heights.size()):
		if heights[i]==VOID: continue
		total+=1
		if seed<0: seed=i
	if seed<0: return false
	var seen:=PackedByteArray()
	seen.resize(w*d)
	seen[seed]=1
	var queue:=PackedInt32Array([seed])
	var cursor: int=0
	while cursor<queue.size():
		var p: int=queue[cursor]
		cursor+=1
		var x: int=p%w
		var z: int=floori(float(p)/w)
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q: Vector2i=Vector2i(x,z)+delta
			if q.x<0 or q.x>=w or q.y<0 or q.y>=d: continue
			var index: int=q.y*w+q.x
			if seen[index]!=0 or heights[index]==VOID or absi(heights[index]-heights[p])>MAX_RISE_CM: continue
			seen[index]=1
			queue.append(index)
	return queue.size()==total

static func decode(model: Dictionary,clearance: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	var floors: Array=model.get("floors",[])
	var overrides: Array=clearance.get("floors",[])
	if floors.size()!=2 or overrides.size()!=2 or model.get("sha256")!=clearance.get("sha256"): return out
	for k in range(2):
		var raw: Dictionary=floors[k]
		var check: Dictionary=overrides[k]
		if int(raw.floor)!=k or int(check.floor)!=k: return []
		var w: int=int(raw.width)
		var d: int=int(raw.depth)
		if w<1 or d<1 or w*d>10000 or raw.rows.size()!=d: return []
		var heights:=PackedInt32Array()
		heights.resize(w*d)
		heights.fill(VOID)
		for z in range(d):
			for span in raw.rows[z]:
				var lo: int=int(span[0])
				var hi: int=int(span[1])
				var h: int=int(span[2])
				if lo<0 or hi>=w or lo>hi or h<int(raw.heightCmRange[0]) or h>int(raw.heightCmRange[1]): return []
				for x in range(lo,hi+1):
					if heights[z*w+x]!=VOID: return []
					heights[z*w+x]=h
		var g: Dictionary={"floor":k,"origin":point(raw.origin),"width":w,"depth":d,"heights":heights,"stair":point(raw.stairSurveyPoint),"reference_y":float(raw.referenceY)}
		if count(g)!=int(raw.cells): return []
		if k==0: g["entry"]=point(raw.entrySpawn)
		for span in check.dropSpans:
			var z: int=int(span[0])
			var lo: int=int(span[1])
			var hi: int=int(span[2])
			if z<0 or z>=d or lo<0 or hi>=w or lo>hi: return []
			for x in range(lo,hi+1):
				if heights[z*w+x]==VOID: return []
				heights[z*w+x]=VOID
		g["heights"]=heights
		if count(g)!=int(check.cells) or height(g,g.stair)==VOID or (k==0 and height(g,g.entry)==VOID) or not connected(g): return []
		out.append(g)
	return out

static func allowed_step(g: Dictionary,a: Vector2,b: Vector2) -> bool:
	if not a.is_finite() or not b.is_finite() or a.distance_to(b)>0.351: return false
	var prev: Vector2i=cell(g,a)
	var h: int=value(g,prev)
	if h==VOID: return false
	var n: int=maxi(1,ceili(a.distance_to(b)/0.035))
	for j in range(1,n+1):
		var q: Vector2i=cell(g,a.lerp(b,float(j)/n))
		var next: int=value(g,q)
		if next==VOID or absi(next-h)>MAX_RISE_CM: return false
		if q.x!=prev.x and q.y!=prev.y:
			var side_a: int=value(g,Vector2i(q.x,prev.y))
			var side_b: int=value(g,Vector2i(prev.x,q.y))
			if side_a==VOID or side_b==VOID or absi(side_a-h)>MAX_RISE_CM or absi(side_b-h)>MAX_RISE_CM: return false
		prev=q
		h=next
	return true

static func reserve(g: Dictionary,rect: Rect2) -> Dictionary:
	# All actual furniture footprint cells must have measured floor support.
	# Inflate collision by avatar radius and remove intersecting grid squares.
	var lo: Vector2i=cell(g,rect.position+Vector2.ONE*0.001)
	var hi: Vector2i=cell(g,rect.end-Vector2.ONE*0.001)
	var y: int=height(g,rect.get_center())
	if y==VOID: return {}
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var h: int=value(g,Vector2i(x,z))
			if h==VOID or absi(h-y)>10: return {}
	var expanded: Rect2=rect.grow(BODY_RADIUS)
	for anchor in ["entry","stair"]:
		if g.has(anchor) and expanded.grow(0.65).has_point(g[anchor]): return {}
	var next: Dictionary=g.duplicate(true)
	var heights: PackedInt32Array=g.heights.duplicate()
	for z in range(maxi(0,cell(g,expanded.position).y),mini(int(g.depth)-1,cell(g,expanded.end).y)+1):
		for x in range(maxi(0,cell(g,expanded.position).x),mini(int(g.width)-1,cell(g,expanded.end).x)+1):
			var tile:=Rect2(Vector2(g.origin)+Vector2(x,z)*STEP,Vector2.ONE*STEP)
			if expanded.intersects(tile,true): heights[z*int(g.width)+x]=VOID
	next["heights"]=heights
	if height(next,next.stair)==VOID or (next.has("entry") and height(next,next.entry)==VOID) or not connected(next): return {}
	return next

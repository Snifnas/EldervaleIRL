extends RefCounted
const SITE=preload("res://lantern_archive_site.gd")
const AUDIO=preload("res://archive_projector_audio.gd")
static func allowed(plan: Dictionary,p: Vector2) -> bool:
	if absf(p.x)>float(plan["w"])*0.5-0.38 or absf(p.y)>float(plan["d"])*0.5-0.38: return false
	for b in plan["blocks"]:
		if absf(p.x-float(b["x"]))<float(b["w"])*0.5+0.18 and absf(p.y-float(b["z"]))<float(b["d"])*0.5+0.18: return false
	return true

static func run() -> String:
	var plan: Dictionary=SITE.floor_plan()
	var spawn:=Vector2(plan["spawn"]["x"],plan["spawn"]["z"])
	var npc:=Vector2(plan["npc"]["x"],plan["npc"]["z"])
	if not allowed(plan,spawn) or not allowed(plan,npc) or plan["rooms"].size()!=3: return "I11.4 spawn or resident invalid"
	var queue: Array[Vector2i]=[Vector2i.ZERO]
	var seen: Dictionary={}
	seen[Vector2i.ZERO]=true
	var cursor: int=0
	while cursor<queue.size():
		var p: Vector2i=queue[cursor]
		cursor+=1
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q: Vector2i=p+offset
			if seen.has(q) or not allowed(plan,spawn+Vector2(q)*0.1): continue
			seen[q]=true
			queue.append(q)
	for spot in plan["spots"]+[plan["npc"]]:
		var point:=Vector2(spot["x"],spot["z"])
		if not allowed(plan,point): return "I11.4 blocked inspection spot"
		var accessible: bool=false
		var grid:=Vector2i(((point-spawn)*10.0).round())
		for x in range(-1,2):
			for y in range(-1,2):
				if seen.has(grid+Vector2i(x,y)): accessible=true
		if not accessible: return "I11.4 disconnected inspection spot"
	var stream: AudioStreamWAV=AUDIO.stream()
	if stream.loop_mode!=AudioStreamWAV.LOOP_FORWARD or stream.loop_end!=AUDIO.RATE*AUDIO.SECONDS or stream.data.size()!=stream.loop_end*2: return "I11.4 projector loop invalid"
	return ""

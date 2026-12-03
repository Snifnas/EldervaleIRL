extends RefCounted
const C=preload("res://life_chronicle.gd")
const N=preload("res://npc_routine.gd")
static func run() -> String:
	var s: Dictionary={"habitCompletions":{"gym":{"2026-11-28":{"t":"2026-11-28T10:00:00Z","minutes":45,"xp":25}}},"log":[{"habit":"gym","habitDay":"2026-11-28","name":"Gym","t":"2026-11-28T10:00:00Z","m":45,"xp":25}],"questCompletions":{"Book":{"t":"2026-11-29T10:00:00Z"}},"daily":{"2026-11-27:1":true},"milestones":{"m":{"name":"Milestone"}}}
	var before: String=JSON.stringify(s)
	var rows: Array=C.project({},s)
	if rows.size()!=4 or JSON.stringify(s)!=before: return "Life chronicle duplicate or state mutation"
	if rows[0]["name"]!="Book" or rows[-1]["t"]!="": return "Life chronicle chronological order"
	if C.filtered(rows,"Habit","gym").size()!=1 or not C.filtered(rows,"Quest","nonexistent").is_empty(): return "Life chronicle filtering"
	if C.merge(rows,rows).size()!=4 or C.merge(rows,rows.slice(0,1)).size()!=4: return "Life archive deduplication / retention"
	if C.archive_path("a")==C.archive_path("b"): return "Life archive owner isolation"
	if N.hour("night",{})!=23.5 or N.activity("test",N.hour("night",{}))!="Resting" or N.activity("test",12.5) not in ["Working","Taking a break"]: return "NPC time schedule"
	var allowed:=func(p: Vector2): return p.length()<6.0
	var target: Vector2=N.anchor(Vector2.ZERO,"test","Evening stroll",allowed)
	if not allowed.call(target) or not N.clear(Vector2.ZERO,target,allowed): return "NPC route invalid"
	if N.step(Vector2.ZERO,Vector2(4,0),1.0).length()>0.07: return "NPC step spike"
	if N.occupation("anvil")!="work" or N.occupation("books")!="read" or N.occupation("planter")!="farm": return "NR2 occupation mapping"
	if N.social_role("Resting","",true,0.0,"test",false)!="sit": return "NR2 seated rest"
	if N.lines("work").size()!=2: return "NR2 conversation pair"
	var g=preload("res://sublime_habit.gd")
	var wonder: Dictionary={"name":g.OWNER,"habitCompletions":{g.ID:{"2026-07-02":{"t":"2026-07-01T23:10:00.000Z","minutes":0,"xp":5,"gp":0,"untimed":true,"memory":"Moonlight on water"}}},"log":[{"habit":g.ID,"habitDay":"2026-07-02","name":g.NAME,"t":"2026-07-01T23:10:00.000Z","m":0,"xp":5}]}
	var original: Dictionary=wonder.duplicate(true)
	var view: Array=C.project({},wonder)
	var glimpses: Array=C.filtered(view,g.CATEGORY,"moonlight")
	if view.size()!=2 or glimpses.size()!=1 or glimpses[0]["minutes"]!=0 or C.display_day(glimpses[0])!="2026-07-02": return "SU3 wonder projection duplicate, missing note or wrong day"
	if wonder!=original: return "SU3 chronicle mutated account"
	var local: Array=C.archive_rows(view)
	if not C.filtered(local,g.CATEGORY,"moonlight").is_empty() or C.filtered(C.merge(local,view),g.CATEGORY,"moonlight").size()!=1: return "SU3 archive note isolation"
	wonder["log"]=[]
	if C.filtered(C.project({},wonder),g.CATEGORY,"moonlight").size()!=1: return "SU3 note lost after log eviction"
	wonder["name"]="other"
	if not C.filtered(C.project({},wonder),g.CATEGORY,"").is_empty(): return "SU3 leaked other-owner moments"
	var art=preload("res://wonder_lantern.gd")
	if art.visible_count(100000)!=1000 or art.visible_count(7)!=7: return "SU4 star budget"
	var first: Node3D=art.build(7)
	var second: Node3D=art.build(30)
	var a:=first.get_node("Constellation") as MultiMeshInstance3D
	var b:=second.get_node("Constellation") as MultiMeshInstance3D
	var good: bool=first.get_child_count()==5 and second.get_child_count()==5 and a.multimesh.mesh==b.multimesh.mesh and a.multimesh!=b.multimesh
	art.update_count(first,8)
	good=good and a.multimesh.visible_instance_count==8 and b.multimesh.visible_instance_count==30 and a.multimesh.instance_count==1000
	good=good and first.find_children("*","Light3D",true,false).is_empty()
	first.free()
	second.free()
	if not good: return "SU4 batching, mesh sharing or count isolation"
	var chime=preload("res://wonder_chime.gd")
	var clip: AudioStreamWAV=chime.stream()
	if clip!=chime.stream() or clip.stereo or clip.get_length()>1.2: return "SU4 cached quiet cue"
	return ""

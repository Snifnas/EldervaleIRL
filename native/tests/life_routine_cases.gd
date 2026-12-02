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
	return ""

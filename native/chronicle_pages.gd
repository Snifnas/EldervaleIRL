extends RefCounted
# Read-only projections of the original lore-ui-v58 pages. All records enter
# through the same authoritative evidence predicates; never expose unrevealed data.
const LORE=preload("res://lore_rules.gd")
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")

static func museum(c: Dictionary,s: Dictionary) -> Array:
	return LORE.evidence(c,s).filter(func(clue: Dictionary): return clue["kind"] in ["Evidence","Artefact","Inscription"])

static func letters(c: Dictionary,s: Dictionary) -> Array:
	var result: Array=LORE.evidence(c,s).filter(func(clue: Dictionary): return clue["kind"]=="Testimony")
	result.reverse()
	return result

static func timeline(c: Dictionary,s: Dictionary) -> Array:
	var act: int=QUEST.chapter(c,s)
	var result: Array=[]
	var acts: Array=c.get("lore",{}).get("catalog",{}).get("acts",[])
	var evidence: Array=LORE.evidence(c,s)
	for i in range(acts.size()):
		var visible: bool=i<=act
		var records: Array=[]
		if visible:
			for clue in evidence:
				if int(LORE.region(c,clue["gate"]).get("a",-1))==i and clue["kind"] in ["Record","Memory","Evidence"]: records.append(clue)
		result.append({"act":i,"title":acts[i][0] if visible else "Unrevealed","visible":visible,"records":records})
	return result

static func legacy(c: Dictionary,s: Dictionary) -> Array:
	var result: Array=[]
	for name in s.get("questCompletions",{}):
		if not RULES.done(c,s,name): continue
		var data: Variant=s["questCompletions"][name]
		if not data is Dictionary: continue
		result.append({"name":name,"date":str(data.get("t","")),"record":data.duplicate(true)})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return a["date"]>b["date"])
	return result.slice(0,60)

static func gazette(c: Dictionary,s: Dictionary) -> Dictionary:
	var done: Array=[]
	var headlines:=PackedStringArray()
	for r in LORE.regions(c):
		if LORE.resolved(c,s,r["g"]):
			done.append({"name":r["n"],"after":r["after"]})
			headlines.append(str(r["n"])+" has recovered a seal.")
	var ending: Array=[]
	for d in c.get("lore",{}).get("catalog",{}).get("decisions",[]):
		if d[0]==LORE.ending(s) and QUEST.chapter(c,s)==5: ending=d;break
	var news: Array=[]
	for q in c.get("lore",{}).get("quests",[]):
		if RULES.done(c,s,q["name"]): news.append({"name":q["name"],"date":str(s.get("questCompletions",{}).get(q["name"],{}).get("t",""))})
	return {"headline":"A New Covenant" if not ending.is_empty() else "The Old Seals Return" if not done.is_empty() else "A Strange Guest List","body":ending[3] if not ending.is_empty() else " ".join(headlines) if not done.is_empty() else "The village chronicler has asked readers to report strange letters, mislaid names and unusual stonework.","correspondents":done.slice(maxi(0,done.size()-5)),"notices":news.slice(maxi(0,news.size()-5))}

static func memory(c: Dictionary,s: Dictionary,gate: String) -> Array:
	var r: Dictionary=LORE.region(c,gate)
	if r.is_empty() or not LORE.visible(c,s,gate) or not QUEST.boss(s,gate): return []
	var after: String=LORE.investigation(c,s,gate).get("aftermath",r["after"]) if LORE.resolved(c,s,gate) else "The guardian's memory is recovered. Further regional records are still missing."
	return [{"title":"Before the Stillness","body":r["before"]},{"title":"Recovered memory","body":r["echo"]},{"title":"After the encounter","body":after}]

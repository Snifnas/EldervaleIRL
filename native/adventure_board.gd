extends RefCounted
# FA3: curated public advertisements, not quest discovery. Future FA content
# can supply explicit adventure metadata on its quest definition.
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const ENVIRONMENTS=["Any environment","Outdoors","Indoors","PC","Flexible"]
const ACTIVITIES=["Any activity","Exploration","Creativity","Cooking","Making & repair","Nature","Reflection","Physical practice","Social & practical","Technology","Knowledge","Mystery & puzzles"]
const PUBLIC_TAGS={
  "The Unfamiliar Turn": [
    "Outdoors",
    "Exploration"
  ],
  "The Long Way Round": [
    "Outdoors",
    "Exploration"
  ],
  "The Road of Five Details": [
    "Outdoors",
    "Exploration"
  ],
  "The Small Expedition": [
    "Outdoors",
    "Exploration"
  ],
  "The Invisible City": [
    "Outdoors",
    "Exploration"
  ],
  "The Bird That Would Not Pose": [
    "Outdoors",
    "Exploration"
  ],
  "The Five-Minute Kingdom": [
    "Outdoors",
    "Exploration"
  ],
  "The Star That Wasn't": [
    "Outdoors",
    "Exploration"
  ],
  "The Last Light of Alderwick": [
    "Outdoors",
    "Exploration"
  ],
  "A Frame of Light": [
    "Outdoors",
    "Exploration"
  ],
  "Ordinary Wonders": [
    "Outdoors",
    "Creativity"
  ],
  "A Portrait Without a Face": [
    "Outdoors",
    "Creativity"
  ],
  "The Wind That Would Not Cooperate": [
    "Outdoors",
    "Creativity"
  ],
  "The Midnight Pantry": [
    "Indoors",
    "Cooking"
  ],
  "A Feast for One": [
    "Indoors",
    "Cooking"
  ],
  "The Great Leftover Heist": [
    "Indoors",
    "Cooking"
  ],
  "The Last Supper of the Fridge": [
    "Indoors",
    "Cooking"
  ],
  "The Last Clean Plate": [
    "Indoors",
    "Cooking"
  ],
  "A Lunch Without Drama": [
    "Indoors",
    "Cooking"
  ],
  "The Perfect Cup": [
    "Indoors",
    "Cooking"
  ],
  "The Tasting Table": [
    "Indoors",
    "Cooking"
  ],
  "The Garden Gathering": [
    "Indoors",
    "Cooking"
  ],
  "The Blind Brew": [
    "Indoors",
    "Cooking"
  ],
  "The Sauce of Uncertain Origin": [
    "Indoors",
    "Cooking"
  ],
  "The Spice Tribunal": [
    "Indoors",
    "Cooking"
  ],
  "The Blindfolded Banquet": [
    "Indoors",
    "Cooking"
  ],
  "The Menu of Questionable Origins": [
    "Indoors",
    "Cooking"
  ],
  "The Icebox Inspection": [
    "Indoors",
    "Cooking"
  ],
  "The Cup That Would Not Wash": [
    "Indoors",
    "Cooking"
  ],
  "The Feast of Three Guilds": [
    "Indoors",
    "Cooking"
  ],
  "The Second Stitch": [
    "Indoors",
    "Making & repair"
  ],
  "The Travelling Wardrobe": [
    "Indoors",
    "Making & repair"
  ],
  "The Patchwork Conspiracy": [
    "Indoors",
    "Making & repair"
  ],
  "The Outfit That Escaped": [
    "Indoors",
    "Making & repair"
  ],
  "The Laundry of Legends": [
    "Indoors",
    "Making & repair"
  ],
  "The Missing Sock": [
    "Indoors",
    "Making & repair"
  ],
  "The Rattling Relic": [
    "Indoors",
    "Making & repair"
  ],
  "The Spare Parts Chest": [
    "Indoors",
    "Making & repair"
  ],
  "The Workshop of Second Chances": [
    "Indoors",
    "Making & repair"
  ],
  "The Tool That Failed Inspection": [
    "Indoors",
    "Making & repair"
  ],
  "The Drawer of Doom": [
    "Indoors",
    "Making & repair"
  ],
  "A Screw Loose": [
    "Indoors",
    "Making & repair"
  ],
  "The Clockwork Diorama": [
    "Indoors",
    "Making & repair"
  ],
  "The Impossible Tower": [
    "Indoors",
    "Making & repair"
  ],
  "The Paper Machine": [
    "Indoors",
    "Making & repair"
  ],
  "The Working Prototype": [
    "Indoors",
    "Making & repair"
  ],
  "The Paper Airship": [
    "Indoors",
    "Making & repair"
  ],
  "The Flightless Flying Machine": [
    "Indoors",
    "Making & repair"
  ],
  "The Drawer of Lost Civilisations": [
    "Indoors",
    "Making & repair"
  ],
  "The Phoenix Object": [
    "Indoors",
    "Making & repair"
  ],
  "The Unclaimed Charger": [
    "Indoors",
    "Making & repair"
  ],
  "The Case of the Missing Keys": [
    "Indoors",
    "Making & repair"
  ],
  "The Great Crumb Inquest": [
    "Indoors",
    "Making & repair"
  ],
  "The Secret Atlas of Home": [
    "Indoors",
    "Making & repair"
  ],
  "The Fox's Closing Shift": [
    "Indoors",
    "Making & repair"
  ],
  "The Kitchen Herbarium": [
    "Indoors",
    "Nature"
  ],
  "The Windowsill Kingdom": [
    "Indoors",
    "Nature"
  ],
  "The Seed That Would Not Listen": [
    "Indoors",
    "Nature"
  ],
  "The Resurrection of the Windowsill": [
    "Indoors",
    "Nature"
  ],
  "A Thirsty Kingdom": [
    "Indoors",
    "Nature"
  ],
  "The Unsent Letter": [
    "Indoors",
    "Reflection"
  ],
  "The Quiet Hour": [
    "Indoors",
    "Reflection"
  ],
  "A Debt to Yesterday": [
    "Indoors",
    "Reflection"
  ],
  "The Unburied Task": [
    "Indoors",
    "Reflection"
  ],
  "A Minute of Order": [
    "Indoors",
    "Reflection"
  ],
  "The Scrolls of Tomorrow": [
    "Indoors",
    "Reflection"
  ],
  "The Lights Out Accord": [
    "Indoors",
    "Reflection"
  ],
  "The Guestbook of Ordinary Days": [
    "Indoors",
    "Reflection"
  ],
  "The Patient Rival": [
    "Indoors",
    "Physical practice"
  ],
  "The Hundredth Attempt": [
    "Indoors",
    "Physical practice"
  ],
  "The Five-Minute Squire": [
    "Indoors",
    "Physical practice"
  ],
  "The Rival in the Mirror": [
    "Indoors",
    "Physical practice"
  ],
  "A Shield for Another": [
    "Indoors",
    "Social & practical"
  ],
  "The Empty Table": [
    "Indoors",
    "Social & practical"
  ],
  "A Table for Two": [
    "Indoors",
    "Social & practical"
  ],
  "A Night Worth Remembering": [
    "Indoors",
    "Social & practical"
  ],
  "The Letter That Waited": [
    "Indoors",
    "Social & practical"
  ],
  "Return to Sender": [
    "Indoors",
    "Social & practical"
  ],
  "The Object with No Name": [
    "Indoors",
    "Creativity"
  ],
  "The Cabinet of Three Lives": [
    "Indoors",
    "Creativity"
  ],
  "The Grand Exhibition of Nothing": [
    "Indoors",
    "Creativity"
  ],
  "The Tavern Without a Tune": [
    "Indoors",
    "Creativity"
  ],
  "The Instrument That Wasn't": [
    "Indoors",
    "Creativity"
  ],
  "The Lost Transmission": [
    "PC",
    "Creativity"
  ],
  "The Sound of a Small World": [
    "PC",
    "Creativity"
  ],
  "The Midnight Concert": [
    "PC",
    "Creativity"
  ],
  "The Four-Note Curse": [
    "PC",
    "Creativity"
  ],
  "The Hundred-Word Tale": [
    "PC",
    "Creativity"
  ],
  "The Unreliable Narrator": [
    "PC",
    "Creativity"
  ],
  "A Story Worth Keeping": [
    "PC",
    "Creativity"
  ],
  "The Play That Ate Its Author": [
    "PC",
    "Creativity"
  ],
  "The Festival of False Endings": [
    "PC",
    "Creativity"
  ],
  "The Address That Vanished": [
    "PC",
    "Creativity"
  ],
  "Mail for the Future": [
    "PC",
    "Creativity"
  ],
  "The Letter to a Fictional Stranger": [
    "PC",
    "Creativity"
  ],
  "The Alderwick Dossier": [
    "PC",
    "Creativity"
  ],
  "A Message Across the Void": [
    "PC",
    "Creativity"
  ],
  "The Tiny Automation": [
    "PC",
    "Technology"
  ],
  "The Bureau of Unnecessary Steps": [
    "PC",
    "Technology"
  ],
  "The Machine That Saved Ten Minutes": [
    "PC",
    "Technology"
  ],
  "The Hundred Open Tabs": [
    "PC",
    "Technology"
  ],
  "The Case of the Vanishing Hour": [
    "PC",
    "Technology"
  ],
  "The Merchant of Small Fortunes": [
    "PC",
    "Technology"
  ],
  "The Five Runes": [
    "PC",
    "Knowledge"
  ],
  "Cipher of the Scribe": [
    "PC",
    "Knowledge"
  ],
  "The Apprentice Who Knew Too Much": [
    "PC",
    "Knowledge"
  ],
  "The Spell of Forgetting": [
    "PC",
    "Knowledge"
  ],
  "The Shield of Common Sense": [
    "PC",
    "Knowledge"
  ],
  "The Moon's Missing Face": [
    "PC",
    "Knowledge"
  ],
  "The Great Migration": [
    "PC",
    "Knowledge"
  ],
  "The Pocket Field Guide": [
    "PC",
    "Knowledge"
  ],
  "The Museum of Failed Inventions": [
    "PC",
    "Knowledge"
  ],
  "The Crooked Key": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Impossible Board": [
    "PC",
    "Mystery & puzzles"
  ],
  "A Puzzle for the Ages": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Tournament of One": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Locked Room Without a Lock": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Witness Who Lied": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Trial of the Missing Ring": [
    "PC",
    "Mystery & puzzles"
  ],
  "The Cargo Without a Destination": [
    "PC",
    "Exploration"
  ],
  "Postcards from Elsewhere": [
    "PC",
    "Exploration"
  ],
  "A Map of Small Wonders": [
    "PC",
    "Exploration"
  ],
  "The Map That Lied": [
    "PC",
    "Exploration"
  ],
  "A Map for the Lost": [
    "PC",
    "Exploration"
  ],
  "The Long Game": [
    "Flexible",
    "Reflection"
  ],
  "The Knight Without a Tournament": [
    "Flexible",
    "Reflection"
  ]
}
static func tags_for(q: Dictionary,name: String) -> Array:
	var meta: Variant=q.get("adventure")
	if meta is Dictionary:
		if meta.get("public",false)!=true: return []
		var environment: String=str(meta.get("environment",""))
		var activity: String=str(meta.get("activity",""))
		if environment in ENVIRONMENTS.slice(1) and activity in ACTIVITIES.slice(1): return [environment,activity]
		return []
	return PUBLIC_TAGS.get(name,[])

static func entries(c: Dictionary,s: Dictionary) -> Array:
	var result: Array=[]
	var seen: Dictionary={}
	var index: Dictionary=QUEST.site_index(c)
	var gates: Dictionary={}
	for site in c.get("questSites",[]):
		var name: String=str(site.get("q",""))
		if name.is_empty() or seen.has(name): continue
		var q: Dictionary=RULES.quest(c,name,str(s.get("name","")))
		if q.is_empty(): continue
		var tags: Array=tags_for(q,name)
		if tags.is_empty(): continue
		if (site.get("personal",false) and not c.get("personalQuestRequired",true)) or RULES.done(c,s,name): continue
		var gate: String=str(site.get("gate","alderwick"))
		if not gates.has(gate): gates[gate]=RULES.region(c,s,gate)
		if not gates[gate] or QUEST.locked(c,s,name,index): continue
		var steps: Array=q.get("steps",[])
		var progress: int=clampi(int(s.get("quests",{}).get(name,0)),0,steps.size())
		if progress>=steps.size(): continue
		var current: Array=steps[progress] if steps[progress] is Array else []
		if current.size()<3: continue
		var credited: float=maxf(0,float(s.get("questMinutes",{}).get(name,{}).get(str(progress),0)))
		var remaining: int=ceili(maxf(0,float(current[2])-credited))
		var total: int=remaining
		for i in range(progress+1,steps.size()):
			if steps[i] is Array and steps[i].size()>=3: total+=maxi(0,ceili(float(steps[i][2])))
		seen[name]=true
		result.append({"name":name,"environment":tags[0],"activity":tags[1],"minutes":remaining,"total":total,"step":str(current[0]),"skill":str(current[1]),"keeper":str(q.get("keeper","")),"site":str(site.get("name",q.get("site",""))),"area":str(site.get("area","")),"known":QUEST.known(s,name),"description":str(q.get("description",""))})
	for row in result: row["search_text"]=_search_text(row)
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["name"]).naturalnocasecmp_to(str(b["name"]))<0)
	return result

static func _search_text(row: Dictionary) -> String:
	return (str(row["name"])+" "+str(row["keeper"])+" "+str(row["site"])+" "+str(row["step"])+" "+str(row["skill"])+" "+str(row.get("description",""))).to_lower()

static func filtered(rows: Array,environment: String,activity: String,maximum: int,query: String,status: String="All open") -> Array:
	var result: Array=[]
	var needle: String=query.strip_edges().to_lower()
	for row in rows:
		if environment!="Any environment" and row["environment"]!=environment and row["environment"]!="Flexible": continue
		if activity!="Any activity" and row["activity"]!=activity: continue
		if maximum>0 and int(row["minutes"])>maximum: continue
		if status=="New" and row["known"]: continue
		if status=="In progress" and not row["known"]: continue
		if not needle.is_empty():
			var haystack: String=str(row["search_text"]) if row.has("search_text") else _search_text(row)
			if not haystack.contains(needle): continue
		result.append(row)
	return result

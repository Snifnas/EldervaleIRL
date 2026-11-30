extends RefCounted
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const VISITS=[["original-0","original-7","original-6"],["original-3","archive","oddments"],["original-4","clockwork","original-8"],["resonance","brass-ear","paper-theatre"],["deadletters","map-folly","original-1"],["original-2","healer","tea-garden"]]
const ERRANDS=["The Cup That Would Not Wash","A Table for Two","The Great Crumb Inquest","The Guestbook of Ordinary Days"]
const RUMOURS=[["fountain","Someone claims the Wishing Basin grants wishes. Bess says it mainly grants wet sleeves. Look for an elaborate fountain."],["cat","Three stone cats keep watch in the village. Nobody has seen them blink."],["clock","An old clock stands somewhere outside. It is remarkably untroubled by deadlines."],["moon-door","A door without a house has been seen among the village curiosities."],["postal-bird","Nim has competition: an unusually ambitious pigeon seems to have taken over a postbox."],["fox-statue","A stone fox is rumoured to be watching the village. Bess denies any family connection."],["glass-orbit","A small model of the heavens has appeared somewhere in Alderwick."],["quiet-stage","A little stage waits for a performance that may never happen."]]
const GREETINGS=["A late hour, even for the fox. Keep the noise down.","Morning. The kettle has more ambition than I do.","The afternoon crowd is in. Find a chair.","Evening, adventurer. The fire is warm and the stories are dubious."]
static func schedule(unix: int) -> Dictionary:
	var year: int=Time.get_datetime_dict_from_unix_time(unix)["year"]
	var shifted: int=unix+(3600 if unix>=RULES._last_sunday(year,3) and unix<RULES._last_sunday(year,10) else 0)
	var dt: Dictionary=Time.get_datetime_dict_from_unix_time(shifted)
	var weekday: int=posmod(int(dt["weekday"])+6,7)
	var period: int=floori(float(dt["hour"])/6.0)
	var roster: Array=VISITS[(weekday+period)%VISITS.size()]
	var offset: int=(weekday+period*2)%3
	return {"hour":dt["hour"],"period":period,"visitors":[roster[offset],roster[(offset+1)%3]],"day":RULES.lisbon_day(unix)}

static func rumour(s: Dictionary,unix: int) -> String:
	var unseen: Array=RUMOURS.filter(func(row: Array): return not QUEST.truthy(s.get("milestones",{}).get("town:"+row[0])))
	var pool: Array=unseen if not unseen.is_empty() else RUMOURS
	return pool[int(RULES.lisbon_day(unix).replace("-",""))%pool.size()][1]

static func guest_line(c: Dictionary,s: Dictionary,hub: String) -> String:
	var count: int=0
	for name in c.get("quests",{}):
		if c["quests"][name].get("hub")==hub and RULES.done(c,s,name): count+=1
	return "Good to see you again. You have finished "+str(count)+" of my assignments." if count>0 else "A quiet corner is welcome."

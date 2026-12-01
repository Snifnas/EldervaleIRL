extends RefCounted
const CATALOG=preload("res://media_catalog.gd")
const VERSION: int=1

# Episode identities, not mutable list indexes, are saved. A route version
# mismatch is rejected rather than silently giving or deleting progress.
static func index_of(route: Dictionary,id: String) -> int:
	var rows: Array=route.get("episodes",[])
	for i in range(rows.size()):
		if rows[i].get("id")==id: return i
	return -1

static func validate_route(route: Dictionary) -> bool:
	if str(route.get("id","")).is_empty() or int(route.get("version",0))<1: return false
	var lengths: Array=route.get("season_lengths",[])
	var chapters: Array=route.get("chapter_names",[])
	var rows: Array=route.get("episodes",[])
	if rows.is_empty() or lengths.size()!=chapters.size() or lengths.is_empty(): return false
	var previous: int=0
	var seen: Dictionary={}
	for row in rows:
		if not row is Dictionary: return false
		var season: int=int(row.get("season",0))
		var episode: int=int(row.get("episode",0))
		if season<1 or season>lengths.size() or episode<1 or episode>int(lengths[season-1]): return false
		var ordinal: int=season*1000+episode
		var id: String="s%02de%02d" % [season,episode]
		if ordinal<=previous or row.get("id")!=id or seen.has(id) or str(row.get("title","")).is_empty(): return false
		if int(row.get("minutes",0))<1 or int(row.get("minutes",0))>360: return false
		seen[id]=true
		previous=ordinal
	return true

static func fresh(route: Dictionary) -> Dictionary:
	return {"schema":VERSION,"route":str(route.get("id","")),"route_version":int(route.get("version",0)),"archived_through":"","viewed":[]}

static func valid_state(route: Dictionary,state: Dictionary) -> bool:
	if not validate_route(route) or state.get("schema")!=VERSION or state.get("route")!=route.get("id") or state.get("route_version")!=route.get("version"): return false
	var archived: Variant=state.get("archived_through")
	var viewed: Variant=state.get("viewed")
	if not archived is String or not viewed is Array: return false
	var start: int=index_of(route,archived)
	if not archived.is_empty() and start<0: return false
	var rows: Array=route["episodes"]
	if viewed.size()>rows.size()-start-1: return false
	for i in range(viewed.size()):
		var record: Variant=viewed[i]
		if not record is Dictionary or record.get("id")!=rows[start+i+1]["id"]: return false
		if not record.get("at") is String or str(record["at"]).is_empty() or str(record["at"]).length()>64: return false
	return true

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"error":reason}

# Archive is a one-time catch-up operation, not a completion command.
# Can be applied only to a pristine route and explicitly confirmed by its owner.
static func archive(route: Dictionary,state: Dictionary,checkpoint: String) -> Dictionary:
	if not valid_state(route,state): return fail("invalid_state")
	if not str(state["archived_through"]).is_empty() or not state["viewed"].is_empty(): return fail("already_started")
	if index_of(route,checkpoint)<0: return fail("unknown_checkpoint")
	var copy: Dictionary=state.duplicate(true)
	copy["archived_through"]=checkpoint
	return {"ok":true,"state":copy,"reward_eligible":false}

static func next_index(route: Dictionary,state: Dictionary) -> int:
	return index_of(route,str(state["archived_through"]))+1+state["viewed"].size()

# This pure reducer does NOT write to account saves or award XP. Future
# authoritative quest integration must validate and commit atomically.
static func complete(route: Dictionary,state: Dictionary,episode_id: String,stamp: String) -> Dictionary:
	if not valid_state(route,state): return fail("invalid_state")
	var i: int=next_index(route,state)
	var rows: Array=route["episodes"]
	if i>=rows.size(): return fail("route_complete")
	if rows[i]["id"]!=episode_id: return fail("not_current_episode")
	if stamp.is_empty() or stamp.length()>64: return fail("invalid_timestamp")
	var copy: Dictionary=state.duplicate(true)
	copy["viewed"].append({"id":episode_id,"at":stamp})
	return {"ok":true,"state":copy,"reward_eligible":false}

static func _episode_view(row: Dictionary) -> Dictionary:
	return {"id":row["id"],"season":row["season"],"episode":row["episode"],"title":row["title"],"minutes":row["minutes"]}

# All public UI must consume this projection. No future title, ID, objective,
# recap, character detail or reward description leaves the private catalogue.
static func view(route: Dictionary,state: Dictionary) -> Dictionary:
	if not valid_state(route,state): return fail("invalid_state")
	var rows: Array=route["episodes"]
	var next: int=next_index(route,state)
	var archived: int=index_of(route,str(state["archived_through"]))+1
	var chapters: Array=[]
	for i in range(route["chapter_names"].size()):
		var count: int=0
		var covered: int=0
		for j in range(rows.size()):
			if int(rows[j]["season"])!=i+1: continue
			count+=1
			if j<next: covered+=1
		var status: String="complete" if covered==count and count>0 else "current" if next<rows.size() and rows[next]["season"]==i+1 else "locked"
		chapters.append({"chapter":i+1,"name":str(route["chapter_names"][i]) if status!="locked" else "Chapter %d" % (i+1),"status":status,"covered":covered,"total":count})
	var history: Array=[]
	for i in range(next):
		var row: Dictionary=_episode_view(rows[i])
		row["status"]="archived" if i<archived else "viewed"
		if i>=archived: row["at"]=state["viewed"][i-archived]["at"]
		history.append(row)
	var current: Dictionary=_episode_view(rows[next]) if next<rows.size() else {}
	# Numeric recap gaps are only available once a later episode has been
	# confirmed/archived. Never include unseen episodes beyond the frontier.
	var recap_gaps: Array=[]
	var selected: Dictionary={}
	for row in rows: selected[row["season"]*1000+row["episode"]]=true
	if next>0:
		var frontier: Dictionary=rows[next-1]
		for season in range(1,int(frontier["season"])+1):
			var last: int=int(frontier["episode"]) if season==int(frontier["season"]) else int(route["season_lengths"][season-1])
			for episode in range(1,last+1):
				if not selected.has(season*1000+episode):
					recap_gaps.append({"season":season,"episode":episode})
	return {"ok":true,"title":route["title"],"questline":route["questline"],"chapters":chapters,"history":history,"current":current,"archived":archived,"viewed":state["viewed"].size(),"total":rows.size(),"finished":next==rows.size(),"recap_gaps":recap_gaps}

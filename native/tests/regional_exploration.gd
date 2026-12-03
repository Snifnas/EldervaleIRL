extends SceneTree
const EXP=preload("res://exploration_rules.gd")
const RARE=preload("res://rare_frontier.gd")
const HIDDEN=preload("res://hidden_interiors.gd")
const ENV=preload("res://frontier_environment.gd")
const ART=preload("res://world_art.gd")
const LINKS=preload("res://frontier_connections.gd")
const LIGHTS=preload("res://distant_lights.gd")
const CAL=preload("res://world_event_calendar.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
const RULES=preload("res://game_rules.gd")
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var now: int=1795996800
	var stamp: String=Time.get_datetime_string_from_unix_time(now)+".000Z"
	assert(LINKS.project(c,s).is_empty())
	var route_fixture: Dictionary=s.duplicate(true)
	route_fixture["milestones"]={}
	for link in HIDDEN.PASSAGES:
		assert(not HIDDEN.passage_open(c,route_fixture,link))
		assert(HIDDEN.other_end(link,"unknown").is_empty())
	for chamber in HIDDEN.ROOMS:
		route_fixture["milestones"][EXP.key(chamber["site"])]={"kind":"exploration"}
	for link in HIDDEN.PASSAGES:
		assert(not HIDDEN.passage_open(c,route_fixture,link))
	for chamber in HIDDEN.ROOMS:
		route_fixture["milestones"][HIDDEN.key(chamber["id"])]={"kind":"exploration"}
	for link in HIDDEN.PASSAGES:
		assert(HIDDEN.passage_open(c,route_fixture,link))
		for endpoint in [link["a"],link["b"]]:
			var corridor: Dictionary=HIDDEN.corridor(link,endpoint)
			assert(HIDDEN.passage_valid(c,route_fixture,corridor))
			assert(corridor["from"]==endpoint and corridor["to"]==HIDDEN.other_end(link,endpoint))
			assert(corridor["plans"][0]["spots"].size()==2)
			var revoked: Dictionary=route_fixture.duplicate(true)
			revoked["milestones"].erase(HIDDEN.key(endpoint))
			assert(not HIDDEN.passage_valid(c,revoked,corridor))
			var missing_site: Dictionary=route_fixture.duplicate(true)
			missing_site["milestones"].erase(EXP.key(HIDDEN.definition(endpoint)["site"]))
			assert(not HIDDEN.passage_valid(c,missing_site,corridor))
			var forged: Dictionary=corridor.duplicate(true)
			forged["to"]="unknown"
			assert(not HIDDEN.passage_valid(c,route_fixture,forged))
	assert(LINKS.referral(c,s,"star-watch",CAL.EPOCH).is_empty())
	var fixture: Dictionary=s.duplicate(true)
	fixture["milestones"]={}
	fixture["milestones"][EXP.key("seed-tally")]={"kind":"exploration"}
	assert(LINKS.project(c,fixture).is_empty())
	fixture["milestones"][EXP.key("astronomers-deposit")]={"kind":"exploration"}
	var threads: Array=LINKS.project(c,fixture)
	assert(threads.size()==1 and threads[0]["id"]=="alignment")
	assert(threads[0]["sources"].size()==1)
	assert(LINKS.referral(c,fixture,"star-watch",CAL.EPOCH).is_empty())
	assert(not LINKS.referral(c,fixture,"star-watch",CAL.EPOCH+13*CAL.DAY).is_empty())
	assert(LINKS.referral(c,fixture,"unrelated",CAL.EPOCH+13*CAL.DAY).is_empty())
	fixture["milestones"][LIGHTS.key(0)]={"kind":"phenomenon"}
	fixture["milestones"][LIGHTS.key(1)]={"kind":"phenomenon"}
	var before: Dictionary=fixture.duplicate(true)
	threads=LINKS.project(c,fixture)
	assert(threads[0]["sources"].size()==2)
	assert(SAVE.same_json(before,fixture))
	assert(LINKS.referral(c,fixture,"star-watch",CAL.EPOCH+13*CAL.DAY).is_empty())
	var regions: Dictionary={}
	var ids: Dictionary={}
	for row in EXP.SITES:
		var scene: Dictionary=ENV.definition(row["id"])
		assert(not scene.is_empty() and not str(scene["observation"]).is_empty())
		assert(scene["props"].size() in ([3] if row.get("forgotten",false) else [1,2]))
		for prop in scene["props"]:
			if ART.FRONTIER_ARCH.has(prop[0]):
				assert(ART.frontier_mesh(prop[0])!=null)
			else:
				assert(ResourceLoader.exists("res://assets/art/"+str(prop[0])+".glb"))
			assert(float(prop[1])>0.0 and float(prop[1])<=(1.6 if row.get("forgotten",false) else 0.5))
		assert(not ids.has(row["id"]))
		ids[row["id"]]=true
		regions[row["region"]]=int(regions.get(row["region"],0))+1
		assert(ResourceLoader.exists("res://assets/art/"+str(row["model"])+".glb"))
		if row["region"]!="alderwick":
			assert(not EXP.available(c,s,row))
			assert(not PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now).get("ok",false))
	assert(regions.size()==13 and ids.size()==19)
	assert(ENV.SCENES.size()==ids.size() and ENV.definition("unknown").is_empty())
	s["worldUnlocks"]={}
	for region in c["regions"]:
		assert(regions.has(region["id"]))
		s["worldUnlocks"][region["id"]]=true
	var initial: Dictionary=s.duplicate(true)
	for row in EXP.SITES:
		assert(EXP.available(c,s,row))
		var result: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now)
		assert(result.get("ok",false))
		s=result["state"]
		assert(EXP.discovered(s,row["id"]))
		assert(not PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now).get("ok",false))
	var rare_initial: Dictionary=s.duplicate(true)
	var rare_ids: Dictionary={}
	for row in RARE.ENCOUNTERS:
		var id: String=row["id"]
		assert(not rare_ids.has(id) and not EXP.definition(row["site"]).is_empty())
		rare_ids[id]=true
		var wrong: Dictionary=s.duplicate(true)
		wrong["milestones"].erase(EXP.key(row["site"]))
		assert(not PROG.apply(c,wrong,{"kind":"rare_observation","id":id,"site":row["site"]},stamp,now).get("ok",false))
		assert(not PROG.apply(c,s,{"kind":"rare_observation","id":id,"site":"unknown"},stamp,now).get("ok",false))
		var result: Dictionary=PROG.apply(c,s,{"kind":"rare_observation","id":id,"site":row["site"]},stamp,now)
		assert(result.get("ok",false))
		s=result["state"]
		assert(RARE.recorded(s,id))
		assert(not PROG.apply(c,s,{"kind":"rare_observation","id":id,"site":row["site"]},stamp,now).get("ok",false))
	assert(rare_ids.size()==3)
	assert(RARE.matches(RARE.definition("dusk-traveller"),"dusk","rain",0.4))
	assert(not RARE.matches(RARE.definition("dusk-traveller"),"day","clear",1.0))
	assert(RARE.matches(RARE.definition("mist-deer"),"day","fog",1.0))
	assert(not RARE.matches(RARE.definition("mist-deer"),"day","clear",1.0))
	assert(RARE.matches(RARE.definition("reed-lights"),"night","clear",0.0))
	assert(not RARE.matches(RARE.definition("reed-lights"),"night","rain",0.0))
	assert(not RARE.matches(RARE.definition("reed-lights"),"day","clear",1.0))
	for field in ["xp","coins","qp","inventory","equip","collection","worldUnlocks"]:
		assert(SAVE.same_json(s.get(field),rare_initial.get(field)))
	var connections: Array=LINKS.project(c,s)
	assert(connections.size()==4)
	for thread in connections:
		assert(thread["sources"].size()>=2)
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65","worldUnlocks"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	# Round-trip every confirmed milestone through the same browser-compatible
	# serialization used by the native save contract.
	var restored: Variant=JSON.parse_string(SAVE.browser_json(s))
	assert(restored is Dictionary and SAVE.valid_state(restored,c["skills"]))
	for row in EXP.SITES: assert(EXP.discovered(restored,row["id"]))
	for row in RARE.ENCOUNTERS: assert(RARE.recorded(restored,row["id"]))
	assert(SAVE.same_json(s,restored))
	print("EX5_REGIONS_OK")
	print("EX10_INTEGRATION_OK")
	quit(0)

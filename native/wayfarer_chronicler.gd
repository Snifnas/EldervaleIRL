extends RefCounted
# Stable identity, temporary outdoor anchor; VG3 moves the same NPC to his lodge.
const ID="wayfarer-archive"
const COAT="Ashwood travelling coat"
const POINT=Vector2(7.5,-5.5)
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")

static func person(point: Vector2=POINT) -> Dictionary:
	return {"id":ID,"hub":ID,"name":"Silas Ashwood","role":"The Chronicler of Worlds","gate":"alderwick","x":point.x,"z":point.y,"color":"#74513a","intro":"Some worlds are remembered in books. Others must be walked through.","game_hub":true}

static func identity(data: Dictionary) -> bool:
	return data.get("id")==ID and data.get("game_hub")==true

static func costume() -> Dictionary:
	return {COAT:{"slot":"body","design":"coat","color":"#74513a","accent":"#aa8c58"}}

static func look() -> Dictionary:
	return {"outfit":{"body":COAT,"feet":"Leather boots"},"primary":"#74513a","accent":"#aa8c58","skin":"#bd906c","hair":"#80786b","iris":"#5f684c","height":1.07,"width":1.035,"age":0.83,"phase":0.61,"hash":7348319}

static func site(allowed: Callable) -> Variant:
	if allowed.call(POINT): return POINT
	for radius in [1.5,3.0,4.5,6.0,8.0,10.0,12.0,15.0]:
		for i in range(24):
			var angle: float=TAU*float(i)/24.0
			var p: Vector2=POINT+Vector2(cos(angle),sin(angle))*float(radius)
			if allowed.call(p): return p
	return null

static func conversation(s: Dictionary,lodge: bool=false) -> Dictionary:
	var field: Variant=s.get(P.FIELD,{})
	var invalid: bool=not field is Dictionary
	var accepted: bool=false
	if not invalid:
		accepted=field.has(C.RDR2)
		invalid=accepted and not P.valid(s,C.RDR2)
	var topics: Array=[
		{"label":"Who are you?","text":"I am Silas Ashwood. I spent my younger years following roads that did not appear on any map. Now I keep the stories of travellers who return from worlds beyond our own."},
		{"label":"The Wayfarer's Archive","text":"I am collecting accounts for a new archive here in Alderwick. For now, you will find me at this meeting place. A proper lodge will give these chronicles a home."},
		{"label":"What is The Last Frontier?","text":"A story of the fading American frontier. Follow its single-player story at your own pace, through six chapters and both parts of the epilogue. There is no need to finish every side activity."},
		{"label":"How are adventures recorded?","text":"Tell me only when you have truly completed the current chapter. You can resume an existing adventure without receiving old rewards. There are no timers, no repeatable rewards and no requirement to play every day."}
	]
	if lodge: topics[1]["text"]="The Wayfarer\u0027s Archive is open. The travel table and chronicle shelf preserve your journeys, and the hearth is always warm."
	if invalid: return {"mode":"invalid","speech":"Your chronicle has an entry I cannot reconcile. I will not overwrite it.","assignment":"","status":"Record unavailable","topics":topics}
	if not accepted: return {"mode":"offer","speech":"Some worlds are remembered in books. Others must be walked through. Shall we begin with a journey into the fading frontier?","assignment":"Red Dead Redemption 2 · Chapter 1","status":"Not accepted","topics":topics}
	var view: Dictionary=P.projection(s,C.RDR2)
	for step in view["steps"]:
		if step["status"] in ["archived","completed"] and step.has("story"):
			var story: Dictionary=step["story"]
			topics.append({"label":"Recall "+str(step["label"])+" · "+str(story["name"]),"text":str(story["recap"])+"\n\n"+str(story["reflection"])})
	if view["finished"]:
		return {"mode":"finished","speech":"You have walked the whole frontier. The chronicle is yours now; keep what the journey meant to you.","assignment":"","status":"The Last Frontier completed · Worldwalker · case entitlement earned","topics":topics}
	var current: Dictionary=view["current"]
	var text: String=str(current.get("story",{}).get("intro","Welcome back. A journey is worth remembering, not rushing."))
	if int(view["covered"])==0: text="The first steps are yours to take. Come back when you have completed the opening chapter."
	elif int(view["covered"])==int(view["archived"]): text="Then we will begin where you left off. I have preserved the earlier chapters without awarding them twice."
	return {"mode":"active","speech":text,"assignment":"Complete "+str(current["label"])+" in Red Dead Redemption 2","status":"%d / %d milestones covered" % [view["covered"],view["total"]],"current":current,"topics":topics}

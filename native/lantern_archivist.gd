extends RefCounted
# Native-only identity and temporary outdoor meeting point. I11.3 moves
# the keeper to the archive doorway without changing his stable ID.
const ID="lantern-archive"
const ROUTE="the-mentalist"
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")
const COAT="Voss tailored coat"
const GLASSES="Voss brass spectacles"
const POINT=Vector2(-7.2,4.1)

static func person() -> Dictionary:
	return {"id":ID,"hub":ID,"name":"Elias Voss","role":"Retired illusionist · Film archivist","gate":"alderwick","x":POINT.x,"z":POINT.y,"color":"#3f2a35","intro":"A story is an excellent illusion. The trick is knowing where to look.","media_hub":true}

static func identity(data: Dictionary) -> bool:
	return str(data.get("id",""))==ID and bool(data.get("media_hub",false))

static func costume() -> Dictionary:
	# Presentation-only metadata. These are never inserted into the item catalogue.
	return {COAT:{"slot":"body","design":"archivist","color":"#312b30","accent":"#843c49"},GLASSES:{"slot":"head","design":"spectacles","color":"#b99a62"}}

static func look() -> Dictionary:
	return {"outfit":{"body":COAT,"head":GLASSES,"feet":"Leather boots"},"primary":"#3f2a35","accent":"#333239","skin":"#d4ad8d","hair":"#817b74","iris":"#52666c","height":1.045,"width":0.97,"age":0.77,"phase":0.38,"hash":6214281}

# Consumes only the spoiler-filtered projection. No titles or plots from
# future episodes are embedded in dialogue; state is an optional future input.
static func conversation(owner: String,progress: Dictionary={}) -> Dictionary:
	var route: Dictionary=C.get_route(ROUTE)
	var snapshot: Dictionary=progress.duplicate(true)
	var preview: bool=snapshot.is_empty()
	if preview:
		snapshot=P.fresh(route)
		var checkpoint: String=C.suggested_checkpoint(owner,ROUTE)
		if not checkpoint.is_empty():
			var proposal: Dictionary=P.archive(route,snapshot,checkpoint)
			if proposal.get("ok"): snapshot=proposal["state"]
	var view: Dictionary=P.view(route,snapshot)
	if not view.get("ok"):
		return {"speech":"A misfiled reel is worse than a missing one. We should repair the catalogue before proceeding.","assignment":"","status":"Archive records unavailable.","topics":[{"label":"About the archive","text":"I collect stories, not rumours. We can resume when the records are in order."}]}
	var current: Dictionary=view["current"]
	var text: String
	if view["finished"]: text="The last reel has turned. Tell me, did you see the same story at the end as you did at the beginning?"
	elif int(view["viewed"])>0: text="Welcome back. A good observer revises their theory when the evidence changes. A bad one merely rearranges the evidence."
	elif int(view["archived"])>0: text="You already know much of this story. I see no reason to make you repeat it. We can resume at the next reel."
	else: text="I used to make things disappear for a living. Now I collect stories about people who notice what everyone else misses."
	var assignment: String="" if current.is_empty() else "S%dE%02d · %s" % [current["season"],current["episode"],current["title"]]
	var topics: Array=[
		{"label":"Who are you?","text":"Elias Voss. Once an illusionist; now a keeper of stories. An audience is quite willing to be deceived, provided the deception is elegant."},
		{"label":"The Lantern Archive","text":"The screening room is open. The reels are in the library, and the study is quiet enough to think. The projector is an old lantern mechanism; you may stop it whenever you prefer."},
		{"label":"The Scarlet Archive","text":"A collection of recordings about an unusually observant investigator. Watch the essential episodes in order. The rest can wait; this is entertainment, not an examination."},
		{"label":"How does viewing work?","text":"Watch the episode outside Eldervale. Accept the collection, then confirm each episode in your quest journal. Earlier covered episodes need not be watched again or rewarded twice. The study keeps your evidence and personal theories, without judging your deductions. Complete chapters to collect film canisters and unlock keepsakes in the Rewards tab."}
	]
	return {"speech":text,"assignment":assignment,"status":"Suggested starting point · not yet saved" if preview else "Viewing record · accepted","topics":topics,"finished":view["finished"]}

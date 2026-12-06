extends RefCounted
# VA1: original authored objectives; no transcript, copyrighted artwork or new save fields.
const OWNER="nuninhooo"
const ID="veiled-archive"
const LINE="The Veiled Archive · The Man of Two Worlds"
const SITE="Veiled Archive outpost"
const VIDEO="https://www.youtube.com/watch?v=_FLuKby8Xls"
const RED_BOOK="https://www.loc.gov/exhibits/red-book-of-carl-jung/"
const BAIR="https://freshairarchive.org/segments/biographer-deirdre-bair"
const ANCHOR=Vector2(-4.55,-9.375)
# name, minutes, fixed XP, gp, qp, reward, slot, design, rarity, colour, dialogue, objective
const ROWS=[
	["The Sealed Manuscript",50,90,35,0,"Unopened Black Notebook","material","book",1,"#51465b","A sealed manuscript has reached my desk. Do not mistake its seal for a guarantee of truth.","Watch the first approximately 50 minutes of the supplied documentary. Privately record three interesting claims or questions, noting where they appeared."],
	["Behind the Persona",50,90,35,0,"Fragment of the Mask","material","crystal",1,"#b19b7c","A scholar's public reputation and private interests are different records. Neither tells the whole story.","Resume the documentary from your last position for approximately 50 minutes. Identify two claims about Jung's public work and private interests; distinguish evidence from interpretation."],
	["The Alchemist's Inheritance",52,90,40,0,"Alchemist's Sigil","material","gem",2,"#b59a55","The alchemist's furnace may be a metaphor, not proof of hidden powers.","Finish the documentary from your last position. Summarise Jung's proposed symbolic interpretation of alchemy and identify one alternative interpretation. If the film does not address it, consult a reliable historical source."],
	["The Crimson Folio",40,120,50,0,"Crimson Folio","material","book",2,"#842b3c","The red folio is a window into a scholar's imagination, not a medical verdict.","Explore the Library of Congress Red Book exhibition. Record the historical context, one example of a symbol and the limits of what this material establishes."],
	["Agent 488",35,105,45,0,"Archivist's Cipher Ring","ring","gem",3,"#aa925e","A dossier may document a contact without explaining every motive. Follow the records, not the rumours.","Read or listen to the Deirdre Bair interview, focusing on wartime intelligence. Distinguish the reported relationship from claims about motive or wider conspiracies; note any uncertainty."],
	["The Weight of Evidence",25,90,35,0,"Lens of Discernment","material","crystal",3,"#648b9b","The archive values a revised judgment more than an impressive certainty.","Choose the documentary's most consequential claim. Compare at least two independent credible sources when available, consider a competing explanation and label the claim documented, theoretical, interpretative, speculative or disputed. Lack of evidence is an acceptable finding."],
	["The Keeper of Two Faces",25,75,60,2,"Mantle of the Unveiled","cape","cape",3,"#512b41","You have returned with questions as well as answers. That is the mark of a keeper.","Write a private 150–250 word assessment of Jung: what you learned, what changed your view, what remains unsubstantiated and what evidence would change your mind. Agreement with the documentary is not required."]
]


# VA6: all seven artefacts are account-bound, cosmetic / display rewards.
# Titles use the shared milestone record format; no extra XP or GP.
const TITLE_ROWS=[
	[1,"archive:jung:initiated","The First Seal","Initiate of the Archive"],
	[4,"archive:jung:scholar","The Crimson Record","Scholar of the Veil"],
	[7,"archive:jung:keeper","The Man of Two Worlds","Keeper of the Archive"]
]
const ICONS=["notebook","mask","sigil","folio","ring","lens","mantle"]
const MANTLE="Mantle of the Unveiled"
const RING="Archivist's Cipher Ring"

static func costume() -> Dictionary:
	return {MANTLE:{"slot":"cape","design":"cape","color":"#512b41"},RING:{"slot":"ring","design":"gemring","color":"#aa925e"}}

static func icon_path(name: String) -> String:
	for i in range(ROWS.size()):
		if ROWS[i][5]==name: return "res://assets/hud/veiled-"+ICONS[i]+".svg"
	return ""

static func earned_count(s: Dictionary) -> int:
	if str(s.get("name","")).to_lower()!=OWNER: return 0
	var records: Variant=s.get("questCompletions",{})
	var progress: Variant=s.get("quests",{})
	if not records is Dictionary or not progress is Dictionary: return 0
	var count: int=0
	for row in ROWS:
		var receipt: Variant=records.get(row[0])
		if not receipt is Dictionary or receipt.get("item")!=row[5] or not receipt.get("t") is String or str(receipt["t"]).is_empty() or progress.get(row[0],0)!=1: break
		count+=1
	return count

static func earned_titles(s: Dictionary) -> Array:
	var result: Array=[]
	var count: int=earned_count(s)
	for row in TITLE_ROWS:
		if count>=row[0]: result.append(row)
	return result

static func person(point: Vector2) -> Dictionary:
	return {"id":ID,"hub":ID,"name":"The Archivist","role":"Keeper of the Veiled Archive","gate":"alderwick","x":point.x,"z":point.y,"color":"#51405f","intro":"Not everything hidden is true. Not everything true is visible. I collect discarded ideas, but evidence is the price of admission."}

static func candidate_points() -> Array[Vector2]:
	var points: Array[Vector2]=[]
	for radius in [3.0,4.0,5.0,6.0,8.0,10.0,12.0,15.0]:
		for i in range(24):
			var angle: float=TAU*float(i)/24.0
			points.append(ANCHOR+Vector2(cos(angle),sin(angle))*float(radius))
	return points

static func source(index: int) -> String:
	if index<3: return VIDEO
	if index==3: return RED_BOOK
	if index==4: return BAIR
	return ""

static func augment(c: Dictionary) -> void:
	if not c.has("quests") or c["quests"].has(ROWS[0][0]): return
	var previous: Array=[]
	for i in range(ROWS.size()):
		var row: Array=ROWS[i]
		var name: String=row[0]
		var reward: String=row[5]
		var slot: String=row[6]
		var raw: Dictionary={"n":reward,"s":slot,"k":"","l":1,"r":row[8],"c":row[9],"v":0,"b":0,"design":row[7],"gate":"alderwick","rewardOnly":true,"quest":name,"source":"Veiled Archive · Account-bound artefact. Cosmetic or display only.","combatPower":0}
		c["rawItems"].append(raw)
		var item: Dictionary=raw.duplicate(true)
		item.merge({"slot":slot,"skill":"","level":1,"rarity":row[8],"color":row[9]},true)
		c["items"][reward]=item
		var url: String=source(i)
		var objective: String=row[11]+(" Source: "+url if not url.is_empty() else "")+" Keep notes privately; do not submit confidential information."
		c["quests"][name]={"name":name,"owner":OWNER,"difficulty":"Novice" if i<3 else "Intermediate","description":row[10]+" "+objective,"steps":[[objective,"Magic",row[1]]],"prerequisites":previous.duplicate(),"qp":row[4],"gp":row[3],"reward":reward,"bonus":{"Magic":0},"extra":null,"site":SITE,"gate":"alderwick","keeper":"The Archivist","hub":ID,"line":LINE,"personal":false,"chain":true,"fixedReadingXp":[row[2]],"veiledArchive":true,"sourceUrl":url}
		c["questSites"].append({"q":name,"x":ANCHOR.x,"z":ANCHOR.y,"name":SITE,"area":"Alderwick","gate":"alderwick","hub":ID,"line":LINE,"chain":true,"type":"library"})
		previous=[name]

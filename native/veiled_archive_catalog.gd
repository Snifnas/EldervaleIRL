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


const BRANCH_ROWS=[
	["hermetic","The Hermetic Tradition","The Library of Hermes",35,65,20,"Hermetic Index","https://cswr.hds.harvard.edu/news/2026/07/07/corpus-hermeticum-xiii","Harvard CSWR · Corpus Hermeticum XIII","Read the historical introduction. Identify the text's cultural setting and distinguish its religious claims from evidence about its origins."],
	["hermetic","The Hermetic Tradition","The Furnace of Symbols",45,85,30,"Hermetic Concordance","https://ash.uva.nl/research/research-centres-and-research-groups/history-of-hermetic-philosophy-and-related-currents","University of Amsterdam · History of Hermetic Philosophy","Compare the academic overview of Hermeticism, Gnosticism, Paracelsianism and alchemy with the Jung investigation. Record two differences between historical practice and later symbolic readings; identify one uncertainty."],
	["sleep","The Sleeping Man","The Fourth Way",35,65,20,"Fourth Way Dossier","https://gurdjieff.com/about-gurdjieff/","Gurdjieff Society · insider account","Read the movement's own account of Gurdjieff and the Fourth Way. Distinguish biographical claims, teachings and the group's perspective. No exercises or initiation are required."],
	["sleep","The Sleeping Man","The Observer and the Machine",40,75,30,"Mirror of Attention","https://academic.oup.com/book/32271/chapter-abstract/268471199","Oxford Academic · An Overview of Gurdjieff's Ideas","Read the scholarly abstract and accessible material. Compare self-remembering and automatic behaviour as concepts with ordinary attention and habit; identify what would require empirical evidence. No sleep deprivation or intensive practices."],
	["steiner","Beyond the Visible","The Architect of Invisible Worlds",35,65,20,"Anthroposophical Index","https://www.cambridge.org/core/books/abs/cambridge-handbook-of-western-mysticism-and-esotericism/rudolf-steiner-and-anthroposophy/B51924D7230C23F361335D327C97D6CC","Cambridge University Press · Rudolf Steiner and Anthroposophy","Read the accessible scholarly summary and distinguish Steiner's historical influence from his metaphysical claims. Note which claims are not independently established."],
	["steiner","Beyond the Visible","The Boundary of Knowing",35,65,30,"Boundary Tablet","https://rsarchive.org/Lectures/GA080a/English/SOL/19220118p01.html","Rudolf Steiner Archive · The Essence of Anthroposophy (primary source)","Compare the accessible primary lecture with the scholarly summary. Identify one testable claim, one metaphysical claim and a limitation of introspection. Do not apply unproven health or educational recommendations."],
	["myth","The Eternal Myth","The Pattern of the Hero",35,65,20,"Mythographer's Leaf","https://www.jcf.org/learn/joseph-campbell-heros-journey","Joseph Campbell Foundation · The Hero's Journey","Read the Foundation's account and identify the proposed narrative pattern. Explain the difference between a recurring motif and a universal theory."],
	["myth","The Eternal Myth","The Stories That Resist",40,75,30,"Atlas of Many Stories","https://teachersinstitute.yale.edu/curriculum/units/2024/1/24.01.04/5","Yale Teachers Institute · Heroes, Past and Present","Compare two myths or stories using the model, including one element that does not fit. Explain how historical and cultural context could change the interpretation."],
	["sublime","The Infinite Horizon","The Limits of Imagination",35,65,20,"Horizon Leaf","https://plato.stanford.edu/archives/spr2024/entries/kant-aesthetics/","Stanford Encyclopedia of Philosophy · Kant's Aesthetics, section 2.7","Read the section on the sublime and distinguish the mathematical and dynamical forms. Compare their philosophical meanings with a safe ordinary experience or artwork."],
	["sublime","The Infinite Horizon","Wonder Without Certainty",35,65,30,"Aesthetic Compass","https://plato.stanford.edu/entries/aesthetics-18th-british/","Stanford Encyclopedia of Philosophy · 18th Century British Aesthetics","Read the discussion of Burke's sublime. Compare Burke, Kant and your existing Greene studies if available. Identify one shared idea and one disagreement; no dangerous experience is needed."],
	["orders","The Invisible Orders","The Brotherhood in the Record",40,75,20,"Fraternity Register","https://cswr.hds.harvard.edu/news/2026/08/03/freemasonry","Harvard CSWR · Freemasonry","Read the historical overview and construct a brief chronology of documented organisations and their symbols. Distinguish evidence of membership from claims about influence."],
	["orders","The Invisible Orders","The Myth of the Hidden Hand",40,75,30,"Seal of Provenance","https://doi.org/10.1093/acprof%3Aoso/9780199750993.003.0003","Oxford Academic · Freemasons and the Rose Cross","Use the accessible abstract and Harvard overview to compare Rosicrucian manifestos, Freemasonry and later occult revivals. Identify a claim about continuity that would need independent primary evidence; shared symbolism is not proof of coordination."],
	["synthesis","The Great Synthesis","The Archive of Open Questions",50,90,40,"Codex of Open Questions","","","Review all seven investigations. Write a private synthesis linking three concepts, contrasting two explanations, and naming two claims you reject or suspend judgment on. Include source references and explain what would change your mind. Agreement with any tradition is unnecessary."]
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
	augment_branches(c)

# VA7: two sequential assignments per independent path; synthesis requires all paths.
static func branch_prerequisites(i: int) -> Array:
	if i==BRANCH_ROWS.size()-1:
		var required: Array=[ROWS[6][0]]
		for j in range(1,BRANCH_ROWS.size()-1,2): required.append(BRANCH_ROWS[j][2])
		return required
	return [ROWS[0][0]] if i%2==0 else [BRANCH_ROWS[i-1][2]]

static func augment_branches(c: Dictionary) -> void:
	for i in range(BRANCH_ROWS.size()):
		var row: Array=BRANCH_ROWS[i]
		var name: String=row[2]
		if c["quests"].has(name): continue
		var reward: String=row[6]
		var line: String="The Veiled Archive · "+row[1]
		var raw: Dictionary={"n":reward,"s":"material","k":"","l":1,"r":2 if i==BRANCH_ROWS.size()-1 else 1,"c":"#a39470","v":0,"b":0,"design":"book","gate":"alderwick","rewardOnly":true,"quest":name,"source":"Veiled Archive · Account-bound research record"}
		c["rawItems"].append(raw)
		var item: Dictionary=raw.duplicate(true)
		item.merge({"slot":"material","skill":"","level":1,"rarity":raw["r"],"color":raw["c"]},true)
		c["items"][reward]=item
		var objective: String=row[9]+(" Source: "+row[7] if not str(row[7]).is_empty() else "")+" Keep notes privately; do not submit confidential information."
		c["quests"][name]={"name":name,"owner":OWNER,"difficulty":"Intermediate","description":objective,"steps":[[objective,"Magic",row[3]]],"prerequisites":branch_prerequisites(i),"qp":0,"gp":row[5],"reward":reward,"bonus":{"Magic":0},"extra":null,"site":SITE,"gate":"alderwick","keeper":"The Archivist","hub":ID,"line":line,"personal":false,"chain":true,"fixedReadingXp":[row[4]],"veiledArchive":true,"archiveBranch":row[0],"sourceUrl":row[7]}
		c["questSites"].append({"q":name,"x":ANCHOR.x,"z":ANCHOR.y,"name":SITE,"area":"Alderwick","gate":"alderwick","hub":ID,"line":line,"chain":true,"type":"library"})

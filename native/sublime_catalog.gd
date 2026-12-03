extends RefCounted
# SL1: original quest adaptation; no book text or artwork embedded.
const NAME="Beyond the Veil"
const BOOK="The Law of the Sublime"
const OWNER="nuninhooo"
const LINE="Greene · Beyond the Veil"
# PDF page numbers (one-based), not print pagination. Viking ebook ISBN 9781984881052.
# [source section, original objective title, first page, last page, skill, target minutes, fixed chapter XP, original instruction]
const ROWS=[
	["Preface","The First Threshold",12,26,"Magic",35,70,"Read the preface and consider the difference between genuine wonder and manufactured distraction."],
	["Chapter 1","Beyond the Stars",27,59,"Magic",75,165,"Read the chapter on cosmic scale, time and the limits of familiar perception."],
	["Chapter 2","The Living World",60,101,"Magic",95,205,"Read the chapter on evolution and the extraordinary variety of living systems."],
	["Chapter 3","The Ancient Fire",102,143,"Prayer",95,205,"Read the chapter on ancestral worldviews, symbolism and ritual as historical ideas."],
	["Chapter 4","The Forgotten Lens",144,180,"Magic",85,180,"Read the chapter on childhood perception and rediscovering curiosity."],
	["Chapter 5","The Mind's Window",181,217,"Magic",85,180,"Read the chapter on perception and consciousness; distinguish empirical claims from interpretation."],
	["Chapter 6","Other Ways of Seeing",218,262,"Magic",100,220,"Read the chapter on animal senses and perspectives beyond our own species."],
	["Chapter 7","Beyond the Self",263,307,"Prayer",100,220,"Read the chapter on intimacy, empathy and the limits of self-absorption."],
	["Chapter 8","The Echo of Ages",308,352,"Runecraft",100,220,"Read the chapter on historical imagination and contrasting human perspectives across time."],
	["Chapter 9","The Hidden Current",353,398,"Magic",105,225,"Read the chapter on individuality, motivation and creative identity."],
	["Chapter 10","The Unfamiliar Beautiful",399,451,"Crafting",120,260,"Read the chapter on art and ways aesthetic experience can interrupt habitual perception."],
	["Chapter 11","The Measure of Resolve",452,500,"Runecraft",110,240,"Read the chapter on persistence and challenges; reflection does not require physical risk."],
	["Chapter 12","The Final Horizon",501,538,"Prayer",90,210,"Read the concluding chapter on mortality and appreciation of life; no hazardous or distressing exercise is required."]
]
const BONUS={"Magic":400,"Prayer":200,"Runecraft":120,"Crafting":80}
const PENDANT="Pendant of the Sublime"
const MANTLE="Mantle of Wonder"
const SPHERE="The Celestial Sphere"
const TITLE="Seeker of the Sublime"
const ACHIEVEMENT="Beyond the Ordinary"
const RECEIPT="scholar:greene:sl2"
const REWARDS=[PENDANT,MANTLE,SPHERE]
const EPILOGUE="Practising the Sublime"
const EPILOGUE_RECEIPT="scholar:greene:epilogue"
# Independent, optional original applications, not claimed as exercises from the book.
# [title, skill, target minutes, fixed XP, objective, Lucan dialogue]
const PRACTICES=[
	["The Familiar Stranger","Hunter",20,60,"Take an accessible walk or observe a familiar room for twenty minutes. Notice five details you usually overlook. Keep a short private note or mental record; no photography or travel is required.","An explorer need not leave Alderwick to discover something new. Return to a familiar place and notice what you normally pass by."],
	["The Inner World","Magic",25,80,"Explore another perspective through a consensual conversation, a memoir or a fictional character. Identify two plausible interpretations and what you cannot know. Do not record identifiable or confidential information.","People are not puzzles that yield a single solution. Try to understand a perspective without deciding that you have understood the entire person."],
	["Deep Time","Prayer",25,80,"Explore an astronomical or geological topic using a reliable educational source. Compare two scales of time and identify one uncertainty. An indoor reading session is sufficient.","The observatory's instruments are small, yet the distances they represent are vast. Choose one subject that makes those scales tangible."],
	["The Unwritten","Crafting",40,120,"Make a short original musical sketch, drawing, photograph or piece of writing inspired by a familiar subject seen differently. Finish a small artefact; private work is sufficient.","Make something that did not exist this morning. It need not be impressive, only your own."],
	["Against the Author","Runecraft",30,100,"Write a brief private critical reflection: identify one claim in the book, distinguish argument from evidence, consider a counterexample and state what would change your view. Agreement is not required.","An archive built only from agreement is a poor archive. Examine an argument you doubt, including the possibility that your objection is mistaken."]
]

static func practice_names() -> Array:
	var result: Array=[]
	for row in PRACTICES: result.append(row[0])
	return result

static func practice_dialogue(name: String) -> String:
	for row in PRACTICES:
		if row[0]==name: return row[5]
	return ""

static func practice_done(s: Dictionary,name: String) -> bool:
	if not earned(s) or name not in practice_names(): return false
	var receipt: Variant=s.get("questCompletions",{}).get(name)
	return receipt is Dictionary and receipt.get("t") is String and not str(receipt["t"]).is_empty() and int(s.get("quests",{}).get(name,0))==1

static func all_practices_done(s: Dictionary) -> bool:
	for name in practice_names():
		if not practice_done(s,name): return false
	return true

static func _add_practices(c: Dictionary) -> void:
	for row in PRACTICES:
		var name: String=row[0]
		var token: String="Sublime folio · "+name
		var raw: Dictionary={"n":token,"s":"material","k":"","l":1,"r":1,"c":"#a68b49","v":0,"b":0,"design":"book","gate":"alderwick","rewardOnly":true,"quest":name}
		c["rawItems"].append(raw)
		var item: Dictionary=raw.duplicate(true)
		item.merge({"slot":"material","skill":"","level":1,"rarity":1,"color":"#a68b49"},true)
		c["items"][token]=item
		# Distinct lines avoid automatic tracking or prerequisite chaining.
		c["quests"][name]={"name":name,"owner":OWNER,"difficulty":"Novice","description":row[5]+" Optional application after Beyond the Veil; no additional reading or personal disclosure required.","steps":[[row[4],row[1],row[2]]],"prerequisites":[NAME],"qp":0,"gp":0,"reward":token,"bonus":{row[1]:0},"extra":null,"site":"Lantern Athenaeum","gate":"alderwick","keeper":"Professor Lucan","hub":"mind","line":EPILOGUE+" · "+name,"personal":false,"chain":true,"fixedReadingXp":[row[3]],"sublimePractice":true}
		c["questSites"].append({"q":name,"x":-4.55,"z":-9.375,"name":"Lantern Athenaeum","area":"Alderwick","gate":"alderwick","hub":"mind","line":EPILOGUE+" · "+name,"chain":true,"type":"library"})

# Original Lucan dialogue, indexed only by the confirmed reading frontier.
const DIALOGUE=[
	"The old scholars left a circle of twelve empty niches in this archive. I thought they were missing relics. Now I suspect they marked twelve ways of seeing. Begin at the threshold; the book is yours to explore, not mine to interpret for you.",
	"Look beyond Alderwick's roofs. A familiar sky can conceal a scale our minds struggle to grasp. Begin with the stars; no journey beyond your own room is necessary.",
	"A fern and a dragonfly are not merely scenery. Each carries an ancient history. What changes when you see life as an ongoing process rather than a collection of objects?",
	"The people who built the first shrines understood their world differently. Read their traditions with curiosity, but remember that imagination and historical evidence are not interchangeable.",
	"The first time you saw rain, it was not routine. Consider what familiarity has taken from your attention, and what it has given you in return.",
	"Your senses are windows, not the entire house. Examine how Greene describes consciousness; keep a distinction between an intriguing idea and an established finding.",
	"The fox knows a different Alderwick than you do. Imagine its world without pretending you can know its experience with certainty.",
	"Another person is not a riddle to solve. There is an entire life beyond your own viewpoint; read about connection without surrendering your judgment or boundaries.",
	"The stones beneath this library outlived their builders. Consider the worlds that existed before yours, and what an ordinary day might have meant to them.",
	"A name, a profession and a reputation are only parts of a person. Think about the interests that remain when nobody is watching.",
	"A work of art can make a familiar room seem strange. Notice how form, sound and perspective alter experience. There is no single correct response.",
	"Endurance need not mean recklessness. Consider the difference between a challenge that develops you and one that merely harms you.",
	"The last niche is empty for a reason. Consider the finitude of life from a safe place; you need not reenact anything in order to understand it."
]
const FINALE="You have filled the circle, not by collecting answers, but by encountering different questions. Keep this volume in your own library. The world outside these walls is still waiting to be noticed."

static func earned(s: Dictionary) -> bool:
	if str(s.get("name","")).to_lower()!=OWNER: return false
	var records: Variant=s.get("questCompletions",{})
	var progress: Variant=s.get("quests",{})
	if not records is Dictionary or not progress is Dictionary: return false
	var receipt: Variant=records.get(NAME)
	return receipt is Dictionary and receipt.get("item")==BOOK and receipt.get("t") is String and not str(receipt["t"]).is_empty() and int(progress.get(NAME,0))==ROWS.size()

static func claimed(s: Dictionary) -> bool:
	var milestones: Variant=s.get("milestones",{})
	return earned(s) and milestones is Dictionary and milestones.has(RECEIPT)

static func dialogue(s: Dictionary) -> String:
	if str(s.get("name","")).to_lower()!=OWNER: return ""
	if earned(s): return FINALE
	var progress: int=clampi(int(s.get("quests",{}).get(NAME,0)),0,ROWS.size()-1)
	return DIALOGUE[progress]

static func costume() -> Dictionary:
	return {PENDANT:{"slot":"neck","design":"gem","color":"#546eaf"},MANTLE:{"slot":"cape","design":"cape","color":"#182943"}}

static func icon_path(name: String) -> String:
	match name:
		PENDANT: return "res://assets/hud/sublime-pendant.svg"
		MANTLE: return "res://assets/hud/sublime-mantle.svg"
		SPHERE: return "res://assets/hud/sublime-sphere.svg"
	return ""

static func _add_reward(c: Dictionary,name: String,slot: String,skill: String,level: int,color: String,bonus: int,design: String,description: String) -> void:
	var raw: Dictionary={"n":name,"s":slot,"k":skill,"l":level,"r":3,"c":color,"v":0,"b":bonus,"design":design,"gate":"alderwick","rewardOnly":true,"quest":NAME,"source":description}
	c["rawItems"].append(raw)
	var item: Dictionary=raw.duplicate(true)
	item.merge({"slot":slot,"skill":skill,"level":level,"rarity":3,"color":color},true)
	c["items"][name]=item


static func augment(c: Dictionary) -> void:
	if not c.has("quests") or c["quests"].has(NAME): return
	var steps: Array=[]
	var budgets: Array=[]
	for row in ROWS:
		var label: String="%s · %s (PDF pp. %d–%d). %s" % [row[0],row[1],row[2],row[3],row[7]]
		steps.append([label,row[4],row[5]])
		budgets.append(row[6])
	var raw: Dictionary={"n":BOOK,"s":"material","k":"","l":1,"r":3,"c":"#a68b49","v":0,"b":0,"design":"book","gate":"alderwick","rewardOnly":true,"quest":NAME}
	c["rawItems"].append(raw)
	var item: Dictionary=raw.duplicate(true)
	item.merge({"slot":"material","skill":"","level":1,"rarity":3,"color":"#a68b49"},true)
	c["items"][BOOK]=item
	_add_reward(c,PENDANT,"neck","Magic",12,"#546eaf",4,"gem","Silver and blue-violet stone. +4% Magic XP under the existing gear cap; fixed chapter rewards are unaffected.")
	_add_reward(c,MANTLE,"cape","",1,"#182943",0,"cape","Midnight-blue celestial embroidery. Wearable, no skill or combat bonus.")
	_add_reward(c,SPHERE,"material","",1,"#b49a62",0,"crystal","A brass astronomical instrument, permanently displayed in your cottage trophy cabinet.")
	c["quests"][NAME]={"name":NAME,"owner":OWNER,"difficulty":"Master","description":"Professor Lucan has found records of twelve lost perspectives on the familiar world. Read Robert Greene’s The Law of the Sublime, beginning with the preface and ending with chapter 12. The reading is the assignment; no agreement with the author or additional exercise is required. You may continue your Sims and Shea studies independently. PDF ranges refer to the supplied Viking ebook, not the physical edition.","steps":steps,"prerequisites":[],"qp":3,"gp":1800,"reward":BOOK,"bonus":BONUS.duplicate(true),"extra":null,"site":"Lantern Athenaeum","gate":"alderwick","keeper":"Professor Lucan","hub":"mind","line":LINE,"personal":false,"chain":true,"fixedReadingXp":budgets}
	c["questSites"].append({"q":NAME,"x":-4.55,"z":-9.375,"name":"Lantern Athenaeum","area":"Alderwick","gate":"alderwick","hub":"mind","line":LINE,"chain":true,"type":"library"})
	_add_practices(c)

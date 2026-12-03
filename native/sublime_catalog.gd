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
	c["quests"][NAME]={"name":NAME,"owner":OWNER,"difficulty":"Master","description":"Professor Lucan has found records of twelve lost perspectives on the familiar world. Read Robert Greene’s The Law of the Sublime, beginning with the preface and ending with chapter 12. The reading is the assignment; no agreement with the author or additional exercise is required. You may continue your Sims and Shea studies independently. PDF ranges refer to the supplied Viking ebook, not the physical edition.","steps":steps,"prerequisites":[],"qp":3,"gp":1800,"reward":BOOK,"bonus":BONUS.duplicate(true),"extra":null,"site":"Lantern Athenaeum","gate":"alderwick","keeper":"Professor Lucan","hub":"mind","line":LINE,"personal":false,"chain":true,"fixedReadingXp":budgets}
	c["questSites"].append({"q":NAME,"x":-4.55,"z":-9.375,"name":"Lantern Athenaeum","area":"Alderwick","gate":"alderwick","hub":"mind","line":LINE,"chain":true,"type":"library"})

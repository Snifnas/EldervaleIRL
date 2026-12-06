extends RefCounted
# Native-only scholarly content, kept separate from generated browser catalog.
const NAME="The Art of Understanding"
const BOOK="Shea's Psychiatric Interviewing"
const AMULET="Amulet of Discernment"
const OWNER="nuninhooo"
const LINE="Shea · Beyond the Words"
const CASES=[
	["Beyond the Words I: The Guarded Patient","A 38-year-old man reluctantly attends an appointment after his family insisted. He corrects your emotional interpretations, watches the door and answers factual questions more readily than questions about feelings. He becomes more guarded when reassured. Construct an opening, two tentative reflections and a way to repair a failed empathic statement. Explain what you would not infer from guardedness alone.","Runecraft",30],
	["Beyond the Words II: The Concealed Manic Episode","A 29-year-old woman presents with low mood and fatigue. She reports a period of unusual energy last year but calls it her best month. Explore duration, sleep need, observable change, consequences, substances and collateral history without presuming a diagnosis. Write a differential and a sequence of questions.","Magic",30],
	["Beyond the Words III: The Reluctant Patient","A 47-year-old man referred by his GP says medication is pointless and that his family is the problem. He wants to return to work and dislikes being lectured. Use open questions, reflections and a summary; identify his priorities, ambivalence and one collaborative next step. Avoid the righting reflex.","Runecraft",30],
	["Beyond the Words IV: The Ambiguous Voice","A 25-year-old patient describes a voice when alone and poor sleep. The description alternates between an audible voice and an intrusive thought; substance exposure and mood symptoms remain unclear. Characterise the experience, timeline, conviction and functional impact. Explain which alternatives remain possible and what would change your assessment.","Thieving",35],
	["Beyond the Words V: The Incomplete Risk Assessment","A fictional patient with recent losses says life sometimes feels pointless, then changes the subject. Construct an empathic, direct assessment of present and past thoughts, intent, protective factors, immediate safety and disposition. Explain the limits of prediction and how you would document uncertainty. Use fictional material only; this exercise is not a clinical protocol.","Defence",35],
	["Beyond the Words VI: The Ruptured Alliance","A 42-year-old patient becomes angry when you interrupt repeatedly and questions whether you are listening. Describe how to acknowledge the rupture, distinguish content from process, explore their perspective and repair the interaction. Write a brief clinical narrative and reflect on how your own behaviour affected the encounter.","Runecraft",30]
]
static func load_catalog(path: String="res://data/catalog.json") -> Variant:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary: augment(parsed)
	return parsed

static func _item(c: Dictionary,name: String,slot: String,skill: String,rarity: int,level: int,color: String,bonus: int,quest: String) -> void:
	var raw: Dictionary={"n":name,"s":slot,"k":skill,"l":level,"r":rarity,"c":color,"v":0,"b":bonus,"design":"gem" if slot=="neck" else "crystal","gate":"alderwick","rewardOnly":true,"quest":quest}
	c["rawItems"].append(raw)
	var item: Dictionary=raw.duplicate(true)
	item.merge({"slot":slot,"skill":skill,"level":level,"rarity":rarity,"color":color},true)
	c["items"][name]=item

static func _quest(c: Dictionary,name: String,difficulty: String,description: String,steps: Array,prerequisites: Array,qp: int,gp: int,item: String,bonus: Dictionary,extra: Variant=null) -> void:
	c["quests"][name]={"name":name,"owner":OWNER,"difficulty":difficulty,"description":description,"steps":steps,"prerequisites":prerequisites,"qp":qp,"gp":gp,"reward":item,"bonus":bonus,"extra":extra,"site":"Lantern Athenaeum","gate":"alderwick","keeper":"Professor Lucan","hub":"mind","line":LINE,"personal":false,"chain":true}
	c["questSites"].append({"q":name,"x":-4.55,"z":-9.375,"name":"Lantern Athenaeum","area":"Alderwick","gate":"alderwick","hub":"mind","line":LINE,"chain":true,"type":"library"})

static func augment(c: Dictionary) -> void:
	preload("res://sublime_habit.gd").augment(c)
	preload("res://sublime_catalog.gd").augment(c)
	preload("res://veiled_archive_catalog.gd").augment(c)
	if not c.has("quests") or c["quests"].has(NAME): return
	_item(c,BOOK,"material","",3,1,"#573479",0,NAME)
	_item(c,AMULET,"neck","Magic",3,8,"#a47cda",3,NAME)
	var index: Dictionary=c.get("sourceGear",{})
	if index.has("Sigil of Lantern of Attention"): index[AMULET]=index["Sigil of Lantern of Attention"].duplicate(true)
	var icons: Dictionary=c.get("itemIcons",{})
	if icons.has("Sigil of Lantern of Attention"): icons[AMULET]=icons["Sigil of Lantern of Attention"]
	_quest(c,NAME,"Master","Completed Shawn Christopher Shea's Psychiatric Interviewing: The Art of Understanding (Concept Edition, 420 pages, 69 concepts, 8 study pathways). Retrospective credit for the reading, not certification of clinical competence.",[["Read the core interviewing, clinical syndromes and engagement material","Magic",630],["Read structured interview frameworks and examination methods","Runecraft",140],["Read observation, symptom clarification and diagnostic uncertainty","Thieving",80],["Read risk assessment and de-escalation material","Defence",50]],[],3,1980,AMULET,{"Magic":2700,"Runecraft":600,"Thieving":360,"Defence":200},BOOK)
	var previous: String=NAME
	for i in range(CASES.size()):
		var row: Array=CASES[i]
		var item: String="Discernment case leaf "+str(i+1)
		_item(c,item,"material","",1,1,"#c6ad83",0,row[0])
		_quest(c,row[0],"Intermediate",row[1],[["Work through the fictional encounter, write your reasoning and identify uncertainties.",row[2],row[3]]],[previous],1,roundi(float(row[3])*1.1)+12,item,{row[2]:roundi(float(row[3])*0.48)})
		previous=row[0]

static func earned(s: Dictionary) -> bool:
	return str(s.get("name","")).to_lower()==OWNER and s.get("questCompletions",{}).has(NAME) and int(s.get("quests",{}).get(NAME,0))>=4

static func next_case(s: Dictionary) -> String:
	if not earned(s): return ""
	for row in CASES:
		if int(s.get("quests",{}).get(row[0],0))<1: return row[0]
	return ""

extends RefCounted
const RULES=preload("res://game_rules.gd")
const SAVE=preload("res://save_contract.gd")
static func run(original: Control) -> String:
	var snapshot: Dictionary=original.get("snapshot").duplicate(true)
	var keys: Array=original.get("quest_keys").duplicate()
	if keys.is_empty(): return "I6 quest fixture missing"
	var name: String=str(keys[0])
	var q: Dictionary=RULES.quest(original.get("catalog"),name,str(snapshot.get("username","")))
	var steps: Array=q.get("steps",[])
	if steps.is_empty(): return "I6 quest steps fixture missing"
	snapshot["state"]["quests"][name]=0
	snapshot["state"]["discoveredQuests"][name]=true
	snapshot["state"]["questCompletions"].erase(name)
	var journal: Control=load("res://journal.gd").new()
	original.get_parent().add_child(journal)
	journal.call("open_snapshot",snapshot,"Quests",name)
	var error: String=_inspect(journal,snapshot,name,steps)
	journal.hide()
	journal.queue_free()
	return error

static func _inspect(journal: Control,snapshot: Dictionary,name: String,steps: Array) -> String:
	var state: Dictionary=journal.get("state").duplicate(true)
	var objectives: VBoxContainer=journal.get("quest_objectives")
	var rewards: VBoxContainer=journal.get("quest_rewards")
	if objectives.get_child_count()!=steps.size()+1 or rewards.get_child_count()!=1: return "I6 structured quest dossier missing"
	journal.call("select_page","Skills")
	if journal.get("skill_grid").get_child_count()!=24: return "I6 skill grid incomplete"
	var skill: String=str(steps[0][1])
	journal.call("_open_skill_quests",skill)
	if journal.get("skill_quest_filter")!=skill or not name in journal.get("quest_keys"): return "I6 skill route lost"
	for quest_name in journal.get("quest_keys"):
		if not journal.call("_matches_skill",quest_name,skill): return "I6 skill route leaked unrelated quest"
	journal.call("select_page","Inventory")
	var panel: Control=journal.get("economy_panel")
	if panel.get("list").icon_mode!=ItemList.ICON_MODE_TOP: return "I6 inventory grid not active"
	panel.call("_choose_mode","Equipment")
	var slots: Dictionary={}
	for button in panel.find_children("*","Button",true,false):
		if button.has_meta("equipment_slot"): slots[str(button.get_meta("equipment_slot"))]=true
	if slots.size()!=RULES.WEARABLE.size(): return "I6 paper doll slot coverage"
	if panel.get("list").icon_mode!=ItemList.ICON_MODE_LEFT: return "I6 equipment list mode incorrect"
	for tab in ["Daily","Habits","Lore","World","Bestiary","Cottage"]:
		journal.call("select_page",tab)
	if not SAVE.same_json(journal.get("state"),state): return "I6 presentation mutated snapshot"
	if not SAVE.same_json(snapshot["state"],state): return "I6 presentation mutated source fixture"
	print("I6_INTERFACE_OK: structured quest dossier, skill routing, icon grid, 12 paper-doll slots and read-only state")
	return ""

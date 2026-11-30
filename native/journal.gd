extends Control
# A read-only native representation of the browser's real character state.
# No mutations, reward grants, quest discovery or save requests originate here.
signal closed
const CATALOG_PATH = "res://data/catalog.json"
const RULES=preload("res://game_rules.gd")
var snapshot: Dictionary = {}
var state: Dictionary = {}
var catalog: Dictionary = {}
var tabs: TabContainer
var title_label: Label
var quest_list: ItemList
var quest_detail: RichTextLabel
var quest_search: LineEdit
var quest_keys: Array[String] = []
var requested_quest: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color=Color(0.018,0.033,0.028,0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["top","bottom","left","right"]:
		margins.add_theme_constant_override("margin_"+edge,28)
	add_child(margins)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	margins.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	title_label=Label.new()
	title_label.text="ADVENTURER JOURNAL"
	title_label.add_theme_font_size_override("font_size",28)
	title_label.add_theme_color_override("font_color",Color("#e2c283"))
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close := Button.new()
	close.text="Close  [Esc]"
	close.pressed.connect(close_journal)
	header.add_child(close)
	var sub := Label.new()
	sub.text="Cloud snapshot • read-only • complete activities in the browser, then refresh"
	sub.modulate=Color("#b7c8b7")
	stack.add_child(sub)
	tabs=TabContainer.new()
	tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL
	tabs.use_hidden_tabs_for_min_size=false
	stack.add_child(tabs)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if parsed is Dictionary:
		catalog=parsed

func open_snapshot(data: Dictionary,tab: String="Overview",quest: String="") -> void:
	snapshot=data.duplicate(true)
	state=_dict(snapshot.get("state",{}))
	requested_quest=quest
	title_label.text="ADVENTURER JOURNAL  /  "+str(snapshot.get("username","Guest"))
	for child in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	_overview()
	_skills()
	_quests()
	_inventory()
	_daily()
	_habits()
	_history()
	_lore()
	_world()
	for i in range(tabs.get_tab_count()):
		if tabs.get_tab_title(i)==tab:
			tabs.current_tab=i
			break

func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

func _arr(value: Variant) -> Array:
	return value if value is Array else []

func _heading(parent: Control,txt: String) -> void:
	var l := Label.new()
	l.text=txt
	l.add_theme_font_size_override("font_size",22)
	l.add_theme_color_override("font_color",Color("#d7b97e"))
	parent.add_child(l)

func _label(parent: Control,txt: String,small: bool=false) -> void:
	var l := Label.new()
	l.text=txt
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if small: l.modulate=Color("#b4c3b4")
	parent.add_child(l)

func _scroll_tab(name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name=name
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",9)
	scroll.add_child(body)
	return body

func _empty(parent: Control,txt: String) -> void:
	_label(parent,txt,true)

func _overview() -> void:
	var body := _scroll_tab("Overview")
	_heading(body,"Character overview")
	if state.is_empty():
		_empty(body,"Sign in to load your existing adventurer. This guest preview never creates a character.")
		return
	var xp: Dictionary = _dict(state.get("xp"))
	var total: int = 0
	for k in xp:
		total+=_level(float(xp[k]))
	_label(body,"Total level: "+str(total)+"    |    Coins: "+str(state.get("coins",0))+"    |    Quest points: "+str(state.get("qp",0)))
	_label(body,"Last cloud revision: "+str(snapshot.get("revision","Unknown")),true)
	_heading(body,"Current expedition")
	_label(body,"Tracked quest: "+str(state.get("trackedQuest","None") if state.get("trackedQuest")!=null else "None"))
	_label(body,"Region goal: "+str(state.get("goalRegion","None") if state.get("goalRegion")!=null else "None"))
	_label(body,"Completed quest records: "+str(_dict(state.get("questCompletions")).size()))
	_label(body,"Collection entries: "+str(_arr(state.get("collection")).size()))
	_label(body,"Adventure log entries: "+str(_arr(state.get("log")).size()))

func _threshold(lvl: int) -> int:
	if lvl<=1: return 0
	var n: float = float(lvl-1)
	return roundi(100.0*n+7.0*n*n+0.025*n*n*n)

func _level(xp: float) -> int:
	var lvl: int = 1
	while lvl<99 and xp>=_threshold(lvl+1):
		lvl+=1
	return lvl

func _skills() -> void:
	var body := _scroll_tab("Skills")
	_heading(body,"Skill levels")
	var xp: Dictionary = _dict(state.get("xp"))
	if xp.is_empty():
		_empty(body,"No cloud skills loaded.")
		return
	var order: Array = _arr(catalog.get("skills"))
	if order.is_empty(): order=xp.keys()
	for k in order:
		if not xp.has(k): continue
		var value: float = float(xp[k])
		var lvl: int = _level(value)
		var row := HBoxContainer.new()
		body.add_child(row)
		var name := Label.new()
		name.text=str(k)+"  •  "+str(lvl)
		name.custom_minimum_size.x=195
		row.add_child(name)
		var bar := ProgressBar.new()
		bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		bar.max_value=1.0 if lvl==99 else float(_threshold(lvl+1)-_threshold(lvl))
		bar.value=1.0 if lvl==99 else clampf(value-_threshold(lvl),0,bar.max_value)
		bar.show_percentage=false
		row.add_child(bar)
		var n := Label.new()
		n.custom_minimum_size.x=155
		n.text=str(roundi(value))+" XP"
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(n)

func _known_quest(name: String) -> bool:
	return bool(_dict(state.get("discoveredQuests")).get(name,false)) or float(_dict(state.get("quests")).get(name,0))>0 or _dict(state.get("questCompletions")).has(name)

func _quest_complete(name: String) -> bool:
	if _dict(state.get("questCompletions")).has(name): return true
	var q: Dictionary = RULES.quest(catalog,name,str(snapshot.get("username","")))
	var steps: Array = _arr(q.get("steps"))
	return not steps.is_empty() and RULES.done(catalog,state,name)

func _quests() -> void:
	var root := VBoxContainer.new()
	root.name="Quests"
	tabs.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	quest_search=LineEdit.new()
	quest_search.placeholder_text="Search discovered quests"
	quest_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(quest_search)
	var split := HSplitContainer.new()
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(split)
	quest_list=ItemList.new()
	quest_list.custom_minimum_size.x=330
	quest_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(quest_list)
	quest_detail=RichTextLabel.new()
	quest_detail.bbcode_enabled=false
	quest_detail.selection_enabled=true
	quest_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	quest_detail.add_theme_font_size_override("normal_font_size",18)
	split.add_child(quest_detail)
	quest_search.text_changed.connect(_filter_quests)
	quest_list.item_selected.connect(_quest_selected)
	_filter_quests("")
	if not requested_quest.is_empty():
		var idx: int = quest_keys.find(requested_quest)
		if idx>=0:
			quest_list.select(idx)
			_quest_selected(idx)

func _filter_quests(query: String) -> void:
	quest_list.clear()
	quest_keys.clear()
	var known: Dictionary = {}
	for name in _dict(state.get("discoveredQuests")):
		if _known_quest(str(name)): known[name]=true
	for name in _dict(state.get("quests")):
		if _known_quest(str(name)): known[name]=true
	for name in _dict(state.get("questCompletions")):
		known[name]=true
	var names: Array = known.keys()
	names.sort()
	for key in names:
		var name: String = str(key)
		if not query.is_empty() and not name.to_lower().contains(query.to_lower()):
			continue
		quest_keys.append(name)
		quest_list.add_item(("✓  " if _quest_complete(name) else "◆  ")+name)
	if quest_keys.is_empty():
		quest_detail.text="No discovered quests match. Meet NPCs in the browser to discover quests."
	else:
		quest_list.select(0)
		_quest_selected(0)

func _quest_selected(index: int) -> void:
	if index<0 or index>=quest_keys.size(): return
	var name: String = quest_keys[index]
	var q: Dictionary = RULES.quest(catalog,name,str(snapshot.get("username","")))
	var progress: int = int(_dict(state.get("quests")).get(name,0))
	var rows := PackedStringArray([name.to_upper(), "Completed" if _quest_complete(name) else "In progress / discovered"])
	if q.is_empty():
		rows.append("This quest exists in your save but its latest authored definition has not yet been ported.")
		rows.append("Recorded steps completed: "+str(progress))
	else:
		rows.append(str(q.get("difficulty",""))+"  •  "+str(q.get("keeper","")))
		rows.append(str(q.get("description","")))
		rows.append("")
		var steps: Array = _arr(q.get("steps"))
		for i in range(steps.size()):
			var step: Array = _arr(steps[i])
			if step.size()>=3:
				rows.append(("✓ " if i<progress else "→ " if i==progress else "○ ")+str(i+1)+". "+str(step[0]))
				rows.append("   "+str(step[1])+"  •  "+str(step[2])+" min")
		rows.append("")
		rows.append("Reward: "+str(q.get("reward",""))+" · "+str(int(q.get("qp",0)))+" QP · "+str(int(q.get("gp",0)))+" gp")
		if q.get("extra")!=null: rows.append("Additional reward: "+str(q["extra"]))
		var bonus: Dictionary=q.get("bonus",{})
		for k in bonus: rows.append("Completion bonus: "+str(int(bonus[k]))+" "+str(k)+" XP")
		var req: Array = _arr(q.get("prerequisites"))
		if not req.is_empty():
			rows.append("Prerequisites: "+", ".join(PackedStringArray(req)))
	rows.append("")
	rows.append("Read-only preview. Complete and claim the real objective in the browser.")
	quest_detail.text="\n".join(rows)

func _inventory() -> void:
	var body := _scroll_tab("Inventory")
	_heading(body,"Equipped items")
	var equip: Dictionary = _dict(state.get("equip"))
	if equip.is_empty(): _empty(body,"Nothing loaded.")
	for slot in ["head","cape","neck","weapon","body","shield","legs","hands","feet","ring","tool","ammo"]:
		if equip.has(slot):
			_label(body,str(slot).capitalize()+"   ·   "+str(equip[slot]))
	_heading(body,"Inventory")
	var inventory: Dictionary = _dict(state.get("inventory"))
	var names: Array = inventory.keys()
	names.sort()
	for name in names:
		if float(inventory[name])<=0: continue
		var meta: Dictionary = _dict(_dict(catalog.get("items")).get(name))
		var extra: String = "  •  "+str(meta.get("slot","")).capitalize() if not meta.is_empty() else ""
		if RULES.WEARABLE.has(meta.get("slot","")):
			var eligible: Dictionary=RULES.equip_eligibility(catalog,state,str(name))
			extra+="  •  "+str(eligible.get("why",""))
			if eligible.get("earned",false): extra+=" ("+str(roundi(float(eligible["scale"])*100))+"% power)"
		_label(body,str(name)+"  × "+str(int(inventory[name]))+extra)
	if inventory.is_empty(): _empty(body,"No inventory snapshot.")

func _daily() -> void:
	var body := _scroll_tab("Daily")
	_heading(body,"Daily adventures")
	if state.is_empty():
		_empty(body,"Sign in to view your account's daily board.")
		return
	var stamp: String=RULES.lisbon_day(int(Time.get_unix_time_from_system()))
	var board: Array=RULES.daily_board(catalog,state,stamp)
	if board.is_empty():
		_empty(body,"Current source catalogue unavailable.")
		return
	var days: Dictionary=_dict(_dict(state.get("daily66")).get("days"))
	var pinned: bool=days.has(stamp)
	_label(body,stamp+" • Europe/Lisbon • "+("Saved board" if pinned else "Calculated preview, not pinned in cloud"),true)
	for value in board:
		var q: Dictionary=_dict(value)
		var id: String=str(int(q.get("id",0)))
		var done: bool=bool(_dict(state.get("daily")).get(stamp+":"+id,false))
		_heading(body,("✓  " if done else "◆  ")+str(q.get("title",q.get("name","Commission"))))
		_label(body,str(q.get("name",""))+"\n"+str(q.get("k",""))+"  •  "+str(int(q.get("min",0)))+" min  •  +15% XP"+("  •  Rare commission" if q.get("rare",false) else ""))
		_label(body,str(q.get("alternative","")),true)
		_label(body,"Completed" if done else "Read-only until save transaction migration passes.",true)

func _habits() -> void:
	var body := _scroll_tab("Habits")
	_heading(body,"Recurring rituals")
	var records: Dictionary = _dict(state.get("habitCompletions"))
	if str(snapshot.get("username","")).to_lower()=="nuninhooo":
		_label(body,"Iron Discipline — Strength training • minimum 30 minutes")
		_label(body,"Complete this recurring activity in the browser.",true)
	for key in records:
		_heading(body,"Iron Discipline" if str(key)=="gym-strength" else str(key))
		var days: Dictionary = _dict(records[key])
		var dates: Array = days.keys()
		dates.sort()
		dates.reverse()
		_label(body,str(dates.size())+" completion records")
		for stamp in dates.slice(0,30):
			_label(body,str(stamp)+"  •  Recorded",true)
	if records.is_empty(): _empty(body,"No recurring completion records in this snapshot.")

func _history() -> void:
	var body := _scroll_tab("History")
	_heading(body,"Adventure log")
	var events: Array = []
	for value in _arr(state.get("log")):
		var item: Dictionary = _dict(value)
		events.append({"t":str(item.get("t","")),"name":str(item.get("name","Activity")),"detail":str(item.get("k",""))+"  •  "+str(int(item.get("m",0)))+" min  •  "+str(int(item.get("xp",0)))+" XP"})
	for key in _dict(state.get("questCompletions")):
		var item: Dictionary = _dict(state["questCompletions"][key])
		events.append({"t":str(item.get("t","")),"name":str(key),"detail":"Quest completed"})
	for key in _dict(state.get("milestones")):
		var item: Dictionary = _dict(state["milestones"][key])
		events.append({"t":str(item.get("t","")),"name":str(item.get("name",key)),"detail":str(item.get("detail",item.get("kind","")))})
	events.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["t"])>str(b["t"]))
	for item in events.slice(0,150):
		_label(body,str(item["name"])+"  •  "+str(item["detail"]))
		_label(body,str(item["t"]).replace("T"," ").left(19),true)
	if events.is_empty(): _empty(body,"No adventure history loaded.")

func _lore() -> void:
	var body := _scroll_tab("Lore")
	_heading(body,"The Unwritten Age")
	_label(body,"Only evidence recovered by your existing character is shown.",true)
	var total: int = 0
	for value in _arr(catalog.get("evidence")):
		var e: Dictionary = _dict(value)
		if not _quest_complete(str(e.get("quest",""))): continue
		total+=1
		_heading(body,str(e.get("title","Recovered evidence")))
		_label(body,str(e.get("region",""))+"  •  "+str(e.get("quest","")),true)
		_label(body,str(e.get("record","")))
		_label(body,str(e.get("speaker",""))+": "+str(e.get("testimony","")))
	if total==0: _empty(body,"No recovered campaign evidence in this snapshot.")

func _world() -> void:
	var body := _scroll_tab("World")
	_heading(body,"Recorded regional unlocks")
	for value in _arr(catalog.get("regions")):
		var region: Dictionary = _dict(value)
		var unlocked: bool = RULES.region(catalog,state,str(region.get("id","")))
		_label(body,("✓  " if unlocked else "○  ")+str(region.get("name","Region"))+(" — accessible" if unlocked else " — locked"))
	_heading(body,"Combat records")
	var combat: Dictionary = _dict(state.get("combatV56"))
	var kills: Dictionary = _dict(combat.get("kills"))
	var total: int = 0
	for value in kills.values(): total+=int(value)
	_label(body,"Recorded victories: "+str(total))
	_label(body,"Boss victory records: "+str(_dict(state.get("bossVictories")).size()))
	_label(body,"Bounty records: "+str(_dict(combat.get("bounties")).size()))
	_heading(body,"Cottage")
	_label(body,"Deed: "+("Owned" if bool(_dict(state.get("home")).get("claimed",false)) else "Not recorded as owned"))
	_label(body,"Collection entries: "+str(_arr(state.get("collection")).size()))

func close_journal() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_journal()

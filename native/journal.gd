extends Control
# Shared journal UI. Progress controls are enabled only in explicitly isolated practice mode.
signal closed
signal command_requested(command: Dictionary)
const CATALOG_PATH = "res://data/catalog.json"
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const GEAR=preload("res://reward_gear.gd")
const ECONOMY_PANEL=preload("res://economy_panel.gd")
const HOME=preload("res://home_rules.gd")
const LORE=preload("res://lore_rules.gd")
const EVIDENCE_BOARD=preload("res://evidence_board.gd")
const CHRONICLE=preload("res://chronicle_pages.gd")
var lore_page: String="Campaign"
var lore_filter: String=""
var economy_panel: Control
var economy_view: Dictionary={}
var requested_merchant: String=""
var practice_mode: bool=false
var subtitle: Label
var result_label: Label
var quest_actions: VBoxContainer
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
var skill_icons: Dictionary={}
var skill_font: SystemFont

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color=Color(0.035,0.055,0.045,0.98)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["top","bottom","left","right"]:
		margins.add_theme_constant_override("margin_"+edge,22)
	add_child(margins)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	margins.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	title_label=Label.new()
	title_label.text="Adventurer Journal"
	title_label.add_theme_font_size_override("font_size",28)
	title_label.add_theme_color_override("font_color",Color("#e2c283"))
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close := Button.new()
	close.text="Return to world  [Esc]"
	close.pressed.connect(close_journal)
	header.add_child(close)
	subtitle=Label.new()
	subtitle.text="Cloud snapshot • read-only"
	subtitle.modulate=Color("#b7c8b7")
	stack.add_child(subtitle)
	result_label=Label.new()
	result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result_label.modulate=Color("#e2c283")
	result_label.hide()
	stack.add_child(result_label)
	tabs=TabContainer.new()
	tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL
	tabs.use_hidden_tabs_for_min_size=false
	stack.add_child(tabs)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if parsed is Dictionary:
		catalog=parsed
		for row in catalog.get("skillRows",[]):
			if row is Array and row.size()>1: skill_icons[str(row[0])]=str(row[1])
	skill_font=SystemFont.new()
	skill_font.font_names=PackedStringArray(["Segoe UI Emoji","Noto Color Emoji","Apple Color Emoji","DejaVu Sans"])

func open_snapshot(data: Dictionary,tab: String="Overview",quest: String="") -> void:
	if is_instance_valid(economy_panel): economy_view=economy_panel.call("view_state")
	snapshot=data.duplicate(true)
	practice_mode=snapshot.get("practice",false)==true and str(snapshot.get("revision","")).begins_with("practice:")
	subtitle.text="PRACTICE ONLY • no cloud writes • discarded when you leave" if practice_mode else "Cloud snapshot • read-only • complete activities in the browser, then refresh"
	result_label.hide()
	state=_dict(snapshot.get("state",{}))
	requested_quest=quest
	title_label.text="Adventurer Journal  /  "+str(snapshot.get("username","Guest"))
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
	_home()
	_bestiary()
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
	_heading(body,"Skills & mastery")
	var xp: Dictionary = _dict(state.get("xp"))
	if xp.is_empty():
		_empty(body,"No cloud skills loaded.")
		return
	var order: Array = _arr(catalog.get("skills"))
	if order.is_empty(): order=xp.keys()
	var total: int=0
	for k in order: total+=_level(float(xp.get(k,0)))
	_label(body,"%d total level · %d skills · Real-life progress only" % [total,order.size()],true)
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",10)
	body.add_child(grid)
	for k in order:
		var value: float=float(xp.get(k,0))
		var lvl: int=_level(value)
		var card:=PanelContainer.new()
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.custom_minimum_size=Vector2(220,88)
		card.tooltip_text="%s · Level %d · %d XP" % [str(k),lvl,roundi(value)]
		grid.add_child(card)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		card.add_child(row)
		var glyph:=Label.new()
		glyph.text=str(skill_icons.get(str(k),""))
		glyph.add_theme_font_override("font",skill_font)
		glyph.add_theme_font_size_override("font_size",32)
		glyph.custom_minimum_size.x=43
		glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(glyph)
		var info:=VBoxContainer.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var name:=Label.new()
		name.text=str(k)+"  •  "+str(lvl)
		name.add_theme_color_override("font_color",Color("#f1d89c"))
		info.add_child(name)
		var bar:=ProgressBar.new()
		bar.max_value=1.0 if lvl==99 else float(_threshold(lvl+1)-_threshold(lvl))
		bar.value=1.0 if lvl==99 else clampf(value-_threshold(lvl),0,bar.max_value)
		bar.custom_minimum_size.y=8
		bar.show_percentage=false
		info.add_child(bar)
		var detail:=Label.new()
		detail.text="%d XP · Max level" % roundi(value) if lvl==99 else "%d XP · %d to next" % [roundi(value),maxi(0,_threshold(lvl+1)-roundi(value))]
		detail.add_theme_font_size_override("font_size",12)
		detail.modulate=Color("#bdc9b9")
		info.add_child(detail)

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
	var right := VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(right)
	quest_detail=RichTextLabel.new()
	quest_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
	quest_detail.bbcode_enabled=false
	quest_detail.selection_enabled=true
	quest_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	quest_detail.add_theme_font_size_override("normal_font_size",18)
	right.add_child(quest_detail)
	quest_actions=VBoxContainer.new()
	right.add_child(quest_actions)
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
		quest_detail.text="No discovered quests match. Speak to NPCs in the world." if practice_mode else "No discovered quests match. Meet NPCs in the browser to discover quests."
		_clear_quest_actions()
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
	if not practice_mode:
		rows.append("Read-only preview. Complete and claim the real objective in the browser.")
	quest_detail.text="\n".join(rows)
	_clear_quest_actions()
	if practice_mode and not q.is_empty() and not _quest_complete(name) and QUEST.trackable(catalog,state,name):
		var tracking := Button.new()
		tracking.text="Clear tracking" if state.get("trackedQuest")==name else "Track quest"
		quest_actions.add_child(tracking)
		tracking.pressed.connect(func(): _submit({"kind":"track","quest":name,"toggle":true},"Quests",name,tracking))
		var steps: Array=q.get("steps",[])
		if progress>=0 and progress<steps.size():
			var step: Array=steps[progress]
			var credited: float=float(state.get("questMinutes",{}).get(name,{}).get(str(progress),0))
			_action_form(quest_actions,{"kind":"quest","quest":name,"step":progress},step[1],int(step[2]),credited,"Quests",name)

func _inventory() -> void:
	economy_panel=ECONOMY_PANEL.new()
	economy_panel.name="Inventory"
	tabs.add_child(economy_panel)
	economy_panel.call("configure",catalog,state,practice_mode,economy_view)
	economy_panel.connect("command_requested",func(command: Dictionary):
		if not practice_mode: return
		var data: Dictionary=command.duplicate(true)
		data["_revision"]=snapshot.get("revision")
		data["_tab"]="Inventory"
		command_requested.emit(data))
	if not requested_merchant.is_empty():
		economy_panel.call("open_merchant",requested_merchant)
		requested_merchant=""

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
		if done:
			_label(body,"Completed",true)
		elif practice_mode:
			_action_form(body,{"kind":"daily","id":int(q["id"]),"key":q.get("key",""),"day":stamp},q["k"],int(q["min"]),0,"Daily")
		else:
			_label(body,"Read-only until save transaction migration passes.",true)
	if practice_mode:
		for key in ["indoor","lowDemand"]:
			var choice := CheckBox.new()
			choice.text="Indoor-friendly only (tomorrow)" if key=="indoor" else "Avoid physical activities (tomorrow)"
			choice.button_pressed=state.get("daily66",{}).get("prefs",{}).get(key,false)
			body.add_child(choice)
			choice.toggled.connect(func(enabled: bool): _submit({"kind":"daily_preferences","day":stamp,"key":key,"enabled":enabled},"Daily","",choice))

func _habits() -> void:
	var body := _scroll_tab("Habits")
	_heading(body,"Recurring rituals")
	var records: Dictionary = _dict(state.get("habitCompletions"))
	if str(snapshot.get("username","")).to_lower()=="nuninhooo":
		_label(body,"Iron Discipline — Strength training • minimum 30 minutes")
		if practice_mode:
			var stamp: String=RULES.lisbon_day(int(Time.get_unix_time_from_system()))
			if not records.get("gym-strength",{}).has(stamp):
				_action_form(body,{"kind":"habit","id":"gym-strength","day":stamp},"Strength",30,0,"Habits")
			else:
				_label(body,"Already recorded today.",true)
		else:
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

func _command_button(parent: Control,label: String,cmd: Dictionary,tab: String,enabled: bool=true) -> void:
	var b:=Button.new()
	b.text=label
	b.disabled=not practice_mode or not enabled
	parent.add_child(b)
	b.pressed.connect(func(): _submit(cmd,tab,"",b))

func _lore() -> void:
	var body:=_scroll_tab("Lore")
	_heading(body,"The Unwritten Age")
	if state.is_empty():
		_empty(body,"Sign in to recover your own chronicle.")
		return
	var pages:=HFlowContainer.new()
	body.add_child(pages)
	var views:=VBoxContainer.new()
	for name in ["Campaign","Archive","Board","Letters","Factions","Museum","Timeline","Gazette","Legacy"]:
		var button:=Button.new()
		button.text=name
		button.toggle_mode=true
		button.button_pressed=name==lore_page
		pages.add_child(button)
		button.pressed.connect(func():
			lore_page=name
			for other in pages.get_children(): other.set_pressed_no_signal(other.text==name)
			_render_lore_page(views))
	body.add_child(views)
	_render_lore_page(views)

func _render_lore_page(body: VBoxContainer) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var act: int=QUEST.chapter(catalog,state)
	var lc: Dictionary=catalog.get("lore",{}).get("catalog",{})
	var acts: Array=lc.get("acts",[])
	if lore_page!="Campaign":
		_render_chronicle_view(body,lore_page)
		return
	if act<acts.size():
		_heading(body,"Act "+str(act+1)+" · "+str(acts[act][0]))
		_label(body,str(acts[act][1]))
	var evidence: Array=LORE.evidence(catalog,state)
	var restored: int=0
	for r in LORE.regions(catalog):
		if LORE.resolved(catalog,state,r["g"]): restored+=1
	_label(body,"%d / %d recovered records · %d / 13 restored regions" % [evidence.size(),catalog.get("lore",{}).get("clues",[]).size(),restored],true)
	_heading(body,"Regional investigations")
	for r in LORE.regions(catalog):
		var gate: String=r["g"]
		var x: Dictionary=LORE.investigation(catalog,state,gate)
		if not x.get("visible",false): continue
		var panel:=VBoxContainer.new()
		body.add_child(panel)
		_heading(panel,r["n"]+" · "+str(x["done"])+"/"+str(x["total"])+" records")
		_label(panel,str(r["intro"]))
		if x["done"]>=2: _label(panel,str(x["contradiction"]))
		if x["missing"].is_empty():
			_label(panel,str(x["revelation"]))
			_label(panel,str(x["hint"]),true)
			if not x["reviewed"]: _command_button(panel,"Conclude investigation",{"kind":"lore_review","id":gate},"Lore")
			else: _label(panel,"Investigation reviewed · boss lair unlocked",true)
		if x["won"]:
			var memory:=Button.new()
			memory.text="Replay guardian memory"
			panel.add_child(memory)
			memory.pressed.connect(func(): _show_memory(gate))
			_label(panel,str(r["echo"]))
			if LORE.resolved(catalog,state,gate): _label(panel,str(x["aftermath"]))
	var travellers: Array=lc.get("travellers",[])
	if act<travellers.size() and LORE.visible(catalog,state,travellers[act][0]):
		var t: Array=travellers[act]
		if LORE.town(state,"lore-traveller-"+str(act)): _label(body,t[3])
		else: _command_button(body,"Recover current traveller's account",{"kind":"lore_traveller","id":str(act)},"Lore")
	if act==5:
		_heading(body,"The kingdom's decision")
		var ending: String=LORE.ending(state)
		for d in lc.get("decisions",[]):
			if not ending.is_empty() and ending!=d[0]: continue
			_heading(body,d[1])
			_label(body,d[3] if ending==d[0] else d[2])
			if ending.is_empty() and practice_mode:
				var choose:=Button.new()
				choose.text="Choose "+str(d[1])
				body.add_child(choose)
				choose.pressed.connect(func():
					var confirmation:=ConfirmationDialog.new()
					confirmation.dialog_text="Record this permanent choice in the isolated practice character?"
					add_child(confirmation)
					confirmation.confirmed.connect(func(): _submit({"kind":"lore_ending","id":d[0],"confirmed":true},"Lore","",choose))
					confirmation.popup_centered())

func _show_memory(gate: String) -> void:
	var parts: Array=CHRONICLE.memory(catalog,state,gate)
	if parts.is_empty(): return
	var dialog:=AcceptDialog.new()
	dialog.title=str(LORE.region(catalog,gate)["n"])+" · Recovered memory"
	dialog.ok_button_text="Close"
	add_child(dialog)
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size=Vector2(470,190)
	dialog.add_child(stack)
	var label:=Label.new()
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	var controls:=HBoxContainer.new()
	stack.add_child(controls)
	var back:=Button.new()
	back.text="Previous"
	controls.add_child(back)
	var forward:=Button.new()
	forward.text="Continue"
	controls.add_child(forward)
	var index: Array=[0]
	var update:=func():
		var entry: Dictionary=parts[index[0]]
		label.text=str(index[0]+1)+" / 3 · "+entry["title"]+"\n\n"+entry["body"]
		back.disabled=index[0]==0
		forward.text="Chronicles" if index[0]==2 else "Continue"
	back.pressed.connect(func(): index[0]=maxi(0,index[0]-1);update.call())
	forward.pressed.connect(func():
		if index[0]==2:
			dialog.queue_free()
			lore_page="Archive"
			open_snapshot(snapshot,"Lore")
		else:
			index[0]+=1
			update.call())
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	update.call()
	dialog.popup_centered()

func _render_chronicle_view(body: VBoxContainer,page: String) -> void:
	var evidence: Array=LORE.evidence(catalog,state)
	var lc: Dictionary=catalog.get("lore",{}).get("catalog",{})
	match page:
		"Board":
			_evidence_network(body,evidence)
		"Archive":
			_heading(body,"Recovered evidence")
			_label(body,"Records show what an object says. Testimony shows what someone claims. Neither establishes the whole truth.")
			var search:=LineEdit.new()
			search.placeholder_text="Search recovered titles, sources and text"
			search.text=lore_filter
			body.add_child(search)
			var results:=VBoxContainer.new()
			body.add_child(results)
			var refresh:=func(query: String):
				lore_filter=query
				for child in results.get_children():
					results.remove_child(child);child.queue_free()
				var matched: Array=evidence.filter(func(c: Dictionary): return query.is_empty() or (str(c["title"])+" "+str(c["kind"])+" "+str(c["source"])+" "+str(c["body"])).to_lower().contains(query.to_lower()))
				_archive_cards(results,matched,evidence)
			search.text_changed.connect(refresh)
			refresh.call(lore_filter)
		"Letters":
			_heading(body,"Correspondence")
			_label(body,"Letters arrive as quests are completed. Earlier correspondence is recovered for returning characters.")
			_archive_cards(body,CHRONICLE.letters(catalog,state),evidence)
		"Museum":
			_heading(body,"The Museum of Unwritten Things")
			_label(body,"Recovered artefacts and inscriptions become permanent catalogue entries. Cottage trophy slots can display their replicas.")
			_archive_cards(body,CHRONICLE.museum(catalog,state),evidence)
		"Timeline":
			_heading(body,"Historical reconstruction")
			_label(body,"The order follows campaign acts, not a claim that every disputed historical date is known.")
			for entry in CHRONICLE.timeline(catalog,state):
				_heading(body,"Act "+str(int(entry["act"])+1)+" · "+str(entry["title"]))
				if entry["visible"]: _archive_cards(body,entry["records"],evidence)
		"Gazette":
			var edition: Dictionary=CHRONICLE.gazette(catalog,state)
			_label(body,"THE FOX & FIG PRESS · SPECIAL EDITION",true)
			_heading(body,"The Alderwick Gazette")
			_heading(body,edition["headline"])
			_label(body,edition["body"])
			_heading(body,"From our correspondents")
			for entry in edition["correspondents"]: _label(body,entry["name"]+". "+entry["after"])
			_heading(body,"The adventurer’s notices")
			for entry in edition["notices"]: _label(body,entry["name"]+" · completed "+entry["date"])
			_label(body,"This edition reflects your own save, not other players’ private activities.",true)
		"Legacy":
			_heading(body,"Your personal legacy")
			_label(body,"Your real accomplishments are the story. Records stay private to your character save.")
			for entry in CHRONICLE.legacy(catalog,state):
				_heading(body,entry["name"])
				_label(body,entry["date"],true)
				var button:=Button.new()
				button.text="Read quest"
				body.add_child(button)
				button.pressed.connect(func(): open_snapshot(snapshot,"Quests",entry["name"]))
			if CHRONICLE.legacy(catalog,state).is_empty(): _empty(body,"Your chronicle is waiting to be written.")
		"Factions":
			_faction_cards(body,lc)

func _archive_cards(body: Control,evidence: Array,all_evidence: Array) -> void:
	var lc: Dictionary=catalog.get("lore",{}).get("catalog",{})
	var known: Dictionary={}
	for clue in all_evidence: known[clue["id"]]=clue
	for clue in evidence:
		var box:=VBoxContainer.new()
		body.add_child(box)
		_heading(box,str(clue["title"]))
		var read: bool=state.get("loreV58",{}).get("read",{}).get(clue["id"],false)
		_label(box,str(clue["kind"])+" · "+str(clue["source"])+(" · Unread" if clue["kind"]=="Testimony" and not read else ""),true)
		_label(box,str(clue["body"]))
		var links: PackedStringArray=[]
		for id in clue.get("links",[]):
			if known.has(id): links.append(known[id]["title"])
		if not links.is_empty(): _label(box,"Related: "+", ".join(links),true)
		if clue["kind"]=="Testimony" and not read: _command_button(box,"Mark letter as read",{"kind":"lore_read","id":clue["id"]},"Lore")
		for cipher in lc.get("ciphers",[]):
			if cipher[2]!=clue["id"]: continue
			_label(box,str(cipher[3])+": "+str(cipher[4]))
			if LORE.town(state,"lore-cipher-"+str(cipher[0])): _label(box,str(cipher[6]))
			elif practice_mode:
				var answer:=LineEdit.new()
				answer.placeholder_text="Decoded word"
				answer.max_length=24
				box.add_child(answer)
				var b:=Button.new()
				b.text="Decipher"
				box.add_child(b)
				b.pressed.connect(func(): _submit({"kind":"lore_cipher","id":cipher[0],"answer":answer.text},"Lore","",b))
	if evidence.is_empty(): _empty(body,"No matching recovered records.")

func _faction_cards(body: Control,lc: Dictionary) -> void:
	_label(body,"Five traditions, no compulsory allegiance. Four completed faction quests earn a cosmetic mantle.")
	_heading(body,"Factions")
	for i in range(lc.get("factions",[]).size()):
		var f: Array=lc["factions"][i]
		_heading(body,f[1]+" · "+str(LORE.score(catalog,state,i))+" quests")
		_label(body,f[2])
		_label(body,f[5],true)
		_command_button(body,"Current affinity" if state.get("loreV58",{}).get("affiliation")==f[0] else "Declare affinity",{"kind":"lore_affiliation","id":f[0]},"Lore")

func _evidence_network(body: Control,evidence: Array) -> void:
	_heading(body,"Evidence board")
	_label(body,"Drag to pan, scroll to zoom, select a recovered record. Unrevealed links remain hidden.",true)
	var region_picker:=OptionButton.new()
	body.add_child(region_picker)
	for r in LORE.regions(catalog):
		if LORE.visible(catalog,state,r["g"]):
			region_picker.add_item(r["n"])
			region_picker.set_item_metadata(region_picker.item_count-1,r["g"])
	var controls:=HBoxContainer.new()
	body.add_child(controls)
	var board:=EVIDENCE_BOARD.new()
	board.custom_minimum_size=Vector2(500,400)
	body.add_child(board)
	var detail:=Label.new()
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(detail)
	var known: Dictionary={}
	for clue in evidence: known[clue["id"]]=clue
	board.record_selected.connect(func(id: String):
		if not known.has(id): return
		var record: Dictionary=known[id]
		detail.text=str(record["title"])+" · "+str(record["kind"])+"\n"+str(record["body"]))
	var reset:=func():
		if region_picker.selected>=0:
			board.configure(evidence,LORE.regions(catalog),str(region_picker.get_item_metadata(region_picker.selected)))
		detail.text="Select a record to inspect its evidence."
	region_picker.item_selected.connect(func(_i: int): reset.call())
	for label in ["−","+","Reset"]:
		var b:=Button.new()
		b.text=label
		controls.add_child(b)
		b.pressed.connect(func():
			if label=="Reset": board.reset_view()
			else: board.change_zoom(1.2 if label=="+" else 1.0/1.2,board.size*0.5))
	reset.call()

func _bestiary() -> void:
	var body:=_scroll_tab("Bestiary")
	_heading(body,"Bestiary & regional security")
	if state.is_empty(): return
	var combat: Dictionary=state.get("combatV56",{})
	for r in catalog.get("combat",{}).get("catalog",{}).get("regions",[]):
		if not RULES.region(catalog,state,r["gate"]): continue
		var clearance: Dictionary=preload("res://combat_progress.gd").secure(catalog,state,r["gate"])
		_heading(body,str(r["lair"])+" · "+str(clearance["done"])+"/4")
		if clearance["secured"] and not combat.get("bounties",{}).get("region:"+str(r["gate"]),{}).get("claimed",false):
			_command_button(body,"Claim Warden seal",{"kind":"security_claim","id":r["gate"]},"Bestiary")
		for d in r["enemies"]+[r["boss"]]:
			var kills: int=int(combat.get("kills",{}).get(d["id"],0))
			_label(body,str(d["name"])+" · level "+str(int(d["lv"]))+" · "+str(kills)+" victories"+(" · Mastered" if combat.get("mastery",{}).get(d["id"],false) else ""))
			if kills>0:
				var desc: Dictionary=catalog["combat"]["progression"].get(d["id"],{})
				_label(body,str(desc.get("lore","")),true)
			if not d["boss"]:
				var b: Dictionary=combat.get("bounties",{}).get(d["id"],{})
				if not b.get("accepted",false): _command_button(body,"Accept one-time bounty",{"kind":"bounty_accept","id":d["id"]},"Bestiary")
				elif not b.get("claimed",false): _command_button(body,"Turn in bounty · "+str(12+int(d["lv"]))+" gp",{"kind":"bounty_claim","id":d["id"]},"Bestiary",kills>0)
	_heading(body,"Legends")
	for l in catalog.get("combat",{}).get("legends",[]):
		var status: String=preload("res://combat_progress.gd").legend_status(catalog,state,l["id"])
		if status=="locked":
			_label(body,"Undiscovered legend · Requires "+str(l["require"]),true)
			continue
		_heading(body,str(l["name"])+" · "+status.capitalize())
		_label(body,str(l["clue"]))
		if status=="active": _label(body,"Find the current encounter on the atlas (Encounters filter).",true)
	_heading(body,"Recent encounters")
	for entry in combat.get("ledger",[]).slice(0,50):
		_label(body,str(entry["name"])+" · "+str(entry["mode"])+" · "+str(int(entry["coins"]))+" gp · "+str(entry["t"]),true)

func _home() -> void:
	var body:=_scroll_tab("Cottage")
	_heading(body,"A home in Alderwick")
	if state.is_empty(): return
	var h: Dictionary=HOME.state(catalog,state)
	var count: int=HOME.quest_count(catalog,state)
	if not h["claimed"]:
		_label(body,"Complete one quest to claim your free cottage and six starter furnishings.")
		_command_button(body,"Claim deed",{"kind":"home_claim"},"Cottage",count>=1)
		return
	_label(body,"Owned · "+str(int(state["coins"]))+" gp · Construction "+str(RULES.level(float(state["xp"].get("Construction",0)))),true)
	_heading(body,"Furnishings")
	for row in catalog.get("home",{}).get("furniture",[]):
		var id: String=row[0]
		_heading(body,row[1])
		for tier in range(row[2].size()):
			var f: Array=row[2][tier]
			var owned: bool=h["owned"][id].has(tier)
			var current: bool=h["equipped"][id]==tier
			var line:=HBoxContainer.new()
			body.add_child(line)
			var swatch:=ColorRect.new()
			swatch.color=Color.from_string(f[3],Color.WHITE)
			swatch.custom_minimum_size=Vector2(24,24)
			line.add_child(swatch)
			_label(line,str(f[0])+" · "+("Displayed" if current else "Owned" if owned else str(int(f[1]))+" gp · Construction "+str(int(f[2]))))
			if not current:
				_command_button(line,"Use style" if owned else "Buy & furnish",{"kind":"home_equip" if owned else "home_purchase","id":id,"tier":tier},"Cottage",owned or (state["coins"]>=f[1] and RULES.level(float(state["xp"].get("Construction",0)))>=int(f[2])))
	_heading(body,"Trophy gallery")
	var trophies: Array=HOME.trophies(catalog,state)
	for mount in catalog.get("home",{}).get("mounts",[]):
		_heading(body,mount[1])
		if count<int(mount[2]):
			_label(body,"Locked · "+str(int(mount[2]))+" completed quests",true)
			continue
		var id: String=mount[0]
		var select:=OptionButton.new()
		select.disabled=not practice_mode
		select.add_item("Empty display")
		select.set_item_metadata(0,"")
		for trophy in trophies:
			select.add_item(str(trophy["name"])+" · "+str(trophy["kind"]))
			select.set_item_metadata(select.item_count-1,trophy["id"])
			if h["displays"].get(id)==trophy["id"]: select.select(select.item_count-1)
		body.add_child(select)
		select.item_selected.connect(func(index: int): _submit({"kind":"home_display","id":id,"value":select.get_item_metadata(index)},"Cottage","",select))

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

func _clear_quest_actions() -> void:
	if not is_instance_valid(quest_actions):
		return
	for child in quest_actions.get_children():
		quest_actions.remove_child(child)
		child.queue_free()

func show_command_result(message: String) -> void:
	result_label.text=message
	result_label.show()

func _submit(command: Dictionary,tab: String,quest: String,button: BaseButton) -> void:
	if not practice_mode or button.disabled:
		return
	button.disabled=true
	var data: Dictionary=command.duplicate(true)
	data["_revision"]=snapshot.get("revision")
	data["_tab"]=tab
	data["_quest"]=quest
	command_requested.emit(data)

func _action_form(parent: Control,command: Dictionary,skill: String,minimum: int,prior: float,tab: String,quest: String="") -> void:
	var kind: String=command["kind"]
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation",5)
	parent.add_child(card)
	var input := HBoxContainer.new()
	card.add_child(input)
	_label(input,"Minutes:")
	var minutes := SpinBox.new()
	minutes.min_value=1 if kind=="quest" else minimum
	minutes.max_value=720
	minutes.step=1
	minutes.value=maxi(1,minimum-int(prior)) if kind=="quest" else minimum
	minutes.custom_minimum_size.x=96
	input.add_child(minutes)
	var effort := OptionButton.new()
	for title in ["Easy / routine","Normal / focused","Hard / demanding"]:
		effort.add_item(title)
	effort.select(1)
	effort.visible=kind!="habit"
	input.add_child(effort)
	var finish := CheckBox.new()
	finish.text="Entire objective completed"
	finish.button_pressed=true
	finish.visible=kind=="quest"
	card.add_child(finish)
	var estimate := Label.new()
	estimate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(estimate)
	var submit := Button.new()
	submit.text="Record practice"
	card.add_child(submit)
	var cap: float=maxf(0,ceilf(minimum*1.5)-prior) if kind=="quest" else ceilf(minimum*1.5)
	var update := func():
		if kind=="habit":
			estimate.text="+150 Strength XP · +30 gp · once per day"
		else:
			var r: Dictionary=RULES.reward_estimate(minutes.value,effort.selected+1,1.15 if kind=="daily" else 1.0,cap,GEAR.bonus(catalog,state,skill))
			estimate.text="+%d %s XP · +%d gp · %d credited min" % [r["xp"],skill,r["gp"],r["credited"]]
			if kind=="quest":
				estimate.text+=" · %d min previously credited" % int(prior)
			submit.disabled=kind=="quest" and not finish.button_pressed and cap<=0
		submit.text="Record completed objective" if kind=="quest" and finish.button_pressed else "Record partial session" if kind=="quest" else "Record practice completion"
	minutes.value_changed.connect(func(_value: float): update.call())
	effort.item_selected.connect(func(_value: int): update.call())
	finish.toggled.connect(func(_value: bool): update.call())
	submit.pressed.connect(func():
		var data: Dictionary=command.duplicate(true)
		data["minutes"]=int(minutes.value)
		data["effort"]=effort.selected+1
		data["finish"]=finish.button_pressed
		_submit(data,tab,quest,submit))
	update.call()

func close_journal() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_journal()

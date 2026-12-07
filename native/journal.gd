extends Control
# Shared journal UI. Confirmed cloud play and isolated practice can submit progression commands.
signal closed
signal command_requested(command: Dictionary)
const CATALOG_PATH = "res://data/catalog.json"
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const ADVENTURE_BOARD=preload("res://adventure_board.gd")
const MEDIA=preload("res://media_quest.gd")
const MEDIA_RECAPS=preload("res://media_recaps.gd")
const INVESTIGATION=preload("res://media_investigation.gd")
const MEDIA_COLLECTIBLES=preload("res://media_collectibles.gd")
var media_section: String="Viewing"
const GAME_CATALOG=preload("res://game_catalog.gd")
const GAME_PROGRESS=preload("res://game_progress.gd")
var game_section: String="Journey"
var game_sections_route: String=""
const GEAR=preload("res://reward_gear.gd")
const ECONOMY_PANEL=preload("res://economy_panel.gd")
const WARDROBE=preload("res://skin_wardrobe.gd")
var wardrobe_preview: Control
const HOME=preload("res://home_rules.gd")
const SCHOLAR=preload("res://scholar_catalog.gd")
const GLIMPSE=preload("res://sublime_habit.gd")
const DIAGNOSTIC=preload("res://diagnostic_habit.gd")
const SCHOLAR_BOOK=preload("res://scholar_book.gd")
const LORE=preload("res://lore_rules.gd")
const EVIDENCE_BOARD=preload("res://evidence_board.gd")
const CHRONICLE=preload("res://chronicle_pages.gd")
const LIFE=preload("res://life_chronicle.gd")
const EVENT_BOOK=preload("res://world_event_book.gd")
const CONNECTIONS=preload("res://frontier_connections.gd")
const EVENT_PANEL=preload("res://world_event_panel.gd")
var event_book
var life_rows: Array=[]
var life_archive: Array=[]
var life_archive_status: String=""
var life_kind: String="All"
var life_query: String=""
var life_page: int=0
var life_content: VBoxContainer
const UI=preload("res://interface_style.gd")
const GRIMOIRE=preload("res://writing_grimoire.gd")
const PHOTO_ALBUM=preload("res://photo_album.gd")
const PHOTO_CATALOG=preload("res://photo_album_catalog.gd")
var photo_album_panel: Control
const GRIMOIRE_STORE=preload("res://writing_grimoire_store.gd")
var grimoire_context: Callable
var grimoire_owner: String=""
var grimoire_panel: Control
const NAV_GROUPS={"CHARACTER":["Overview","Skills","Inventory","Cottage"],"ADVENTURES":["Quests","Adventures","Daily","Habits","History"],"THE REALM":["Lore","World","Exploration","Bestiary"]}
const NAV_LABELS={"Overview":"Overview","Skills":"Skills & mastery","Inventory":"Inventory & gear","Cottage":"Cottage","Quests":"Quest journal","Adventures":"Adventure board","Daily":"Daily commissions","Habits":"Recurring rituals","History":"Life chronicle","Lore":"Chronicle","World":"Regions","Exploration":"Exploration journal","Bestiary":"Bestiary"}
var navigation: Dictionary={}
var nav_ready: bool=false
const PAGE_ORDER=["Overview","Skills","Quests","Adventures","Inventory","Daily","Habits","History","Lore","World","Exploration","Cottage","Bestiary"]
var pages: Dictionary={}
var populated: Dictionary={}
var quest_filter: String="All"
var lore_quest_gate: String=""
var lore_quest_names: Array=[]
var quest_selected_name: String=""
var quest_counter: Label
var quest_progress: ProgressBar
var quest_status: Label
var quest_objectives: VBoxContainer
var quest_rewards: VBoxContainer
var skill_quest_filter: String=""
var creature_inspector: Control
var skill_grid: GridContainer
var command_pending: bool=false
var lore_page: String="Campaign"
var lore_filter: String=""
var economy_panel: Control
var economy_view: Dictionary={}
var requested_merchant: String=""
var practice_mode: bool=false
var cloud_play: bool=false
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
var world_dock: bool=false
var skill_detail: VBoxContainer
var selected_skill: String="Strength"

func _ready() -> void:
	theme=UI.THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color=Color("#15120e")
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["top","bottom","left","right"]:
		margins.add_theme_constant_override("margin_"+edge,12)
	add_child(margins)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",6)
	margins.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	UI.artwork(header,UI.icon("account"),36)
	title_label=Label.new()
	title_label.theme_type_variation=&"HeaderLabel"
	title_label.text="Eldervale  /  Adventurer journal"
	title_label.add_theme_font_size_override("font_size",24 if world_dock else 28)
	title_label.add_theme_color_override("font_color",Color("#e2c283"))
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close := Button.new()
	UI.icon_button(close,"close","Return to world [Esc]")
	close.pressed.connect(close_journal)
	header.add_child(close)
	subtitle=Label.new()
	subtitle.text="Adventurer journal"
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(subtitle)
	result_label=Label.new()
	result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result_label.modulate=Color("#e2c283")
	result_label.hide()
	stack.add_child(result_label)
	var rule:=HSeparator.new()
	stack.add_child(rule)
	var shell:=HBoxContainer.new()
	shell.size_flags_vertical=Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation",14)
	stack.add_child(shell)
	var rail:=PanelContainer.new()
	rail.custom_minimum_size.x=152
	rail.add_theme_stylebox_override("panel",UI.frame(8.0))
	shell.add_child(rail)
	var nav_scroll:=ScrollContainer.new()
	nav_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	rail.add_child(nav_scroll)
	var nav:=VBoxContainer.new()
	nav.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("separation",4)
	nav_scroll.add_child(nav)
	var dock_nav:=HFlowContainer.new()
	dock_nav.name="JournalNavigation"
	dock_nav.add_theme_constant_override("h_separation",4)
	dock_nav.add_theme_constant_override("v_separation",4)
	if world_dock:
		rail.hide()
		var nav_frame:=PanelContainer.new()
		nav_frame.add_theme_stylebox_override("panel",UI.frame(7.0))
		stack.add_child(nav_frame)
		stack.move_child(nav_frame,shell.get_index())
		nav_frame.add_child(dock_nav)
	for group in NAV_GROUPS:
		if not world_dock: UI.section(nav,group)
		for key in NAV_GROUPS[group]:
			var button:=Button.new()
			UI.icon_button(button,UI.page_icon(key),NAV_LABELS[key],world_dock)
			if not world_dock: button.text=key
			button.toggle_mode=true
			if world_dock: dock_nav.add_child(button)
			else: nav.add_child(button)
			navigation[key]=button
			button.pressed.connect(func(): select_page(key))
		if not world_dock: nav.add_child(HSeparator.new())
		elif group!="THE REALM":
			var divider:=VSeparator.new()
			divider.custom_minimum_size=Vector2(8,28)
			dock_nav.add_child(divider)
	if not world_dock: dock_nav.free()
	tabs=TabContainer.new()
	tabs.tabs_visible=false
	tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tabs.use_hidden_tabs_for_min_size=false
	shell.add_child(tabs)
	tabs.tab_changed.connect(func(_index: int): _sync_navigation())
	nav_ready=true
	# World-owned catalogue is immutable during journal presentation. Standalone
	# account previews/tests still load their own source when necessary.
	if catalog.is_empty():
		var parsed: Variant=preload("res://scholar_catalog.gd").load_catalog(CATALOG_PATH)
		if parsed is Dictionary: catalog=parsed
	for row in catalog.get("skillRows",[]):
		if row is Array and row.size()>1: skill_icons[str(row[0])]=str(row[1])

func select_page(key: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(tabs.get_tab_count()):
		if tabs.get_tab_title(i)==key:
			_populate_page(key)
			tabs.current_tab=i
			_sync_navigation()
			return

func _sync_navigation() -> void:
	if not nav_ready or tabs.current_tab<0 or tabs.current_tab>=tabs.get_tab_count(): return
	var selected: String=tabs.get_tab_title(tabs.current_tab)
	_populate_page(selected)
	for key in navigation:
		navigation[key].set_pressed_no_signal(key==selected)
	title_label.text=NAV_LABELS.get(selected,selected)+"  /  "+str(snapshot.get("username","Guest"))

func open_snapshot(data: Dictionary,tab: String="Overview",quest: String="") -> void:
	if is_instance_valid(wardrobe_preview): wardrobe_preview.queue_free()
	wardrobe_preview=null
	if is_instance_valid(economy_panel): economy_view=economy_panel.call("view_state")
	snapshot=data.duplicate(true)
	cloud_play=snapshot.get("cloud_play",false)==true
	practice_mode=cloud_play or (snapshot.get("practice",false)==true and str(snapshot.get("revision","")).begins_with("practice:"))
	command_pending=false
	subtitle.text="CLOUD PLAY  /  Progress saved after confirmation" if cloud_play else "PRACTICE  /  No cloud writes · Progress discarded on exit" if practice_mode else "PREVIEW  /  Enable account saving to record real progress"
	subtitle.add_theme_color_override("font_color",UI.AMBER if practice_mode else UI.MUTED)
	result_label.hide()
	state=_dict(snapshot.get("state",{}))
	requested_quest=quest
	if not quest.is_empty():
		skill_quest_filter=""
		quest_filter="All"
		lore_quest_gate=""
		lore_quest_names.clear()
	title_label.text=("Adventurer  /  " if world_dock else "Adventurer Journal  /  ")+str(snapshot.get("username","Guest"))
	nav_ready=false
	for child in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	pages.clear()
	populated.clear()
	economy_panel=null
	quest_list=null
	skill_grid=null
	for key in PAGE_ORDER:
		var page:=VBoxContainer.new()
		page.name=key
		page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		page.size_flags_vertical=Control.SIZE_EXPAND_FILL
		pages[key]=page
		tabs.add_child(page)
	nav_ready=true
	select_page(tab if tab in PAGE_ORDER else "Overview")
	_sync_navigation()

# The navigation shell stays stable. Heavy lists and 3D fitting views are
# constructed only on first visit for this confirmed/practice snapshot.
func _populate_page(key: String) -> void:
	if not pages.has(key) or populated.has(key): return
	populated[key]=true
	match key:
		"Overview": _overview()
		"Skills": _skills()
		"Quests": _quests()
		"Adventures": _adventure_board()
		"Inventory": _inventory()
		"Daily": _daily()
		"Habits": _habits()
		"History": _history()
		"Lore": _lore()
		"World": _world()
		"Exploration": _exploration()
		"Cottage": _home()
		"Bestiary": _bestiary()

func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

func _arr(value: Variant) -> Array:
	return value if value is Array else []

func _heading(parent: Control,txt: String) -> void:
	var l := Label.new()
	l.text=txt
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.theme_type_variation=&"HeaderLabel"
	l.add_theme_font_size_override("font_size",23)
	l.add_theme_color_override("font_color",UI.GOLD)
	parent.add_child(l)

func _label(parent: Control,txt: String,small: bool=false) -> void:
	var l := Label.new()
	l.text=txt
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if small:
		l.add_theme_font_size_override("font_size",13)
		l.add_theme_color_override("font_color",UI.MUTED)
	parent.add_child(l)

func _scroll_tab(name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	pages[name].add_child(scroll)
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
	var skills: Array=catalog.get("skills",xp.keys())
	for k in skills:
		total+=_level(float(xp.get(k,0)))
	var metrics:=GridContainer.new()
	metrics.columns=UI.columns(maxf(540.0,size.x-240.0))
	var viewport: ScrollContainer=body.get_parent()
	viewport.resized.connect(func():
		if is_instance_valid(metrics): metrics.columns=UI.columns(viewport.size.x-18.0))
	metrics.add_theme_constant_override("h_separation",9)
	metrics.add_theme_constant_override("v_separation",9)
	body.add_child(metrics)
	UI.metric(metrics,"TOTAL LEVEL",str(total),"Skill progression")
	UI.metric(metrics,"COINS",str(int(state.get("coins",0)))+" gp","Available funds")
	UI.metric(metrics,"QUEST POINTS",str(int(state.get("qp",0))),"Regional progression")
	UI.metric(metrics,"QUESTS COMPLETED",str(_dict(state.get("questCompletions")).size()))
	UI.metric(metrics,"COLLECTION",str(_arr(state.get("collection")).size()))
	UI.metric(metrics,"ACTIVITY RECORDS",str(_arr(state.get("log")).size()))
	var sublime=preload("res://sublime_catalog.gd")
	if sublime.claimed(state):
		var title_card: VBoxContainer=UI.card(body,UI.GOLD,true)
		UI.section(title_card,"Scholarly title")
		UI.label(title_card,sublime.TITLE,21,UI.GOLD)
		UI.label(title_card,sublime.ACHIEVEMENT+" · Completed The Law of the Sublime",14,UI.MUTED)
	var archive=preload("res://veiled_archive_catalog.gd")
	var archive_count: int=archive.earned_count(state)
	if archive_count>0:
		var archive_card: VBoxContainer=UI.card(body,UI.GOLD,true)
		UI.section(archive_card,"Veiled Archive collection")
		UI.label(archive_card,"%d / 7 artefacts earned" % archive_count,15,UI.MUTED)
		for row in archive.earned_titles(state):
			UI.label(archive_card,row[3],21,UI.GOLD)
		for i in range(archive_count):
			var reward_row:=HBoxContainer.new()
			archive_card.add_child(reward_row)
			var reward_name: String=archive.ROWS[i][5]
			UI.artwork(reward_row,load(archive.icon_path(reward_name)) as Texture2D,44)
			UI.label(reward_row,reward_name,15,UI.GOLD)
		if archive_count>=1:
			var branches_earned: int=0
			for row in archive.BRANCH_ROWS:
				var record: Variant=state.get("questCompletions",{}).get(row[2])
				if record is Dictionary and record.get("item")==row[6] and state.get("quests",{}).get(row[2],0)==1:
					branches_earned+=1
					UI.label(archive_card,row[6],14,UI.MUTED)
			UI.label(archive_card,"%d / %d branch research records earned" % [branches_earned,archive.BRANCH_ROWS.size()],15,UI.GOLD)
	var expedition: VBoxContainer=UI.card(body,UI.GOLD,true)
	UI.section(expedition,"Current expedition")
	_heading(expedition,str(state.get("trackedQuest")) if state.get("trackedQuest")!=null else "No quest tracked")
	_label(expedition,"Region goal: "+str(state.get("goalRegion") if state.get("goalRegion")!=null else "None"))
	var quest_button:=Button.new()
	quest_button.text="Open quest journal"
	UI.primary(quest_button)
	expedition.add_child(quest_button)
	quest_button.pressed.connect(func(): select_page("Quests"))
	var account: VBoxContainer=UI.card(body)
	UI.section(account,"Save status")
	_label(account,"Cloud play" if cloud_play else "Practice session" if practice_mode else "Account preview")
	_label(account,"Revision: "+str(snapshot.get("revision","Unknown")),true)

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
	_heading(body,"Skills")
	var xp: Dictionary = _dict(state.get("xp"))
	if xp.is_empty():
		_empty(body,"No cloud skills loaded.")
		return
	var order: Array = _arr(catalog.get("skills"))
	if order.is_empty(): order=xp.keys()
	var total: int=0
	for k in order: total+=_level(float(xp.get(k,0)))
	_label(body,"%d / %d total level · Real-life progress only" % [total,order.size()*99],true)
	var grid:=GridContainer.new()
	skill_grid=grid
	grid.columns=4
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	body.add_child(grid)
	var viewport: ScrollContainer=body.get_parent()
	viewport.resized.connect(func():
		if is_instance_valid(grid): grid.columns=clampi(floori((viewport.size.x-18.0)/135.0),2,5))
	if not selected_skill in order: selected_skill=str(order[0])
	var group:=ButtonGroup.new()
	for k in order:
		var skill: String=str(k)
		var value: float=float(xp.get(k,0))
		var lvl: int=_level(value)
		var card:=PanelContainer.new()
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.custom_minimum_size=Vector2(96,44)
		card.add_theme_stylebox_override("panel",UI.surface(Color("#352a1d"),Color("#826a45"),3.0))
		card.name="Skill"+skill.replace(" ","")
		card.tooltip_text="%s · Level %d · %d XP" % [skill,lvl,roundi(value)]
		grid.add_child(card)
		var tile:=VBoxContainer.new()
		tile.add_theme_constant_override("separation",1)
		card.add_child(tile)
		var button:=Button.new()
		button.text="%s\n%d / 99" % [skill,lvl]
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode=true
		button.button_group=group
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",27)
		button.add_theme_font_size_override("font_size",12)
		button.add_theme_stylebox_override("normal",UI.surface(Color("#352a1d"),Color("#352a1d"),3.0))
		button.add_theme_stylebox_override("hover",UI.surface(Color("#4f3d27"),UI.GOLD,3.0))
		button.add_theme_stylebox_override("pressed",UI.surface(Color("#634c2e"),UI.GOLD,3.0))
		var art_path: String="res://assets/skills/"+skill.to_lower()+".svg"
		if ResourceLoader.exists(art_path): button.icon=load(art_path) as Texture2D
		button.custom_minimum_size.y=35
		button.button_pressed=skill==selected_skill
		tile.add_child(button)
		button.pressed.connect(func(): selected_skill=skill; _show_skill_detail(skill,xp))
		var bar:=ProgressBar.new()
		bar.max_value=1.0 if lvl==99 else float(_threshold(lvl+1)-_threshold(lvl))
		bar.value=1.0 if lvl==99 else clampf(value-_threshold(lvl),0,bar.max_value)
		bar.custom_minimum_size.y=3
		bar.show_percentage=false
		tile.add_child(bar)
	skill_detail=UI.card(body,Color("#9b8052"))
	_show_skill_detail(selected_skill,xp)

func _show_skill_detail(skill: String,xp: Dictionary) -> void:
	if not is_instance_valid(skill_detail): return
	for child in skill_detail.get_children():
		skill_detail.remove_child(child)
		child.queue_free()
	var value: float=float(xp.get(skill,0))
	var lvl: int=_level(value)
	UI.illustrated_title(skill_detail,UI.skill_art(skill),skill,"Level %d / 99" % lvl,48)
	UI.meter(skill_detail,1.0 if lvl==99 else value-_threshold(lvl),1.0 if lvl==99 else _threshold(lvl+1)-_threshold(lvl))
	UI.stat_line(skill_detail,"Total XP",str(roundi(value)))
	UI.stat_line(skill_detail,"Next level","Maxed" if lvl==99 else str(maxi(0,_threshold(lvl+1)-roundi(value)))+" XP")
	UI.stat_line(skill_detail,"Applied gear XP bonus","+%.2f%%" % minf(10.0,GEAR.bonus(catalog,state,skill)),UI.GREEN)
	UI.section(skill_detail,"Discovered objectives")
	var available: Array[String]=[]
	for key in _dict(state.get("discoveredQuests")).keys()+_dict(state.get("quests")).keys():
		var name: String=str(key)
		if not _known_quest(name) or _quest_complete(name) or available.has(name): continue
		if _matches_skill(name,skill): available.append(name)
	available.sort()
	UI.label(skill_detail,"%d known quests use this skill" % available.size(),14,UI.MUTED)
	for name in available.slice(0,5):
		var quest_button:=Button.new()
		UI.icon_button(quest_button,"quests",name,false)
		quest_button.clip_text=true
		skill_detail.add_child(quest_button)
		quest_button.pressed.connect(func():
			if command_pending: return
			open_snapshot(snapshot,"Quests",name))
	var browse:=Button.new()
	browse.text="Show all matching quests"
	browse.disabled=available.is_empty()
	skill_detail.add_child(browse)
	browse.pressed.connect(func(): _open_skill_quests(skill))

func _matches_skill(name: String,skill: String) -> bool:
	if name==MEDIA.NAME: return MEDIA.present(state) and not MEDIA.done(state) and skill==MEDIA.SKILL
	var route: String=GAME_CATALOG.quest_route(name)
	if not route.is_empty():
		var view: Dictionary=GAME_PROGRESS.projection(state,route)
		return view.get("ok",false) and not view.get("finished",false) and view.get("current",{}).get("reward",{}).get("xp",{}).has(skill)
	var q: Dictionary=RULES.quest(catalog,name,str(snapshot.get("username","")))
	var current: int=int(_dict(state.get("quests")).get(name,0))
	var steps: Array=q.get("steps",[])
	for i in range(maxi(0,current),steps.size()):
		var step: Array=_arr(steps[i])
		if step.size()>=3 and str(step[1])==skill: return true
	return false

func _open_skill_quests(skill: String) -> void:
	if command_pending: return
	skill_quest_filter=skill
	quest_filter="In progress"
	lore_quest_gate=""
	lore_quest_names.clear()
	requested_quest=""
	quest_selected_name=""
	if populated.has("Quests"):
		for child in pages["Quests"].get_children():
			pages["Quests"].remove_child(child)
			child.queue_free()
		populated.erase("Quests")
	select_page("Quests")

func _known_quest(name: String) -> bool:
	if name==MEDIA.NAME: return MEDIA.present(state)
	var route: String=GAME_CATALOG.quest_route(name)
	if not route.is_empty(): return GAME_PROGRESS.valid(state,route)
	return bool(_dict(state.get("discoveredQuests")).get(name,false)) or float(_dict(state.get("quests")).get(name,0))>0 or _dict(state.get("questCompletions")).has(name)

func _quest_complete(name: String) -> bool:
	if name==MEDIA.NAME: return MEDIA.done(state)
	var route: String=GAME_CATALOG.quest_route(name)
	if not route.is_empty(): return GAME_PROGRESS.case_earned(state,route)
	if _dict(state.get("questCompletions")).has(name): return true
	var q: Dictionary = RULES.quest(catalog,name,str(snapshot.get("username","")))
	var steps: Array = _arr(q.get("steps"))
	return not steps.is_empty() and RULES.done(catalog,state,name)

func _quests() -> void:
	var root: VBoxContainer=pages["Quests"]
	UI.illustrated_title(root,UI.icon("quests"),"Quest journal","Discovered adventures and regional investigations")
	var board_button:=Button.new()
	board_button.text="Browse adventure board"
	root.add_child(board_button)
	board_button.pressed.connect(func(): select_page("Adventures"))
	var top := HBoxContainer.new()
	root.add_child(top)
	quest_search=LineEdit.new()
	quest_search.placeholder_text="Search discovered quests"
	quest_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(quest_search)
	var filter:=OptionButton.new()
	for option in ["All","In progress","Completed","Tracked","Regional investigation","Videogames"]:
		filter.add_item(option)
		if option==quest_filter: filter.select(filter.item_count-1)
	top.add_child(filter)
	var clear_skill:=Button.new()
	clear_skill.text="Clear "+skill_quest_filter
	clear_skill.visible=not skill_quest_filter.is_empty()
	top.add_child(clear_skill)
	clear_skill.pressed.connect(func():
		skill_quest_filter=""
		clear_skill.hide()
		_filter_quests(quest_search.text))
	quest_counter=UI.label(root,"",13,UI.MUTED)
	filter.item_selected.connect(func(i: int):
		quest_filter=filter.get_item_text(i)
		if quest_filter!="In progress":
			skill_quest_filter=""
			clear_skill.hide()
		if quest_filter!="Regional investigation":
			lore_quest_gate=""
			lore_quest_names.clear()
		_filter_quests(quest_search.text))
	var split := HSplitContainer.new()
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(split)
	split.split_offset=-85
	quest_list=ItemList.new()
	quest_list.custom_minimum_size.x=208
	quest_list.fixed_icon_size=Vector2i(23,23)
	quest_list.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_list.add_theme_constant_override("v_separation",8)
	quest_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(quest_list)
	var dossier:=ScrollContainer.new()
	dossier.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dossier.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(dossier)
	var right := VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	dossier.add_child(right)
	var summary: VBoxContainer=UI.card(right,UI.GOLD,true)
	quest_status=UI.label(summary,"Select a quest",21,UI.GOLD)
	quest_progress=UI.meter(summary,0,1)
	quest_detail=RichTextLabel.new()
	quest_detail.fit_content=true
	quest_detail.scroll_active=false
	quest_detail.bbcode_enabled=false
	quest_detail.selection_enabled=true
	quest_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	quest_detail.add_theme_font_size_override("normal_font_size",16)
	summary.add_child(quest_detail)
	quest_actions=VBoxContainer.new()
	right.add_child(quest_actions)
	quest_objectives=VBoxContainer.new()
	right.add_child(quest_objectives)
	quest_rewards=VBoxContainer.new()
	right.add_child(quest_rewards)
	quest_search.text_changed.connect(_filter_quests)
	quest_list.item_selected.connect(_quest_selected)
	if not requested_quest.is_empty():
		quest_filter="All"
		lore_quest_gate=""
		lore_quest_names.clear()
		filter.select(0)
		quest_selected_name=requested_quest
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
	if MEDIA.present(state): known[MEDIA.NAME]=true
	for id in GAME_CATALOG.ROUTES:
		if GAME_PROGRESS.valid(state,id): known[GAME_CATALOG.route(id)["quest"]]=true
	var names: Array = lore_quest_names.duplicate() if quest_filter=="Regional investigation" and not lore_quest_gate.is_empty() else known.keys()
	if quest_filter!="Regional investigation": names.sort()
	for key in names:
		var name: String = str(key)
		var game_id: String=GAME_CATALOG.quest_route(name)
		var search_name: String=name if game_id.is_empty() else name+" "+str(GAME_CATALOG.route(game_id)["title"])
		if not query.strip_edges().is_empty() and not search_name.to_lower().contains(query.strip_edges().to_lower()): continue
		var done: bool=_quest_complete(name)
		if (name==MEDIA.NAME or not game_id.is_empty()) and quest_filter=="Regional investigation": continue
		if quest_filter=="Videogames" and game_id.is_empty(): continue
		if quest_filter=="Completed" and not done: continue
		if quest_filter=="In progress" and done: continue
		if not skill_quest_filter.is_empty() and not _matches_skill(name,skill_quest_filter): continue
		if quest_filter=="Tracked" and state.get("trackedQuest")!=name: continue
		quest_keys.append(name)
		var icon: String="✓  " if done else "◆  " if state.get("trackedQuest")==name else "○  " if _known_quest(name) else "◇  "
		quest_list.add_item(icon+name,UI.icon("quests"))
		quest_list.set_item_tooltip(quest_list.item_count-1,name)
		quest_list.set_item_custom_fg_color(quest_list.item_count-1,UI.GREEN if done else UI.GOLD if state.get("trackedQuest")==name else UI.TEXT)
	quest_counter.text=("%s · %d required quests" % [str(LORE.region(catalog,lore_quest_gate).get("n",lore_quest_gate)),quest_keys.size()]) if quest_filter=="Regional investigation" and not lore_quest_gate.is_empty() else "%d of %d discovered quests" % [quest_keys.size(),known.size()]
	if not skill_quest_filter.is_empty(): quest_counter.text+=" · "+skill_quest_filter
	if quest_keys.is_empty():
		quest_status.text="No matching quests"
		quest_progress.value=0.0
		quest_detail.text="No discovered quests match. Speak to NPCs in the world." if practice_mode else "No discovered quests match. Enable account saving to discover quests in the world."
		_clear_quest_actions()
		_clear_content(quest_objectives)
		_clear_content(quest_rewards)
	else:
		var index: int=maxi(0,quest_keys.find(quest_selected_name))
		quest_list.select(index)
		_quest_selected(index)

func _clear_content(parent: Control) -> void:
	if not is_instance_valid(parent): return
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _quest_selected(index: int) -> void:
	if index<0 or index>=quest_keys.size(): return
	var name: String=quest_keys[index]
	quest_selected_name=name
	if name==MEDIA.NAME:
		_media_dossier()
		return
	var game_id: String=GAME_CATALOG.quest_route(name)
	if not game_id.is_empty():
		_game_dossier(game_id)
		return
	var q: Dictionary=RULES.quest(catalog,name,str(snapshot.get("username","")))
	var progress: int=int(_dict(state.get("quests")).get(name,0))
	var total_steps: int=q.get("steps",[]).size()
	var done: bool=_quest_complete(name)
	var known: bool=_known_quest(name)
	quest_status.text=name+"  ·  "+("Completed" if done else "%d / %d objectives" % [progress,total_steps])
	quest_progress.max_value=maxi(1,total_steps)
	quest_progress.value=quest_progress.max_value if done else progress
	_clear_content(quest_objectives)
	_clear_content(quest_rewards)
	_clear_quest_actions()
	var rows:=PackedStringArray(["Completed" if done else "Discovered" if known else "Not yet discovered · speak to the quest keeper"])
	if q.is_empty():
		rows.append("This quest exists in your save but its latest authored definition has not yet been ported.")
		rows.append("Recorded steps completed: "+str(progress))
		quest_detail.text="\n".join(rows)
		return
	rows.append(str(q.get("difficulty",""))+"  ·  "+str(q.get("keeper","")))
	rows.append(str(q.get("description","")))
	if q.get("adventure") is Dictionary and q["adventure"].get("dialogue") is Dictionary:
		rows.append(preload("res://adventure_dialogue.gd").dialogue(q,state,name,"completed" if done else "in_progress" if known else "available"))
	var sublime=preload("res://sublime_catalog.gd")
	if name==sublime.NAME and known:
		rows.append("Professor Lucan: "+sublime.dialogue(state))
	if not known and not done: rows.append("Speak to the quest keeper to accept this assignment. Prerequisites still apply.")
	if not practice_mode: rows.append("Read-only preview")
	quest_detail.text="\n".join(rows)
	if (known or done) and name in GRIMOIRE_STORE.TITLES and grimoire_context.is_valid() and not grimoire_owner.is_empty():
		var write_button:=Button.new()
		write_button.text="Write in Grimoire" if cloud_play else "Read Grimoire"
		quest_actions.add_child(write_button)
		write_button.pressed.connect(func(): _open_grimoire(name))
	if (known or done) and name in PHOTO_CATALOG.TITLES and grimoire_context.is_valid() and not grimoire_owner.is_empty():
		var photo_button:=Button.new()
		photo_button.text="Open photography album"
		quest_actions.add_child(photo_button)
		photo_button.pressed.connect(func(): _open_photo_album(name))
	UI.section(quest_objectives,"Objectives")
	var steps: Array=_arr(q.get("steps"))
	for i in range(steps.size()):
		var step: Array=_arr(steps[i])
		if step.size()<3: continue
		var completed: bool=done or i<progress
		var current: bool=not done and i==progress and known
		var tint: Color=UI.GREEN if completed else UI.GOLD if current else UI.MUTED
		var objective: VBoxContainer=UI.card(quest_objectives,tint)
		objective.set_meta("objective_index",i)
		objective.set_meta("objective_status","done" if completed else "current" if current else "pending")
		var row:=HBoxContainer.new()
		objective.add_child(row)
		UI.artwork(row,UI.skill_art(str(step[1])),30)
		var copy:=VBoxContainer.new()
		copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(copy)
		UI.label(copy,("%02d  ·  " % (i+1))+str(step[0]),16,tint)
		var step_caption: String=str(step[1])+" · "+str(step[2])+" min"
		if q.has("fixedReadingXp"): step_caption+=" estimated · "+str(q["fixedReadingXp"][i])+" XP on completion"
		UI.label(copy,step_caption,13,UI.MUTED)
		UI.pill(row,"Done" if completed else "Current" if current else "Pending",tint)
		if current:
			var credited: float=float(state.get("questMinutes",{}).get(name,{}).get(str(i),0))
			if credited>0:
				UI.meter(objective,credited,float(step[2]))
				UI.label(objective,"%d / %d minutes credited" % [int(credited),int(step[2])],13,UI.MUTED)
	var reward: VBoxContainer=UI.card(quest_rewards,UI.GOLD,true)
	UI.section(reward,"Quest rewards")
	UI.stat_line(reward,"Quest points",str(int(q.get("qp",0))))
	UI.stat_line(reward,"Coins",str(int(q.get("gp",0)))+" gp")
	if q.get("reward")!=null and not str(q.get("reward","")).is_empty(): UI.label(reward,str(q.get("reward","")),17,UI.GOLD)
	if q.get("extra")!=null:
		UI.label(reward,"Additional reward: "+str(q["extra"]),14,UI.MUTED)
		var extra_item: Dictionary=catalog.get("items",{}).get(q["extra"],{})
		if done and extra_item.get("fa8",false) and not state.get("collection",[]).has(q["extra"]) and practice_mode:
			var claim_gear:=Button.new()
			claim_gear.text="Claim earned adventure equipment"
			UI.primary(claim_gear)
			quest_actions.add_child(claim_gear)
			claim_gear.pressed.connect(func(): _submit({"kind":"fa8_claim","quest":name},"Quests",name,claim_gear))
	var bonus: Dictionary=q.get("bonus",{})
	for k in bonus: UI.stat_line(reward,str(k),"+%d XP" % int(bonus[k]),UI.GREEN)
	if q.get("sublimePractice",false):
		UI.label(reward,"Optional application · fixed "+str(q["fixedReadingXp"][0])+" XP · no additional gold, QP or seal",14,UI.MUTED)
	if name==sublime.NAME:
		UI.section(reward,"Scholarly collection")
		for collectible in sublime.REWARDS:
			var reward_row:=HBoxContainer.new()
			reward.add_child(reward_row)
			UI.artwork(reward_row,load(sublime.icon_path(collectible)) as Texture2D,44)
			var copy:=VBoxContainer.new()
			reward_row.add_child(copy)
			copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			UI.label(copy,collectible,16,UI.GOLD)
			UI.label(copy,str(catalog["items"][collectible]["source"]),13,UI.MUTED)
		UI.label(reward,sublime.ACHIEVEMENT+" · Title: "+sublime.TITLE,15,UI.GOLD)
		UI.label(reward,"One Masterwork Seal · "+("Unlocked" if sublime.claimed(state) else "Earned at final completion"),13,UI.MUTED)
		if sublime.earned(state) and not sublime.claimed(state) and practice_mode:
			var claim:=Button.new()
			claim.text="Claim new scholarly rewards"
			UI.primary(claim)
			quest_actions.add_child(claim)
			claim.pressed.connect(func(): _submit({"kind":"sublime_claim"},"Quests",name,claim))
	if name==sublime.NAME and sublime.earned(state):
		UI.section(reward,sublime.EPILOGUE)
		UI.label(reward,"Five optional independent applications · 440 XP total · no effect on your completed book",14,UI.MUTED)
		for practice in sublime.PRACTICES:
			var practice_name: String=practice[0]
			var action:=Button.new()
			var is_known: bool=_known_quest(practice_name)
			var is_done: bool=sublime.practice_done(state,practice_name)
			action.text=practice_name+" · "+("Completed" if is_done else "Continue" if is_known else "Accept")+" · "+str(practice[3])+" "+str(practice[1])+" XP"
			action.disabled=not practice_mode and not is_known and not is_done
			reward.add_child(action)
			action.pressed.connect(func():
				if _known_quest(practice_name) or sublime.practice_done(state,practice_name): open_snapshot(snapshot,"Quests",practice_name)
				else: _submit({"kind":"discover","quest":practice_name},"Quests",practice_name,action))
	var reputation_site: Dictionary=preload("res://quest_rules.gd").site(catalog,name)
	var required_rep: int=int(reputation_site.get("minHubRep",0))
	if required_rep>0: UI.label(reward,"Reputation: complete any "+str(required_rep)+" other assignments at this hub.",13,UI.MUTED)
	var req: Array=_arr(q.get("prerequisites"))
	if not req.is_empty(): UI.label(reward,"Prerequisites: "+", ".join(PackedStringArray(req)),13,UI.MUTED)
	if practice_mode and not done and QUEST.trackable(catalog,state,name):
		var tracking:=Button.new()
		UI.icon_button(tracking,"map","Clear tracking" if state.get("trackedQuest")==name else "Track quest",false)
		quest_actions.add_child(tracking)
		tracking.pressed.connect(func(): _submit({"kind":"track","quest":name,"toggle":true},"Quests",name,tracking))
		if progress>=0 and progress<steps.size():
			var step: Array=steps[progress]
			var credited: float=float(state.get("questMinutes",{}).get(name,{}).get(str(progress),0))
			_action_form(quest_actions,{"kind":"quest","quest":name,"step":progress},step[1],int(step[2]),credited,"Quests",name)

func _adventure_option(parent: Control,options: Array) -> OptionButton:
	var option:=OptionButton.new()
	for value in options: option.add_item(str(value))
	parent.add_child(option)
	return option

func _adventure_board() -> void:
	var root: VBoxContainer=pages["Adventures"]
	UI.illustrated_title(root,UI.icon("quests"),"Alderwick adventure board","Choose an adventure that fits the real world today.")
	UI.label(root,"Public commissions only. Visit the named keeper to accept a new quest; no discovery or rewards from browsing.",13,UI.MUTED)
	var filters:=HFlowContainer.new()
	root.add_child(filters)
	var environment:=_adventure_option(filters,ADVENTURE_BOARD.ENVIRONMENTS)
	var activity:=_adventure_option(filters,ADVENTURE_BOARD.ACTIVITIES)
	var duration:=_adventure_option(filters,["Any time","≤ 15 min","≤ 30 min","≤ 60 min","≤ 120 min"])
	duration.tooltip_text="Estimated remaining time for the next objective, not the entire quest."
	var status:=_adventure_option(filters,["All open","New","In progress"])
	var search:=LineEdit.new()
	search.placeholder_text="Search quests, keepers, places or skills"
	root.add_child(search)
	var footer:=HBoxContainer.new()
	root.add_child(footer)
	var count: Label=UI.label(footer,"",13,UI.MUTED)
	count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var previous:=Button.new()
	previous.text="Previous"
	footer.add_child(previous)
	var following:=Button.new()
	following.text="Next"
	footer.add_child(following)
	var body: VBoxContainer=_scroll_tab("Adventures")
	var entries: Array=ADVENTURE_BOARD.entries(catalog,state)
	var page: Array=[0]
	var render:=func():
		_clear_content(body)
		var matches: Array=ADVENTURE_BOARD.filtered(entries,environment.get_item_text(environment.selected),activity.get_item_text(activity.selected),[0,15,30,60,120][duration.selected],search.text,status.get_item_text(status.selected))
		var last: int=maxi(0,ceili(float(matches.size())/10.0)-1)
		page[0]=clampi(int(page[0]),0,last)
		count.text="%d adventures · Page %d / %d · next objective time" % [matches.size(),int(page[0])+1,last+1]
		previous.disabled=int(page[0])==0
		following.disabled=int(page[0])>=last
		if matches.is_empty(): UI.label(body,"No eligible public adventures match. Try changing the filters.",15,UI.MUTED)
		for entry in matches.slice(int(page[0])*10,int(page[0])*10+10):
			var card: VBoxContainer=UI.card(body,UI.GOLD)
			var name: String=entry["name"]
			UI.section(card,name)
			UI.label(card,"%s · %s · %s" % [entry["environment"],entry["activity"],"In progress" if entry["known"] else "New"],13,UI.MUTED)
			UI.label(card,"%d min next objective · %d min remaining total · %s" % [entry["minutes"],entry["total"],entry["skill"]],14,UI.GOLD)
			if not str(entry.get("description","")).is_empty(): UI.label(card,str(entry["description"]),14,UI.MUTED)
			UI.label(card,str(entry["step"]),15)
			var keeper: String=str(entry["keeper"])
			var place: String=str(entry["site"])
			UI.label(card,("Keeper: "+keeper+" · " if not keeper.is_empty() else "")+place+" · "+str(entry["area"]),13,UI.MUTED)
			if entry["known"]:
				var resume:=Button.new()
				resume.text="Open quest journal"
				card.add_child(resume)
				resume.pressed.connect(func(): open_snapshot(snapshot,"Quests",name))
			else:
				UI.label(card,"Speak to the keeper at this location to accept.",13,UI.MUTED)
	var reset:=func():
		page[0]=0
		render.call()
	for option in [environment,activity,duration,status]:
		option.item_selected.connect(func(_i: int): reset.call())
	search.text_changed.connect(func(_query: String): reset.call())
	previous.pressed.connect(func(): page[0]=int(page[0])-1; render.call())
	following.pressed.connect(func(): page[0]=int(page[0])+1; render.call())
	render.call()

func _inventory() -> void:
	if not cloud_play:
		var wardrobe_button:=Button.new()
		wardrobe_button.text="Wardrobe preview (development)"
		pages["Inventory"].add_child(wardrobe_button)
		wardrobe_button.pressed.connect(_open_wardrobe_preview)
	economy_panel=ECONOMY_PANEL.new()
	economy_panel.name="EconomyPanel"
	pages["Inventory"].add_child(economy_panel)
	economy_panel.call("configure",catalog,state,practice_mode,economy_view)
	economy_panel.connect("command_requested",func(command: Dictionary):
		if not practice_mode or command_pending: return
		command_pending=true
		var data: Dictionary=command.duplicate(true)
		data["_revision"]=snapshot.get("revision")
		data["_tab"]="Inventory"
		command_requested.emit(data))
	if not requested_merchant.is_empty():
		economy_panel.call("open_merchant",requested_merchant)
		requested_merchant=""

func _open_wardrobe_preview() -> void:
	if cloud_play or is_instance_valid(wardrobe_preview): return
	wardrobe_preview=WARDROBE.new()
	add_child(wardrobe_preview)
	wardrobe_preview.call("open_preview",state)
	wardrobe_preview.connect("closed",func():
		if is_instance_valid(wardrobe_preview): wardrobe_preview.queue_free()
		wardrobe_preview=null)

func _daily() -> void:
	var body := _scroll_tab("Daily")
	UI.illustrated_title(body,UI.icon("daily"),"Daily commissions","A new board each Lisbon day")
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
	var completed: int=0
	for q in board:
		if bool(_dict(state.get("daily")).get(stamp+":"+str(int(q["id"])),false)): completed+=1
	var overview: VBoxContainer=UI.card(body,UI.GOLD,true)
	UI.label(overview,"%d / %d commissions completed" % [completed,board.size()],19,UI.GOLD)
	UI.meter(overview,completed,board.size())
	var commissions:=UI.adaptive_grid(body,body.get_parent(),360,3)
	commissions.name="DailyCommissionGrid"
	for value in board:
		var q: Dictionary=_dict(value)
		var id: String=str(int(q.get("id",0)))
		var done: bool=bool(_dict(state.get("daily")).get(stamp+":"+id,false))
		var accent: Color=UI.GREEN if done else UI.rarity(3) if q.get("rare",false) else UI.GOLD
		var commission: VBoxContainer=UI.card(commissions,accent,true)
		UI.section(commission,"Completed" if done else "Rare commission" if q.get("rare",false) else "Daily commission")
		var title: String=str(q.get("title",q.get("name","Commission")))
		UI.illustrated_title(commission,UI.skill_art(str(q.get("k",""))),title,"",34)
		if str(q.get("name",""))!=title: _label(commission,str(q.get("name","")))
		UI.stat_line(commission,"Duration",str(int(q.get("min",0)))+" min")
		UI.stat_line(commission,str(q.get("k","")),"+15% XP",UI.GREEN)
		if not str(q.get("alternative","")).is_empty(): _label(commission,str(q.get("alternative","")),true)
		if done:
			UI.label(commission,"✓ Recorded today",14,UI.GREEN)
		elif practice_mode:
			_action_form(commission,{"kind":"daily","id":int(q["id"]),"key":q.get("key",""),"day":stamp},q["k"],int(q["min"]),0,"Daily")
		else:
			_label(commission,"Account preview · enable cloud saving to record completion.",true)
	if practice_mode:
		var preferences: VBoxContainer=UI.card(body)
		UI.section(preferences,"Tomorrow's board")
		for key in ["indoor","lowDemand"]:
			var choice := CheckBox.new()
			choice.text="Indoor-friendly only (tomorrow)" if key=="indoor" else "Avoid physical activities (tomorrow)"
			choice.button_pressed=state.get("daily66",{}).get("prefs",{}).get(key,false)
			preferences.add_child(choice)
			choice.toggled.connect(func(enabled: bool): _submit({"kind":"daily_preferences","day":stamp,"key":key,"enabled":enabled},"Daily","",choice))

func _habits() -> void:
	var body := _scroll_tab("Habits")
	UI.illustrated_title(body,UI.icon("habits"),"Recurring rituals","Your own habits, not daily commissions")
	var records: Dictionary = _dict(state.get("habitCompletions"))
	var stamp: String=RULES.lisbon_day(int(Time.get_unix_time_from_system()))
	var assigned: int=0
	for h in catalog.get("habits",[]):
		if str(h.get("owner",""))!=str(snapshot.get("username","")): continue
		assigned+=1
		var id: String=str(h["id"])
		var days: Dictionary=_dict(records.get(id))
		var done: bool=days.has(stamp)
		if id==DIAGNOSTIC.ID:
			_diagnostic_card(body,days,stamp)
			continue
		if id==GLIMPSE.ID:
			_glimpse_card(body,days,stamp)
			continue
		var ritual: VBoxContainer=UI.card(body,UI.GREEN if done else UI.GOLD,true)
		UI.section(ritual,"Recorded today" if done else "Today's ritual")
		UI.illustrated_title(ritual,UI.habit_art(id,str(h["skill"])),str(h.get("name",id)),str(h["skill"]))
		UI.stat_line(ritual,"Minimum",str(int(h["minimum"]))+" min")
		UI.stat_line(ritual,"Reward","+%d XP · %d gp" % [int(h["xp"]),int(h["gp"])],UI.GREEN)
		UI.stat_line(ritual,"Recorded completions",str(days.size()))
		_habit_week(ritual,days,stamp)
		if done: UI.label(ritual,"✓ Complete",16,UI.GREEN)
		elif practice_mode: _action_form(ritual,{"kind":"habit","id":id,"day":stamp},h["skill"],int(h["minimum"]),0,"Habits")
		else: _label(ritual,"Enable account saving to record this ritual.",true)
	if assigned==0: _empty(body,"No rituals assigned to this adventurer.")
	for key in records:
		if str(key) in [GLIMPSE.ID,DIAGNOSTIC.ID]: continue # Dedicated history.
		var history: VBoxContainer=UI.card(body)
		_heading(history,"Iron Discipline" if str(key)=="gym-strength" else str(key))
		var days: Dictionary = _dict(records[key])
		var dates: Array = days.keys()
		dates.sort()
		dates.reverse()
		_label(history,str(dates.size())+" completion records",true)
		var history_grid:=UI.adaptive_grid(history,body.get_parent(),150,6)
		for date in dates.slice(0,30):
			UI.pill(history_grid,str(date)+"  ✓",UI.GREEN)
	if records.is_empty(): _empty(body,"No recurring completion records in this snapshot.")

func _diagnostic_card(parent: Control,days: Dictionary,today: String) -> void:
	var today_keys: Array=GLIMPSE.day_keys(days,today)
	var done: bool=not today_keys.is_empty()
	var latest_key: String=str(today_keys[-1]) if done else today
	var next_key: String=GLIMPSE.next_key(days,today)
	var ritual: VBoxContainer=UI.card(parent,UI.GREEN if done else UI.GOLD,true)
	UI.illustrated_title(ritual,UI.habit_art(DIAGNOSTIC.ID,DIAGNOSTIC.SKILL),DIAGNOSTIC.NAME,"Clinical study · Magic")
	UI.stat_line(ritual,"Reward","+30 Magic XP · no gold",UI.GOLD)
	var completed: Array=DIAGNOSTIC.dates(days)
	UI.stat_line(ritual,"Lifetime cases",str(completed.size()))
	_habit_week(ritual,days,today)
	if done:
		UI.label(ritual,"%d reviews recorded today." % today_keys.size(),16,UI.GREEN)
		var receipt: Dictionary=_dict(days[latest_key])
		if not str(receipt.get("diagnosis","")).is_empty(): _label(ritual,str(receipt["diagnosis"]))
		if receipt.has("memory"):
			if GLIMPSE.valid_memory(receipt["memory"]): _label(ritual,str(receipt["memory"]))
		elif practice_mode and DIAGNOSTIC.valid_receipt(receipt):
			var add_note:=Button.new()
			add_note.text="+ Add a note"
			ritual.add_child(add_note)
			add_note.disabled=command_pending
			var form:=VBoxContainer.new()
			ritual.add_child(form)
			form.hide()
			var note:=LineEdit.new()
			note.placeholder_text="Diagnosis or clinical takeaway"
			note.max_length=GLIMPSE.MAX_MEMORY
			form.add_child(note)
			_label(form,"Optional · 120 characters · no additional XP",true)
			var save_note:=Button.new()
			save_note.text="Save note"
			save_note.disabled=true
			form.add_child(save_note)
			var cancel:=Button.new()
			cancel.text="Cancel"
			form.add_child(cancel)
			add_note.pressed.connect(func():
				form.show()
				add_note.hide()
				note.grab_focus())
			cancel.pressed.connect(func():
				form.hide()
				add_note.show())
			note.text_changed.connect(func(value: String): save_note.disabled=command_pending or not GLIMPSE.valid_memory(value) or value.strip_edges().is_empty())
			save_note.pressed.connect(func(): _submit({"kind":"habit_note","id":DIAGNOSTIC.ID,"day":today,"receiptKey":latest_key,"memory":note.text},"Habits","",save_note))
	if practice_mode:
		var record:=Button.new()
		record.text=("Log another review" if done else "Log review") if cloud_play else "Log practice review"
		UI.primary(record)
		ritual.add_child(record)
		record.disabled=command_pending
		record.pressed.connect(func(): _submit({"kind":"habit","id":DIAGNOSTIC.ID,"day":today,"receiptKey":next_key},"Habits","",record))
		if not cloud_play: _label(ritual,"Practice only. This review will not be saved to your account.",true)
	else:
		_label(ritual,"Enable account saving to record this ritual.",true)
	var toggle:=Button.new()
	toggle.text="Details"
	toggle.toggle_mode=true
	ritual.add_child(toggle)
	var details:=VBoxContainer.new()
	ritual.add_child(details)
	details.hide()
	toggle.toggled.connect(func(open: bool):
		details.visible=open
		toggle.text="Hide details" if open else "Details")
	_label(details,"Finish a Doctordle puzzle, then read the AMBOSS summary of the revealed diagnosis. Log once both are done. Incorrect guesses count.")
	var links:=HFlowContainer.new()
	details.add_child(links)
	for link in [["Open Doctordle",DIAGNOSTIC.D],["AMBOSS Library",DIAGNOSTIC.A]]:
		var external:=Button.new()
		external.text=link[0]
		var url: String=link[1]
		external.pressed.connect(func(): OS.shell_open(url))
		links.add_child(external)
	_label(details,"Use the AMBOSS article link on Doctordle’s results page, or search the library.",true)
	UI.section(details,"Clinical milestones")
	for tier in DIAGNOSTIC.MILESTONES:
		UI.stat_line(details,str(tier[1]),"%d / %d" % [mini(completed.size(),int(tier[0])),int(tier[0])],UI.GREEN if completed.size()>=int(tier[0]) else UI.MUTED)
	UI.section(details,"Recent reviews")
	completed.reverse()
	for date in completed.slice(0,10):
		var diagnosis: String=str(days[date].get("diagnosis",""))
		_label(details,GLIMPSE.receipt_day(str(date))+" · "+(diagnosis if not diagnosis.is_empty() else "Clinical review"),true)
		var memory: Variant=days[date].get("memory","")
		if GLIMPSE.valid_memory(memory) and not str(memory).is_empty(): _label(details,str(memory),true)

func _glimpse_card(parent: Control,days: Dictionary,today: String) -> void:
	var today_keys: Array=GLIMPSE.day_keys(days,today)
	var done: bool=not today_keys.is_empty()
	var next_key: String=GLIMPSE.next_key(days,today)
	var ritual: VBoxContainer=UI.card(parent,Color("#9a845e"),true)
	UI.illustrated_title(ritual,UI.habit_art(GLIMPSE.ID,GLIMPSE.SKILL),GLIMPSE.NAME,"A quiet ritual · Prayer",56)
	_label(ritual,GLIMPSE.DESCRIPTION)
	UI.stat_line(ritual,"Reward","+5 Prayer XP · no gold",UI.GOLD)
	UI.stat_line(ritual,"Moments remembered",str(GLIMPSE.recorded_dates(days).size()))
	if done:
		UI.label(ritual,"%d moments recorded today." % today_keys.size(),16,UI.GREEN)
		var receipt: Dictionary=_dict(days[today_keys[-1]])
		if not str(receipt.get("memory","")).is_empty(): _label(ritual,str(receipt["memory"]))
	if practice_mode:
		var note:=LineEdit.new()
		note.placeholder_text="What caught your attention? (optional)"
		note.max_length=GLIMPSE.MAX_MEMORY
		note.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		ritual.add_child(note)
		var count: Label=UI.label(ritual,"0 / %d · Optional; saved to your account" % GLIMPSE.MAX_MEMORY,13,UI.MUTED)
		note.text_changed.connect(func(value: String): count.text="%d / %d · Optional; saved to your account" % [value.length(),GLIMPSE.MAX_MEMORY])
		var record:=Button.new()
		record.text=("Record another moment" if done else "Record a moment of wonder") if cloud_play else "Record practice moment"
		record.custom_minimum_size.y=38
		UI.primary(record)
		ritual.add_child(record)
		record.disabled=command_pending
		note.editable=not command_pending
		record.pressed.connect(func(): _submit({"kind":"habit","id":GLIMPSE.ID,"day":today,"receiptKey":next_key,"memory":note.text},"Habits","",record))
		if not cloud_play: _label(ritual,"Practice only. This moment will not be saved to your account.",true)
	else:
		_label(ritual,"Enable account saving to record this ritual.",true)
	_glimpse_milestones(ritual,days)
	var calendar: VBoxContainer=UI.card(ritual,Color("#75603d"))
	_glimpse_calendar(calendar,days,today,GLIMPSE.month_index(today))

func _glimpse_milestones(parent: Control,days: Dictionary) -> void:
	var panel: VBoxContainer=UI.card(parent,Color("#75603d"))
	UI.section(panel,"A lifetime of wonder")
	var total: int=GLIMPSE.recorded_dates(days).size()
	var earned: Array=GLIMPSE.earned_milestones(state)
	var latest: String="Every moment counts" if earned.is_empty() else str(earned[-1]["name"])
	UI.label(panel,latest,19,UI.GOLD)
	for tier in GLIMPSE.MILESTONES:
		var threshold: int=int(tier[0])
		if total<threshold:
			var progress:=ProgressBar.new()
			progress.max_value=threshold
			progress.value=total
			progress.show_percentage=false
			panel.add_child(progress)
			UI.label(panel,"%d / %d · %s" % [total,threshold,tier[1]],14,UI.MUTED)
			break
	for tier in GLIMPSE.MILESTONES:
		var reached: bool=total>=int(tier[0])
		UI.stat_line(panel,str(tier[1]),("%d · Earned" if reached else "%d moments") % int(tier[0]),UI.GOLD if reached else UI.MUTED)
	_label(panel,"Lifetime milestones. No streaks, no penalties, no extra XP.",true)
	_label(panel,"Lantern of Wonder: displayed in your cottage." if total>=7 and not HOME.wonder_exhibit(catalog,state).is_empty() else ("Lantern earned · claim your cottage to display it." if total>=7 else "Lantern of Wonder: unlocks at seven moments."),true)

func _glimpse_calendar(parent: VBoxContainer,days: Dictionary,today: String,index: int) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	var current: int=GLIMPSE.month_index(today)
	var first: int=GLIMPSE.earliest_month(days,current)
	index=clampi(index,first,current)
	var nav:=HBoxContainer.new()
	parent.add_child(nav)
	var prev:=Button.new()
	prev.text="‹"
	prev.tooltip_text="Previous month"
	prev.custom_minimum_size.x=32
	prev.disabled=index<=first
	nav.add_child(prev)
	var heading: Label=UI.label(nav,GLIMPSE.month_title(index),17,UI.GOLD)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var next:=Button.new()
	next.text="›"
	next.tooltip_text="Next month"
	next.custom_minimum_size.x=32
	next.disabled=index>=current
	nav.add_child(next)
	prev.pressed.connect(func(): _glimpse_calendar(parent,days,today,index-1))
	next.pressed.connect(func(): _glimpse_calendar(parent,days,today,index+1))
	var grid:=GridContainer.new()
	grid.columns=7
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",3)
	grid.add_theme_constant_override("v_separation",3)
	parent.add_child(grid)
	for weekday in ["M","T","W","T","F","S","S"]:
		var day_label: Label=UI.label(grid,weekday,13,UI.MUTED)
		day_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		day_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for offset in range(GLIMPSE.weekday_offset(index)):
		var blank:=Control.new()
		grid.add_child(blank)
	var selected: Label=Label.new()
	selected.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var recorded: int=0
	for number in range(1,GLIMPSE.month_length(index)+1):
		var date: String=GLIMPSE.month_prefix(index)+"-%02d" % number
		var keys: Array=GLIMPSE.day_keys(days,date)
		var present: bool=not keys.is_empty()
		recorded+=keys.size()
		var cell:=Button.new()
		cell.text=str(number)+(" · "+str(keys.size()) if present else "")
		cell.custom_minimum_size=Vector2(28,30)
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		cell.disabled=date>today
		cell.tooltip_text=date+(" · Moment recorded" if present else " · No moment recorded")
		cell.add_theme_color_override("font_color",UI.GOLD if present else UI.MUTED)
		if present:
			cell.add_theme_stylebox_override("normal",UI.surface(Color("#443a29"),Color("#a68a56"),3.0))
		if date==today: cell.add_theme_stylebox_override("focus",UI.surface(Color("#443a29"),UI.GOLD,3.0))
		grid.add_child(cell)
		cell.pressed.connect(func():
			selected.text=date+" · "+str(keys.size())+" moments"
			for key in keys:
				var memory: String=str(_dict(days.get(key)).get("memory",""))
				selected.text+="\n"+(memory if not memory.is_empty() else "A quiet moment recorded"))
	UI.label(parent,"%d moments this month · • Recorded" % recorded,13,UI.MUTED)
	selected.text="Select a day to revisit a moment."
	parent.add_child(selected)

func _habit_week(parent: Control,days: Dictionary,stamp: String) -> void:
	var end: int=int(Time.get_unix_time_from_datetime_string(stamp+"T00:00:00"))
	var row:=HFlowContainer.new()
	parent.add_child(row)
	var count: int=0
	for offset in range(6,-1,-1):
		var date: String=Time.get_date_string_from_unix_time(end-offset*86400)
		var done: bool=days.has(date)
		if done: count+=1
		var cell: Label=UI.pill(row,date.right(5)+(" ✓" if done else " ·"),UI.GREEN if done else UI.MUTED)
		cell.tooltip_text=date+(" · Recorded" if done else " · No completion recorded")
	UI.label(parent,"%d / 7 days recorded" % count,13,UI.MUTED)

func _history() -> void:
	var body:=_scroll_tab("History")
	UI.illustrated_title(body,UI.icon("history"),"Chronicle of your life","Your real-life efforts and adventures, recovered from your own records")
	life_rows=LIFE.merge(life_archive,LIFE.project(catalog,state))
	life_page=0
	var summary: VBoxContainer=UI.card(body)
	var dates: Dictionary={}
	var minutes: int=0
	for entry in life_rows:
		var recorded_day: String=LIFE.display_day(entry)
		if not recorded_day.is_empty(): dates[recorded_day]=true
		minutes+=int(entry["minutes"])
	UI.label(summary,"%d records · %d recorded days · %.1f logged hours" % [life_rows.size(),dates.size(),float(minutes)/60.0],20,UI.GOLD)
	_label(summary,"Includes older quest, habit, viewing and combat records where retained. Undated entries are not assigned invented dates.",true)
	if not life_archive_status.is_empty(): _label(summary,life_archive_status,true)
	var filters:=HBoxContainer.new()
	body.add_child(filters)
	var category:=OptionButton.new()
	for kind in ["All","Quest","Study / practice","Habit",GLIMPSE.CATEGORY,"Daily","Viewing","Milestone","Combat"]:
		category.add_item(kind)
		if kind==life_kind: category.select(category.item_count-1)
	filters.add_child(category)
	var search:=LineEdit.new()
	search.placeholder_text="Search your chronicle"
	search.text=life_query
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	life_content=VBoxContainer.new()
	life_content.add_theme_constant_override("separation",8)
	body.add_child(life_content)
	category.item_selected.connect(func(index: int): life_kind=category.get_item_text(index);life_page=0;_life_render())
	search.text_changed.connect(func(value: String): life_query=value;life_page=0;_life_render())
	_life_render()

func _life_render() -> void:
	if not is_instance_valid(life_content): return
	for child in life_content.get_children():
		life_content.remove_child(child)
		child.queue_free()
	var filtered: Array=LIFE.filtered(life_rows,life_kind,life_query)
	var count: int=filtered.size()
	var max_page: int=maxi(0,ceili(float(count)/25.0)-1)
	life_page=clampi(life_page,0,max_page)
	var nav:=HBoxContainer.new()
	life_content.add_child(nav)
	var prev:=Button.new()
	prev.text="Previous"
	prev.disabled=life_page==0
	nav.add_child(prev)
	prev.pressed.connect(func(): life_page-=1;_life_render())
	UI.label(nav,"%d / %d · %d records" % [life_page+1,max_page+1,count],14,UI.MUTED)
	var next:=Button.new()
	next.text="Next"
	next.disabled=life_page>=max_page
	nav.add_child(next)
	next.pressed.connect(func(): life_page+=1;_life_render())
	var last_day: String="~"
	for entry in filtered.slice(life_page*25,life_page*25+25):
		var day: String=LIFE.display_day(entry)
		if day!=last_day:
			UI.section(life_content,day if not day.is_empty() else "Date not retained")
			last_day=day
		var record: VBoxContainer=UI.card(life_content)
		UI.label(record,str(entry["name"]),17,UI.GOLD)
		_label(record,str(entry["kind"])+" · "+str(entry["detail"]))
		var detail:=PackedStringArray()
		if not str(entry["skill"]).is_empty(): detail.append(str(entry["skill"]))
		if int(entry["minutes"])>0: detail.append(str(entry["minutes"])+" min")
		if int(entry["xp"])>0: detail.append(str(entry["xp"])+" XP")
		if str(entry["t"]).length()>=19: detail.append(str(entry["t"]).substr(11,8)+" (recorded)")
		if not detail.is_empty(): _label(record," · ".join(detail),true)
	if filtered.is_empty(): _empty(life_content,"No matching records.")

func _command_button(parent: Control,label: String,cmd: Dictionary,tab: String,enabled: bool=true) -> void:
	var b:=Button.new()
	b.text=label
	b.disabled=not practice_mode or not enabled
	parent.add_child(b)
	b.pressed.connect(func(): _submit(cmd,tab,"",b))

func _lore() -> void:
	var body:=_scroll_tab("Lore")
	UI.illustrated_title(body,UI.icon("lore"),"The Unwritten Age","The living chronicle of the realm")
	if state.is_empty():
		_empty(body,"Sign in to recover your own chronicle.")
		return
	var pages:=HFlowContainer.new()
	body.add_child(pages)
	var views:=VBoxContainer.new()
	for name in ["Campaign","Archive","Board","Letters","Factions","Museum","Timeline","Gazette","Legacy","Frontier"]:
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
	if lore_page=="Frontier":
		_render_frontier_connections(body)
		return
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
	var campaign: VBoxContainer=UI.card(body,UI.GOLD,true)
	UI.stat_line(campaign,"Recovered records","%d / %d" % [evidence.size(),catalog.get("lore",{}).get("clues",[]).size()])
	UI.meter(campaign,evidence.size(),catalog.get("lore",{}).get("clues",[]).size())
	UI.stat_line(campaign,"Restored regions","%d / 13" % restored,UI.GREEN)
	UI.meter(campaign,restored,13.0)
	_heading(body,"Regional investigations")
	for r in LORE.regions(catalog):
		var gate: String=r["g"]
		var x: Dictionary=LORE.investigation(catalog,state,gate)
		if not x.get("visible",false): continue
		var panel: VBoxContainer=UI.card(body,UI.GREEN if x.get("reviewed",false) else UI.GOLD,true)
		var requirements:=Button.new()
		requirements.text=r["n"]+" · "+str(x["done"])+"/"+str(x["total"])+" records  ›"
		requirements.alignment=HORIZONTAL_ALIGNMENT_LEFT
		requirements.add_theme_font_size_override("font_size",19)
		panel.add_child(requirements)
		requirements.pressed.connect(func(): _open_lore_requirements(gate))
		UI.meter(panel,x["done"],x["total"])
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
					confirmation.dialog_text="Record this permanent choice in your cloud character?" if cloud_play else "Record this permanent choice in the isolated practice character?"
					add_child(confirmation)
					confirmation.confirmed.connect(func(): _submit({"kind":"lore_ending","id":d[0],"confirmed":true},"Lore","",choose))
					confirmation.popup_centered())

func _open_lore_requirements(gate: String) -> void:
	if command_pending: return
	var region: Dictionary=LORE.region(catalog,gate)
	if region.is_empty(): return
	lore_quest_gate=gate
	lore_quest_names.clear()
	for entry in region.get("q",[]):
		if entry is Array and not entry.is_empty(): lore_quest_names.append(str(entry[0]))
	quest_filter="Regional investigation"
	skill_quest_filter=""
	requested_quest=""
	quest_selected_name=""
	if populated.has("Quests"):
		for child in pages["Quests"].get_children():
			pages["Quests"].remove_child(child)
			child.queue_free()
		populated.erase("Quests")
	select_page("Quests")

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
		var box: VBoxContainer=UI.card(body)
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
	UI.illustrated_title(body,UI.icon("bestiary"),"Bestiary","Regional security, creature records and legends")
	if state.is_empty(): return
	var combat: Dictionary=state.get("combatV56",{})
	for r in catalog.get("combat",{}).get("catalog",{}).get("regions",[]):
		if not RULES.region(catalog,state,r["gate"]): continue
		var clearance: Dictionary=preload("res://combat_progress.gd").secure(catalog,state,r["gate"])
		var region: VBoxContainer=UI.card(body,UI.GREEN if clearance["secured"] else UI.GOLD,true)
		_heading(region,str(r["lair"]))
		_label(region,"%d / 4 regional encounters secured" % int(clearance["done"]),true)
		UI.meter(region,clearance["done"],4.0)
		if clearance["secured"] and not combat.get("bounties",{}).get("region:"+str(r["gate"]),{}).get("claimed",false):
			_command_button(region,"Claim Warden seal",{"kind":"security_claim","id":r["gate"]},"Bestiary")
		var creatures:=UI.adaptive_grid(region,body.get_parent(),270,3)
		for d in r["enemies"]+[r["boss"]]:
			var kills: int=int(combat.get("kills",{}).get(d["id"],0))
			var creature: VBoxContainer=UI.card(creatures,UI.rarity(3) if d["boss"] else Color("#405349"))
			UI.section(creature,"Regional boss" if d["boss"] else "Creature")
			UI.illustrated_title(creature,UI.icon("bestiary"),str(d["name"]),"Level "+str(int(d["lv"])),28)
			UI.pill(creature,"Mastered" if combat.get("mastery",{}).get(d["id"],false) else "Encounter recorded" if kills>0 else "Unrecorded",UI.GREEN if kills>0 else UI.MUTED)
			UI.stat_line(creature,"Victories",str(kills))
			if kills>0:
				var desc: Dictionary=catalog["combat"]["progression"].get(d["id"],{})
				_label(creature,str(desc.get("lore","")),true)
				UI.stat_line(creature,"Health",str(int(d.get("hp",0))))
				UI.stat_line(creature,"Attack / defence","%d / %d" % [int(d.get("atk",0)),int(d.get("def",0))])
				UI.stat_line(creature,"Weakness",str(d.get("weak","")).capitalize())
				var inspect:=Button.new()
				inspect.text="Inspect creature"
				creature.add_child(inspect)
				inspect.pressed.connect(func(): _inspect_creature(d))
			if not d["boss"]:
				var bounty: Dictionary=combat.get("bounties",{}).get(d["id"],{})
				if not bounty.get("accepted",false): _command_button(creature,"Accept one-time bounty",{"kind":"bounty_accept","id":d["id"]},"Bestiary")
				elif not bounty.get("claimed",false): _command_button(creature,"Turn in bounty · "+str(12+int(d["lv"]))+" gp",{"kind":"bounty_claim","id":d["id"]},"Bestiary",kills>0)
				else: UI.label(creature,"✓ Bounty claimed",13,UI.GREEN)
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

func _inspect_creature(definition: Dictionary) -> void:
	if not is_instance_valid(creature_inspector):
		creature_inspector=preload("res://bestiary_inspector.gd").new()
		add_child(creature_inspector)
	creature_inspector.call("inspect",definition)

func _home() -> void:
	var body:=_scroll_tab("Cottage")
	UI.illustrated_title(body,UI.icon("cottage"),"A home in Alderwick","Furnishings and trophies")
	if state.is_empty(): return
	var h: Dictionary=HOME.state(catalog,state)
	var count: int=HOME.quest_count(catalog,state)
	if not h["claimed"]:
		_label(body,"Complete one quest to claim your free cottage and six starter furnishings.")
		_command_button(body,"Claim deed",{"kind":"home_claim"},"Cottage",count>=1)
		return
	_label(body,"Owned · "+str(int(state["coins"]))+" gp · Construction "+str(RULES.level(float(state["xp"].get("Construction",0)))),true)
	if grimoire_context.is_valid() and not grimoire_owner.is_empty():
		var writing_button:=Button.new()
		writing_button.text="Open the Writer’s Grimoire"
		body.add_child(writing_button)
		writing_button.pressed.connect(func(): _open_grimoire(""))
		if requested_quest=="writing:grimoire": call_deferred("_open_grimoire","")
		var photo_button:=Button.new()
		photo_button.text="Open the Photographer’s Chronicle"
		body.add_child(photo_button)
		photo_button.pressed.connect(func(): _open_photo_album(""))
		if requested_quest=="photo:album": call_deferred("_open_photo_album","")
	if requested_quest=="gaming:collection":
		_gaming_collection(body)
		_scholarly_library(body)
	else:
		_scholarly_library(body)
		_gaming_collection(body)
	_heading(body,"Furnishings")
	var furnishings:=UI.adaptive_grid(body,body.get_parent(),300,3)
	for row in catalog.get("home",{}).get("furniture",[]):
		var id: String=row[0]
		var furniture: VBoxContainer=UI.card(furnishings)
		UI.illustrated_title(furniture,UI.icon("cottage"),str(row[1]),"",28)
		for tier in range(row[2].size()):
			var f: Array=row[2][tier]
			var owned: bool=h["owned"][id].has(tier)
			var current: bool=h["equipped"][id]==tier
			var line: VBoxContainer=UI.card(furniture,UI.GREEN if current else UI.MUTED)
			var title_row:=HBoxContainer.new()
			line.add_child(title_row)
			var swatch:=ColorRect.new()
			swatch.color=Color.from_string(f[3],Color.WHITE)
			swatch.custom_minimum_size=Vector2(24,24)
			title_row.add_child(swatch)
			UI.label(title_row,str(f[0]),16,UI.GOLD)
			_label(line,("Displayed" if current else "Owned" if owned else str(int(f[1]))+" gp · Construction "+str(int(f[2]))))
			if not current:
				_command_button(line,"Use style" if owned else "Buy & furnish",{"kind":"home_equip" if owned else "home_purchase","id":id,"tier":tier},"Cottage",owned or (state["coins"]>=f[1] and RULES.level(float(state["xp"].get("Construction",0)))>=int(f[2])))
	_heading(body,"Trophy gallery")
	var archaeology: Array=preload("res://frontier_relics.gd").collection(state)
	if not archaeology.is_empty():
		UI.label(body,"Archaeological collection · %d / 6 recovered" % archaeology.size(),16,UI.GOLD)
		_label(body,"Choose recovered manuscripts and artefacts in any unlocked mount below. Read their records in Exploration.")
		var collection_button:=Button.new()
		collection_button.text="Open archaeological collection"
		body.add_child(collection_button)
		collection_button.pressed.connect(func():select_page("Exploration"))
	if preload("res://lantern_festival.gd").earned(state):
		_label(body,"Lantern Gathering programme · seasonal keepsake. Select it in an unlocked trophy mount below.")
	var botanical: Dictionary=HOME.botanical_exhibit(catalog,state)
	if not botanical.is_empty():
		UI.label(body,"Japanese Maple Bonsai · permanent exhibit",16,UI.GOLD)
		_label(body,"Earned from "+str(botanical["quest"])+". Displayed on your ground-floor trophy cabinet; no mount required.")
	var cinema: Dictionary=HOME.media_exhibit(catalog,state)
	if not cinema.is_empty():
		UI.label(body,"Silver Screen Trophy · permanent exhibit",16,UI.GOLD)
		_label(body,"Earned from The Scarlet Archive. A miniature projector on the ground-floor cabinet, alongside your bonsai if earned.")
	var trophies: Array=HOME.trophies(catalog,state)
	var adventure_count: int=trophies.filter(func(t: Dictionary): return t.has("souvenir")).size()
	UI.label(body,"Adventure souvenirs · %d / 162 earned" % adventure_count,16,UI.GOLD)
	_label(body,"Choose an earned commission in any unlocked mount. Each souvenir has a distinct sculpture family and serial; existing exhibits are preserved.",true)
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
			select.add_item(str(trophy["souvenir"]["reward"])+" · "+str(trophy["name"]) if trophy.has("souvenir") else str(trophy["name"])+" · "+str(trophy["kind"]))
			select.set_item_metadata(select.item_count-1,trophy["id"])
			if h["displays"].get(id)==trophy["id"]: select.select(select.item_count-1)
		body.add_child(select)
		select.item_selected.connect(func(index: int): _submit({"kind":"home_display","id":id,"value":select.get_item_metadata(index)},"Cottage","",select))

func _gaming_collection(body: Control) -> void:
	var games=preload("res://game_collection.gd")
	var art=preload("res://game_case_art.gd")
	var entries: Array=games.owned(catalog,state)
	var collection: VBoxContainer=UI.card(body,UI.GOLD,true)
	UI.section(collection,"Gaming Chronicles collection")
	if entries.is_empty():
		_label(collection,"Complete a videogame adventure to unlock your first physical game case.")
		return
	_label(collection,"%d earned cases · dedicated ground-floor wall shelf · no trophy mount consumed" % entries.size(),true)
	var style:=OptionButton.new()
	style.add_item("Front covers facing out")
	style.add_item("Spines facing out")
	style.select(1 if games.preference(state) else 0)
	collection.add_child(style)
	style.item_selected.connect(func(index: int): games.set_preference(state,index==1))
	_label(collection,"Display orientation is local to this installation. Excess cases stay in this journal.",true)
	for entry in entries:
		var card: VBoxContainer=UI.card(collection)
		UI.section(card,str(entry["name"])+" · Legendary")
		_label(card,"Started: "+str(entry["accepted"]).replace("T"," ").left(19)+" UTC",true)
		_label(card,"Completed: "+str(entry["date"]).replace("T"," ").left(19)+" UTC",true)
		var parts:=PackedStringArray()
		for skill in entry["xp_budget"]: parts.append("%d %s XP" % [entry["xp_budget"][skill],skill])
		_label(card,"Fixed reward budget (excluding archived stages): "+", ".join(parts)+" · %d gp · %d QP" % [entry["gp"],entry["qp"]],true)
		if not entry["review"].is_empty(): _label(card,"Personal rating: %d / 10" % int(entry["review"]["rating"]))
		var inspect:=Button.new()
		inspect.text="Inspect case in 3D"
		card.add_child(inspect)
		var viewer:=VBoxContainer.new()
		card.add_child(viewer)
		var route: String=entry["route"]
		inspect.pressed.connect(func():
			if viewer.get_child_count()>0:
				_clear_content(viewer)
				inspect.text="Inspect case in 3D"
			else:
				art.inspector(viewer,state,route)
				inspect.text="Close inspection")
		var history:=Button.new()
		history.text="Open completed adventure"
		card.add_child(history)
		var quest: String=entry["quest"]
		history.pressed.connect(func(): open_snapshot(snapshot,"Quests",quest))

func _scholarly_library(body: Control) -> void:
	var registry=preload("res://scholarly_library.gd")
	var rows: Array=HOME.library(catalog,state)
	if HOME.sphere_exhibit(catalog,state):
		rows.append({"id":registry.SPHERE_ID,"name":"The Celestial Sphere","author":"Alderwick artisan","edition":"Brass armillary instrument · scholarly trophy","quest":"Beyond the Veil","builder":"sphere"})
	var wonder: Dictionary=HOME.wonder_exhibit(catalog,state)
	if not wonder.is_empty():
		rows.append({"id":GLIMPSE.LANTERN_ID,"name":GLIMPSE.LANTERN_NAME,"author":"Alderwick artisan","edition":"A constellation of remembered moments","builder":"wonder","count":wonder["count"]})
	var library: VBoxContainer=UI.card(body,UI.GOLD,true)
	UI.section(library,"Personal library & keepsakes")
	if rows.is_empty():
		_label(library,"Complete a scholarly reading quest or record seven moments of wonder to begin your collection.")
		return
	_label(library,"%d earned exhibits · permanent collection · no trophy mount consumed" % rows.size(),true)
	var picker:=OptionButton.new()
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	library.add_child(picker)
	var selection: int=0
	for index in range(rows.size()):
		picker.add_item(str(rows[index]["name"]))
		if requested_quest==rows[index]["id"]: selection=index
	picker.select(selection)
	var detail:=VBoxContainer.new()
	library.add_child(detail)
	var show_entry:=func(index: int,auto_inspect: bool):
		for child in detail.get_children():
			detail.remove_child(child)
			child.queue_free()
		var row: Dictionary=rows[index]
		UI.label(detail,str(row["name"]),21,UI.GOLD)
		_label(detail,str(row["author"])+" · "+str(row["edition"]))
		if row.get("builder")=="wonder":
			_label(detail,"%d recorded moments · %d visible stars" % [int(row["count"]),mini(1000,int(row["count"]))])
			_label(detail,"Each remembered day lights a star, up to 1,000. Your lifetime count continues beyond the visible constellation. No trophy mount consumed.",true)
		elif row.get("builder")!="sphere":
			var completed: String=str(row.get("date",""))
			_label(detail,"Completed: "+(completed.replace("T"," ").substr(0,16)+" UTC" if not completed.is_empty() else "Historical completion; date not recorded"),true)
			var xp: Dictionary=row.get("xp",{})
			if not xp.is_empty():
				var total: int=0
				var parts:=PackedStringArray()
				for skill in xp:
					total+=int(xp[skill])
					parts.append(str(xp[skill])+" "+str(skill))
				_label(detail,"%d XP · " % total+", ".join(parts))
			if row.get("gp")!=null and row.get("qp")!=null:
				_label(detail,"%d gp · %d Quest Points" % [int(row["gp"]),int(row["qp"])],true)
		else:
			_label(detail,"Move the nested calibrated brass rings in the inspector. Displayed on the trophy cabinet.")
		var inspect:=Button.new()
		inspect.text="Inspect in 3D"
		detail.add_child(inspect)
		var viewer:=VBoxContainer.new()
		detail.add_child(viewer)
		var toggle:=func():
			if viewer.get_child_count()>0:
				for child in viewer.get_children():
					viewer.remove_child(child)
					child.queue_free()
				inspect.text="Inspect in 3D"
			else:
				match row["builder"]:
					"shea": SCHOLAR_BOOK.inspector(viewer,state)
					"greene": preload("res://sublime_book.gd").inspector(viewer,state)
					"veiled": preload("res://veiled_archive_art.gd").inspector(viewer,state,row["id"])
					"sphere": preload("res://celestial_sphere.gd").inspector(viewer,state)
					"wonder": preload("res://wonder_lantern.gd").inspector(viewer,int(row["count"]))
				inspect.text="Close inspection"
		inspect.pressed.connect(toggle)
		if auto_inspect: toggle.call()
		var history:=Button.new()
		history.text="Revisit moments of wonder" if row["builder"]=="wonder" else "Completed quest and rewards"
		detail.add_child(history)
		history.pressed.connect(func():
			if row["builder"]=="wonder":
				life_kind=GLIMPSE.CATEGORY
				life_query=""
				open_snapshot(snapshot,"History")
			else: open_snapshot(snapshot,"Quests",str(row["quest"])))
		if row["builder"]=="shea":
			var next: String=SCHOLAR.next_case(state)
			if not next.is_empty():
				var case_button:=Button.new()
				case_button.text=next
				case_button.disabled=not practice_mode and not _known_quest(next)
				detail.add_child(case_button)
				case_button.pressed.connect(func():
					if _known_quest(next): open_snapshot(snapshot,"Quests",next)
					else: _submit({"kind":"discover","quest":next},"Quests",next,case_button))
			else: _label(detail,"Beyond the Words · all six cases completed",true)
	picker.item_selected.connect(func(index: int): show_entry.call(index,false))
	show_entry.call(selection,requested_quest==rows[selection]["id"])

func _render_phenomenon(body: VBoxContainer) -> void:
	var lights=preload("res://distant_lights.gd")
	var now: int=int(Time.get_unix_time_from_system())
	if not lights.available(catalog,state,now): return
	var card: VBoxContainer=UI.card(body,UI.GOLD)
	UI.section(card,"Unexplained phenomena")
	UI.label(card,lights.TITLE,18,UI.GOLD)
	var step: int=lights.stage(state)
	UI.pill(card,"Account preserved" if step==lights.STEPS.size() else "Observations · %d / %d" % [step,lights.STEPS.size()],UI.GREEN if step==lights.STEPS.size() else UI.MUTED)
	_label(card,"Lights reported · active occurrence" if not lights.active(now).is_empty() else "Between sightings · archived testimony available",true)
	_label(card,lights.HINTS[step])
	for i in range(step):
		_label(card,lights.STEPS[i][3],true)

func _render_festival(body: VBoxContainer) -> void:
	var festival=preload("res://lantern_festival.gd")
	var now: int=int(Time.get_unix_time_from_system())
	var card: VBoxContainer=UI.card(body,UI.GOLD)
	UI.section(card,"Seasonal traditions")
	UI.label(card,festival.TITLE,18,UI.GOLD)
	if not festival.available(catalog,state,now):
		_label(card,"First gathering begins 7 December 2026 UTC.",true)
		return
	var step: int=festival.stage(state)
	UI.pill(card,"Completed" if step==4 else "Tradition · %d / 4" % step,UI.GREEN if step==4 else UI.MUTED)
	_label(card,"Festival active · decorations and themed score" if not festival.active(now).is_empty() else "Between gatherings · the tradition remains available.",true)
	_label(card,festival.HINTS[step])
	_label(card,"Keepsake: Lantern Gathering programme · no XP or currency.",true)

func _render_incidents(body: VBoxContainer) -> void:
	var incidents=preload("res://regional_incidents.gd")
	var now: int=int(Time.get_unix_time_from_system())
	_heading(body,"Roadside Whispers · Investigations")
	var count: int=0
	for d in incidents.CASES:
		if not incidents.available(catalog,state,d,now): continue
		count+=1
		var step: int=incidents.stage(state,d["id"])
		var card: VBoxContainer=UI.card(body,UI.GREEN if step==4 else UI.GOLD)
		UI.label(card,d["name"],18,UI.GOLD)
		UI.pill(card,["Rumour","First clue","Second clue","Return to witness","Resolved"][step],UI.GREEN if step==4 else UI.MUTED)
		if step==0: _label(card,"Speak with "+str(d["witness"])+" in Alderwick.")
		elif step in [1,2]: _label(card,d["hints"][step-1])
		elif step==3: _label(card,"Return to "+str(d["witness"])+" with both accounts.")
		else: _label(card,d["ending"])
		for i in range(1,mini(step,3)):
			_label(card,"Evidence "+str(i)+": "+str(d["evidence"][i-1]),true)
	if count==0: _label(body,"No investigations have been introduced yet.",true)
	_label(body,"Introduced cases remain available after the event. Narrative records only; no skill XP.",true)

func _exploration() -> void:
	var body:=_scroll_tab("Exploration")
	var rules=preload("res://exploration_rules.gd")
	UI.illustrated_title(body,UI.icon("world"),"Exploration journal","Hidden places and the stories they preserve")
	var found: int=0
	var total: int=0
	for site in rules.SITES:
		if not rules.available(catalog,state,site): continue
		total+=1
		if rules.discovered(state,site["id"]): found+=1
	var summary: VBoxContainer=UI.card(body,UI.GOLD)
	UI.stat_line(summary,"Recorded discoveries","%d / %d" % [found,total],UI.GOLD)
	UI.meter(summary,found,maxi(1,total))
	_label(summary,"%d places across the realm · undiscovered coordinates stay hidden" % rules.SITES.size(),true)
	var region_count: int=0
	var survey_grid:=UI.adaptive_grid(body,body.get_parent(),210,3)
	for region in catalog.get("regions",[]):
		var sites: Array=rules.SITES.filter(func(site: Dictionary):return site["region"]==region["id"])
		if sites.is_empty(): continue
		var accessible: bool=RULES.region(catalog,state,region["id"])
		var completed: int=sites.filter(func(site: Dictionary):return rules.discovered(state,site["id"])).size() if accessible else 0
		var region_card: VBoxContainer=UI.card(survey_grid,UI.GREEN if completed==sites.size() else UI.MUTED)
		UI.label(region_card,region["name"],16,UI.GOLD if accessible else UI.MUTED)
		_label(region_card,"%d / %d discoveries" % [completed,sites.size()] if accessible else "Region locked",true)
		if accessible and completed==sites.size(): region_count+=1
	_label(body,"%d / %d regional collections surveyed" % [region_count,catalog.get("regions",[]).size()],true)
	_heading(body,"Unresolved leads")
	for site in rules.SITES:
		if not rules.available(catalog,state,site) or rules.discovered(state,site["id"]): continue
		var card: VBoxContainer=UI.card(body)
		UI.label(card,"Unresolved lead · "+rules.region_name(catalog,site["region"]),17,UI.GOLD)
		_label(card,site["hint"])
	_heading(body,"Discovered places")
	if found==0: _label(body,"Nothing recorded yet. Explore on foot; new sites only appear on the atlas once recorded.",true)
	for site in rules.SITES:
		if not rules.available(catalog,state,site) or not rules.discovered(state,site["id"]): continue
		var card: VBoxContainer=UI.card(body,UI.GREEN)
		UI.label(card,site["name"],18,UI.GOLD)
		var record: Dictionary=state.get("milestones",{}).get(rules.key(site["id"]),{})
		_label(card,site["detail"])
		_label(card,"Recorded: "+str(record.get("t","")).replace("T"," ").left(16)+" UTC · "+rules.region_name(catalog,site["region"]),true)
	_heading(body,"Hidden interiors")
	var hidden=preload("res://hidden_interiors.gd")
	var interiors: int=0
	for room in hidden.ROOMS:
		if not hidden.accessible(catalog,state,room): continue
		interiors+=1
		var card: VBoxContainer=UI.card(body,UI.GREEN if hidden.recorded(state,room["id"]) else UI.GOLD)
		UI.label(card,room["name"],18,UI.GOLD)
		var puzzles=preload("res://frontier_puzzles.gd")
		_label(card,"Evidence recorded" if hidden.recorded(state,room["id"]) else "Mechanism released · inspect the evidence." if puzzles.released(state,room["id"]) else "Entrance discovered · environmental mechanism sealed.",true)
		if not puzzles.released(state,room["id"]): _label(card,puzzles.definition(room["id"]).get("hint",""))
		if hidden.recorded(state,room["id"]): _label(card,room["detail"])
	if interiors==0: _label(body,"Discover secret sites to uncover their hidden entrances.",true)
	_heading(body,"Underground routes")
	var open_count: int=0
	for link in hidden.PASSAGES:
		if not hidden.passage_open(catalog,state,link): continue
		open_count+=1
		var route_card: VBoxContainer=UI.card(body,UI.GREEN)
		UI.label(route_card,link["name"],18,UI.GOLD)
		_label(route_card,str(hidden.definition(link["a"])["name"])+" ↔ "+str(hidden.definition(link["b"])["name"]))
		_label(route_card,"Two-way walkable passage · enter from either chamber",true)
	if open_count==0: _label(body,"Preserve evidence in connected chambers to reveal passages.",true)
	_render_rare_observations(body)
	_render_frontier_connections(body)
	_archaeological_collection(body)
	_label(body,"No XP or coins for walking. Discoveries are permanent narrative records.",true)

func _render_rare_observations(body: VBoxContainer) -> void:
	var rare=preload("res://rare_frontier.gd")
	_heading(body,"Rare encounters")
	var count: int=0
	for encounter in rare.ENCOUNTERS:
		if not rare.eligible(catalog,state,encounter): continue
		count+=1
		var seen: bool=rare.recorded(state,encounter["id"])
		var card: VBoxContainer=UI.card(body,UI.GREEN if seen else UI.GOLD)
		UI.label(card,encounter["name"] if seen else "Local rumour",17,UI.GOLD)
		_label(card,encounter["detail"] if seen else encounter["hint"])
		if seen:
			var record: Dictionary=state.get("milestones",{}).get(rare.key(encounter["id"]),{})
			_label(card,"Observed "+str(record.get("t","")).replace("T"," ").left(16)+" UTC",true)
		else: _label(card,"Conditions recur; there is no deadline.",true)
	if count==0: _label(body,"Explore historical sites to uncover local rumours.",true)

func _render_frontier_connections(body: VBoxContainer) -> void:
	_heading(body,"Connections · Living Frontier")
	var threads: Array=CONNECTIONS.project(catalog,state)
	if threads.is_empty():
		_label(body,"Preserve discoveries or testimony to begin comparing historical sources.",true)
		return
	for thread in threads:
		var card: VBoxContainer=UI.card(body,UI.GOLD)
		UI.label(card,thread["title"],18,UI.GOLD)
		_label(card,"%d recorded sources" % thread["sources"].size(),true)
		for source in thread["sources"]: _label(card,source,true)
		_label(card,thread["reading"])
	_label(body,"Interpretations are provisional. These threads do not change campaign gates or rewards.",true)

func _archaeological_collection(body: VBoxContainer) -> void:
	var relics=preload("res://frontier_relics.gd")
	var rows: Array=relics.collection(state)
	_heading(body,"Archaeological collection")
	UI.label(body,"%d / %d recovered" % [rows.size(),relics.ENTRIES.size()],16,UI.GOLD)
	if rows.is_empty():
		_label(body,"Recover evidence from hidden chambers to preserve manuscripts and associated artefacts.",true)
		return
	if relics.complete(state): UI.pill(body,"Alderwick collection complete",UI.GREEN)
	for row in rows:
		var card: VBoxContainer=UI.card(body,UI.GOLD)
		UI.label(card,row["name"],18,UI.GOLD)
		_label(card,row["category"]+" · "+row["context"],true)
		_label(card,row["text"])
		var date: String=str(row.get("date",""))
		if not date.is_empty(): _label(card,"Recovered "+date.replace("T"," ").left(16)+" UTC",true)
		_label(card,"Cottage replica available in unlocked trophy mounts.",true)
	var button:=Button.new()
	button.text="Cottage displays"
	body.add_child(button)
	button.pressed.connect(func():select_page("Cottage"))

func _world() -> void:
	var body := _scroll_tab("World")
	# A cleared snapshot must never expose the last signed-in account’s notes.
	if event_book==null or (state.is_empty() and not snapshot.get("practice",false) and not event_book.account_key.is_empty()):
		event_book=EVENT_BOOK.new()
		event_book.configure("",snapshot.get("practice",false)==true and not cloud_play)
	var event_regions: Array=[]
	for region_record in _arr(catalog.get("regions")):
		var region_id: String=str(region_record.get("id",""))
		if not region_id.is_empty() and RULES.region(catalog,state,region_id): event_regions.append(region_id)
	var event_panel: VBoxContainer=EVENT_PANEL.new()
	event_panel.configure(event_book,event_regions)
	body.add_child(event_panel)
	_render_incidents(body)
	_render_festival(body)
	_render_phenomenon(body)
	_render_frontier_connections(body)
	body.add_child(HSeparator.new())
	UI.illustrated_title(body,UI.icon("world"),"Regions","Recorded regional unlocks")
	var regions:=UI.adaptive_grid(body,body.get_parent(),240,4)
	for value in _arr(catalog.get("regions")):
		var region: Dictionary = _dict(value)
		var unlocked: bool = RULES.region(catalog,state,str(region.get("id","")))
		var record: VBoxContainer=UI.card(regions,UI.GREEN if unlocked else Color("#405349"))
		UI.label(record,str(region.get("name","Region")),18,UI.GOLD if unlocked else UI.MUTED)
		UI.pill(record,"Accessible" if unlocked else "Locked",UI.GREEN if unlocked else UI.MUTED)
		if not unlocked:
			UI.stat_line(record,"Quest points","%d / %d" % [int(state.get("qp",0)),int(region.get("qp",0))])
			for skill in region.get("levels",{}): UI.stat_line(record,str(skill),"%d / %d" % [RULES.level(float(state.get("xp",{}).get(skill,0))),int(region["levels"][skill])])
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

func _game_dossier(id: String) -> void:
	_clear_content(quest_objectives)
	_clear_content(quest_rewards)
	_clear_quest_actions()
	var view: Dictionary=GAME_PROGRESS.projection(state,id)
	var route: Dictionary=GAME_CATALOG.route(id)
	var name: String=route["quest"]
	if game_sections_route!=id:
		game_section="Journey"
		game_sections_route=id
	quest_status.text=name
	quest_progress.max_value=maxi(1,int(view.get("total",1)))
	quest_progress.value=int(view.get("covered",0))
	if not view.get("ok",false):
		quest_detail.text="Record unavailable. No progress will be overwritten."
		return
	quest_detail.text="%s · Gaming Chronicles\n%d / %d covered · %d newly confirmed · %d archived" % [view["title"],view["covered"],view["total"],int(view["covered"])-int(view["archived"]),view["archived"]]
	if not view["finished"]:
		var track:=Button.new()
		track.text="Clear tracking" if state.get("trackedQuest")==name else "Track quest"
		track.disabled=not practice_mode or command_pending
		quest_actions.add_child(track)
		track.pressed.connect(func(): _submit({"kind":"track","quest":name,"toggle":true},"Quests",name,track))
	var bar:=HBoxContainer.new()
	quest_actions.add_child(bar)
	for section in ["Journey","History","Review","Rewards"]:
		var tab_button:=Button.new()
		tab_button.text=section
		tab_button.disabled=section==game_section or command_pending
		bar.add_child(tab_button)
		var chosen: String=section
		tab_button.pressed.connect(func(): game_section=chosen; _game_dossier(id))
	if game_section=="Review":
		_game_review(id,view,name)
		return
	if game_section=="Rewards":
		_game_rewards(id,view,name)
		return
	if game_section=="History":
		UI.section(quest_objectives,"Chronicle history")
		_label(quest_objectives,"Accepted: "+str(view["accepted_at"]).replace("T"," ").left(19)+" UTC",true)
		var ordered: Array=view["steps"].duplicate()
		ordered.reverse()
		for step in ordered:
			if step["status"] not in ["completed","archived"]: continue
			var story: Dictionary=step.get("story",{})
			var card: VBoxContainer=UI.card(quest_objectives)
			UI.section(card,str(step["label"])+(" · "+str(story["name"]) if story.has("name") else ""))
			_label(card,"Archived · no XP" if step["status"]=="archived" else str(step["at"]).replace("T"," ").left(19)+" UTC",true)
			var reveal:=Button.new()
			reveal.text="Read recap and reflection"
			card.add_child(reveal)
			var notes:=VBoxContainer.new()
			notes.hide()
			card.add_child(notes)
			_label(notes,str(story.get("recap","")))
			_label(notes,str(story.get("reflection","")),true)
			if id==GAME_CATALOG.RDR2:
				for marker in step.get("checkpoints",[]):
					for def in preload("res://rdr2_story.gd").missions(step["id"]):
						if def[0]==marker["id"]: _label(notes,str(def[1])+" · "+str(marker["at"]).replace("T"," ").left(19)+" UTC",true)
			reveal.pressed.connect(func(): notes.visible=not notes.visible)
		return
	if view["finished"]:
		_label(quest_actions,"Adventure complete. Your chronicle and final entitlement are preserved.")
	else:
		var current: Dictionary=view["current"]
		var card: VBoxContainer=UI.card(quest_actions,UI.GOLD,true)
		UI.section(card,"Current objective")
		_label(card,"Complete "+str(current["label"])+" in "+str(view["title"]))
		var story: Dictionary=current.get("story",{})
		_label(card,str(story.get("intro","")),true)
		var budget: Dictionary=current["reward"]
		var amounts:=PackedStringArray()
		for skill in budget["xp"]: amounts.append("%d %s XP" % [budget["xp"][skill],skill])
		_label(card,", ".join(amounts)+" · %d gp · %d QP" % [budget["gp"],budget["qp"]],true)
		var confirm:=CheckBox.new()
		confirm.text="I completed this story stage."
		confirm.disabled=not practice_mode or command_pending
		card.add_child(confirm)
		var finish:=Button.new()
		finish.text="Record completion"
		finish.disabled=true
		card.add_child(finish)
		confirm.toggled.connect(func(checked: bool): finish.disabled=not checked or not practice_mode or command_pending)
		finish.pressed.connect(func(): _submit({"kind":"game_complete","route":id,"step":current["id"]},"Quests",name,finish))
		if not story.get("markers",[]).is_empty():
			var reveal:=CheckBox.new()
			reveal.text="Show optional current-stage mission titles"
			card.add_child(reveal)
			var markers:=VBoxContainer.new()
			markers.hide()
			card.add_child(markers)
			reveal.toggled.connect(func(checked: bool): markers.visible=checked)
			_label(markers,"Confirm only missions already played. No reward; any order.",true)
			for marker in story["markers"]:
				var button:=Button.new()
				button.text=("Recorded: " if marker["recorded"] else "Confirm: ")+str(marker["title"])
				button.disabled=marker["recorded"] or not practice_mode or command_pending
				markers.add_child(button)
				var marker_id: String=marker["id"]
				button.pressed.connect(func(): _submit({"kind":"game_checkpoint","route":id,"step":current["id"],"marker":marker_id},"Quests",name,button))
	UI.section(quest_objectives,"Story stages")
	for step in view["steps"]:
		if step["status"]=="locked": _label(quest_objectives,"Locked · undisclosed stage",true)
		else: _label(quest_objectives,str(step["label"])+" · "+str(step["status"]).capitalize(),step["status"]!="current")
	UI.section(quest_rewards,"Final collection")
	_label(quest_rewards,"Game case · "+("Entitlement earned" if view["finished"] else "Finish the story to earn"))
	_label(quest_rewards,"Inspect the earned game case in Rewards or on the dedicated cottage shelf.",true)

func _game_rewards(id: String,view: Dictionary,name: String) -> void:
	var collection=preload("res://game_collectibles.gd")
	UI.section(quest_objectives,"Frontier collection")
	_label(quest_objectives,"Appearance only. No combat bonuses or inventory changes. Frontier head/cape overlays take priority over other cosmetic styles while enabled.",true)
	for entry in collection.entries(state,id):
		var card: VBoxContainer=UI.card(quest_objectives)
		UI.section(card,str(entry["name"])+" · "+str(entry["rarity"]))
		_label(card,str(entry["description"]),true)
		var stage: String=""
		for step in GAME_CATALOG.route(id)["steps"]:
			if step["id"]==entry["step"]: stage=step["label"]
		_label(card,("Unlocked" if entry["earned"] else "Complete "+stage+" (newly confirmed)"),true)
		var button:=Button.new()
		button.text="Remove appearance" if entry["enabled"] else "Wear appearance" if entry["earned"] else "Locked"
		button.disabled=not entry["earned"] or not practice_mode or command_pending
		card.add_child(button)
		var cosmetic: String=entry["id"]
		var enabled: bool=not entry["enabled"]
		button.pressed.connect(func(): _submit({"kind":"game_cosmetic","route":id,"id":cosmetic,"enabled":enabled},"Quests",name,button))
	UI.section(quest_rewards,"Final collection")
	_label(quest_rewards,"Game case · "+("Legendary · earned" if view["finished"] else "Finish the story to earn"))
	if preload("res://game_case_art.gd").earned(state,id):
		_label(quest_rewards,"Physical case · 135 × 170 × 15 mm · The Last Frontier",true)
		var button:=Button.new()
		button.text="Inspect game case in 3D"
		quest_rewards.add_child(button)
		var viewer:=VBoxContainer.new()
		quest_rewards.add_child(viewer)
		button.pressed.connect(func():
			if viewer.get_child_count()>0:
				_clear_content(viewer)
				button.text="Inspect game case in 3D"
			else:
				preload("res://game_case_art.gd").inspector(viewer,state,id)
				button.text="Close inspection")

func _game_review(id: String,view: Dictionary,name: String) -> void:
	UI.section(quest_objectives,"Personal review")
	_label(quest_objectives,"Saved to your own account, not published. No reward for writing or editing.",true)
	if not view["finished"]:
		_label(quest_objectives,"Finish the story to record your overall review.")
		return
	var prior: Dictionary=view.get("review",{})
	var rating:=OptionButton.new()
	for i in range(1,11): rating.add_item(str(i)+" / 10",i)
	rating.select(int(prior.get("rating",7))-1)
	quest_objectives.add_child(rating)
	var note:=TextEdit.new()
	note.custom_minimum_size.y=130
	note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	note.placeholder_text="What stayed with you? (optional, 2,000 characters maximum)"
	note.text=str(prior.get("text",""))
	note.editable=practice_mode and not command_pending
	quest_objectives.add_child(note)
	var save:=Button.new()
	save.text="Save review" if prior.is_empty() else "Update review"
	save.disabled=not practice_mode or command_pending
	quest_objectives.add_child(save)
	note.text_changed.connect(func(): save.disabled=not practice_mode or command_pending or note.text.length()>2000)
	save.pressed.connect(func(): _submit({"kind":"game_review","route":id,"rating":rating.get_selected_id(),"text":note.text,"revision":int(prior.get("revision",0))},"Quests",name,save))

func _media_dossier() -> void:
	_clear_content(quest_objectives)
	_clear_content(quest_rewards)
	_clear_quest_actions()
	var view: Dictionary=MEDIA.projection(state)
	quest_status.text=MEDIA.NAME
	quest_progress.max_value=maxi(1,int(view.get("total",1)))
	quest_progress.value=int(view.get("archived",0))+int(view.get("viewed",0))
	if not view.get("ok"):
		quest_detail.text="The archive record is invalid. No progress will be overwritten."
		return
	quest_detail.text="The Mentalist · Elias Voss · Lantern Archive\n%d / %d covered · %d newly watched · %d archived" % [int(quest_progress.value),view["total"],view["viewed"],view["archived"]]
	if not view["finished"] and practice_mode:
		var tracking:=Button.new()
		tracking.text="Clear tracking" if state.get("trackedQuest")==MEDIA.NAME else "Track quest"
		quest_actions.add_child(tracking)
		tracking.pressed.connect(func(): _submit({"kind":"track","quest":MEDIA.NAME,"toggle":true},"Quests",MEDIA.NAME,tracking))
	var section_bar:=HBoxContainer.new()
	quest_actions.add_child(section_bar)
	for section in ["Viewing","Evidence","Theories","Rewards"]:
		var tab_button:=Button.new()
		tab_button.text=section
		tab_button.disabled=section==media_section or command_pending
		section_bar.add_child(tab_button)
		var chosen: String=section
		tab_button.pressed.connect(func(): media_section=chosen; _media_dossier())
	if media_section=="Evidence":
		_media_evidence(view)
		return
	if media_section=="Theories":
		_media_theories(view)
		return
	if media_section=="Rewards":
		_media_collectible_page()
		return
	var current: Dictionary=view["current"]
	if view["finished"]:
		quest_detail.text+="\nSeries complete."
	else:
		var chapter: Dictionary=view["chapters"][int(current["season"])-1]
		var card: VBoxContainer=UI.card(quest_actions,UI.GOLD,true)
		UI.section(card,str(chapter["name"]))
		UI.label(card,"Watch S%dE%02d · %s" % [current["season"],current["episode"],current["title"]],19,UI.GOLD)
		_label(card,"Watch outside Eldervale, then confirm here. Approximately %d minutes. No required quiz." % int(current["minutes"]))
		var button:=Button.new()
		button.text="I have finished this episode"
		button.disabled=not practice_mode
		card.add_child(button)
		button.pressed.connect(func(): _submit({"kind":"media_complete","route":MEDIA.ROUTE,"episode":current["id"]},"Quests",MEDIA.NAME,button))
		_label(card,"+%d %s XP · +%d gp · fixed reward" % [MEDIA.XP,MEDIA.SKILL,MEDIA.GP],true)
		_label(card,"Viewing is self-reported; a completion cannot be claimed twice.",true)
	for recap in MEDIA_RECAPS.covered(view):
		var recap_card: VBoxContainer=UI.card(quest_objectives)
		UI.section(recap_card,"Previously covered")
		_label(recap_card,str(recap["id"]).to_upper()+" · "+str(recap["text"]))
	var skips: Array=MEDIA_RECAPS.skipped_before_current(view)
	if not skips.is_empty():
		var reveal:=Button.new()
		reveal.text="Show %d skipped episode notes (before current objective)" % skips.size()
		quest_objectives.add_child(reveal)
		var notes:=VBoxContainer.new()
		notes.hide()
		quest_objectives.add_child(notes)
		_label(notes,"Optional continuity notes. These describe episodes not required by the route.",true)
		for recap in skips: _label(notes,str(recap["id"]).to_upper()+" · "+str(recap["text"]))
		reveal.pressed.connect(func(): notes.visible=not notes.visible)
	UI.section(quest_objectives,"Chapters")
	for chapter in view["chapters"]:
		_label(quest_objectives,"%s · %d/%d · %s" % [chapter["name"],chapter["covered"],chapter["total"],str(chapter["status"]).capitalize()])
	UI.section(quest_rewards,"Viewing record")
	var history: Array=view["history"].duplicate()
	history.reverse()
	for row in history:
		var line: String="S%dE%02d · %s · %s" % [row["season"],row["episode"],row["title"],"Archived / covered" if row["status"]=="archived" else str(row.get("at","")).replace("T"," ").left(19)]
		_label(quest_rewards,line,true)

func _media_collectible_page() -> void:
	UI.section(quest_objectives,"Archive collection")
	var chapters: Array=MEDIA_COLLECTIBLES.earned_chapters(state)
	_label(quest_objectives,"%d / 7 chapter film canisters · Displayed in the reel library." % chapters.size())
	_label(quest_objectives,"A chapter must be completed with at least one newly watched episode. Archived-only chapters are not awarded retrospectively.",true)
	for i in range(1,8):
		var line: VBoxContainer=UI.card(quest_objectives)
		UI.label(line,"Chapter %d · Film canister" % i,16,UI.GOLD if chapters.has(i) else UI.MUTED)
		_label(line,"Collected" if chapters.has(i) else "Not collected",true)
	UI.section(quest_rewards,"Wearable keepsakes")
	for def in MEDIA_COLLECTIBLES.DEFS:
		var row: VBoxContainer=UI.card(quest_rewards)
		var is_earned: bool=chapters.has(def["chapter"])
		UI.label(row,str(def["name"])+" · "+str(def["rarity"]),16,UI.GOLD if is_earned else UI.MUTED)
		if not is_earned:
			_label(row,"Complete Chapter %d with new viewing progress." % int(def["chapter"]),true)
			continue
		_label(row,str(def["description"]))
		var equipped: bool=MEDIA_COLLECTIBLES.active(state,def["id"])
		_label(row,"Appearance only. Actual gear and stats are unchanged.",true)
		var toggle:=Button.new()
		toggle.text="Remove appearance" if equipped else "Equip appearance"
		toggle.disabled=not practice_mode
		row.add_child(toggle)
		var id: String=def["id"]
		toggle.pressed.connect(func(): _submit({"kind":"media_cosmetic","route":MEDIA.ROUTE,"id":id,"enabled":not equipped},"Quests",MEDIA.NAME,toggle))
	UI.section(quest_rewards,"Final exhibit")
	_label(quest_rewards,"Silver Screen Trophy · "+("Unlocked" if MEDIA_COLLECTIBLES.trophy(state) else "Complete the entire viewing route."))
	_label(quest_rewards,"Automatically displayed when you own the cottage. No display slot or inventory space required.",true)

func _media_evidence(view: Dictionary) -> void:
	var cards: Array=INVESTIGATION.evidence(view)
	UI.section(quest_objectives,"Investigation board")
	_label(quest_objectives,"Only covered episodes are shown. Shared topics are references, not proof of anyone’s guilt.",true)
	if cards.is_empty():
		_label(quest_objectives,"Complete your first episode to start the board.")
		return
	var selector:=OptionButton.new()
	selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	quest_objectives.add_child(selector)
	var ordered: Array=cards.duplicate()
	ordered.reverse()
	for row in ordered: selector.add_item(str(row["id"]).to_upper()+" · "+str(row["title"]))
	var body:=VBoxContainer.new()
	quest_objectives.add_child(body)
	var show_card: Callable=func(index: int):
		_clear_content(body)
		if index<0 or index>=ordered.size(): return
		var row: Dictionary=ordered[index]
		var card: VBoxContainer=UI.card(body,UI.GOLD,true)
		UI.section(card,str(row["id"]).to_upper()+" · "+str(row["title"]))
		_label(card,"Archived / covered" if row["status"]=="archived" else "Confirmed viewing",true)
		_label(card,str(row["text"]) if not str(row["text"]).is_empty() else "Historical episode reference; no detailed continuity note has been authored.")
		if not row["topics"].is_empty(): _label(card,"Topics: "+", ".join(row["topics"]),true)
		var related: Array=INVESTIGATION.related(cards,row["id"])
		if not related.is_empty():
			UI.section(body,"Related covered episodes")
			for link in related:
				var jump:=Button.new()
				jump.text=str(link["id"]).to_upper()+" · "+str(link["title"])
				jump.tooltip_text="Shared topics: "+", ".join(link["topics"])
				body.add_child(jump)
				var target: int=-1
				for j in range(ordered.size()):
					if ordered[j]["id"]==link["id"]: target=j
				if target<0: continue
				jump.pressed.connect(func(): selector.select(target); selector.item_selected.emit(target))
	selector.item_selected.connect(show_card)
	selector.select(0)
	show_card.call(0)

func _media_theories(view: Dictionary) -> void:
	UI.section(quest_objectives,"Private theory journal")
	_label(quest_objectives,"Saved to your own character record in cloud play. Practice entries are discarded. Nothing here is posted to the shared world or awards XP.",true)
	var book: Dictionary=INVESTIGATION.read(MEDIA.record(state),view)
	if not book["ok"]:
		_label(quest_objectives,"This journal record is invalid. It will not be overwritten.")
		return
	var cards: Array=INVESTIGATION.evidence(view)
	var picker:=OptionButton.new()
	quest_objectives.add_child(picker)
	picker.add_item("New theory")
	for note in book["notes"]: picker.add_item(str(note["title"]))
	var editor:=VBoxContainer.new()
	quest_objectives.add_child(editor)
	var render: Callable=func(index: int):
		_clear_content(editor)
		var note: Dictionary={} if index==0 else book["notes"][index-1]
		_theory_editor(editor,view,cards,note,book["notes"].size())
	picker.item_selected.connect(render)
	picker.select(0)
	render.call(0)

func _theory_editor(parent: Control,view: Dictionary,cards: Array,note: Dictionary,count: int) -> void:
	var editing: bool=not note.is_empty()
	if not editing and count>=INVESTIGATION.MAX_NOTES:
		_label(parent,"Journal limit reached. Edit or delete an existing theory.")
		return
	var card: VBoxContainer=UI.card(parent,UI.GOLD,true)
	if editing:
		_label(card,"First recorded: "+str(note["created"]).replace("T"," ").left(19)+" · after "+(str(note["frontier"]).to_upper() if not str(note["frontier"]).is_empty() else "acceptance"),true)
		_label(card,"Last edited: "+str(note["updated"]).replace("T"," ").left(19),true)
		if int(note["edit_count"])>1:
			var original_button:=Button.new()
			original_button.text="Show original prediction"
			card.add_child(original_button)
			var original_panel:=VBoxContainer.new()
			original_panel.hide()
			card.add_child(original_panel)
			var original: Dictionary=note["original"]
			UI.section(original_panel,str(original["title"]))
			_label(original_panel,str(original["body"]))
			_label(original_panel,"Original confidence: "+["Unspecified","Low","Medium","High"][int(original["confidence"])],true)
			original_button.pressed.connect(func(): original_panel.visible=not original_panel.visible; original_button.text="Hide original prediction" if original_panel.visible else "Show original prediction")
	else:
		_label(card,"Recorded after "+(INVESTIGATION.frontier(view).to_upper() if not INVESTIGATION.frontier(view).is_empty() else "quest acceptance"),true)
	var title_edit:=LineEdit.new()
	title_edit.placeholder_text="Theory title"
	title_edit.max_length=INVESTIGATION.MAX_TITLE
	title_edit.text=str(note.get("title",""))
	title_edit.editable=practice_mode
	card.add_child(title_edit)
	var body_edit:=TextEdit.new()
	body_edit.placeholder_text="What do you think happened? What would change your mind?"
	body_edit.custom_minimum_size.y=160
	body_edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	body_edit.text=str(note.get("body",""))
	body_edit.editable=practice_mode
	card.add_child(body_edit)
	var confidence:=OptionButton.new()
	for option in ["Confidence: unspecified","Low confidence","Medium confidence","High confidence"]: confidence.add_item(option)
	confidence.select(int(note.get("confidence",0)))
	confidence.disabled=not practice_mode
	card.add_child(confidence)
	UI.section(card,"Linked evidence (optional, up to 4)")
	var link_select:=OptionButton.new()
	card.add_child(link_select)
	link_select.add_item("Choose a covered episode")
	var ordered: Array=cards.duplicate()
	ordered.reverse()
	for row in ordered: link_select.add_item(str(row["id"]).to_upper()+" · "+str(row["title"]))
	var links: Array=note.get("links",[]).duplicate()
	var link_list:=VBoxContainer.new()
	card.add_child(link_list)
	var update_links: Callable=func():
		_clear_content(link_list)
		for id in links:
			var remove:=Button.new()
			remove.text="Remove "+str(id).to_upper()
			remove.disabled=not practice_mode
			link_list.add_child(remove)
			var selected_id: String=id
			remove.pressed.connect(func(): links.erase(selected_id); link_list.remove_child(remove); remove.queue_free(); link_select.disabled=not practice_mode or links.size()>=INVESTIGATION.MAX_LINKS or ordered.is_empty())
		link_select.disabled=not practice_mode or links.size()>=INVESTIGATION.MAX_LINKS or ordered.is_empty()
	link_select.item_selected.connect(func(i: int):
		if i>0 and links.size()<INVESTIGATION.MAX_LINKS and not links.has(ordered[i-1]["id"]):
			links.append(ordered[i-1]["id"])
			update_links.call()
		link_select.select(0))
	update_links.call()
	var count_label:=Label.new()
	card.add_child(count_label)
	var save:=Button.new()
	save.text="Save changes" if editing else "Save theory"
	card.add_child(save)
	var validate: Callable=func():
		count_label.text="%d / %d characters" % [body_edit.text.length(),INVESTIGATION.MAX_BODY]
		save.disabled=not practice_mode or command_pending or title_edit.text.strip_edges().is_empty() or body_edit.text.strip_edges().is_empty() or body_edit.text.length()>INVESTIGATION.MAX_BODY
	title_edit.text_changed.connect(func(_value: String): validate.call())
	body_edit.text_changed.connect(validate)
	validate.call()
	save.pressed.connect(func():
		var command: Dictionary={"kind":"media_theory_edit" if editing else "media_theory_add","route":MEDIA.ROUTE,"title":title_edit.text,"body":body_edit.text,"confidence":confidence.selected,"links":links.duplicate()}
		if editing:
			command["id"]=note["id"]
			command["revision"]=note["revision"]
		_submit(command,"Quests",MEDIA.NAME,save))
	if editing:
		var confirm:=CheckBox.new()
		confirm.text="Confirm deletion of this theory"
		confirm.disabled=not practice_mode
		card.add_child(confirm)
		var delete:=Button.new()
		delete.text="Delete theory"
		delete.disabled=true
		card.add_child(delete)
		confirm.toggled.connect(func(value: bool): delete.disabled=not value or not practice_mode)
		delete.pressed.connect(func(): _submit({"kind":"media_theory_delete","route":MEDIA.ROUTE,"id":note["id"],"revision":note["revision"]},"Quests",MEDIA.NAME,delete))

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
	if not practice_mode or button.disabled or command_pending:
		return
	command_pending=true
	button.disabled=true
	var data: Dictionary=command.duplicate(true)
	data["_revision"]=snapshot.get("revision")
	data["_tab"]=tab
	data["_quest"]=quest
	command_requested.emit(data)

func _action_form(parent: Control,command: Dictionary,skill: String,minimum: int,prior: float,tab: String,quest: String="") -> void:
	var kind: String=command["kind"]
	var card: VBoxContainer=UI.card(parent,Color("#4c6654"))
	UI.section(card,("Quest objective" if kind=="quest" else "Record activity") if cloud_play else ("Practice objective" if kind=="quest" else "Practice completion"))
	var input := HFlowContainer.new()
	card.add_child(input)
	var time_field:=VBoxContainer.new()
	time_field.custom_minimum_size.x=108
	time_field.add_theme_constant_override("separation",2)
	input.add_child(time_field)
	UI.fixed_label(time_field,"Minutes",14)
	var minutes := SpinBox.new()
	minutes.min_value=1 if kind=="quest" else minimum
	minutes.max_value=720
	minutes.step=1
	minutes.value=maxi(1,minimum-int(prior)) if kind=="quest" else minimum
	minutes.custom_minimum_size.x=96
	time_field.add_child(minutes)
	var effort_field:=VBoxContainer.new()
	effort_field.add_theme_constant_override("separation",2)
	effort_field.visible=kind!="habit"
	input.add_child(effort_field)
	UI.fixed_label(effort_field,"Effort",14)
	var effort := OptionButton.new()
	for title in ["Easy / routine","Normal / focused","Hard / demanding"]:
		effort.add_item(title)
	effort.select(1)
	effort.visible=kind!="habit"
	effort_field.add_child(effort)
	var finish := CheckBox.new()
	finish.text="Entire objective completed"
	finish.button_pressed=true
	finish.visible=kind=="quest"
	card.add_child(finish)
	var estimate := Label.new()
	estimate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(estimate)
	var submit := Button.new()
	submit.text="Record completion" if cloud_play else "Record practice"
	UI.primary(submit)
	card.add_child(submit)
	var cap: float=maxf(0,ceilf(minimum*1.5)-prior) if kind=="quest" else ceilf(minimum*1.5)
	var reading: Dictionary=RULES.quest(catalog,quest,str(state.get("name",""))) if kind=="quest" else {}
	var fixed: bool=reading.has("fixedReadingXp")
	var gear_bonus: float=0.0 if fixed else GEAR.bonus(catalog,state,skill)
	estimate.add_theme_color_override("font_color",UI.GREEN)
	submit.custom_minimum_size.y=36
	var update := func():
		if kind=="habit":
			for h in catalog.get("habits",[]):
				if h.get("id")==command.get("id"):
					estimate.text="+%d %s XP · +%d gp · once per day" % [int(h["xp"]),str(h["skill"]),int(h["gp"])]
					break
		else:
			var r: Dictionary={}
			if fixed:
				r={"xp":int(reading["fixedReadingXp"][int(command["step"])]) if finish.button_pressed else 0,"gp":0,"credited":maxf(0,minf(minutes.value,minf(cap,180.0)))}
				effort_field.hide()
			else: r=RULES.reward_estimate(minutes.value,effort.selected+1,1.15 if kind=="daily" else 1.0,cap,gear_bonus)
			estimate.text="+%d %s XP · +%d gp · %d credited min" % [r["xp"],skill,r["gp"],r["credited"]]
			if kind=="quest":
				estimate.text+=" · %d min previously credited" % int(prior)
			submit.disabled=command_pending or (kind=="quest" and not finish.button_pressed and cap<=0)
		submit.text="Record completed objective" if kind=="quest" and finish.button_pressed else "Record partial session" if kind=="quest" else ("Record completion" if cloud_play else "Record practice completion")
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

func _open_grimoire(initial: String) -> void:
	if is_instance_valid(grimoire_panel) or not grimoire_context.is_valid() or grimoire_owner.is_empty() or command_pending: return
	var allowed: Array[String]=[]
	var seen: Dictionary={}
	for name in GRIMOIRE_STORE.TITLES:
		var key: String=GRIMOIRE_STORE.key_for(name)
		if not seen.has(key) and (_known_quest(name) or _quest_complete(name)):
			seen[key]=true
			allowed.append(name)
	grimoire_panel=GRIMOIRE.new()
	add_child(grimoire_panel)
	grimoire_panel.connect("closed",func(): grimoire_panel=null)
	grimoire_panel.call("configure",grimoire_context,grimoire_owner,allowed,initial,cloud_play)

func _open_photo_album(initial: String) -> void:
	if is_instance_valid(photo_album_panel) or is_instance_valid(grimoire_panel) or not grimoire_context.is_valid() or grimoire_owner.is_empty() or command_pending: return
	var allowed: Array[String]=[]
	for name in PHOTO_CATALOG.TITLES:
		if _known_quest(name) or _quest_complete(name): allowed.append(name)
	photo_album_panel=PHOTO_ALBUM.new()
	add_child(photo_album_panel)
	photo_album_panel.connect("closed",func(): photo_album_panel=null)
	photo_album_panel.call("configure",grimoire_context,grimoire_owner,allowed,initial,cloud_play)

func close_grimoire_if_open() -> bool:
	if is_instance_valid(photo_album_panel):
		photo_album_panel.call("request_close")
		return true
	if not is_instance_valid(grimoire_panel): return false
	grimoire_panel.call("request_close")
	return true

func close_journal() -> void:
	if close_grimoire_if_open(): return
	if cloud_play and command_pending:
		show_command_result("Saving progress. Close after the save is confirmed.")
		return
	hide()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_journal()

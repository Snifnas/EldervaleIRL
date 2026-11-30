extends PanelContainer
signal closed
signal start_requested(site: String,mode: String,live: bool)
signal action_requested(action: String)
signal retreat_requested
signal observe_requested(site: String,stage: int)
const RULES=preload("res://combat_rules.gd")
const LEDGER=preload("res://combat_progress.gd")
const LORE=preload("res://lore_rules.gd")
var stack: VBoxContainer
var c: Dictionary={}
var s: Dictionary={}
var site: Dictionary={}
var enabled: bool=false
var selected_mode: String="normal"
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#14241f")
	style.content_margin_left=32
	style.content_margin_right=32
	style.content_margin_top=20
	style.content_margin_bottom=20
	add_theme_stylebox_override("panel",style)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	stack=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",10)
	scroll.add_child(stack)

func _clear() -> void:
	for child in stack.get_children():
		stack.remove_child(child)
		child.queue_free()

func _label(t: String,large: bool=false) -> void:
	var l:=Label.new()
	l.text=t
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if large:
		l.add_theme_font_size_override("font_size",27)
		l.modulate=Color("#e2c283")
	stack.add_child(l)

func _button(t: String,callback: Callable,active: bool=true) -> void:
	var b:=Button.new()
	b.text=t
	b.disabled=not active
	stack.add_child(b)
	b.pressed.connect(func():
		if b.disabled: return
		b.disabled=true
		callback.call())

func offer(catalog: Dictionary,state: Dictionary,entry: Dictionary,practice: bool) -> void:
	c=catalog;s=state;site=entry;enabled=practice
	_clear()
	var d: Dictionary=site.get("variant",RULES.definition(c,site["def"]))
	_label("ENCOUNTER  /  "+str(site["name"]),true)
	_label("Practice only · no cloud writes" if enabled else "Read-only cloud character · combat disabled")
	_label(str(d["name"])+" · level "+str(int(d["lv"]))+" · weak to "+str(d["weak"]))
	_label(str(d["desc"]))
	var status: String=LEDGER.status(c,s,site["id"],int(Time.get_unix_time_from_system()*1000))
	_label("Habitat: "+status.capitalize())
	if site.has("legend"):
		var l: Dictionary=LEDGER.legend(c,site["legend"])
		_label(str(l["clue"]))
		_label("One-time reward: "+str(l["reward"])+" · No skill XP.")
		if site.get("observe",false):
			_button("Observe peacefully",func(): observe_requested.emit(site["id"],int(site["stage"])),enabled and status=="active")
		else:
			_button("Begin legendary challenge",func(): start_requested.emit(site["id"],RULES.catalog(c)["modes"][2]["id"],false),enabled and status=="active")
		_button("Leave",func(): closed.emit())
		return
	var eligible: bool=status in ["active","memory","recovering","cleared"]
	if d["boss"]:
		var gate: Dictionary=LORE.investigation(c,s,d["gate"])
		eligible=gate.get("allowed",false)
		_label("Regional investigation · %d / %d records" % [gate.get("done",0),gate.get("total",0)])
		if not eligible:
			for q in gate.get("missing",[]): _label("• "+str(q))
			if gate.get("missing",[]).is_empty(): _label("Conclude investigation in the Chronicle first.")
	else:
		if status in ["recovering","cleared"]: _label("Rematch · no repeat loot or first-victory reward.")
	var modes:=OptionButton.new()
	for m in RULES.catalog(c)["modes"]:
		modes.add_item(m["name"])
		modes.set_item_metadata(modes.item_count-1,m["id"])
		if m["id"]==selected_mode: modes.select(modes.item_count-1)
	stack.add_child(modes)
	modes.item_selected.connect(func(index: int): selected_mode=str(modes.get_item_metadata(index)))
	_button("Begin tactical encounter",func(): start_requested.emit(site["id"],selected_mode,false),enabled and eligible)
	_button("Begin real-time encounter",func(): start_requested.emit(site["id"],selected_mode,true),enabled and eligible and not site.get("compact",false) and status not in ["cleared","recovering"])
	_button("Leave",func(): closed.emit())

func _meter(label: String,value: float,maximum: float) -> void:
	_label("%s  %d / %d" % [label,int(value),int(maximum)])
	var bar:=ProgressBar.new()
	bar.max_value=maximum
	bar.value=value
	bar.show_percentage=false
	bar.custom_minimum_size.y=12
	stack.add_child(bar)

func show_battle(session: RefCounted) -> void:
	_clear()
	var e: Dictionary=session.get("e")
	var stats: Dictionary=session.get("stats")
	var outcome: String=session.get("outcome")
	_label(str(e["def"]["name"])+"  /  "+str(e["mode"]["name"]),true)
	_meter("Enemy health",e["hp"],e["max"])
	_meter("Your health",session.call("hp"),stats["max"])
	_label("Stamina %d · Ward %d · Special %d/3 · Shield %d" % [session.get("stamina"),session.get("energy"),session.get("charge"),e["shield"]])
	_label(("PHASE "+str(e["phase"])+" · "+str(e.get("intent",{}).get("name",""))) if outcome.is_empty() else outcome,true)
	if outcome.is_empty(): _label(str(e.get("intent",{}).get("desc","")))
	_label(session.get("note"))
	if outcome.is_empty():
		for pair in [["attack","Attack"],["heavy","Heavy attack · 12 stamina"],["guard","Guard"],["dodge","Dodge"],["prayer","Ward · 8 energy"],["special","Special attack"],["food","Eat food"]]:
			var action: String=pair[0]
			_button(pair[1],func(): action_requested.emit(action),session.call("can_action",action))
		_button("Retreat",func(): retreat_requested.emit())
	else:
		_button("Return to the world",func(): closed.emit())

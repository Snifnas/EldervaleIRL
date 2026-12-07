extends VBoxContainer
# A read-only view over the live encounter. It never advances combat.
const PC9=preload("res://boss_choreography.gd")
var title_label: Label
var intent_label: Label
var note_label: Label
var values: Dictionary={}
var bars: Dictionary={}
var previous: Dictionary={}
signal action_requested(action: String)
var action_buttons: Dictionary={}
var action_row: GridContainer
const TINTS={"Enemy HP":Color("#bd6653"),"Your HP":Color("#85b982"),"Stamina":Color("#d6b66f"),"Ward":Color("#87b9d8"),"Special":Color("#b5a0e2"),"Telegraph":Color("#eb936b")}

func _ready() -> void:
	custom_minimum_size.x=280
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",3)
	title_label=_label("",15,Color("#edcf99"))
	_meter("Enemy HP")
	_meter("Your HP")
	bars["Your HP"].get_parent().hide()
	_meter("Stamina")
	_meter("Ward")
	_meter("Special")
	intent_label=_label("",14,Color("#f0bd95"))
	_meter("Telegraph")
	note_label=_label("",13,Color("#cfd8c7"))
	var actions:=GridContainer.new()
	action_row=actions
	actions.columns=8
	actions.add_theme_constant_override("h_separation",3)
	actions.add_theme_constant_override("v_separation",3)
	add_child(actions)
	for pair in [["attack","Attack Z","attack"],["heavy","Heavy C","strength"],["guard","Guard G","defence"],["dodge","Dodge V","agility"],["special","Special R","magic"],["food","Food T","cooking"],["prayer","Ward Y","prayer"],["retreat","Retreat",""]]:
		var action: String=pair[0]
		var button:=Button.new()
		button.text=""
		button.tooltip_text=str(pair[1])
		button.focus_mode=Control.FOCUS_NONE
		button.custom_minimum_size=Vector2(36,34)
		button.add_theme_font_size_override("font_size",11)
		var art: String="res://assets/skills/"+str(pair[2])+".svg"
		if not str(pair[2]).is_empty() and ResourceLoader.exists(art): button.icon=load(art) as Texture2D
		else: button.icon=load("res://assets/hud/retreat.svg") as Texture2D
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",25)
		actions.add_child(button)
		action_buttons[action]=button
		button.pressed.connect(func(): action_requested.emit(action))

func _label(text: String,font_size: int,tint: Color) -> Label:
	var label:=Label.new()
	label.text=text
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _meter(name: String) -> void:
	var line:=HBoxContainer.new()
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(line)
	var caption:=Label.new()
	caption.text=name
	caption.custom_minimum_size.x=72
	caption.add_theme_font_size_override("font_size",12)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_child(caption)
	var bar:=ProgressBar.new()
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y=8
	bar.show_percentage=false
	bar.step=0.01
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fill:=StyleBoxFlat.new()
	fill.bg_color=TINTS[name]
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill",fill)
	line.add_child(bar)
	var amount:=Label.new()
	amount.custom_minimum_size.x=67
	amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_theme_font_size_override("font_size",12)
	amount.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_child(amount)
	values[name]=amount
	bars[name]=bar

func _set_meter(name: String,value: float,maximum: float,percentage: bool=false) -> void:
	var bar: ProgressBar=bars[name]
	var amount: Label=values[name]
	var cap: float=maxf(1.0,maximum)
	var current: float=clampf(value,0.0,cap)
	var key: Array=[current,cap]
	if previous.get(name)==key: return
	previous[name]=key
	bar.max_value=cap
	bar.value=current
	amount.text=("%d%%" % roundi(current*100.0/cap)) if percentage else ("%d/%d" % [int(current),int(maximum)])

func update_encounter(session: RefCounted) -> void:
	if session==null: return
	var e: Dictionary=session.get("e")
	var stats: Dictionary=session.get("stats")
	var title: String=str(e["def"]["name"])+" · Phase "+str(e["phase"])
	if title_label.text!=title: title_label.text=title
	_set_meter("Enemy HP",e["hp"],e["max"])
	_set_meter("Your HP",session.call("hp"),stats["max"])
	_set_meter("Stamina",session.get("stamina"),stats["stamina"])
	_set_meter("Ward",session.get("energy"),stats["prayer"])
	_set_meter("Special",session.get("charge"),3.0)
	var intent: Dictionary=e.get("intent",{})
	var winding: bool=e["state"]=="windup"
	var caption: String=str(intent.get("name","Incoming attack")) if winding else "Recovering" if e["state"]=="recover" else "Approaching"
	if bool(e["def"]["boss"]) and winding: caption+=" · "+PC9.advice(str(intent.get("kind","")))
	if bool(e["def"]["boss"]) and e["state"]=="recover" and float(e.get("expose",0.0))>0.8: caption="Exposed · Counterattack"
	if intent_label.text!=caption: intent_label.text=caption
	var progress: float=1.0-clampf(float(e["timer"])/maxf(0.01,float(intent.get("wind",1.0))),0.0,1.0) if winding else 0.0
	_set_meter("Telegraph",progress,1.0,true)
	var note: String=str(session.get("note"))
	if stats.has("skinId"): note="Skin: "+str(stats["skinId"])+" · "+note
	if note_label.text!=note: note_label.text=note
	update_actions(session,true)

func update_actions(session: RefCounted,available: bool) -> void:
	for action in action_buttons:
		var button: Button=action_buttons[action]
		if session==null:
			button.disabled=not available or action not in ["attack","heavy"]
		else:
			button.disabled=not str(session.get("outcome")).is_empty() or (action!="retreat" and not bool(session.call("can_live_action",action)))

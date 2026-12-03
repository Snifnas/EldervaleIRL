extends Control
# One-shot presentation only. Confirmed snapshots are the only event source.
const C=preload("res://sublime_catalog.gd")
const UI=preload("res://interface_style.gd")
const DURATION=5.8
var _panel: PanelContainer
var _label: Label
var _motion: Tween
var _seen: Dictionary={}
var _order: Array=[]

static func event(before: Dictionary,after: Dictionary,status: String,source: String) -> Dictionary:
	if source!="quest" or status not in ["confirmed","already_applied","practice"]: return {}
	var practice: bool=status=="practice"
	if before.get("practice",false)!=practice or after.get("practice",false)!=practice: return {}
	var old: Variant=before.get("state")
	var current: Variant=after.get("state")
	if not old is Dictionary or not current is Dictionary: return {}
	var name: String=str(old.get("name",""))
	if name.is_empty() or name!=current.get("name") or name!=before.get("username") or name!=after.get("username"): return {}
	var revision: String=str(after.get("revision",""))
	if revision.is_empty() or str(before.get("revision","")).is_empty() or revision==before.get("revision"): return {}
	if C.earned(old) or not C.claimed(current): return {}
	return {"id":JSON.stringify([name,practice,revision]).sha256_text(),"practice":practice}

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=UI.THEME
	_panel=PanelContainer.new()
	_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=UI.surface(Color("#151e2a"),Color("#cdb478"),18.0,true)
	style.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel",style)
	add_child(_panel)
	var stack:=VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_panel.add_child(stack)
	var art:=TextureRect.new()
	art.texture=preload("res://assets/hud/sublime-ceremony.svg")
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size=Vector2(88,78)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(art)
	for row in [["QUEST COMPLETE",16,UI.GOLD],["Beyond the Ordinary",28,Color("#eddbab")],["Seeker of the Sublime",19,Color("#c3c4e7")],["3,400 total XP  ·  1,800 gp  ·  3 QP",17,UI.GREEN],["The Law of the Sublime · library trophy",16,UI.TEXT]]:
		var label:=Label.new()
		label.text=row[0]
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",row[1])
		label.add_theme_color_override("font_color",row[2])
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(label)
	_label=Label.new()
	_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color",UI.MUTED)
	_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(_label)
	resized.connect(_layout)
	hide()

func _layout() -> void:
	if not is_instance_valid(_panel): return
	_panel.reset_size()
	var extent: Vector2=_panel.get_combined_minimum_size()
	_panel.position=Vector2(maxf(8.0,(size.x-extent.x)*0.5),maxf(8.0,size.y-extent.y-48.0))

func present(data: Dictionary,reduced: bool=false) -> bool:
	if data.is_empty() or _seen.has(data["id"]): return false
	_seen[data["id"]]=true
	_order.append(data["id"])
	if _order.size()>64: _seen.erase(_order.pop_front())
	cancel()
	_label.text="Practice only · not synced" if data.get("practice",false) else "Permanent collection unlocked"
	show()
	_layout()
	modulate.a=1.0 if reduced else 0.0
	_motion=create_tween()
	if not reduced: _motion.tween_property(self,"modulate:a",1.0,0.28)
	_motion.tween_interval(DURATION if reduced else DURATION-0.8)
	if not reduced: _motion.tween_property(self,"modulate:a",0.0,0.52)
	_motion.finished.connect(hide)
	return true

func cancel() -> void:
	if _motion!=null and _motion.is_valid(): _motion.kill()
	_motion=null
	hide()

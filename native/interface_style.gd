extends RefCounted
# Shared desktop design tokens; presentation only. No account or game rules.
const INK=Color("#1a1712")
const PAPER=Color("#30271c")
const GOLD=Color("#e0c58d")
const TEXT=Color("#e2e8de")
const MUTED=Color("#bfb39a")
const GREEN=Color("#9ac5a5")
const AMBER=Color("#e8bf79")
const RARITY=[Color("#b9c5bd"),Color("#96c997"),Color("#81b9df"),Color("#c1a0e9"),Color("#e7ba6f")]

static func surface(tint: Color=PAPER,edge: Color=Color("#75603d"),padding: float=12.0,accent: bool=false) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=tint
	style.border_color=edge
	style.set_border_width_all(1)
	if accent: style.border_width_left=3
	style.set_corner_radius_all(2)
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding*0.75
	style.content_margin_bottom=padding*0.75
	return style

static func card(parent: Control,accent: Color=Color("#75603d"),strong: bool=false) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",surface(PAPER,accent,13.0,strong))
	parent.add_child(panel)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",7)
	panel.add_child(content)
	return content

static func label(parent: Control,value: String,font_size: int=15,tint: Color=TEXT) -> Label:
	var node:=Label.new()
	node.text=value
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",tint)
	parent.add_child(node)
	return node

static func heading(parent: Control,value: String,caption: String="") -> void:
	var title: Label=label(parent,value,24,GOLD)
	title.theme_type_variation=&"HeaderLabel"
	if not caption.is_empty(): label(parent,caption,13,MUTED)

static func metric(parent: Control,title: String,value: String,caption: String="") -> void:
	var box: VBoxContainer=card(parent)
	label(box,title,12,MUTED)
	label(box,value,27,GOLD)
	if not caption.is_empty(): label(box,caption,12,MUTED)

static func meter(parent: Control,value: float,maximum: float,tint: Color=GREEN) -> ProgressBar:
	var bar:=ProgressBar.new()
	bar.max_value=maxf(1.0,maximum)
	bar.value=clampf(value,0.0,bar.max_value)
	bar.custom_minimum_size.y=8
	bar.show_percentage=false
	bar.add_theme_stylebox_override("fill",surface(tint,tint,0.0))
	parent.add_child(bar)
	return bar

static func rarity(index: int) -> Color:
	return RARITY[clampi(index,0,RARITY.size()-1)]

static func primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal",surface(Color("#3a3929"),Color("#9e8453"),10.0))
	button.add_theme_stylebox_override("hover",surface(Color("#50462e"),GOLD,10.0))
	button.add_theme_color_override("font_color",Color("#f4dfaf"))

static func columns(width: float) -> int:
	return 3 if width>=840.0 else 2 if width>=540.0 else 1

static func section(parent: Control,txt: String) -> void:
	label(parent,txt.to_upper(),11,MUTED)

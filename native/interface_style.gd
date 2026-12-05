extends RefCounted
# Shared desktop design tokens; presentation only. No account or game rules.
const INK=Color("#1a1712")
const PAPER=Color("#30271c")
const GOLD=Color("#e0c58d")
const TEXT=Color("#e2e8de")
const MUTED=Color("#bfb39a")
const GREEN=Color("#9ac5a5")
const AMBER=Color("#e8bf79")
const BODY=preload("res://assets/fonts/AlegreyaSans-Regular.ttf")
const BOLD=preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
const TITLE=preload("res://assets/fonts/AlegreyaSC-Bold.ttf")
const FRAME=preload("res://assets/hud/frame.svg")
# Assign to UI roots, not ProjectSettings: cold Godot imports initialize ThemeDB before fonts/SVGs exist.
const THEME=preload("res://eldervale_theme.tres")
const PAGE_ART={"Overview":"account","Skills":"skills","Inventory":"gear","Cottage":"cottage","Quests":"quests","Adventures":"map","Daily":"daily","Habits":"habits","History":"history","Lore":"lore","World":"world","Exploration":"guide","Bestiary":"bestiary"}
static var art_cache: Dictionary={}
const RARITY=[Color("#b9c5bd"),Color("#96c997"),Color("#81b9df"),Color("#c1a0e9"),Color("#e7ba6f")]

static func surface(tint: Color=PAPER,edge: Color=Color("#75603d"),padding: float=12.0,accent: bool=false) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=tint
	style.border_color=edge
	style.set_border_width_all(1)
	if accent: style.border_width_left=3
	style.set_corner_radius_all(1)
	style.content_margin_left=padding
	style.content_margin_right=padding
	style.content_margin_top=padding*0.75
	style.content_margin_bottom=padding*0.75
	return style

static func frame(padding: float=12.0) -> StyleBoxTexture:
	var style:=StyleBoxTexture.new()
	style.texture=FRAME
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,12.0)
		style.set_content_margin(side,padding)
	return style

static func icon(art: String) -> Texture2D:
	if not art_cache.has(art):
		var path: String="res://assets/hud/"+art+".svg"
		if ResourceLoader.exists(path): art_cache[art]=load(path) as Texture2D
	return art_cache.get(art)

static func icon_button(button: Button,art: String,caption: String,compact: bool=true) -> void:
	button.icon=icon(art)
	button.expand_icon=true
	button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
	button.alignment=HORIZONTAL_ALIGNMENT_CENTER if compact else HORIZONTAL_ALIGNMENT_LEFT
	button.text="" if compact else caption
	button.tooltip_text=caption
	button.set_meta("icon_only",compact)
	button.set_meta("art_id",art)
	button.custom_minimum_size=Vector2(36,34) if compact else Vector2(0,34)
	button.add_theme_constant_override("icon_max_width",26 if compact else 23)
	button.add_theme_font_size_override("font_size",15)
	button.add_theme_stylebox_override("normal",surface(Color("#2b241b"),Color("#635035"),3.0))
	button.add_theme_stylebox_override("hover",surface(Color("#483922"),Color("#b69860"),3.0))
	button.add_theme_stylebox_override("pressed",surface(Color("#634b28"),GOLD,3.0,true))
	button.add_theme_stylebox_override("disabled",surface(Color("#1b1916"),Color("#3b3428"),3.0))
	var focus:=surface(Color.TRANSPARENT,GOLD,0.0)
	focus.draw_center=false
	button.add_theme_stylebox_override("focus",focus)
	button.focus_mode=Control.FOCUS_ALL
	button.add_theme_color_override("icon_disabled_color",Color(0.48,0.45,0.40,0.72))

static func page_icon(key: String) -> String:
	return str(PAGE_ART.get(key,"guide"))

static func fixed_label(parent: Control,value: String,font_size: int=15,tint: Color=MUTED) -> Label:
	var node:=label(parent,value,font_size,tint)
	node.autowrap_mode=TextServer.AUTOWRAP_OFF
	return node

static func card(parent: Control,accent: Color=Color("#75603d"),strong: bool=false) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if strong: panel.add_theme_stylebox_override("panel",frame(13.0))
	else: panel.add_theme_stylebox_override("panel",surface(PAPER,accent,10.0))
	parent.add_child(panel)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",6)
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
	button.add_theme_stylebox_override("normal",surface(Color("#45371f"),Color("#ad9057"),9.0))
	button.add_theme_stylebox_override("hover",surface(Color("#654b2b"),GOLD,9.0))
	button.add_theme_stylebox_override("pressed",surface(Color("#765a2c"),GOLD,9.0,true))
	button.add_theme_color_override("font_color",Color("#f4dfaf"))

static func columns(width: float) -> int:
	return 3 if width>=840.0 else 2 if width>=540.0 else 1

static func section(parent: Control,txt: String) -> void:
	var node: Label=label(parent,txt.to_upper(),13,MUTED)
	node.theme_type_variation=&"SectionLabel"

# I6 visual primitives, using authored art and domain values.
static func artwork(parent: Control,texture: Texture2D,extent: int=36) -> TextureRect:
	var image:=TextureRect.new()
	image.texture=texture
	image.custom_minimum_size=Vector2(extent,extent)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image

static func skill_art(skill: String) -> Texture2D:
	var path: String="res://assets/skills/"+skill.to_lower()+".svg"
	if ResourceLoader.exists(path): return load(path) as Texture2D
	return icon("skills")

static func habit_art(id: String,skill: String) -> Texture2D:
	if id in ["gym-strength","sublime-glimpse","diagnostic-ritual"]:
		var path: String="res://assets/habits/"+id+".svg"
		if ResourceLoader.exists(path): return load(path) as Texture2D
	return skill_art(skill)

static func illustrated_title(parent: Control,texture: Texture2D,heading_text: String,caption: String="",extent: int=40) -> VBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	artwork(row,texture,extent)
	var copy:=VBoxContainer.new()
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",2)
	row.add_child(copy)
	heading(copy,heading_text,caption)
	return copy

static func adaptive_grid(parent: Control,viewport: Control,minimum: int=260,maximum: int=3) -> GridContainer:
	var grid:=GridContainer.new()
	grid.columns=1
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	parent.add_child(grid)
	var resize_grid:=func():
		if is_instance_valid(grid) and is_instance_valid(viewport):
			grid.columns=clampi(floori((viewport.size.x-20.0)/float(minimum)),1,maximum)
	viewport.resized.connect(resize_grid)
	resize_grid.call()
	return grid

static func pill(parent: Control,caption: String,tint: Color=MUTED) -> Label:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel",surface(INK,tint.darkened(0.35),5.0))
	parent.add_child(panel)
	return fixed_label(panel,caption,13,tint)

static func stat_line(parent: Control,caption: String,value: String,tint: Color=GOLD) -> void:
	var row:=HBoxContainer.new()
	parent.add_child(row)
	var name_label:=label(row,caption,14,MUTED)
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fixed_label(row,value,15,tint)

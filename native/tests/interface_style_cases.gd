extends RefCounted
const UI=preload("res://interface_style.gd")
static func run(journal: Control) -> String:
	var theme_resource: Theme=load("res://eldervale_theme.tres") as Theme
	if theme_resource==null or theme_resource.default_font!=UI.BODY or theme_resource.get_font("font","HeaderLabel")!=UI.TITLE: return "I5 bundled font contract"
	if journal.theme!=theme_resource or journal.get_theme_default_font()!=UI.BODY: return "I5 journal root theme missing"
	for font in [UI.BODY,UI.BOLD,UI.TITLE]:
		if not font is FontFile or not font.has_char(0xE7) or not font.has_char(0xE3) or not font.has_char(0xE9): return "I5 Latin character coverage missing"
	if theme_resource.get_stylebox("panel","PanelContainer").get_class()!="StyleBoxTexture": return "I5 ornamental frame missing"
	var navigation: Dictionary=journal.get("navigation")
	var seen: Dictionary={}
	for key in UI.PAGE_ART:
		if not navigation.has(key): return "I5 missing navigation "+key
		var b: Button=navigation[key]
		if b.icon==null or b.tooltip_text.is_empty() or b.get_meta("art_id","")!=UI.page_icon(key): return "I5 missing navigation artwork "+key
		if seen.has(b.icon.resource_path): return "I5 duplicate navigation icon "+key
		seen[b.icon.resource_path]=true
		if not b.toggle_mode or b.focus_mode!=Control.FOCUS_ALL: return "I5 keyboard navigation contract"
	var q: Texture2D=UI.icon("quests")
	var h: Texture2D=UI.icon("habits")
	if q==null or h==null or q.resource_path==h.resource_path: return "I5 quest/habit icons not distinct"
	for art in ["map","refresh","audio","controls","account","guide","players","close"]:
		if UI.icon(art)==null: return "I5 missing HUD art "+art
	var button:=Button.new()
	UI.icon_button(button,"quests","Quest journal")
	var valid: bool=button.text.is_empty() and button.tooltip_text=="Quest journal" and button.icon!=null and button.get_theme_stylebox("focus")!=null and button.get_theme_stylebox("pressed")!=null
	button.free()
	if not valid: return "I5 compact icon control contract"
	var dock: Control=load("res://journal.gd").new()
	dock.set("world_dock",true)
	journal.get_parent().add_child(dock)
	dock.call("open_snapshot",journal.get("snapshot"),"Quests")
	var dock_buttons: Dictionary=dock.get("navigation")
	var valid_dock: bool=dock_buttons.size()==UI.PAGE_ART.size() and dock_buttons.size()==13 and dock_buttons.has("Adventures") and dock_buttons.has("Exploration") and dock.theme==theme_resource and dock.get_theme_default_font()==UI.BODY
	for key in dock_buttons:
		var b: Button=dock_buttons[key]
		valid_dock=valid_dock and b.text.is_empty() and b.icon!=null and b.tooltip_text.length()>0
	dock.call("select_page","Adventures")
	valid_dock=valid_dock and dock_buttons["Adventures"].button_pressed and not dock_buttons["Quests"].button_pressed
	dock.call("select_page","Habits")
	valid_dock=valid_dock and dock_buttons["Habits"].button_pressed and not dock_buttons["Quests"].button_pressed and not dock_buttons["Adventures"].button_pressed
	dock.queue_free()
	if not valid_dock: return "I5 dock navigation state contract"
	print("I5_INTERFACE_OK: bundled typography, ",seen.size()," distinct journal icons, shared HUD controls and keyboard focus")
	return ""

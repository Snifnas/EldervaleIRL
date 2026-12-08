extends Control
# Disposable native wardrobe preview. No account mutation or command submission.
signal closed
const SKINS=preload("res://skin_rules.gd")
const COMBAT=preload("res://skin_combat.gd")
const AVATAR=preload("res://modular_avatar.gd")
const UI=preload("res://interface_style.gd")
var catalogue: Dictionary={}
var state: Dictionary={}
var selected: String=""
var active: String=""
var owned: Array=[]
var choices: ItemList
var detail: RichTextLabel
var status_label: Label
var viewport: SubViewport
var stage: Node3D
var actor: Node3D
var activate: Button
var ids: Array[String]=[]
var preview_ok: bool=false

func open_preview(s: Dictionary) -> void:
	catalogue=SKINS.load_catalog()
	state=s.duplicate(true)
	var projection: Dictionary=SKINS.view(catalogue,state)
	owned=projection["owned"]
	active=str(projection.get("active",""))
	selected=active
	theme=UI.THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var backdrop:=ColorRect.new()
	backdrop.color=Color("#15120e")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var layout:=VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left=24
	layout.offset_top=20
	layout.offset_right=-24
	layout.offset_bottom=-20
	var header:=HBoxContainer.new()
	layout.add_child(header)
	var title:=Label.new()
	title.text="Character wardrobe"
	title.add_theme_font_size_override("font_size",30)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close:=Button.new()
	close.text="Close"
	header.add_child(close)
	close.pressed.connect(func(): closed.emit())
	status_label=Label.new()
	status_label.text="PREVIEW ONLY · changes are not saved or used in the world"
	layout.add_child(status_label)
	var body:=HSplitContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(body)
	var left:=VBoxContainer.new()
	left.custom_minimum_size.x=260
	body.add_child(left)
	var filter:=OptionButton.new()
	for name in ["All skins","Owned","Locked"]: filter.add_item(name)
	left.add_child(filter)
	choices=ItemList.new()
	choices.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(choices)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var frame:=SubViewportContainer.new()
	frame.stretch=true
	frame.custom_minimum_size=Vector2(320,270)
	frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	right.add_child(frame)
	viewport=SubViewport.new()
	viewport.size=Vector2i(640,420)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	frame.add_child(viewport)
	stage=Node3D.new()
	viewport.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,1.05,3.8)
	camera.look_at(Vector3(0,0.95,0))
	camera.fov=39
	camera.current=true
	var light:=DirectionalLight3D.new()
	stage.add_child(light)
	light.rotation_degrees=Vector3(-35,-28,0)
	light.light_energy=1.5
	var fill:=OmniLight3D.new()
	stage.add_child(fill)
	fill.position=Vector3(-1,1.7,2)
	fill.omni_range=6
	fill.light_energy=0.7
	detail=RichTextLabel.new()
	detail.custom_minimum_size.y=130
	detail.fit_content=true
	right.add_child(detail)
	activate=Button.new()
	activate.text="Preview as active"
	right.add_child(activate)
	activate.pressed.connect(_activate_preview)
	choices.item_selected.connect(func(index: int):
		if index>=0 and index<ids.size():
			selected=ids[index]
			_show_skin())
	filter.item_selected.connect(_filter)
	_filter(0)

func _filter(mode: int) -> void:
	choices.clear()
	ids.clear()
	var entries: Dictionary=catalogue.get("skins",{})
	for id in entries:
		if not SKINS.is_approved(catalogue,id) and not (entries[id].get("status")=="candidate" and entries[id].get("previewListed")==true): continue
		var is_owned: bool=owned.has(id)
		if (mode==1 and not is_owned) or (mode==2 and is_owned): continue
		ids.append(id)
		var entry: Dictionary=entries[id]
		choices.add_item(str(entry.get("name",id))+" · "+("Active" if id==active else "Owned" if is_owned else "Locked"))
	if ids.is_empty():
		selected=""
		_show_skin()
		return
	if not ids.has(selected): selected=ids[0]
	choices.select(ids.find(selected))
	_show_skin()

func _show_skin() -> void:
	preview_ok=false
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if is_instance_valid(actor):
		stage.remove_child(actor)
		actor.queue_free()
		actor=null
	var entry: Dictionary=catalogue.get("skins",{}).get(selected,{})
	if entry.is_empty():
		detail.text="No skins in this category."
		activate.disabled=true
		return
	var effects: Dictionary=COMBAT.effects(entry)
	var lines: PackedStringArray=[str(entry.get("name",selected))+" · "+str(entry.get("rarity","common")).capitalize(),str(entry.get("combat",{}).get("style","unknown")).capitalize()+" · "+("Owned" if owned.has(selected) else "Locked"),"Perk: "+str(entry.get("perk") if entry.get("perk")!=null else "None").replace("_"," ").capitalize()]
	var unlock: Dictionary=entry.get("unlock",{})
	lines.append("Unlock: "+str(unlock.get("type","unknown")).capitalize()+" "+str(unlock.get("id","")))
	var boosts: Dictionary=entry.get("boosts",{})
	var xp_boosts: Dictionary=entry.get("xpBoosts",{})
	for skill in xp_boosts:
		var rate: Variant=xp_boosts[skill]
		if (rate is int or rate is float) and is_finite(float(rate)) and float(rate)>0.0:
			lines.append(str(skill)+" XP +%d%%" % roundi(clampf(float(rate),0.0,0.5)*100.0))
	if not xp_boosts.is_empty():
		if entry.get("xpRewardEnabled")!=true:
			lines.append("Listed skill XP bonuses are not enabled for rewards yet.")
		elif entry.get("status")!="approved":
			lines.append("Native skill XP bonuses are pending playable-skin approval.")
		else:
			lines.append("Skill XP bonuses apply only while this approved skin is owned and equipped.")
	var defense: Variant=boosts.get("defence")
	if defense is int or defense is float:
		lines.append("Defence +%d%%" % roundi(clampf(float(defense),0,0.15)*100))
	for key in effects:
		lines.append(str(key).capitalize()+" +%d%%" % roundi(float(effects[key])*100))
	if entry.get("status")!="approved":
		lines.append("In preparation · model awaiting optimisation and rigging.")
		detail.text="\n".join(lines)
		activate.disabled=true
		return
	actor=AVATAR.new()
	stage.add_child(actor)
	if actor.call("build_skin",entry):
		preview_ok=true
		viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	else:
		stage.remove_child(actor)
		actor.queue_free()
		actor=null
		lines.append("Model preview unavailable.")
	detail.text="\n".join(lines)
	activate.disabled=not owned.has(selected) or selected==active or not preview_ok

func _activate_preview() -> void:
	if not preview_ok: return
	var next: Dictionary=SKINS.select(catalogue,state,selected,{"inCombat":false,"dead":false,"pendingSave":false})
	if next.is_empty(): return
	state=next
	active=selected
	for n in range(ids.size()):
		var id: String=ids[n]
		var entry: Dictionary=catalogue["skins"][id]
		choices.set_item_text(n,str(entry.get("name",id))+" · "+("Active" if id==active else "Owned" if owned.has(id) else "Locked"))
	activate.disabled=true
	status_label.text="PREVIEW ONLY · "+str(catalogue["skins"][active].get("name",active))+" selected locally"

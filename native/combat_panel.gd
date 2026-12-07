extends PanelContainer
signal closed
signal start_requested(site: String,mode: String,live: bool)
signal action_requested(action: String)
signal retreat_requested
signal observe_requested(site: String,stage: int)
const RULES=preload("res://combat_rules.gd")
const LEDGER=preload("res://combat_progress.gd")
const LORE=preload("res://lore_rules.gd")
const UI=preload("res://interface_style.gd")
var stack: VBoxContainer
var c: Dictionary={}
var s: Dictionary={}
var site: Dictionary={}
var enabled: bool=false
var rehearsal: bool=false
var selected_mode: String="normal"
var portrait: SubViewportContainer
var portrait_actor: Node3D
var portrait_identity: String=""
const CREATURE=preload("res://combat_creature.gd")
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel",UI.surface(UI.INK,Color("#526453"),20.0))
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
		if child!=portrait: child.queue_free()

func _label(t: String,large: bool=false) -> void:
	var l:=Label.new()
	l.text=t
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if large:
		l.add_theme_font_size_override("font_size",27)
		l.add_theme_color_override("font_color",UI.GOLD)
	stack.add_child(l)

func _button(t: String,callback: Callable,active: bool=true,parent: Control=null) -> void:
	var b:=Button.new()
	b.text=t
	b.disabled=not active
	if t.begins_with("Begin") or t=="Attack": UI.primary(b)
	(stack if parent==null else parent).add_child(b)
	b.pressed.connect(func():
		if b.disabled: return
		b.disabled=true
		callback.call())

func _portrait(def: Dictionary,rare: bool=false,outcome: String="") -> void:
	var key: String=str(def.get("id",""))+":"+str(rare)
	if is_instance_valid(portrait) and (portrait_identity!=key or not is_instance_valid(portrait_actor)):
		portrait.free()
		portrait=null
		portrait_actor=null
	if not is_instance_valid(portrait):
		portrait=SubViewportContainer.new()
		portrait.custom_minimum_size=Vector2(0,240)
		portrait.stretch=true
		portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(portrait)
		var view:=SubViewport.new()
		view.own_world_3d=true
		view.size=Vector2i(640,250)
		view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
		view.msaa_3d=Viewport.MSAA_2X
		portrait.add_child(view)
		var stage:=Node3D.new()
		view.add_child(stage)
		var environment:=WorldEnvironment.new()
		environment.environment=Environment.new()
		environment.environment.background_mode=Environment.BG_COLOR
		environment.environment.background_color=Color("#192b2d")
		environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_color=Color("#d6e0e6")
		environment.environment.ambient_light_energy=0.42
		environment.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		stage.add_child(environment)
		var actor: Node3D=CREATURE.new()
		stage.add_child(actor)
		if not actor.call("build",def,rare):
			var reason: String=str(actor.get("failure_reason"))
			portrait.free()
			portrait=null
			_label("Original creature model unavailable · "+reason)
			return
		portrait_actor=actor
		portrait_identity=key
		var size: Vector3=actor.get("visual_size")
		var extent: float=maxf(size.y,maxf(size.x,size.z))
		var key_light:=DirectionalLight3D.new()
		key_light.rotation_degrees=Vector3(-40,-30,0)
		key_light.light_color=Color("#fff0d9")
		key_light.light_energy=1.7
		key_light.shadow_enabled=true
		stage.add_child(key_light)
		var rim:=DirectionalLight3D.new()
		rim.rotation_degrees=Vector3(-25,150,0)
		rim.light_color=Color("#a7c7df")
		rim.light_energy=0.65
		stage.add_child(rim)
		var floor:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE*extent*8.0
		floor.mesh=plane
		var ground:=StandardMaterial3D.new()
		ground.albedo_color=Color("#263b38")
		ground.roughness=0.9
		floor.material_override=ground
		stage.add_child(floor)
		floor.position.y=-0.018
		var camera:=Camera3D.new()
		stage.add_child(camera)
		camera.fov=35
		camera.position=Vector3(extent*0.85,size.y*0.65,extent*2.35)
		camera.look_at(Vector3(0,size.y*0.52,0))
		camera.current=true
	elif portrait.get_parent()==null: stack.add_child(portrait)
	if is_instance_valid(portrait_actor):
		portrait_actor.call("pose","death" if outcome=="victory" else "idle")

func _exit_tree() -> void:
	if is_instance_valid(portrait) and portrait.get_parent()==null: portrait.free()

func offer(catalog: Dictionary,state: Dictionary,entry: Dictionary,practice: bool,allow_live: bool=true,cloud: bool=false) -> void:
	c=catalog;s=state;site=entry;enabled=practice or cloud or (not state.is_empty() and not entry.get("observe",false))
	rehearsal=not practice and not cloud
	_clear()
	var d: Dictionary=site.get("variant",RULES.definition(c,site["def"]))
	_label("ENCOUNTER  /  "+str(site["name"]),true)
	_label("Cloud play · completed encounters save to your account" if cloud else "Local combat rehearsal · no loot or character changes are saved" if rehearsal and enabled else "Practice only · no cloud writes" if enabled else "Sign in or enter practice to fight")
	_label(str(d["name"])+" · level "+str(int(d["lv"]))+" · weak to "+str(d["weak"]))
	_label(str(d["desc"]))
	_portrait(d,site.get("rare",false))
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
	if not allow_live: _label("Protected settlement: tactical combat is available. Move outside the safe area for real-time encounters.")
	_button("Begin real-time encounter",func(): start_requested.emit(site["id"],selected_mode,true),enabled and eligible and allow_live and not site.get("compact",false) and status not in ["cleared","recovering"])
	_button("Leave",func(): closed.emit())

func _meter(label: String,value: float,maximum: float) -> void:
	var card: VBoxContainer=UI.card(stack)
	UI.label(card,"%s  %d / %d" % [label,int(value),int(maximum)],15,UI.TEXT)
	UI.meter(card,value,maximum,Color("#c98276") if label=="Enemy health" else UI.GREEN)

func show_battle(session: RefCounted) -> void:
	_clear()
	var e: Dictionary=session.get("e")
	var stats: Dictionary=session.get("stats")
	var outcome: String=session.get("outcome")
	_label(str(e["def"]["name"])+"  /  "+str(e["mode"]["name"]),true)
	if rehearsal: _label("Rehearsal only · cloud character and rewards unchanged")
	if stats.has("skinId"): _label("Skin: "+str(stats["skinId"])+" · "+str(stats["weaponClass"]).capitalize())
	_portrait(e["def"],e.get("rare",false),outcome)
	_meter("Enemy health",e["hp"],e["max"])
	_meter("Your health",session.call("hp"),stats["max"])
	_label("Stamina %d · Ward %d · Special %d/3 · Shield %d" % [session.get("stamina"),session.get("energy"),session.get("charge"),e["shield"]])
	_label(("PHASE "+str(e["phase"])+" · "+str(e.get("intent",{}).get("name",""))) if outcome.is_empty() else outcome,true)
	if outcome.is_empty(): _label(str(e.get("intent",{}).get("desc","")))
	_label(session.get("note"))
	if outcome.is_empty():
		var actions:=HFlowContainer.new()
		stack.add_child(actions)
		for pair in [["attack","Attack"],["heavy","Heavy attack · 12 stamina"],["guard","Guard"],["dodge","Dodge"],["prayer","Ward · 8 energy"],["special","Special attack"],["food","Eat food"]]:
			var action: String=pair[0]
			_button(pair[1],func(): action_requested.emit(action),session.call("can_action",action),actions)
		_button("Retreat",func(): retreat_requested.emit())
	else:
		_button("Return to the world",func(): closed.emit())

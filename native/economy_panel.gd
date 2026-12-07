extends VBoxContainer
# Browser-authored item catalogue, with one active dossier rather than hundreds
# of controls. Only practice sessions can dispatch economic commands.
signal command_requested(command: Dictionary)
const RULES=preload("res://game_rules.gd")
const ECONOMY=preload("res://economy_commands.gd")
const GEAR=preload("res://reward_gear.gd")
const AVATAR=preload("res://modular_avatar.gd")
const UI=preload("res://interface_style.gd")
const RARITY=["Common","Uncommon","Rare","Very rare","Ultra rare"]
const MODES=["Bank","Equipment","Collection","Toolbelt","Merchants","Workshop","Wardrobe"]
const MODE_ART={"Bank":"gear","Equipment":"gear","Collection":"history","Toolbelt":"skills","Merchants":"account","Workshop":"cottage","Wardrobe":"guide"}
const COMBAT=preload("res://combat_rules.gd")
var mode_buttons: Dictionary={}
var prev_button: Button
var next_button: Button
var inventory_status: Label
var icon_cache: Dictionary={}
var commands_locked: bool=false
var c: Dictionary={}
var s: Dictionary={}
var practice: bool=false
var mode: String="Bank"
var merchant: String="alderwick"
var search: LineEdit
var list: ItemList
var detail: VBoxContainer
var items: Array=[]
var selected_key: String=""
var mode_selector: OptionButton
var merchant_selector: OptionButton
var page_label: Label
var page: int=0
var filtered: Array=[]
var preview: Node3D
var studio: SubViewportContainer
var controls: HFlowContainer
var filter_slot: OptionButton
var icon_atlas: Texture2D
const ICON_PATH="res://data/item-icons.png"
var slot_filter: String="All"
const PAGE_SIZE=100

func configure(catalog: Dictionary,state: Dictionary,enabled: bool,view: Dictionary={}) -> void:
	c=catalog
	s=state
	if ResourceLoader.exists(ICON_PATH): icon_atlas=load(ICON_PATH) as Texture2D
	practice=enabled and not s.is_empty()
	mode=str(view.get("mode","Bank"))
	if mode not in MODES: mode="Bank"
	merchant=str(view.get("merchant","alderwick"))
	slot_filter=str(view.get("slot","All"))
	page=maxi(0,int(view.get("page",0)))
	selected_key=str(view.get("selected",""))
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	UI.illustrated_title(self,UI.icon("gear"),"Inventory & equipment","Bank, worn gear and the artisan exchange")
	var mode_rail:=HFlowContainer.new()
	add_child(mode_rail)
	for m in MODES:
		var mode_button:=Button.new()
		UI.icon_button(mode_button,MODE_ART[m],m,false)
		mode_button.toggle_mode=true
		mode_rail.add_child(mode_button)
		mode_buttons[m]=mode_button
		mode_button.pressed.connect(func(): _choose_mode(m))
	controls=HFlowContainer.new()
	add_child(controls)
	mode_selector=OptionButton.new()
	for m in MODES: mode_selector.add_item(m)
	mode_selector.select(MODES.find(mode))
	mode_selector.hide()
	controls.add_child(mode_selector)
	merchant_selector=OptionButton.new()
	var idx: int=0
	for m in c.get("merchants",[]):
		merchant_selector.add_item(str(m["name"])+(" • locked" if not RULES.region(c,s,m["id"]) else ""))
		merchant_selector.set_item_metadata(idx,m["id"])
		if m["id"]==merchant: merchant_selector.select(idx)
		idx+=1
	controls.add_child(merchant_selector)
	filter_slot=OptionButton.new()
	for a in ["All"]+RULES.WEARABLE+["material","food"]:
		filter_slot.add_item(a.capitalize())
		filter_slot.set_item_metadata(filter_slot.item_count-1,a)
		if a==slot_filter: filter_slot.select(filter_slot.item_count-1)
	controls.add_child(filter_slot)
	search=LineEdit.new()
	search.placeholder_text="Search items / recipes"
	search.custom_minimum_size.x=168
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.text=str(view.get("search",""))
	controls.add_child(search)
	var funds:=Label.new()
	funds.text="%d gp" % int(s.get("coins",0))
	funds.modulate=UI.GOLD
	controls.add_child(funds)
	inventory_status=UI.label(self,"",13,UI.MUTED)
	var split:=HSplitContainer.new()
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_child(split)
	var left:=VBoxContainer.new()
	left.custom_minimum_size.x=260
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(left)
	list=ItemList.new()
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.x=235
	list.fixed_icon_size=Vector2i(48,48)
	list.add_theme_constant_override("h_separation",5)
	list.add_theme_constant_override("v_separation",5)
	list.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(list)
	var paging:=HBoxContainer.new()
	left.add_child(paging)
	var prev:=Button.new()
	prev_button=prev
	prev.text="Previous"
	paging.add_child(prev)
	page_label=Label.new()
	page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	paging.add_child(page_label)
	var next:=Button.new()
	next_button=next
	next.text="Next"
	paging.add_child(next)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(scroll)
	detail=VBoxContainer.new()
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation",8)
	scroll.add_child(detail)
	mode_selector.item_selected.connect(func(i: int): _choose_mode(MODES[i]))
	merchant_selector.item_selected.connect(func(i: int):
		merchant=str(merchant_selector.get_item_metadata(i))
		page=0
		selected_key=""
		rebuild())
	filter_slot.item_selected.connect(func(i: int):
		slot_filter=str(filter_slot.get_item_metadata(i))
		page=0
		selected_key=""
		rebuild())
	search.text_changed.connect(func(_value: String):
		page=0
		selected_key=""
		rebuild())
	prev.pressed.connect(func():
		page=maxi(0,page-1)
		selected_key=""
		rebuild())
	next.pressed.connect(func():
		if (page+1)*PAGE_SIZE<filtered.size():
			page+=1
			selected_key=""
			rebuild())
	list.item_selected.connect(_selected)
	rebuild()

func _choose_mode(next_mode: String) -> void:
	if next_mode not in MODES: return
	if next_mode!=mode:
		mode=next_mode
		page=0
		selected_key=""
		search.set_text("")
	mode_selector.select(MODES.find(mode))
	rebuild()

func view_state() -> Dictionary:
	return {"mode":mode,"merchant":merchant,"search":search.text,"slot":slot_filter,"page":page,"selected":selected_key}

func open_merchant(gate: String) -> void:
	mode="Merchants"
	selected_key=""
	mode_selector.select(MODES.find(mode))
	for i in range(merchant_selector.item_count):
		if merchant_selector.get_item_metadata(i)==gate:
			merchant=gate
			merchant_selector.select(i)
			break
	search.text=""
	slot_filter="All"
	filter_slot.select(0)
	page=0
	rebuild()

func _add_entry(id: String,title: String,data: Dictionary) -> void:
	var query: String=search.text.strip_edges().to_lower()
	if not query.is_empty() and not (title+" "+id).to_lower().contains(query): return
	filtered.append({"id":id,"title":title,"data":data})

func rebuild() -> void:
	filtered=[]
	for m in mode_buttons: mode_buttons[m].set_pressed_no_signal(m==mode)
	inventory_status.text="%s  ·  %d item types in bank  ·  %d equipped slots" % [mode,s.get("inventory",{}).size(),s.get("equip",{}).size()]
	merchant_selector.visible=mode=="Merchants"
	filter_slot.visible=mode in ["Bank","Collection","Merchants"]
	var grid_mode: bool=mode in ["Bank","Collection","Merchants","Workshop"]
	list.max_columns=0 if grid_mode else 1
	list.icon_mode=ItemList.ICON_MODE_TOP if grid_mode else ItemList.ICON_MODE_LEFT
	list.fixed_column_width=88 if grid_mode else 0
	list.same_column_width=grid_mode
	list.max_text_lines=2 if grid_mode else 1
	var inventory: Dictionary=s.get("inventory",{})
	match mode:
		"Bank","Collection","Merchants":
			var names: Array=c.get("items",{}).keys()
			names.sort()
			for n in names:
				var i: Dictionary=c["items"][n]
				if i.get("cosmeticOnly",false) or (slot_filter!="All" and i.get("slot")!=slot_filter): continue
				if mode=="Bank" and float(inventory.get(n,0))<=0: continue
				if mode=="Collection" and i.get("quest") and not s.get("discoveredQuests",{}).get(i["quest"],false) and n not in s.get("collection",[]): continue
				if mode=="Merchants" and (i.get("rewardOnly",false) or int(i.get("level",1))>=99 or ECONOMY.merchant_gate(i)!=merchant): continue
				var mark: String=""
				if mode=="Bank":
					mark="  × "+str(int(inventory[n]))+("  • worn" if s.get("equip",{}).get(i.get("slot"))==n else "")
				elif mode=="Collection":
					mark="  • collected" if n in s.get("collection",[]) else ""
				_add_entry(n,n+mark,i)
		"Equipment":
			_add_entry("studio","Equipment studio",{})
			for slot in RULES.WEARABLE:
				var value: Variant=s.get("equip",{}).get(slot)
				var worn: String=str(value) if value is String else ""
				_add_entry("equipped:"+slot,slot.capitalize()+" · "+("Empty" if worn.is_empty() else worn),{"slot":slot,"n":worn})
		"Toolbelt":
			for skill in c.get("skills",[]):
				var found: bool=false
				for raw in c.get("rawItems",[]):
					if raw.get("s")=="tool" and raw.get("k")==skill:
						found=true
						break
				if found: _add_entry(skill,skill,{"skill":skill})
		"Workshop":
			for kind in ["forge","craft"]:
				var recipes: Array=c.get("forge",[]) if kind=="forge" else c.get("relics",{}).get("recipes",[])
				for id in range(recipes.size()):
					var r: Dictionary=recipes[id]
					_add_entry(kind+":"+str(id),str(r["out"])+(" • Forge" if kind=="forge" else " • Relic"),{"kind":kind,"id":id,"recipe":r})
		"Wardrobe":
			_add_entry("studio","Equipment studio",{})
			for slot in RULES.WEARABLE: _add_entry("slot:"+slot,slot.capitalize()+" · "+str(s.get("equip",{}).get(slot,"Empty")),{"slot":slot})
			for preset in ECONOMY.PRESETS: _add_entry("preset:"+preset,"Loadout · "+preset,{"preset":preset})
			for skill in c.get("skills",[]): _add_entry("outfit:"+skill,"Skill outfit · "+skill,{"skill":skill})
	page=mini(page,maxi(0,ceili(float(filtered.size())/PAGE_SIZE)-1))
	items=filtered.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
	list.clear()
	var chosen: int=0
	for i in range(items.size()):
		var entry: Dictionary=items[i]
		var icon_name: String=str(entry["data"].get("n",entry["data"].get("recipe",{}).get("out","")))
		var texture: Texture2D=_icon(icon_name)
		if texture==null: texture=UI.icon(MODE_ART[mode])
		list.add_item(entry["title"],texture)
		list.set_item_tooltip(i,entry["title"])
		var item_data: Dictionary=c.get("items",{}).get(icon_name,{})
		if not item_data.is_empty():
			var tint: Color=UI.rarity(int(item_data.get("rarity",0)))
			list.set_item_custom_fg_color(i,tint)
			list.set_item_custom_bg_color(i,Color(tint.r*0.15,tint.g*0.15,tint.b*0.15,0.95))
			list.set_item_tooltip(i,entry["title"]+" · "+RARITY[clampi(int(item_data.get("rarity",0)),0,4)])
		if entry["id"]==selected_key: chosen=i
	prev_button.disabled=page<=0
	next_button.disabled=(page+1)*PAGE_SIZE>=filtered.size()
	page_label.text="%d / %d · %d results" % [page+1,maxi(1,ceili(float(filtered.size())/PAGE_SIZE)),filtered.size()]
	if items.is_empty():
		_clear()
		_label("No matching entries.",true)
	else:
		list.select(chosen)
		_selected(chosen)

func _clear() -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	preview=null
	studio=null

func _label(value: String,sub: bool=false) -> void:
	var l:=Label.new()
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if sub: l.modulate=Color("#b7c8b7")
	detail.add_child(l)

func _heading(value: String) -> void:
	var l:=Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",24)
	l.add_theme_color_override("font_color",Color("#e2c283"))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(l)

func _action(label: String,cmd: Dictionary,enabled: bool=true) -> void:
	var b:=Button.new()
	b.text=label
	b.disabled=not practice or not enabled
	detail.add_child(b)
	b.pressed.connect(func():
		if b.disabled or not practice or commands_locked: return
		commands_locked=true
		b.disabled=true
		command_requested.emit(cmd.duplicate(true)))

func _choice(label: String,values: Array,current: String,callback: Callable) -> void:
	_label(label,true)
	var select:=OptionButton.new()
	select.disabled=not practice
	detail.add_child(select)
	for v in values:
		select.add_item("None / reset" if str(v).is_empty() else str(v))
		select.set_item_metadata(select.item_count-1,v)
		if v==current: select.select(select.item_count-1)
	select.item_selected.connect(func(i: int):
		if practice and not commands_locked:
			commands_locked=true
			callback.call(str(select.get_item_metadata(i))))

func _selected(idx: int) -> void:
	if idx<0 or idx>=items.size(): return
	var entry: Dictionary=items[idx]
	selected_key=entry["id"]
	_clear()
	if s.is_empty():
		_label("Sign in and enable account saving, or open a practice session.")
		return
	match mode:
		"Bank","Collection","Merchants": _item(entry["data"])
		"Equipment": _equipped(entry)
		"Toolbelt": _tool(entry["data"]["skill"])
		"Workshop": _recipe(entry["data"])
		"Wardrobe": _wardrobe(entry)

var ec2_icons: Dictionary = {}
var ec2_icons_loaded: bool = false

func _ec2_icon(name: String) -> Texture2D:
	if not ec2_icons_loaded:
		ec2_icons_loaded = true
		var path := "res://data/ec2-icons.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary: ec2_icons = parsed
	var row: Variant = ec2_icons.get(name)
	if not row is Dictionary or not row.get("svg") is String: return null
	var image := Image.new()
	if image.load_svg_from_string(row["svg"], 2.0) != OK: return null
	return ImageTexture.create_from_image(image)

func _icon(name: String) -> Texture2D:
	if icon_cache.has(name): return icon_cache[name]
	if name=="Iron full helm" and ResourceLoader.exists("res://assets/generated/equipment/iron-full-helm-icon.png"):
		icon_cache[name]=load("res://assets/generated/equipment/iron-full-helm-icon.png") as Texture2D
		return icon_cache[name]
	var ec2: Texture2D = _ec2_icon(name)
	if ec2 != null:
		icon_cache[name] = ec2
		return ec2
	var custom: String=preload("res://sublime_catalog.gd").icon_path(name)
	if custom.is_empty(): custom=preload("res://veiled_archive_catalog.gd").icon_path(name)
	if not custom.is_empty() and ResourceLoader.exists(custom):
		icon_cache[name]=load(custom) as Texture2D
		return icon_cache[name]
	var rect: Variant=c.get("itemIcons",{}).get(name)
	if icon_atlas==null or not rect is Array or rect.size()!=4: return null
	var atlas:=AtlasTexture.new()
	atlas.atlas=icon_atlas
	atlas.region=Rect2(float(rect[0]),float(rect[1]),float(rect[2]),float(rect[3]))
	atlas.filter_clip=true
	icon_cache[name]=atlas
	return atlas

func _large_icon(name: String) -> void:
	var texture: Texture2D=_icon(name)
	if texture==null: return
	var image:=TextureRect.new()
	image.texture=texture
	image.custom_minimum_size=Vector2(96,96)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	detail.add_child(image)

func _item(i: Dictionary) -> void:
	var name: String=i["n"]
	var slot: String=i["slot"]
	var count: int=int(s.get("inventory",{}).get(name,0))
	var hero: VBoxContainer=UI.card(detail,UI.rarity(int(i.get("rarity",0))),true)
	UI.section(hero,RARITY[clampi(int(i.get("rarity",0)),0,4)]+" · "+slot.capitalize())
	UI.label(hero,name,24,UI.rarity(int(i.get("rarity",0))))
	var texture: Texture2D=_icon(name)
	if texture!=null:
		var artwork:=TextureRect.new()
		artwork.texture=texture
		artwork.custom_minimum_size=Vector2(88,88)
		artwork.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		artwork.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		artwork.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		hero.add_child(artwork)
	UI.label(hero,"Owned: "+str(count)+(" · Equipped" if s.get("equip",{}).get(slot)==name else ""),14,UI.MUTED)
	if i.get("skill"):
		var requirement: String=str(i["skill"])+" "+str(int(i["level"]))
		_label(requirement+" · your level "+str(RULES.level(float(s.get("xp",{}).get(i["skill"],0)))))
	if i.get("source"): _label(str(i["source"]),true)
	if i.get("rewardOnly",false): _label("Bound reward · not tradeable",true)
	var eligibility: Dictionary=RULES.equip_eligibility(c,s,name)
	if slot in RULES.WEARABLE:
		UI.pill(hero,"Eligible" if eligibility["ok"] else "Requirements unmet",UI.GREEN if eligibility["ok"] else UI.AMBER)
		UI.label(hero,str(eligibility["why"])+(" · %d%% power" % roundi(float(eligibility["scale"])*100) if eligibility.get("earned",false) else ""),14,UI.GREEN if eligibility["ok"] else UI.AMBER)
		_comparison(i,eligibility)
		var cosmetic: String=str(s.get("relicsV65",{}).get("cosmetics",{}).get(slot,""))
		if not cosmetic.is_empty():
			_label("Appearance override: "+cosmetic+" · does not change actual equipment.",true)
			_action("Show actual equipped item",{"kind":"cosmetic","slot":slot,"item":""})
		_label("Skill bonus: +"+str(i.get("b",0))+"% · "+str(i.get("set","")),true)
		for fx in i.get("effects",{}):
			_label(str(c.get("relics",{}).get("labels",{}).get(fx,fx))+": "+str(i["effects"][fx]),true)
	if mode=="Merchants":
		var price: int=ECONOMY.price(c,s,name)
		_action("Buy · %d gp" % price,{"kind":"buy","merchant":merchant,"item":name},ECONOMY.buyable(c,s,name,merchant))
		return
	if slot in RULES.WEARABLE:
		if s.get("equip",{}).get(slot)==name: _action("Unequip",{"kind":"unequip","item":name})
		else: _action("Equip" if slot!="tool" else "Carry visibly",{"kind":"equip","item":name},eligibility["ok"])
		var v: Dictionary=s.get("relicsV65",{}).get("instances",{}).get(name,{})
		if i.get("relic65",false):
			var objectives: int=int(v.get("objectives",0))
			var rank: int=5 if objectives>=100 and int(v.get("bosses",0))+int(v.get("discoveries",0))>=3 else 4 if objectives>=50 else 3 if objectives>=25 else 2 if objectives>=10 else 1
			_label("Attunement rank %d · %d objectives · %d bosses · %d discoveries" % [rank,objectives,int(v.get("bosses",0)),int(v.get("discoveries",0))])
		var runes: Dictionary=c.get("relics",{}).get("runes",{})
		var sockets: Array=v.get("sockets",[])
		for index in range(int(i.get("sockets",0))):
			var installed: Variant=sockets[index] if index<sockets.size() else null
			_label("Socket "+str(index+1)+": "+str(installed if installed else "Empty"))
			if installed:
				_action("Remove rune · 15 gp",{"kind":"unsocket","item":name,"index":index},eligibility["ok"] and s["coins"]>=15)
			else:
				for rune in runes:
					if int(s["inventory"].get(rune,0))>0 and GEAR._socket_ok(slot,runes[rune]):
						_action("Insert "+rune+" · %d gp" % (20+int(runes[rune]["tier"])*10),{"kind":"socket","item":name,"index":index,"rune":rune},eligibility["ok"] and s["coins"]>=20+int(runes[rune]["tier"])*10)
		_action("Salvage spare copy",{"kind":"salvage","item":name},count>maxi(1,int(s.get("boundRewards",{}).get(name,0))) and not i.get("rewardOnly",false))
	_action("Sell one · %d gp" % floori(float(i.get("v",0))*0.45),{"kind":"sell","item":name},ECONOMY.sellable(c,s,name))
	if slot in RULES.WEARABLE:
		var try_on: Dictionary=ECONOMY.visual(c,s,false)
		try_on[slot]=name
		_studio(try_on)

func _equipped(entry: Dictionary) -> void:
	if entry["id"]=="studio":
		UI.heading(detail,"Equipment studio","Worn gear and native character fitting")
		var fitting:=HBoxContainer.new()
		fitting.add_theme_constant_override("separation",4)
		detail.add_child(fitting)
		var left_slots:=VBoxContainer.new()
		var centre:=VBoxContainer.new()
		centre.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var right_slots:=VBoxContainer.new()
		fitting.add_child(left_slots)
		fitting.add_child(centre)
		fitting.add_child(right_slots)
		UI.artwork(centre,UI.icon("gear"),64)
		_studio(ECONOMY.visual(c,s),centre)
		for slot in RULES.WEARABLE:
			var value: Variant=s.get("equip",{}).get(slot)
			var worn: String=str(value) if value is String else ""
			var button:=Button.new()
			button.text=slot.capitalize()
			button.icon=_icon(worn) if not worn.is_empty() else UI.icon("gear")
			button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			button.expand_icon=true
			button.add_theme_constant_override("icon_max_width",36)
			button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			button.clip_text=true
			button.custom_minimum_size=Vector2(64,46)
			button.tooltip_text=slot.capitalize()+" · "+("Empty" if worn.is_empty() else worn)
			button.set_meta("equipment_slot",slot)
			var tint: Color=UI.rarity(int(c.get("items",{}).get(worn,{}).get("rarity",0))) if not worn.is_empty() else UI.MUTED
			button.add_theme_stylebox_override("normal",UI.surface(UI.INK,tint,3.0))
			var side: VBoxContainer=left_slots if slot in ["head","neck","weapon","hands","ring","tool"] else right_slots
			side.add_child(button)
			button.pressed.connect(func():
				for index in range(items.size()):
					if items[index]["id"]=="equipped:"+slot:
						list.select(index)
						_selected(index)
						return
				search.text=""
				selected_key="equipped:"+slot
				rebuild())
		return
	var slot: String=entry["data"]["slot"]
	var name: String=entry["data"]["n"]
	if c.get("items",{}).has(name): _item(c["items"][name])
	else:
		UI.heading(detail,slot.capitalize(),"No item currently equipped.")
		var browse:=Button.new()
		browse.text="Browse owned "+slot+" items"
		detail.add_child(browse)
		browse.pressed.connect(func():
			slot_filter=slot
			for i in range(filter_slot.item_count):
				if filter_slot.get_item_metadata(i)==slot: filter_slot.select(i)
			_choose_mode("Bank"))

# Exact combat-rule comparison; never equip or mutate the live snapshot.
func _comparison(item: Dictionary,eligibility: Dictionary) -> void:
	var slot: String=str(item.get("slot",""))
	if not slot in RULES.WEARABLE: return
	var name: String=str(item.get("n",""))
	var current: String=str(s.get("equip",{}).get(slot,""))
	var box: VBoxContainer=UI.card(detail,UI.GOLD)
	UI.section(box,"Equipment comparison")
	UI.label(box,"Currently worn: "+("Empty" if current.is_empty() else current),14,UI.MUTED)
	if current==name:
		UI.pill(box,"Already equipped",UI.GREEN)
		return
	if not eligibility.get("ok",false):
		UI.label(box,"Stat preview unavailable until requirements are met.",13,UI.MUTED)
		return
	var candidate: Dictionary=s.duplicate(true)
	if not candidate.get("equip") is Dictionary: candidate["equip"]={}
	candidate["equip"][slot]=name
	var before: Dictionary=COMBAT.stats(c,s)
	var after: Dictionary=COMBAT.stats(c,candidate)
	for pair in [["damage","Base damage"],["accuracy","Accuracy"],["def","Defence"],["max","Combat health"]]:
		var delta: float=float(after[pair[0]])-float(before[pair[0]])
		UI.stat_line(box,pair[1],"%+.1f" % delta,UI.GREEN if delta>0.001 else UI.AMBER if delta< -0.001 else UI.MUTED)
	var skill: String=str(item.get("skill",""))
	if not skill.is_empty():
		var delta: float=minf(10.0,GEAR.bonus(c,candidate,skill))-minf(10.0,GEAR.bonus(c,s,skill))
		UI.stat_line(box,skill+" XP bonus","%+.2f%%" % delta,UI.GREEN if delta>0.001 else UI.AMBER if delta< -0.001 else UI.MUTED)

func _tool(skill: String) -> void:
	_heading(skill+" toolbelt")
	var best: Dictionary=GEAR.best_tool(c,s,skill)
	_label("Automatically selected: "+str(best.get("n","No eligible owned tool")))
	_label("Total skill gear bonus: +%.2f%% (reward capped at 10%%)" % GEAR.bonus(c,s,skill),true)
	var resources: Array=ECONOMY.materials(c,s,skill)
	if not resources.is_empty():
		var rate: float=maxf(20,30-float(best.get("b",0))*2)
		_label("%.1f credited minutes until the next material" % maxf(0,rate-float(s.get("materialMinutes",{}).get(skill,0))))
		_choice("Gathering preference",resources,str(s.get("materialChoice",{}).get(skill,resources[-1])),func(n: String): command_requested.emit({"kind":"material","skill":skill,"item":n}))

func _recipe(data: Dictionary) -> void:
	var r: Dictionary=data["recipe"]
	_heading(str(r["out"]))
	_large_icon(str(r["out"]))
	_label(str(r["k"])+" "+str(int(r["l"]))+" · "+str(r.get("gate","Regional forge")),true)
	var cost: int=ECONOMY.craft_cost(c,s,r) if data["kind"]=="craft" else int(r["gp"])
	_label("Price: %d gp" % cost)
	var ready: bool=s["coins"]>=cost
	for n in r["materials"]:
		var owned: int=int(s.get("inventory",{}).get(n,0))
		var needed: int=int(r["materials"][n])
		var material: VBoxContainer=UI.card(detail,UI.GREEN if owned>=needed else UI.AMBER)
		var row:=HBoxContainer.new()
		material.add_child(row)
		UI.artwork(row,_icon(str(n)),28)
		var info:=VBoxContainer.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(info)
		UI.stat_line(info,str(n),"%d / %d" % [owned,needed],UI.GREEN if owned>=needed else UI.AMBER)
		UI.meter(info,owned,needed,UI.GREEN if owned>=needed else UI.AMBER)
		ready=ready and owned>=needed
	if r.get("requires"): _label("Upgrade from "+str(r["requires"])+(" or "+str(r["alternative"]) if r.get("alternative") else ""),true)
	var reason: String=ECONOMY.craft_reason(c,s,r) if data["kind"]=="craft" else ""
	if data["kind"]=="forge":
		var out: Dictionary=c["items"].get(r["out"],{})
		ready=ready and not out.get("rewardOnly",false) and RULES.level(float(s["xp"].get(r["k"],0)))>=int(r["l"]) and RULES.region(c,s,out.get("gate","alderwick"))
	_label("Ready" if ready and reason.is_empty() else reason if not reason.is_empty() else "Requirements not met",true)
	_action("Craft · %d gp" % cost,{"kind":data["kind"],"id":data["id"]},ready and reason.is_empty())

func _wardrobe(entry: Dictionary) -> void:
	var data: Dictionary=entry["data"]
	var q: Dictionary=s.get("relicsV65",{})
	_heading(entry["title"])
	if entry["id"]=="studio":
		_label("Actual equipped items and cosmetic overrides. Rotation uses the native fitted rig.",true)
		_studio(ECONOMY.visual(c,s))
	elif data.has("preset"):
		var preset: String=data["preset"]
		var saved: Variant=q.get("loadouts",{}).get(preset)
		if saved is Dictionary:
			for slot in saved: _label(str(slot)+": "+str(saved[slot]),true)
		else: _label("No saved loadout",true)
		_action("Save current equipment",{"kind":"store_preset","name":preset})
		_action("Apply loadout",{"kind":"apply_preset","name":preset},saved is Dictionary)
	elif data.has("skill"):
		var skill: String=data["skill"]
		_label("The better valid outfit is chosen automatically for this skill.",true)
		var saved: Dictionary=q.get("outfits",{}).get(skill,{})
		for slot in saved: _label(str(slot)+": "+str(saved[slot]),true)
		_action("Save current outfit",{"kind":"outfit","skill":skill})
		_action("Clear outfit",{"kind":"outfit","skill":skill,"clear":true})
	elif data.has("slot"):
		var slot: String=data["slot"]
		var options: Array=[""]
		if slot=="head": options.append("hide")
		var worn: Dictionary=c["items"].get(s["equip"].get(slot,""),{})
		for name in s.get("collection",[]):
			var i: Dictionary=c["items"].get(name,{})
			if i.get("slot")==slot and not i.get("cosmeticOnly",false) and (slot!="weapon" or (not worn.is_empty() and worn.get("design")==i.get("design"))):
				options.append(name)
		_choice("Appearance override",options,str(q.get("cosmetics",{}).get(slot,"")),func(n: String): command_requested.emit({"kind":"cosmetic","slot":slot,"item":n}))
		var dyes: Array=[""]+c.get("relics",{}).get("dyes",{}).keys()
		_choice("Dye · 30 gp and one Artisan Mark",dyes,str(q.get("dyes",{}).get(slot,"")),func(n: String): command_requested.emit({"kind":"dye","slot":slot,"item":n}))
		_studio(ECONOMY.visual(c,s))

func _studio(equipment: Dictionary,parent: Control=null) -> void:
	var host: Control=detail if parent==null else parent
	var open:=Button.new()
	open.text="Open rotatable 3D fitting preview"
	open.clip_text=true
	open.tooltip_text=open.text
	UI.primary(open)
	host.add_child(open)
	open.pressed.connect(func():
		if is_instance_valid(studio): return
		open.disabled=true
		studio=SubViewportContainer.new()
		studio.custom_minimum_size=Vector2(180,280)
		studio.stretch=true
		host.add_child(studio)
		host.move_child(studio,open.get_index()+1)
		var viewport:=SubViewport.new()
		viewport.size=Vector2i(420,420)
		viewport.own_world_3d=true
		viewport.transparent_bg=false
		viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
		viewport.msaa_3d=Viewport.MSAA_2X
		studio.add_child(viewport)
		var env:=WorldEnvironment.new()
		env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR
		env.environment.background_color=Color("#182a25")
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color=Color("#dce4da")
		env.environment.ambient_light_energy=0.48
		env.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		viewport.add_child(env)
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-35,-30,0)
		light.light_color=Color("#fff0d4")
		light.light_energy=1.65
		light.shadow_enabled=true
		viewport.add_child(light)
		var rim:=DirectionalLight3D.new()
		rim.rotation_degrees=Vector3(-28,150,0)
		rim.light_color=Color("#a1cce3")
		rim.light_energy=0.85
		viewport.add_child(rim)
		var fill:=DirectionalLight3D.new()
		fill.rotation_degrees=Vector3(-14,65,0)
		fill.light_color=Color("#f6d7b6")
		fill.light_energy=0.22
		viewport.add_child(fill)
		var floor:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(12,12)
		floor.mesh=plane
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color("#263b34")
		material.roughness=0.88
		floor.material_override=material
		viewport.add_child(floor)
		floor.position.y=-0.018
		var camera:=Camera3D.new()
		viewport.add_child(camera)
		camera.position=Vector3(0,1.1,3.8)
		camera.look_at(Vector3(0,0.93,0))
		camera.fov=34
		camera.current=true
		preview=AVATAR.new()
		preview.set("prefer_tripo_player",true)
		viewport.add_child(preview)
		if not bool(preview.call("build",equipment)):
			studio.hide()
			studio.queue_free()
			studio=null
			preview=null
			open.disabled=false
			open.text="Fitting unavailable · Retry"
			return
		var orbit_label:=Label.new()
		orbit_label.text="Rotate character  ·  inspect equipment from all sides"
		orbit_label.modulate=Color("#c4ccb9")
		orbit_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		host.add_child(orbit_label)
		host.move_child(orbit_label,studio.get_index()+1)
		var rotate:=HSlider.new()
		rotate.min_value=-180
		rotate.max_value=180
		rotate.step=1
		host.add_child(rotate)
		host.move_child(rotate,orbit_label.get_index()+1)
		rotate.value_changed.connect(func(angle: float):
			if is_instance_valid(preview): preview.rotation_degrees.y=angle))

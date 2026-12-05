extends Control
signal closed
signal waypoint_set(point)
signal bookmarks_changed(records: Array)
const NAV=preload("res://navigation_preferences.gd")
const AE11=preload("res://ae11_atlas.gd")
var annex_atlas: RefCounted
var expanded_map: bool=false
var player_layer: String="legacy"
var discovered_only: bool=false
var district_choices: Array=[]
var bookmarks: Array=[]
var bookmark_name: LineEdit
var bookmark_picker: OptionButton
var bookmark_add: Button
var bookmark_remove: Button
var bookmark_toggle: Button
const ART=preload("res://atlas_cartography.gd")
const LEDGER=preload("res://combat_progress.gd")
const QUEST=preload("res://quest_rules.gd")
var player_pos: Vector2=Vector2.ZERO
var landmarks: Dictionary={}
var npcs: Array[Dictionary]=[]
var selected: Variant=null
var chart: Control
var message: Label
var hover_label: Label
var search_box: LineEdit
var world: Node3D
var data: Dictionary={}
var snapshot: Dictionary={}
var inspected: Dictionary={}
var atlas: Texture2D
var edge: float=98.0
var zoom: float=1.0
var center: Vector2=Vector2.ZERO
var drag: bool=false
var drag_start: Vector2
var moved: bool=false
var category: String="Landmarks"
const MAX_DRAW_MARKERS: int=180
const MAX_DRAW_LABELS: int=80
var region_select: OptionButton
var filter: OptionButton
var route_points:=PackedVector2Array()
var route_supplied: bool=false
var interior_plan: Dictionary={}
var markers: Array=[]
var visible_markers: Array=[]
var displayed_markers: Array=[]
var label_hits: Array=[]
var overview_rect:=Rect2()
var clear_button: Button
var region_bounds: Dictionary={}
var hovered: Dictionary={}
var query: String=""
var route_name: String=""
var legend: HFlowContainer
var title_label: Label
var search_matches: Label
var last_hover_screen:=Vector2.INF
var zoom_text: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var bg:=ColorRect.new()
	bg.color=Color("#101b19")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin:=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,16)
	add_child(margin)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	margin.add_child(stack)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",10)
	stack.add_child(header)
	title_label=Label.new()
	title_label.text="Eldervale  ·  World atlas"
	title_label.add_theme_color_override("font_color",Color("#e8cb92"))
	title_label.add_theme_font_size_override("font_size",25)
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	zoom_text=Label.new()
	header.add_child(zoom_text)
	var close:=Button.new()
	close.text="Close [Esc]"
	close.pressed.connect(_close)
	header.add_child(close)
	var toolbar:=HFlowContainer.new()
	toolbar.add_theme_constant_override("h_separation",8)
	toolbar.add_theme_constant_override("v_separation",4)
	stack.add_child(toolbar)
	region_select=OptionButton.new()
	region_select.add_item("Entire world")
	toolbar.add_child(region_select)
	region_select.item_selected.connect(_region_selected)
	filter=OptionButton.new()
	for kind in ["Landmarks","Buildings","Quest keepers","Quest sites","Curiosities","Discoveries","Regional gates","Encounters","Bookmarks","All markers"]: filter.add_item(kind)
	toolbar.add_child(filter)
	filter.item_selected.connect(func(i: int):
		category=filter.get_item_text(i)
		_refresh_visible())
	search_box=LineEdit.new()
	search_box.placeholder_text="Find a visible place or quest…"
	search_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search_box.custom_minimum_size.x=150
	search_box.clear_button_enabled=true
	search_box.text_changed.connect(_search_changed)
	search_box.text_submitted.connect(_focus_search)
	toolbar.add_child(search_box)
	for text in ["−","+","Center","Clear"]:
		var button:=Button.new()
		button.text=text
		toolbar.add_child(button)
		match text:
			"−": button.pressed.connect(func(): _zoom_at(0.8,chart.size*0.5))
			"+": button.pressed.connect(func(): _zoom_at(1.25,chart.size*0.5))
			"Center": button.pressed.connect(func(): center=player_pos; zoom=3.0; _redraw())
			"Clear":
				clear_button=button
				button.pressed.connect(_clear_waypoint)
	var discovered_filter:=CheckButton.new()
	discovered_filter.text="Known only"
	toolbar.add_child(discovered_filter)
	discovered_filter.toggled.connect(func(value: bool): discovered_only=value; _refresh_visible())
	search_matches=Label.new()
	search_matches.modulate=Color("#adc7b7")
	stack.add_child(search_matches)
	var bookmark_bar:=HFlowContainer.new()
	stack.add_child(bookmark_bar)
	bookmark_bar.hide()
	bookmark_toggle=Button.new()
	bookmark_toggle.text="Bookmarks"
	bookmark_toggle.toggle_mode=true
	toolbar.add_child(bookmark_toggle)
	bookmark_toggle.toggled.connect(func(enabled: bool): bookmark_bar.visible=enabled)
	bookmark_picker=OptionButton.new()
	bookmark_picker.custom_minimum_size.x=150
	bookmark_picker.fit_to_longest_item=false
	bookmark_bar.add_child(bookmark_picker)
	bookmark_picker.item_selected.connect(func(index: int):
		if index>0 and index<=bookmarks.size():
			var b: Dictionary=bookmarks[index-1]
			_choose(b["point"],b["name"])
			center=b["point"]
			zoom=3.0
			_redraw()
		bookmark_remove.disabled=index<=0)
	bookmark_name=LineEdit.new()
	bookmark_name.placeholder_text="Name selected waypoint"
	bookmark_name.max_length=48
	bookmark_name.custom_minimum_size.x=170
	bookmark_bar.add_child(bookmark_name)
	bookmark_add=Button.new()
	bookmark_add.text="Save bookmark"
	bookmark_bar.add_child(bookmark_add)
	bookmark_add.pressed.connect(_save_bookmark)
	bookmark_remove=Button.new()
	bookmark_remove.text="Remove"
	bookmark_bar.add_child(bookmark_remove)
	bookmark_remove.pressed.connect(_remove_bookmark)
	_refresh_bookmarks()
	var map_frame:=PanelContainer.new()
	map_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	map_frame.custom_minimum_size.y=140
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#182b34")
	style.border_color=Color("#b09a66")
	style.set_border_width_all(1)
	style.content_margin_left=3
	style.content_margin_right=3
	style.content_margin_top=3
	style.content_margin_bottom=3
	map_frame.add_theme_stylebox_override("panel",style)
	stack.add_child(map_frame)
	chart=Control.new()
	chart.clip_contents=true
	chart.size_flags_vertical=Control.SIZE_EXPAND_FILL
	chart.mouse_filter=Control.MOUSE_FILTER_STOP
	chart.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	map_frame.add_child(chart)
	chart.draw.connect(_draw_map)
	chart.gui_input.connect(_chart_input)
	chart.resized.connect(_redraw)
	chart.mouse_exited.connect(func(): drag=false; hovered={}; last_hover_screen=Vector2.INF; _redraw())
	legend=HFlowContainer.new()
	legend.add_theme_constant_override("h_separation",12)
	legend.add_theme_constant_override("v_separation",3)
	stack.add_child(legend)
	for kind in ART.COLORS:
		var tag:=Label.new()
		var symbol: String={"Buildings":"■","Quest sites":"◆","Curiosities":"◆","Discoveries":"◇","Regional gates":"○","Encounters":"▲"}.get(kind,"●")
		tag.text=symbol+" "+str(kind)
		tag.add_theme_font_size_override("font_size",13)
		tag.modulate=ART.COLORS[kind]
		legend.add_child(tag)
	var foot:=HBoxContainer.new()
	stack.add_child(foot)
	message=Label.new()
	message.text="Scroll to zoom · drag to pan · click for waypoint"
	message.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	message.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(message)
	hover_label=Label.new()
	hover_label.modulate=Color("#e8cb92")
	hover_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	hover_label.custom_minimum_size.x=290
	hover_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(hover_label)

func configure(p: Vector2,sites: Dictionary,people: Array[Dictionary],waypoint: Variant,source: Node3D=null,save: Dictionary={},local_seen: Dictionary={},saved: Array=[],cached_route: Variant=null,cached_title: String="",layer: String="legacy") -> void:
	player_pos=p
	player_layer=layer
	landmarks=sites.duplicate()
	npcs=people.duplicate()
	selected=waypoint
	world=source
	snapshot=save
	inspected=local_seen
	if is_instance_valid(world):
		var world_data: Variant=world.get("data")
		data=world_data if world_data is Dictionary else {}
		edge=float(world.get("edge"))
		# Imported resource path works inside the Windows PCK, unlike Image.load_from_file.
		if ResourceLoader.exists("res://assets/world/atlas.png"):
			atlas=load("res://assets/world/atlas.png") as Texture2D
		for r in data.get("regions",[]):
			var id: String=str(r["id"])
			region_select.add_item(str(r["name"])+("" if world.call("unlocked",id) else " (locked)"))
		if AE11.available(world):
			annex_atlas=world.get("annex_atlas")
			if annex_atlas.get("tile_bounds").is_empty(): annex_atlas.call("configure",world)
			expanded_map=not annex_atlas.get("tile_bounds").is_empty()
			if expanded_map:
				edge=AE11.WORLD_EDGE
				for district in world.get("district_plan").get("districts").values():
					district_choices.append(district)
					region_select.add_item(str(district.name))
				title_label.text="Eldervale  ·  Greater Alderwick atlas"
	else: edge=38.0
	bookmarks=_validated_bookmarks(saved)
	_refresh_bookmarks()
	_build_markers()
	center=player_pos.clamp(Vector2.ONE*-edge,Vector2.ONE*edge)
	zoom=2.5 if is_instance_valid(world) else 1.0
	if selected is Vector2 and is_instance_valid(world):
		route_name=cached_title
		if cached_route is PackedVector2Array:
			set_world_route(cached_route)
		else:
			message.text="Restoring waypoint…"
			call_deferred("_calculate_route")
	_refresh_visible()

func _refresh_bookmarks() -> void:
	bookmark_picker.clear()
	bookmark_picker.add_item("Saved places")
	for b in bookmarks: bookmark_picker.add_item(str(b["name"]))
	bookmark_picker.select(0)
	bookmark_remove.disabled=true
	bookmark_add.disabled=not (selected is Vector2) or bookmarks.size()>=_bookmark_limit()

func _save_bookmark() -> void:
	if not selected is Vector2 or not interior_plan.is_empty() or bookmarks.size()>=NAV.LIMIT: return
	var name: String=bookmark_name.text.strip_edges()
	if name.is_empty(): name=route_name if not route_name.is_empty() else "Waypoint %d" % (bookmarks.size()+1)
	var next: Array=_validated_bookmarks(bookmarks+[{"point":selected,"name":name}])
	if next.size()==bookmarks.size():
		message.text="A bookmark already exists near this waypoint."
		return
	bookmarks=next
	bookmarks_changed.emit(bookmarks.duplicate(true))
	bookmark_name.clear()
	_refresh_bookmarks()
	_build_markers()
	_refresh_visible()
	message.text="Bookmark added · local navigation only"

func _remove_bookmark() -> void:
	var index: int=bookmark_picker.selected-1
	if index<0 or index>=bookmarks.size(): return
	bookmarks.remove_at(index)
	bookmarks_changed.emit(bookmarks.duplicate(true))
	_refresh_bookmarks()
	_build_markers()
	_refresh_visible()
	message.text="Bookmark removed."

func _size() -> float:
	return maxf(64.0,minf(chart.size.x,chart.size.y)-12.0)*zoom

func _map(p: Vector2) -> Vector2:
	return ART.project(p,center,chart.size,_size(),edge)

func _world(p: Vector2) -> Vector2:
	return ART.unproject(p,center,chart.size,_size(),edge)

func _redraw() -> void:
	if chart!=null: chart.queue_redraw()
	if zoom_text!=null: zoom_text.text="%d%%" % roundi(zoom*100.0)
	if hover_label!=null:
		if not hovered.is_empty(): hover_label.text=str(hovered["name"])+(" · locked" if hovered.get("locked",false) else " · "+str(hovered["kind"]))
		elif last_hover_screen.is_finite() and is_instance_valid(world) and interior_plan.is_empty():
			var p: Vector2=_world(last_hover_screen)
			hover_label.text=_area_name(p)
		else: hover_label.text=""

func _region_selected(i: int) -> void:
	if not is_instance_valid(world) and i!=0: return
	if i==0:
		center=AE11.WORLD_CENTER if expanded_map else Vector2.ZERO
		zoom=1.25 if expanded_map else 1.0
	elif i-1<data.get("regions",[]).size():
		var id: String=str(data["regions"][i-1]["id"])
		if not region_bounds.has(id):
			var low:=Vector2(INF,INF)
			var high:=Vector2(-INF,-INF)
			for z in range(-int(world.get("edge")),int(world.get("edge"))+1,2):
				for x in range(-int(world.get("edge")),int(world.get("edge"))+1,2):
					var p:=Vector2(x,z)
					if world.call("gate",p)==id:
						low=low.min(p)
						high=high.max(p)
			if low.x<INF: region_bounds[id]=Rect2(low,high-low)
		if region_bounds.has(id):
			var b: Rect2=region_bounds[id]
			center=b.get_center()
			zoom=clampf(edge*2.0/maxf(15.0,maxf(b.size.x,b.size.y)+10.0),1.0,12.0)
	elif expanded_map:
		var index: int=i-1-data.get("regions",[]).size()
		if index>=0 and index<district_choices.size():
			var rect: Rect2=district_choices[index].rect
			center=rect.get_center()
			zoom=clampf(edge*2.0/maxf(15.0,maxf(rect.size.x,rect.size.y)+10.0),1.0,15.0)
	hovered={}
	_redraw()

func _add_marker(p: Vector2,name: String,kind: String,locked: bool=false,tracked: bool=false,unknown: bool=false,goal: Variant=null) -> void:
	if not p.is_finite() or name.is_empty(): return
	var target: Vector2=goal if goal is Vector2 else p
	markers.append({"point":p,"goal":target,"name":name,"kind":kind,"locked":locked,"tracked":tracked,"unknown":unknown,"priority":120 if tracked else ART.LABEL_PRIORITY.get(kind,0),"color":Color("#f3d37e") if tracked else Color("#a6aaa2") if locked else ART.COLORS.get(kind,Color.WHITE)})

func _locked(p: Vector2) -> bool:
	if expanded_map and AE11.WEST.has_point(p): return false
	return is_instance_valid(world) and not bool(world.call("unlocked",world.call("gate",p)))

func _build_markers() -> void:
	markers.clear()
	var save: Dictionary=snapshot.get("state",{})
	for name in landmarks:
		if data.get("rooms",[]).any(func(r: Variant): return r is Dictionary and r.get("native_archive",false) and r.get("name")==name): continue
		var p: Vector2=landmarks[name]
		_add_marker(p,str(name),"Landmarks",_locked(p))
	for r in data.get("rooms",[]):
		var p:=Vector2(r["x"],r["z"])
		var door:=Vector2(p.x,p.y+float(r["door"])*(float(r["d"])*0.5+0.6))
		_add_marker(p,str(r["name"]),"Buildings",_locked(door),false,false,door)
	for npc in npcs:
		var p: Vector2=npc["point"]
		_add_marker(p,str(npc["name"]),"Quest keepers",_locked(p))
	for c in data.get("curiosities",[]):
		if not bool(c.get("placed",false)): continue
		var known: bool=save.get("milestones",{}).has("town:"+str(c["id"])) or inspected.has(c["id"])
		var p:=Vector2(c["x"],c["z"])
		_add_marker(p,str(c["name"]) if known else "Unexplored curiosity","Curiosities",_locked(p),false,not known)
	if is_instance_valid(world):
		var exploration=preload("res://exploration_rules.gd")
		for site in world.get("exploration_sites"):
			if exploration.discovered(save,site["id"]) and not _locked(site["point"]):
				_add_marker(site["point"],site["name"],"Discoveries")
		var catalog: Dictionary=world.get("gameplay_catalog")
		var tracked: String=QUEST.target(catalog,save) if not save.is_empty() else ""
		var archive=preload("res://lantern_archive_site.gd")
		var media_name: String=preload("res://media_collectibles.gd").NAME
		if world.get("archive_installed") and QUEST.known(save,media_name):
			_add_marker(archive.DOOR,media_name,"Quest sites",false,tracked==media_name,false,archive.DOOR)
		if world.get("wayfarer_installed"):
			var gc=preload("res://game_catalog.gd")
			var lodge=preload("res://wayfarer_site.gd")
			for id in gc.ROUTES:
				var game_name: String=gc.route(id)["quest"]
				if QUEST.known(save,game_name): _add_marker(lodge.DOOR,game_name,"Quest sites",false,tracked==game_name,false,lodge.DOOR)
		for q in data.get("questSites",[]):
			if not bool(q.get("placed",false)) or not QUEST.known(save,str(q["q"])): continue
			var p:=Vector2(q["x"],q["z"])
			_add_marker(p,str(q["q"]),"Quest sites",_locked(p),str(q["q"])==tracked)
		var now: int=int(Time.get_unix_time_from_system()*1000)
		for site in LEDGER.sites(catalog):
			if not LEDGER.site_visible(catalog,save,site,now): continue
			var p:=Vector2(site["x"],site["z"])
			_add_marker(p,str(site["name"]),"Encounters",_locked(p))
		for g in data.get("accessGates",[]):
			var id: String=str(g[0])
			_add_marker(Vector2(g[1],g[2]),str(world.call("region_name",id)),"Regional gates",not bool(world.call("unlocked",id)))
	if expanded_map: _annex_markers()
	for b in bookmarks:
		_add_marker(b["point"],b["name"],"Bookmarks",_locked(b["point"]))
	markers=ART.sorted_markers(markers)

func _refresh_visible() -> void:
	hovered={}
	visible_markers.clear()
	displayed_markers.clear()
	label_hits.clear()
	for m in markers:
		if discovered_only and m.get("unknown",false): continue
		if not ART.match_marker(m,query): continue
		if not query.is_empty() or category=="All markers" or category==m["kind"] or m["tracked"]: visible_markers.append(m)
	search_matches.text=("%d matches · Enter to focus the nearest" % visible_markers.size()) if not query.is_empty() else "%d markers · %s · click a marker or terrain to navigate" % [visible_markers.size(),category]
	_redraw()

func _search_changed(value: String) -> void:
	query=value.strip_edges()
	_refresh_visible()

func _focus_search(_value: String) -> void:
	if query.is_empty() or visible_markers.is_empty(): return
	var best: Dictionary=visible_markers[0]
	var best_score: float=INF
	for m in visible_markers:
		var score: float=player_pos.distance_to(m["point"])+(10000.0 if m["locked"] else 0.0)+(1000.0 if str(m["name"]).to_lower()!=query.to_lower() else 0.0)
		if score<best_score:
			best=m
			best_score=score
	center=best["point"]
	zoom=maxf(zoom,5.0)
	hovered=best
	search_box.release_focus()
	_redraw()

func _clear_waypoint() -> void:
	selected=null
	route_name=""
	bookmark_add.disabled=true
	route_points.clear()
	waypoint_set.emit(null)
	message.text="Waypoint cleared · click the atlas to navigate"
	_redraw()

func _draw_symbol(pt: Vector2,kind: String,tint: Color,r: float=4.5) -> void:
	chart.draw_circle(pt,r+1.6,Color("#16211d"),true,-1.0,true)
	match kind:
		"Buildings":
			chart.draw_rect(Rect2(pt-Vector2.ONE*r*0.66,Vector2.ONE*r*1.32),tint)
		"Quest sites","Curiosities":
			chart.draw_colored_polygon(PackedVector2Array([pt+Vector2(0,-r),pt+Vector2(r,0),pt+Vector2(0,r),pt+Vector2(-r,0)]),tint)
		"Discoveries":
			var diamond:=PackedVector2Array([pt+Vector2(0,-r),pt+Vector2(r,0),pt+Vector2(0,r),pt+Vector2(-r,0),pt+Vector2(0,-r)])
			chart.draw_polyline(diamond,tint,1.8,true)
		"Regional gates":
			chart.draw_arc(pt,r-0.8,0,TAU,20,tint,2.0,true)
		"Encounters":
			chart.draw_colored_polygon(PackedVector2Array([pt+Vector2(0,-r),pt+Vector2(r,r*0.7),pt+Vector2(-r,r*0.7)]),tint)
		_: chart.draw_circle(pt,r-1.0,tint,true,-1.0,true)

func _text_at(pt: Vector2,name: String,font_size: int=13,tint: Color=Color("#f6ecd2")) -> void:
	var font: Font=get_theme_default_font()
	chart.draw_string_outline(font,pt,name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color("#18251f"))
	chart.draw_string(font,pt,name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

func _draw_map() -> void:
	if not is_instance_valid(chart) or chart.size.x<8.0 or chart.size.y<8.0: return
	if not interior_plan.is_empty():
		_draw_interior()
		return
	var legacy_bounds: Rect2=AE11.LEGACY if expanded_map else Rect2(Vector2.ONE*-edge,Vector2.ONE*edge*2.0)
	var b:=Rect2(_map(legacy_bounds.position),legacy_bounds.size*_size()/(edge*2.0))
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("#14221d"))
	if atlas!=null:
		chart.draw_texture_rect(atlas,b,false)
	else:
		chart.draw_rect(b,Color("#324b36"))
	chart.draw_rect(b,Color("#ad985f"),false,2)
	if expanded_map: _draw_annex()
	# Exact source building footprints remain crisp at all zoom levels.
	if zoom>=3.0:
		var unit: float=_size()/(edge*2.0)
		for room in data.get("rooms",[]):
			var dimensions:=Vector2(room["w"],room["d"])
			var p:=Vector2(room["x"],room["z"])
			var rect:=Rect2(_map(p-dimensions*0.5),dimensions*unit)
			if not Rect2(Vector2.ZERO,chart.size).intersects(rect): continue
			chart.draw_rect(rect,(Color("#a56d76") if room.get("native_archive",false) else Color("#b7a181")) if not _locked(p) else Color("#827e73"))
			chart.draw_rect(rect,Color("#4b4437"),false,1.3)
			var door:=Vector2(p.x,p.y+float(room["door"])*dimensions.y*0.5)
			chart.draw_line(_map(door-Vector2(0.35,0)),_map(door+Vector2(0.35,0)),Color("#f7d8a2"),2.0,true)
	if selected is Vector2 and route_points.size()>1:
		var line:=PackedVector2Array()
		for p in route_points: line.append(_map(p))
		chart.draw_polyline(line,Color("#1c241d"),6.0,true)
		chart.draw_polyline(line,Color("#f1cf78"),2.8,true)
	overview_rect=Rect2(chart.size.x-150,10,140,140) if zoom>=2.0 and chart.size.x>=500.0 else Rect2()
	var occupied: Array=[Rect2(8,8,105,66),Rect2(chart.size-Vector2(160,34),Vector2(152,26))]
	if overview_rect.has_area(): occupied.append(overview_rect.grow(4))
	# Preserve player/waypoint symbols from nearby marker labels.
	occupied.append(Rect2(_map(player_pos)-Vector2.ONE*10,Vector2.ONE*20))
	if selected is Vector2: occupied.append(Rect2(_map(selected)-Vector2.ONE*10,Vector2.ONE*20))
	var viewport:=Rect2(Vector2.ZERO,chart.size)
	var drawn: Array=[]
	displayed_markers.clear()
	label_hits.clear()
	var candidates: Array=_cluster_markers(visible_markers) if expanded_map and zoom<4.0 and query.is_empty() else visible_markers
	for m in candidates:
		if displayed_markers.size()>=MAX_DRAW_MARKERS: break
		if not m is Dictionary or not m.get("point") is Vector2 or not m.has("kind"): continue
		var pt: Vector2=_map(m["point"])
		if not viewport.has_point(pt) or Rect2(8,8,96,60).has_point(pt) or overview_rect.has_point(pt): continue
		var too_close: bool=false
		for used in drawn:
			if pt.distance_squared_to(used)<49.0:
				too_close=true
				break
		if too_close and not m["tracked"]: continue
		drawn.append(pt)
		displayed_markers.append(m)
		if m.has("cluster"):
			chart.draw_circle(pt,10,Color("#344f42"))
			chart.draw_arc(pt,10,0,TAU,24,Color("#e9cb88"),1.4,true)
			_text_at(pt+Vector2(-5,4),str(m.cluster),11)
		else: _draw_symbol(pt,m["kind"],m["color"],6.2 if m["tracked"] else 4.5)
		occupied.append(Rect2(pt-Vector2.ONE*6,Vector2.ONE*12))
	for m in displayed_markers:
		if label_hits.size()>=MAX_DRAW_LABELS: break
		var pt: Vector2=_map(m["point"])
		if m.has("cluster"): continue
		var show_name: bool=not query.is_empty() or m["tracked"] or (m["kind"]=="Landmarks") or zoom>=3.0
		if m["kind"]=="Quest sites" and zoom<6.0 and query.is_empty() and not m["tracked"]: show_name=false
		if not show_name: continue
		var label: String=str(m["name"])
		if m["locked"]: label+=" · locked"
		var font: Font=get_theme_default_font()
		var width: float=minf(250.0,font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)
		var r: Rect2=ART.label_rect(pt,Vector2(width,15),chart.size,occupied)
		if r.size.x<=0.0: continue
		occupied.append(r)
		label_hits.append({"rect":r,"marker":m})
		chart.draw_rect(r,Color(0.07,0.11,0.09,0.83))
		# Draw within the measured reservation, including long quest titles.
		chart.draw_string(font,r.position+Vector2(3,14),label,HORIZONTAL_ALIGNMENT_LEFT,width,13,Color("#e8ddc1") if not m["locked"] else Color("#c2c1b6"))
	if hovered.get("point") is Vector2:
		var pt: Vector2=_map(hovered["point"])
		chart.draw_arc(pt,9,0,TAU,32,Color("#fff0bf"),2.0,true)
	if selected is Vector2:
		var pt:=_map(selected)
		chart.draw_circle(pt,10,Color("#18251d"),true,-1.0,true)
		chart.draw_arc(pt,7,0,TAU,32,Color("#f5d274"),2.5,true)
		chart.draw_circle(pt,2.7,Color("#f5d274"),true,-1.0,true)
	var user: Vector2=_map(player_pos)
	chart.draw_circle(user,8,Color("#18251d"),true,-1.0,true)
	chart.draw_circle(user,5,Color("#ecfff4"),true,-1.0,true)
	chart.draw_arc(user,9,0,TAU,32,Color("#a8e4c2"),1.4,true)
	_draw_cartouche()
	_draw_overview()

func _overview_point(p: Vector2) -> Vector2:
	return overview_rect.position+(p+Vector2.ONE*edge)*(overview_rect.size.x/(edge*2.0))

func _draw_overview() -> void:
	if not overview_rect.has_area(): return
	chart.draw_rect(overview_rect.grow(3),Color("#14221d"))
	chart.draw_rect(overview_rect,Color("#324b36"))
	if expanded_map:
		var west:=Rect2(_overview_point(AE11.WEST.position),AE11.WEST.size*overview_rect.size.x/(edge*2.0))
		chart.draw_rect(west,Color("#6f835f"))
		var old:=Rect2(_overview_point(AE11.LEGACY.position),AE11.LEGACY.size*overview_rect.size.x/(edge*2.0))
		if atlas!=null: chart.draw_texture_rect(atlas,old,false)
	elif atlas!=null: chart.draw_texture_rect(atlas,overview_rect,false)
	var a: Vector2=_overview_point(_world(Vector2.ZERO))
	var b: Vector2=_overview_point(_world(chart.size))
	var view_rect: Rect2=Rect2(a,b-a).intersection(overview_rect)
	if view_rect.has_area():
		chart.draw_rect(view_rect,Color(1.0,0.88,0.55,0.10))
		chart.draw_rect(view_rect,Color("#f5d274"),false,1.5)
	if selected is Vector2: chart.draw_circle(_overview_point(selected),2.4,Color("#f5d274"))
	chart.draw_circle(_overview_point(player_pos),2.6,Color("#ecfff4"))
	chart.draw_rect(overview_rect,Color("#a99b73"),false,1.0)

func _draw_cartouche() -> void:
	chart.draw_rect(Rect2(8,8,96,60),Color(0.07,0.11,0.09,0.90))
	chart.draw_line(Vector2(27,51),Vector2(27,22),Color("#ead3a0"),2.0,true)
	chart.draw_colored_polygon(PackedVector2Array([Vector2(27,15),Vector2(21,27),Vector2(33,27)]),Color("#ead3a0"))
	_text_at(Vector2(40,27),"N",15,Color("#ead3a0"))
	_text_at(Vector2(40,47),"%d%%" % roundi(zoom*100),13)
	var meter: float=ART.nice_scale(126.0*edge*2.0/_size())
	var px: float=meter*_size()/(edge*2.0)
	var end:=chart.size-Vector2(16,12)
	chart.draw_rect(Rect2(end-Vector2(144,26),Vector2(150,29)),Color(0.07,0.11,0.09,0.9))
	var start:=end-Vector2(px,0)
	chart.draw_line(start,end,Color("#eee0b9"),2.0,true)
	chart.draw_line(start-Vector2(0,4),start+Vector2(0,3),Color("#eee0b9"),2.0,true)
	chart.draw_line(end-Vector2(0,4),end+Vector2(0,3),Color("#eee0b9"),2.0,true)
	_text_at(end-Vector2(126,7),str(snappedf(meter,0.1))+" m",12)

func _zoom_at(factor: float,at: Vector2) -> void:
	var before:=_world(at)
	zoom=clampf(zoom*factor,1.0,15.0)
	center+=before-_world(at)
	center=center.clamp(Vector2(-edge,-edge),Vector2(edge,edge))
	hovered={}
	_redraw()

func _nearest_marker(at: Vector2) -> Dictionary:
	if overview_rect.has_point(at): return {}
	for hit in label_hits:
		if hit["rect"].has_point(at): return hit["marker"]
	var best: Dictionary={}
	var distance: float=11.0
	for m in displayed_markers:
		var d: float=at.distance_to(_map(m["point"]))
		if d<distance:
			distance=d
			best=m
	return best

func _chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP: _zoom_at(1.15,event.position)
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _zoom_at(1.0/1.15,event.position)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				drag=true
				moved=false
				drag_start=event.position
			else:
				var was_drag: bool=drag
				drag=false
				if was_drag and not moved and interior_plan.is_empty():
					if overview_rect.has_point(event.position):
						center=((event.position-overview_rect.position)/overview_rect.size.x)*edge*2.0-Vector2.ONE*edge
						hovered={}
						_redraw()
						return
					var near: Dictionary=_nearest_marker(event.position)
					if near.has("cluster"):
						center=near.point
						zoom=maxf(4.0,zoom*1.6)
						_redraw()
						return
					if near.get("locked",false):
						message.text=str(near["name"])+" is locked by your current progression."
					else:
						_choose(near.get("goal",_world(event.position)),str(near.get("name","")))
	if event is InputEventMouseMotion:
		last_hover_screen=event.position
		if drag:
			if event.position.distance_to(drag_start)>5.0: moved=true
			if moved and not overview_rect.has_point(drag_start):
				center-=event.relative*(edge*2.0/_size())
				center=center.clamp(Vector2(-edge,-edge),Vector2(edge,edge))
				hovered={}
				_redraw()
		elif interior_plan.is_empty():
			var next: Dictionary=_nearest_marker(event.position)
			# Only redraw on hover changes; coordinate/region text may still update.
			if next!=hovered:
				hovered=next
				_redraw()
			elif is_instance_valid(world) and hovered.is_empty():
				var p: Vector2=_world(event.position)
				hover_label.text=_area_name(p)

func _choose(p: Vector2,name: String="") -> void:
	if not interior_plan.is_empty(): return
	var limit: float=edge if expanded_map else float(data.get("playEdge",36))
	if not p.is_finite() or maxf(absf(p.x),absf(p.y))>=limit: return
	if is_instance_valid(world):
		var dest: Variant=AE11.destination(world,p) if expanded_map else NAV.destination(world,p,limit)
		if not dest is Vector2:
			message.text="No accessible waypoint near that marker."
			return
		p=dest
	selected=p
	bookmark_add.disabled=bookmarks.size()>=NAV.LIMIT
	route_name=name
	route_supplied=false
	waypoint_set.emit(p)
	if not route_supplied: _calculate_route()
	_redraw()

func _close() -> void:
	hide()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _calculate_route() -> void:
	if is_queued_for_deletion() or not is_instance_valid(message): return
	if not selected is Vector2: return
	if not is_instance_valid(world):
		message.text="Waypoint placed"
		return
	var path: PackedVector2Array=annex_atlas.call("route",player_pos,player_layer,selected,AE11.goal_layer(world,selected)) if expanded_map else world.call("route",player_pos,selected)
	set_world_route(path)

# Landscape owns the route. Reopening the atlas must not rebuild its AStar
# grid or repeat a synchronous route search for an existing waypoint.
func set_world_route(path: PackedVector2Array) -> void:
	route_supplied=true
	route_points=path.duplicate()
	if not is_instance_valid(message) or not selected is Vector2: return
	var name: String=route_name+" · " if not route_name.is_empty() else ""
	if route_points.size()<2:
		message.text=name+"Waypoint placed · no accessible route"
	else:
		var distance: float=0
		for i in range(1,route_points.size()): distance+=route_points[i-1].distance_to(route_points[i])
		message.text=name+"Walkable route · "+str(roundi(distance))+" m"
	_redraw()

func configure_interior(p: Vector2,plan: Dictionary) -> void:
	interior_plan=plan
	player_pos=p
	edge=maxf(float(plan["w"]),float(plan["d"]))*0.5+0.6
	title_label.text="ELDERVALE   /   FLOOR PLAN"
	message.text="Interior floor "+str(int(plan["f"])+1)+" / "+str(int(plan["levels"]))+" · "+str(plan["name"])
	search_matches.text="Scroll to zoom · drag to pan"
	region_select.disabled=true
	filter.disabled=true
	search_box.editable=false
	clear_button.disabled=true
	bookmark_picker.get_parent().hide()
	bookmark_toggle.hide()
	legend.hide()
	_redraw()

func _draw_interior() -> void:
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("#14221d"))
	var w: float=interior_plan["w"]
	var d: float=interior_plan["d"]
	var unit: float=_size()/(edge*2.0)
	var floor_rect:=Rect2(_map(Vector2(-w/2,-d/2)),Vector2(w,d)*unit)
	chart.draw_rect(floor_rect,Color("#a99372"))
	chart.draw_rect(floor_rect,Color("#e0c49a"),false,2.0)
	for b in interior_plan["walls"]:
		var dimensions:=Vector2(b["w"],b["d"])
		chart.draw_rect(Rect2(_map(Vector2(b["x"],b["z"])-dimensions*0.5),dimensions*unit),Color("#52483b"))
	for b in interior_plan["items"]:
		var dimensions:=Vector2(b["w"],b["d"])
		var r:=Rect2(_map(Vector2(b["x"],b["z"])-dimensions*0.5),dimensions*unit)
		chart.draw_rect(r,Color("#776049"))
		chart.draw_rect(r,Color("#4c4033"),false,1.0)
	for k in ["stair","down"]:
		if not interior_plan.has(k): continue
		var s: Dictionary=interior_plan[k]
		for i in range(14):
			var z: float=lerpf(s["top"],s["bottom"],float(i)/14)
			chart.draw_line(_map(Vector2(float(s["x"])-0.52,z)),_map(Vector2(float(s["x"])+0.52,z)),Color("#e6c286"),1.5)
	for b in interior_plan["rooms"]:
		var pt: Vector2=_map(Vector2(b["x"],b["z"]))
		var label: String=str(b["name"])
		var width: float=get_theme_default_font().get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		_text_at(pt-Vector2(width*0.5,0),label,14)
	for spot in interior_plan["spots"]:
		if str(spot["action"])=="floor":
			var pt: Vector2=_map(Vector2(spot["x"],spot["z"]))
			_draw_symbol(pt,"Regional gates",Color("#f2cc7d"),5)
			_text_at(pt+Vector2(8,-5),str(spot["label"]),12)
	chart.draw_circle(_map(player_pos),8.0,Color("#16211d"),true,-1.0,true)
	chart.draw_circle(_map(player_pos),5.0,Color.WHITE,true,-1.0,true)
	_draw_cartouche()

func _annex_markers() -> void:
	var plan: RefCounted=world.get("district_plan")
	for district in plan.get("districts").values():
		var rect: Rect2=district.rect
		_add_marker(rect.get_center(),str(district.name),"Landmarks")
	var buildings: RefCounted=world.get("annex_buildings")
	for row in buildings.get("records").values():
		_add_marker(row.point,str(row.name),"Buildings",false,false,false,row.entry)
	var complete: RefCounted=buildings.get("complete")
	if complete.get("ready"):
		for row in complete.get("records").values():
			_add_marker(row.point,str(row.get("name",row.get("room","Building"))),"Buildings",false,false,false,row.get("approach_entry",row.entry))
	for row in world.get("annex_people").values():
		_add_marker(row.home,str(row.data.name),"Quest keepers")
	for row in AE11.discovery_markers(world):
		_add_marker(row.point,str(row.name),"Discoveries")
	_add_marker(Vector2(-110,32.5),"Rookgate landing","Regional gates")
	_add_marker(Vector2(-36,32.5),"Rookgate crossing","Regional gates")

func _cluster_markers(entries: Array) -> Array:
	var bins: Dictionary={}
	var out: Array=[]
	var viewport:=Rect2(Vector2.ZERO,chart.size)
	for m in entries:
		if m.get("tracked",false):
			out.append(m)
			continue
		var point: Vector2=_map(m.point)
		if not viewport.has_point(point): continue
		var key:=Vector2i((point/24.0).floor())
		if not bins.has(key): bins[key]=[]
		bins[key].append(m)
	for bin in bins.values():
		if bin.size()==1:
			out.append(bin[0])
			continue
		var point:=Vector2.ZERO
		for row in bin: point+=row.point
		point/=float(bin.size())
		out.append({"point":point,"name":str(bin.size())+" nearby places","kind":"Landmarks","color":Color("#e9cb88"),"cluster":bin.size(),"tracked":false,"locked":false})
	return out

func _draw_annex() -> void:
	var viewport:=Rect2(Vector2.ZERO,chart.size)
	var unit: float=_size()/(edge*2.0)
	var generated: int=0
	var pending: bool=false
	var bounds: Dictionary=annex_atlas.get("tile_bounds")
	var cached: Dictionary=annex_atlas.get("tiles")
	for key in bounds:
		var rect: Rect2=bounds[key]
		var target:=Rect2(_map(rect.position),rect.size*unit)
		if not viewport.intersects(target): continue
		var texture: Texture2D=cached.get(key)
		if texture==null and generated<3:
			texture=annex_atlas.call("tile",key)
			generated+=1
		if texture!=null: chart.draw_texture_rect(texture,target,false)
		else:
			chart.draw_rect(target,Color("#64775a"))
			pending=true
	if pending: chart.call_deferred("queue_redraw")
	var districts: RefCounted=world.get("district_plan")
	for district in districts.get("districts").values():
		var rect: Rect2=district.rect
		var target:=Rect2(_map(rect.position),rect.size*unit)
		if not viewport.intersects(target): continue
		chart.draw_rect(target,Color(0.9,0.78,0.45,0.65),false,1.3)
	var paths: Array=world.get("infrastructure").get("links").values()
	paths.append_array(districts.get("access"))
	for row in AE11.discovery_markers(world):
		paths.append({"kind":"trail","points":row.route,"width":0.28})
	for row in paths:
		var points:=PackedVector2Array()
		for p in row.points: points.append(_map(p))
		if points.size()>1:
			chart.draw_polyline(points,Color("#b2a07b") if row.kind=="road" else Color("#e2ca92") if row.kind=="deck" else Color("#a6aa80"),maxf(1.0,float(row.width)*unit*2.0),true)
	if zoom>=3.0:
		for plot in districts.get("plots").values():
			var p: Vector2=plot.point
			var facing: Vector2=plot.facing
			var side: Vector2=facing.orthogonal()
			var half: Vector2=plot.size*0.5
			var poly:=PackedVector2Array()
			for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
				poly.append(_map(p+side*half.x*corner.x+facing*half.y*corner.y))
			chart.draw_polyline(poly,Color("#d0b998"),1.0,true)

func _bookmark_limit() -> int:
	return NAV.LIMIT*2 if expanded_map else NAV.LIMIT

func _validated_bookmarks(records: Array) -> Array:
	var legacy: Array=NAV.valid_bookmarks(records,float(data.get("playEdge",36.0)))
	if not expanded_map: return legacy
	return legacy+NAV.valid_annex_bookmarks(records,world)

func _area_name(p: Vector2) -> String:
	if expanded_map and AE11.WEST.has_point(p):
		var district: Dictionary=world.get("district_plan").call("district_at",p)
		return str(district.get("name","Greater Alderwick"))
	if maxf(absf(p.x),absf(p.y))>=float(world.get("edge")): return ""
	return str(world.call("region_name",world.call("gate",p)))

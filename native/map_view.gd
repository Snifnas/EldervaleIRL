extends Control
signal closed
signal waypoint_set(point)
var player_pos: Vector2=Vector2.ZERO
var landmarks: Dictionary={}
var npcs: Array[Dictionary]=[]
var selected: Variant=null
var chart: Control
var message: Label
var world: Node3D
var data: Dictionary={}
var snapshot: Dictionary={}
var inspected: Dictionary={}
var atlas: ImageTexture
var edge: float=98.0
var zoom: float=1.0
var center: Vector2=Vector2.ZERO
var drag: bool=false
var drag_start: Vector2
var moved: bool=false
var category: String="Landmarks"
var region_select: OptionButton
var filter: OptionButton
var route_points:=PackedVector2Array()
var interior_plan: Dictionary={}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var bg:=ColorRect.new()
	bg.color=Color(0.025,0.048,0.039,0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin:=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,20)
	add_child(margin)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	margin.add_child(stack)
	var header:=HBoxContainer.new()
	stack.add_child(header)
	var title:=Label.new()
	title.text="ELDERVALE  /  WORLD ATLAS"
	title.add_theme_color_override("font_color",Color("#e2c283"))
	title.add_theme_font_size_override("font_size",25)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	region_select=OptionButton.new()
	region_select.add_item("Entire world")
	header.add_child(region_select)
	region_select.item_selected.connect(_region_selected)
	filter=OptionButton.new()
	for kind in ["Landmarks","Buildings","Quest keepers","Quest sites","Curiosities","Regional gates","Encounters","All markers"]: filter.add_item(kind)
	header.add_child(filter)
	filter.item_selected.connect(func(i: int): category=filter.get_item_text(i); _redraw())
	for text in ["−","+","Center","Clear","Close [Esc]"]:
		var button:=Button.new()
		button.text=text
		header.add_child(button)
		match text:
			"−": button.pressed.connect(func(): _zoom_at(0.8,chart.size*0.5))
			"+": button.pressed.connect(func(): _zoom_at(1.25,chart.size*0.5))
			"Center": button.pressed.connect(func(): center=player_pos; zoom=3.0; _redraw())
			"Clear": button.pressed.connect(func(): selected=null; route_points.clear(); waypoint_set.emit(null); _redraw())
			_: button.pressed.connect(_close)
	message=Label.new()
	message.text="Scroll to zoom • drag to pan • click for a waypoint • choose a region or marker type"
	stack.add_child(message)
	chart=Control.new()
	chart.clip_contents=true
	chart.size_flags_vertical=Control.SIZE_EXPAND_FILL
	chart.mouse_filter=Control.MOUSE_FILTER_STOP
	stack.add_child(chart)
	chart.draw.connect(_draw_map)
	chart.gui_input.connect(_chart_input)
	chart.resized.connect(_redraw)

func configure(p: Vector2,sites: Dictionary,people: Array[Dictionary],waypoint: Variant,source: Node3D=null,save: Dictionary={},local_seen: Dictionary={}) -> void:
	player_pos=p
	landmarks=sites.duplicate()
	npcs=people.duplicate()
	selected=waypoint
	world=source
	snapshot=save
	inspected=local_seen
	if is_instance_valid(world):
		data=world.get("data")
		edge=float(data["edge"])
		var img:=Image.load_from_file("res://assets/world/atlas.png")
		if img!=null and not img.is_empty(): atlas=ImageTexture.create_from_image(img)
		for r in data["regions"]:
			region_select.add_item(str(r["name"]))
	else: edge=38.0
	if selected is Vector2 and is_instance_valid(world): _calculate_route()
	_redraw()

func _size() -> float:
	return maxf(64.0,minf(chart.size.x,chart.size.y)-12.0)*zoom

func _map(p: Vector2) -> Vector2:
	return chart.size*0.5+(p-center)*(_size()/(edge*2.0))

func _world(p: Vector2) -> Vector2:
	return center+(p-chart.size*0.5)*(edge*2.0/_size())

func _redraw() -> void:
	if chart!=null: chart.queue_redraw()

func _region_selected(i: int) -> void:
	if i==0:
		center=Vector2.ZERO
		zoom=1.0
	elif i-1<data.get("regions",[]).size():
		var id: String=str(data["regions"][i-1]["id"])
		var low:=Vector2(INF,INF)
		var high:=Vector2(-INF,-INF)
		for z in range(-int(edge),int(edge)+1,2):
			for x in range(-int(edge),int(edge)+1,2):
				var p:=Vector2(x,z)
				if world.call("gate",p)==id:
					low=low.min(p)
					high=high.max(p)
		if low.x<INF:
			center=(low+high)*0.5
			zoom=clampf(edge*2.0/maxf(15.0,maxf(high.x-low.x,high.y-low.y)+10.0),1.0,12.0)
	_redraw()

func _marker(p: Vector2,name: String,color: Color,show_name: bool) -> void:
	var pt:=_map(p)
	if not Rect2(Vector2.ZERO,chart.size).has_point(pt): return
	chart.draw_circle(pt,4.0,Color("#17241d"))
	chart.draw_circle(pt,2.7,color)
	if show_name:
		chart.draw_string(get_theme_default_font(),pt+Vector2(6,-6),name,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#fff2d6"))

func _draw_map() -> void:
	if not interior_plan.is_empty():
		_draw_interior()
		return
	var b:=Rect2(_map(Vector2(-edge,-edge)),Vector2.ONE*_size())
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("#14221d"))
	if atlas!=null:
		chart.draw_texture_rect(atlas,b,false)
	else:
		chart.draw_rect(b,Color("#324b36"))
	chart.draw_rect(b,Color("#ad985f"),false,2)
	var detail: bool=zoom>=2.4
	if category=="Landmarks" or category=="All markers":
		for name in landmarks:
			_marker(landmarks[name],str(name),Color("#e3ca88"),detail or zoom<=1.4)
	if category=="Buildings" or category=="All markers":
		for r in data.get("rooms",[]):
			_marker(Vector2(r["x"],r["z"]),str(r["name"]),Color("#f0c99b"),detail)
	if category=="Quest keepers" or category=="All markers":
		for npc in npcs:
			_marker(npc["point"],str(npc["name"]),Color("#b5dfab"),detail)
	if category=="Curiosities" or category=="All markers":
		var save: Dictionary=snapshot.get("state",{})
		for c in data.get("curiosities",[]):
			if not bool(c.get("placed",false)): continue
			var known: bool=save.get("milestones",{}).has("town:"+str(c["id"])) or inspected.has(c["id"])
			_marker(Vector2(c["x"],c["z"]),str(c["name"]) if known else "Unexplored curiosity",Color("#e9bb63") if known else Color("#c6a4e7"),detail)
	if category=="Quest sites" or category=="All markers":
		for q in data.get("questSites",[]):
			if not bool(q.get("placed",false)): continue
			_marker(Vector2(q["x"],q["z"]),str(q["q"]),Color("#9eb9df"),zoom>=7.0)
	if category=="Encounters" or category=="All markers":
		if is_instance_valid(world):
			var c: Dictionary=world.get("gameplay_catalog")
			for site in c.get("combat",{}).get("sites",[]):
				if not world.call("unlocked",site["gate"]) or preload("res://combat_progress.gd").status(c,snapshot.get("state",{}),site["id"],int(Time.get_unix_time_from_system()*1000))=="hidden": continue
				_marker(Vector2(site["x"],site["z"]),site["name"],Color("#d18e73"),zoom>2.0)
	if category=="Regional gates" or category=="All markers":
		for g in data.get("accessGates",[]):
			var id: String=str(g[0])
			var allowed: bool=world.call("unlocked",id)
			_marker(Vector2(g[1],g[2]),str(world.call("region_name",id))+(" • open" if allowed else " • locked"),Color("#acd59c") if allowed else Color("#dc8673"),detail)
	if selected is Vector2:
		var pt:=_map(selected)
		chart.draw_circle(pt,7,Color("#e7b448"),false,2,true)
		if route_points.size()>1:
			var line:=PackedVector2Array()
			for p in route_points: line.append(_map(p))
			chart.draw_polyline(line,Color("#17241d"),5.0,true)
			chart.draw_polyline(line,Color("#e7b448"),2.4,true)
	chart.draw_circle(_map(player_pos),7,Color("#141f17"))
	chart.draw_circle(_map(player_pos),5,Color.WHITE)
	chart.draw_string(get_theme_default_font(),Vector2(12,20),"N ↑  •  "+str(roundi(zoom*100))+"%",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#e2c283"))

func _zoom_at(factor: float,at: Vector2) -> void:
	var before:=_world(at)
	zoom=clampf(zoom*factor,1.0,15.0)
	center+=before-_world(at)
	center=center.clamp(Vector2(-edge,-edge),Vector2(edge,edge))
	_redraw()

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
				drag=false
				if not moved: _choose(_world(event.position))
	if event is InputEventMouseMotion and drag:
		if event.position.distance_to(drag_start)>5.0: moved=true
		if moved:
			center-=event.relative*(edge*2.0/_size())
			center=center.clamp(Vector2(-edge,-edge),Vector2(edge,edge))
			_redraw()

func _choose(p: Vector2) -> void:
	if not interior_plan.is_empty(): return
	var limit: float=float(data.get("playEdge",36))
	if maxf(absf(p.x),absf(p.y))>=limit: return
	if is_instance_valid(world):
		var id: String=str(world.call("gate",p))
		if not bool(world.call("unlocked",id)):
			message.text=str(world.call("region_name",id))+" is locked by your current progression."
			return
		if not bool(world.call("walkable",p)):
			var found: bool=false
			for r in [0.5,1.0,2.0,3.0,5.0]:
				for i in range(16):
					var angle: float=float(i)*TAU/16.0
					var q:=p+Vector2(cos(angle),sin(angle))*float(r)
					if world.call("walkable",q):
						p=q
						found=true
						break
				if found: break
			if not found:
				message.text="No walkable waypoint near that marker."
				return
	selected=p
	waypoint_set.emit(p)
	_calculate_route()
	_redraw()

func _close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _calculate_route() -> void:
	route_points.clear()
	if not selected is Vector2 or not is_instance_valid(world): return
	route_points=world.call("route",player_pos,selected)
	if route_points.size()<2:
		message.text="Waypoint placed • no route through currently accessible terrain."
		return
	var distance: float=0
	for i in range(1,route_points.size()): distance+=route_points[i-1].distance_to(route_points[i])
	message.text="Walkable route • "+str(roundi(distance))+" m • return to the world to explore."

func configure_interior(p: Vector2,plan: Dictionary) -> void:
	interior_plan=plan
	player_pos=p
	edge=maxf(float(plan["w"]),float(plan["d"]))*0.5+0.6
	message.text="Interior floor "+str(int(plan["f"])+1)+" / "+str(int(plan["levels"]))+" • "+str(plan["name"])
	region_select.disabled=true
	filter.disabled=true
	_redraw()

func _draw_interior() -> void:
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("#14221d"))
	var w: float=interior_plan["w"]
	var d: float=interior_plan["d"]
	var unit: float=_size()/(edge*2.0)
	chart.draw_rect(Rect2(_map(Vector2(-w/2,-d/2)),Vector2(w,d)*unit),Color("#ac9270"))
	for b in interior_plan["walls"]:
		var size:=Vector2(b["w"],b["d"])
		chart.draw_rect(Rect2(_map(Vector2(b["x"],b["z"])-size*0.5),size*unit),Color("#655140"))
	for b in interior_plan["items"]:
		var size:=Vector2(b["w"],b["d"])
		chart.draw_rect(Rect2(_map(Vector2(b["x"],b["z"])-size*0.5),size*unit),Color("#806547"))
	for k in ["stair","down"]:
		if not interior_plan.has(k): continue
		var s: Dictionary=interior_plan[k]
		for i in range(14):
			var z: float=lerpf(s["top"],s["bottom"],float(i)/14)
			chart.draw_line(_map(Vector2(float(s["x"])-0.52,z)),_map(Vector2(float(s["x"])+0.52,z)),Color("#e6c286"),1.5)
	for b in interior_plan["rooms"]:
		chart.draw_string(get_theme_default_font(),_map(Vector2(b["x"],b["z"])),str(b["name"]),HORIZONTAL_ALIGNMENT_CENTER,-1,14,Color("#f5e1b5"))
	for spot in interior_plan["spots"]:
		if str(spot["action"])=="floor": _marker(Vector2(spot["x"],spot["z"]),str(spot["label"]),Color("#f2cc7d"),true)
	chart.draw_circle(_map(player_pos),6.0,Color.WHITE)

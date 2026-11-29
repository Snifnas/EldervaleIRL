extends Control
signal closed
signal waypoint_set(point)
var player_pos: Vector2 = Vector2.ZERO
var landmarks: Dictionary = {}
var npcs: Array[Dictionary] = []
var selected: Variant = null
var chart: Control
var message: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color=Color(0.025,0.048,0.039,0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,24)
	add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	margin.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	var title := Label.new()
	title.text="ALDERWICK  /  FIELD MAP"
	title.add_theme_color_override("font_color",Color("#e2c283"))
	title.add_theme_font_size_override("font_size",26)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var clear := Button.new()
	clear.text="Clear waypoint"
	header.add_child(clear)
	clear.pressed.connect(func(): selected=null; waypoint_set.emit(null); _redraw())
	var back := Button.new()
	back.text="Close [Esc]"
	header.add_child(back)
	back.pressed.connect(_close)
	message=Label.new()
	message.text="Click on the map to set a local navigation marker. The native map is a preview."
	stack.add_child(message)
	chart=Control.new()
	chart.size_flags_vertical=Control.SIZE_EXPAND_FILL
	chart.mouse_filter=Control.MOUSE_FILTER_STOP
	stack.add_child(chart)
	chart.draw.connect(_draw_map)
	chart.gui_input.connect(_chart_input)
	chart.resized.connect(_redraw)

func configure(p: Vector2,sites: Dictionary,people: Array[Dictionary],waypoint: Variant) -> void:
	player_pos=p
	landmarks=sites.duplicate()
	npcs=people.duplicate()
	selected=waypoint
	_redraw()

func _bounds() -> Rect2:
	var s: float = maxf(64.0,minf(chart.size.x,chart.size.y)-30.0)
	return Rect2((chart.size-Vector2.ONE*s)*0.5,Vector2.ONE*s)

func _map(p: Vector2) -> Vector2:
	var b: Rect2=_bounds()
	return b.position+(p+Vector2.ONE*38.0)/76.0*b.size

func _redraw() -> void:
	if chart!=null: chart.queue_redraw()

func _draw_map() -> void:
	var b: Rect2=_bounds()
	chart.draw_rect(b,Color("#324b36"))
	for x in range(-30,31,10):
		chart.draw_line(_map(Vector2(x,-38)),_map(Vector2(x,38)),Color("#466346"),1)
	for z in range(-30,31,10):
		chart.draw_line(_map(Vector2(-38,z)),_map(Vector2(38,z)),Color("#466346"),1)
	var river := PackedVector2Array()
	for z in range(-38,39):
		river.append(_map(Vector2(15.0+1.25*sin(z*0.105),z)))
	chart.draw_polyline(river,Color("#70a3ab"),maxf(5.0,b.size.x/76.0*3.4),true)
	for pair in [[Vector2(0,-19),Vector2(0,19)],[Vector2.ZERO,Vector2(15,-1.5)],[Vector2.ZERO,Vector2(-12,10.5)]]:
		chart.draw_line(_map(pair[0]),_map(pair[1]),Color("#b2a083"),6,true)
	var font: Font=get_theme_default_font()
	for name in landmarks:
		var pt: Vector2=_map(landmarks[name])
		chart.draw_circle(pt,5,Color("#e3ca88"))
		chart.draw_string(font,pt+Vector2(7,-7),str(name),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#f5e7c7"))
	for npc in npcs:
		var pt: Vector2=_map(npc["point"])
		chart.draw_circle(pt,3.8,Color("#b5dfab"))
		chart.draw_string(font,pt+Vector2(5,13),str(npc["name"]),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#dce8c9"))
	if selected is Vector2:
		var pt: Vector2=_map(selected)
		chart.draw_circle(pt,7,Color("#e7b448"),false,2,true)
		chart.draw_line(_map(player_pos),pt,Color("#e7b448"),1.5,true)
	chart.draw_circle(_map(player_pos),7,Color("#141f17"))
	chart.draw_circle(_map(player_pos),5,Color("#ffffff"))
	chart.draw_string(font,b.position+Vector2(9,20),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#e2c283"))
	chart.draw_rect(b,Color("#ad985f"),false,2)

func _chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var b: Rect2=_bounds()
		if not b.has_point(event.position): return
		var p: Vector2=(event.position-b.position)/b.size*76.0-Vector2.ONE*38.0
		if p.length()>36.0:
			message.text="Choose a point inside the currently explorable district."
			return
		selected=p
		waypoint_set.emit(p)
		message.text="Local waypoint selected • return to the world to follow it."
		_redraw()

func _close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

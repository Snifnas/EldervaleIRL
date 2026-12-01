extends Control
# Spoiler-safe native evidence network. Only pass records already unlocked.
signal record_selected(id: String)
const KINDS={"Evidence":"E","Testimony":"T","Memory":"M","Artefact":"A","Record":"R","Inscription":"I"}
var records: Dictionary={}
var nodes: Array=[]
var positions: Dictionary={}
var palette: Dictionary={}
var selected: String=""
var pan: Vector2=Vector2(0,0)
var zoom: float=1.0
var dragging: bool=false
var drag_distance: float=0
var drag_start: Vector2

func configure(evidence: Array,regions: Array,gate: String,initial: String="") -> void:
	records={}
	nodes=[]
	positions={}
	palette={}
	for r in regions: palette[r["g"]]=Color.from_string(r.get("color","#d4b674"),Color("#d4b674"))
	for clue in evidence: records[clue["id"]]=clue
	for clue in evidence:
		if clue["gate"]==gate: nodes.append(clue["id"])
	var local_nodes: Array=nodes.duplicate()
	for id in local_nodes:
		for related in records[id].get("links",[]):
			if records.has(related) and related not in nodes: nodes.append(related)
	for i in range(nodes.size()):
		positions[nodes[i]]=Vector2(110+(i%4)*205,85+floori(i/4.0)*112)
	selected=initial if initial in nodes else ""
	pan=Vector2.ZERO
	zoom=1.0
	custom_minimum_size=Vector2(500,400)
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	queue_redraw()

func _screen(p: Vector2) -> Vector2:
	return pan+p*zoom

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142722"))
	for x in range(0,int(size.x),32): draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.5,0.65,0.56,0.055))
	for y in range(0,int(size.y),32): draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.5,0.65,0.56,0.055))
	if nodes.is_empty():
		draw_string(ThemeDB.fallback_font,Vector2(24,36),"No recovered records in this region.",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#c4c9b8"))
		return
	for id in nodes:
		for link in records[id].get("links",[]):
			if positions.has(link):
				draw_line(_screen(positions[id]),_screen(positions[link]),Color("#8d8261"),maxf(1,2*zoom),true)
	for id in nodes:
		var record: Dictionary=records[id]
		var point: Vector2=_screen(positions[id])
		var color: Color=palette.get(record["gate"],Color("#d4b674"))
		var radius: float=22*zoom
		draw_circle(point,radius,Color("#263b35"),true,-1,true)
		draw_arc(point,radius,0,TAU,48,color,(3 if id==selected else 1.5)*zoom,true)
		var font_size: int=maxi(10,roundi(16*zoom))
		draw_string(ThemeDB.fallback_font,point+Vector2(-6,6)*zoom,KINDS.get(record["kind"],"?"),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
		var label: String=str(record["title"])
		if label.length()>26: label=label.left(24)+"…"
		var area:=Rect2(point+Vector2(-93,30)*zoom,Vector2(186,25)*zoom)
		draw_rect(area,Color("#20332c"))
		draw_rect(area,color,false,1)
		draw_string(ThemeDB.fallback_font,area.position+Vector2(4,17)*zoom,label,HORIZONTAL_ALIGNMENT_CENTER,area.size.x-8*zoom,maxi(8,roundi(12*zoom)),Color("#e2dfca"))

func change_zoom(factor: float,center: Vector2) -> void:
	var local: Vector2=(center-pan)/zoom
	zoom=clampf(zoom*factor,0.55,2.6)
	pan=center-local*zoom
	queue_redraw()

func reset_view() -> void:
	pan=Vector2.ZERO
	zoom=1.0
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			change_zoom(1.15 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.15,event.position)
			accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging=true
				drag_distance=0
				drag_start=event.position
			else:
				if dragging and drag_distance<6:
					for id in nodes:
						var p: Vector2=_screen(positions[id])
						if p.distance_to(event.position)<=22*zoom or Rect2(p+Vector2(-93,30)*zoom,Vector2(186,25)*zoom).has_point(event.position):
							selected=id
							record_selected.emit(id)
							break
				dragging=false
				queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			dragging=false
			return
		drag_distance+=event.relative.length()
		pan+=event.relative
		queue_redraw()
		accept_event()

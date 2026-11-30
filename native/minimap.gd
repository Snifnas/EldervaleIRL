extends Control
# North-up local cartography. One shared atlas texture, no secondary 3D camera.
signal destination_requested(point: Vector2)
signal atlas_requested
signal range_changed(radius: int)
var atlas: Texture2D
var edge: float=98.0
var radius: int=24
var focus:=Vector2.ZERO
var heading: float=0.0
var route:=PackedVector2Array()
var target: Variant=null
var quest: Variant=null
var bookmarks: Array=[]
var markers: Array=[]
var floor_plan: Dictionary={}
var active: bool=true
var region: String=""
var revision: int=0
var draws: int=0

func _ready() -> void:
	custom_minimum_size=Vector2(184,206)
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	if ResourceLoader.exists("res://assets/world/atlas.png"): atlas=load("res://assets/world/atlas.png") as Texture2D
	resized.connect(queue_redraw)
	tooltip_text="Click terrain to navigate · right-click for atlas · scroll to zoom"

func plot() -> Rect2:
	return Rect2(7,22,maxf(1.0,size.x-14.0),maxf(1.0,size.y-29.0))

func units() -> float:
	var area: Rect2=plot()
	var span: float=float(radius)*2.0 if floor_plan.is_empty() else maxf(float(floor_plan["w"]),float(floor_plan["d"]))+1.5
	return minf(area.size.x,area.size.y)/maxf(1.0,span)

func origin() -> Vector2:
	return focus if floor_plan.is_empty() else Vector2.ZERO

func project(p: Vector2) -> Vector2:
	return plot().get_center()+(p-origin())*units()

func unproject(p: Vector2) -> Vector2:
	return origin()+(p-plot().get_center())/units()

func frame(p: Vector2,angle: float,plan: Dictionary,area_name: String,points: Array,path: PackedVector2Array,goal: Variant,tracked: Variant,saved: Array) -> void:
	focus=p
	heading=angle
	floor_plan=plan
	region=area_name
	markers=points
	route=path
	target=goal
	quest=tracked
	bookmarks=saved
	revision+=1
	queue_redraw()

func _dot(p: Vector2,tint: Color,r: float=3.0) -> void:
	var at: Vector2=project(p)
	if plot().grow(-5).has_point(at):
		draw_circle(at,r+1.4,Color("#172824"),true,-1.0,true)
		draw_circle(at,r,tint,true,-1.0,true)

func _arrow(p: Vector2,tint: Color) -> void:
	var at: Vector2=project(p)
	var bounds: Rect2=plot().grow(-10)
	if bounds.has_point(at):
		_dot(p,tint,4.0)
		return
	var direction: Vector2=(at-bounds.get_center()).normalized()
	if direction.is_zero_approx(): return
	var half: Vector2=bounds.size*0.5
	var scale: float=minf(half.x/maxf(absf(direction.x),0.001),half.y/maxf(absf(direction.y),0.001))
	at=bounds.get_center()+direction*scale
	var side:=Vector2(-direction.y,direction.x)
	draw_colored_polygon(PackedVector2Array([at+direction*5,at-direction*5+side*4,at-direction*5-side*4]),tint)

# Clip each actual segment to the map rectangle, rather than clamping
# endpoints (which can falsely draw a route along the map border).
static func clip_segment(a: Vector2,b: Vector2,bounds: Rect2) -> PackedVector2Array:
	var delta: Vector2=b-a
	var lo: float=0.0
	var hi: float=1.0
	for axis in range(2):
		if absf(delta[axis])<0.00001:
			if a[axis]<bounds.position[axis] or a[axis]>bounds.end[axis]: return PackedVector2Array()
			continue
		var t0: float=(bounds.position[axis]-a[axis])/delta[axis]
		var t1: float=(bounds.end[axis]-a[axis])/delta[axis]
		lo=maxf(lo,minf(t0,t1))
		hi=minf(hi,maxf(t0,t1))
		if lo>hi: return PackedVector2Array()
	return PackedVector2Array([a+delta*lo,a+delta*hi])

func _draw() -> void:
	draws+=1
	var area: Rect2=plot()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101b1a"))
	draw_rect(area,Color("#263b32"))
	if floor_plan.is_empty():
		# Crop source coordinates to the valid atlas, avoiding drawing outside
		# the minimap or stretching the terrain at the world boundary.
		var low: Vector2=unproject(area.position).max(Vector2.ONE*-edge)
		var high: Vector2=unproject(area.end).min(Vector2.ONE*edge)
		if atlas!=null and high.x>low.x and high.y>low.y:
			var tex_size: Vector2=atlas.get_size()
			var src:=Rect2((low+Vector2.ONE*edge)/(2.0*edge)*tex_size,(high-low)/(2.0*edge)*tex_size)
			draw_texture_rect_region(atlas,Rect2(project(low),(high-low)*units()),src)
		for i in range(1,route.size()):
			var segment: PackedVector2Array=clip_segment(project(route[i-1]),project(route[i]),area.grow(-1.0))
			if segment.size()==2: draw_line(segment[0],segment[1],Color("#ebcb7b"),2.0,true)
		for mark in markers: _dot(mark["point"],mark["color"],2.5)
		for b in bookmarks: _dot(b["point"],Color("#c6a9ec"),3.0)
		if quest is Vector2: _arrow(quest,Color("#a8d7a4"))
		if target is Vector2: _arrow(target,Color("#f5d274"))
	else:
		var dimensions:=Vector2(floor_plan["w"],floor_plan["d"])
		draw_rect(Rect2(project(-dimensions*0.5),dimensions*units()),Color("#b09a76"))
		for kind in ["walls","items"]:
			for entry in floor_plan.get(kind,[]):
				var s:=Vector2(entry["w"],entry["d"])
				draw_rect(Rect2(project(Vector2(entry["x"],entry["z"])-s*0.5),s*units()),Color("#594b3b") if kind=="walls" else Color("#80684d"))
		for spot in floor_plan.get("spots",[]):
			if spot.get("action")=="floor": _dot(Vector2(spot["x"],spot["z"]),Color("#f5d274"))
	var at: Vector2=project(focus)
	if area.has_point(at):
		var direction:=Vector2(sin(heading),cos(heading))
		var side:=Vector2(-direction.y,direction.x)
		draw_colored_polygon(PackedVector2Array([at+direction*7,at-direction*5+side*4,at-direction*5-side*4]),Color("#f2fff8"))
	draw_rect(area,Color("#9e8453"),false,1.0)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#685c40"),false,1.0)
	var title: String="FLOOR "+str(int(floor_plan.get("f",0))+1) if not floor_plan.is_empty() else "N  ·  "+str(radius*2)+" m"
	draw_string(get_theme_default_font(),Vector2(9,15),title,HORIZONTAL_ALIGNMENT_LEFT,size.x-18,12,Color("#e0c58d"))

func _gui_input(event: InputEvent) -> void:
	if not active or not event is InputEventMouseButton or not event.pressed: return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		atlas_requested.emit()
		accept_event()
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and floor_plan.is_empty():
		var options: Array=[16,24,40]
		radius=options[clampi(options.find(radius)+(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1),0,2)]
		range_changed.emit(radius)
		queue_redraw()
		accept_event()
	elif event.button_index==MOUSE_BUTTON_LEFT and floor_plan.is_empty() and plot().has_point(event.position):
		destination_requested.emit(unproject(event.position))
		accept_event()

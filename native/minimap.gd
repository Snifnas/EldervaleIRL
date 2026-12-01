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
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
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

func _disk_radius() -> float:
	return maxf(1.0,minf(plot().size.x,plot().size.y)*0.5)

func _inside_plot(at: Vector2,margin: float=0.0) -> bool:
	return at.distance_to(plot().get_center())<=maxf(0.0,_disk_radius()-margin) if floor_plan.is_empty() else plot().grow(-margin).has_point(at)

func _dot(p: Vector2,tint: Color,r: float=3.0) -> void:
	var at: Vector2=project(p)
	if _inside_plot(at,5.0):
		draw_circle(at,r+1.4,Color("#172824"),true,-1.0,true)
		draw_circle(at,r,tint,true,-1.0,true)

func _arrow(p: Vector2,tint: Color) -> void:
	var at: Vector2=project(p)
	var bounds: Rect2=plot().grow(-10)
	if _inside_plot(at,10.0):
		_dot(p,tint,4.0)
		return
	var direction: Vector2=(at-bounds.get_center()).normalized()
	if direction.is_zero_approx(): return
	var half: Vector2=bounds.size*0.5
	var scale: float=minf(half.x/maxf(absf(direction.x),0.001),half.y/maxf(absf(direction.y),0.001))
	at=bounds.get_center()+direction*(_disk_radius()-10.0 if floor_plan.is_empty() else scale)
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

static func clip_disk(a: Vector2,b: Vector2,center: Vector2,r: float) -> PackedVector2Array:
	var d: Vector2=b-a
	var q: Vector2=a-center
	var aa: float=d.length_squared()
	if aa<0.00001: return PackedVector2Array([a,b]) if q.length_squared()<=r*r else PackedVector2Array()
	var bb: float=2.0*q.dot(d)
	var cc: float=q.length_squared()-r*r
	var disc: float=bb*bb-4.0*aa*cc
	if disc<0.0: return PackedVector2Array()
	var root_value: float=sqrt(disc)
	var lo: float=maxf(0.0,(-bb-root_value)/(2.0*aa))
	var hi: float=minf(1.0,(-bb+root_value)/(2.0*aa))
	if lo>hi: return PackedVector2Array()
	return PackedVector2Array([a+d*lo,a+d*hi])

func _draw() -> void:
	draws+=1
	var area: Rect2=plot()
	if floor_plan.is_empty():
		draw_circle(area.get_center(),_disk_radius()+5.0,Color("#191710"),true,-1.0,true)
		draw_circle(area.get_center(),_disk_radius(),Color("#263b32"),true,-1.0,true)
		# Crop source coordinates to the valid atlas, avoiding drawing outside
		# the minimap or stretching the terrain at the world boundary.
		var low: Vector2=unproject(area.position).max(Vector2.ONE*-edge)
		var high: Vector2=unproject(area.end).min(Vector2.ONE*edge)
		if atlas!=null and high.x>low.x and high.y>low.y:
			var circle:=PackedVector2Array()
			for i in range(64):
				var angle: float=TAU*float(i)/64.0
				circle.append(area.get_center()+Vector2(cos(angle),sin(angle))*_disk_radius())
			var rect:=Rect2(project(low),(high-low)*units())
			var bounds:=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
			for polygon in Geometry2D.intersect_polygons(circle,bounds):
				if polygon.size()<3: continue
				var uv:=PackedVector2Array()
				for vertex in polygon: uv.append((unproject(vertex)+Vector2.ONE*edge)/(2.0*edge))
				draw_polygon(polygon,PackedColorArray([Color.WHITE]),uv,atlas)
		for i in range(1,route.size()):
			var segment: PackedVector2Array=clip_disk(project(route[i-1]),project(route[i]),area.get_center(),_disk_radius()-1.0)
			if segment.size()==2: draw_line(segment[0],segment[1],Color("#ebcb7b"),2.0,true)
		for mark in markers: _dot(mark["point"],mark["color"],2.5)
		for b in bookmarks: _dot(b["point"],Color("#c6a9ec"),3.0)
		if quest is Vector2: _arrow(quest,Color("#a8d7a4"))
		if target is Vector2: _arrow(target,Color("#f5d274"))
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#191710"))
		draw_rect(area,Color("#263b32"))
		var dimensions:=Vector2(floor_plan["w"],floor_plan["d"])
		draw_rect(Rect2(project(-dimensions*0.5),dimensions*units()),Color("#b09a76"))
		for kind in ["walls","items"]:
			for entry in floor_plan.get(kind,[]):
				var s:=Vector2(entry["w"],entry["d"])
				draw_rect(Rect2(project(Vector2(entry["x"],entry["z"])-s*0.5),s*units()),Color("#594b3b") if kind=="walls" else Color("#80684d"))
		for spot in floor_plan.get("spots",[]):
			if spot.get("action")=="floor": _dot(Vector2(spot["x"],spot["z"]),Color("#f5d274"))
	var at: Vector2=project(focus)
	if _inside_plot(at):
		var direction:=Vector2(sin(heading),cos(heading))
		var side:=Vector2(-direction.y,direction.x)
		draw_colored_polygon(PackedVector2Array([at+direction*7,at-direction*5+side*4,at-direction*5-side*4]),Color("#f2fff8"))
	if floor_plan.is_empty():
		draw_arc(area.get_center(),_disk_radius()+2.0,0.0,TAU,64,Color("#b29960"),3.0,true)
	else:
		draw_rect(area,Color("#b29960"),false,2.0)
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
	elif event.button_index==MOUSE_BUTTON_LEFT and floor_plan.is_empty() and _inside_plot(event.position):
		destination_requested.emit(unproject(event.position))
		accept_event()

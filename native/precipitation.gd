extends Control
# Screen-space rain is deliberately presentation-only, with stable particle IDs.
var strength: float=0
var clock: float=0
var snow: bool=false
var drift: float=0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()
func update_weather(dt: float,amount: float,reduced: bool,inside: bool,quality: String,kind: String="rain",wind: Vector2=Vector2.ZERO) -> void:
	snow=kind=="snow"
	drift=wind.x
	strength=0.0 if reduced or inside or quality=="classic" else amount
	visible=strength>0.02
	if visible:
		clock+=minf(dt,0.06)
		queue_redraw()
func _draw() -> void:
	if not visible or size.x<=1 or size.y<=1: return
	var count: int=roundi((70 if snow else 125)*strength)
	for i in range(count):
		var x: float=fposmod(i*137.31+clock*(drift*85.0+float(i%7)*7.0)+sin(clock*1.2+i)*8.0,size.x+40.0)-20.0
		var y: float=fposmod(i*89.13+clock*((52.0 if snow else 620.0)+float(i%5)*(8.0 if snow else 35.0)),size.y+36.0)-18.0
		var opacity: float=(0.12+float(i%4)*0.045)*strength
		if snow:
			draw_circle(Vector2(x,y),1.0+float(i%4)*0.36,Color(0.89,0.94,1.0,opacity*2.1))
		else: draw_line(Vector2(x,y),Vector2(x-drift*10.0,y-13-float(i%5)*2),Color(0.75,0.86,0.94,opacity),1.0,true)

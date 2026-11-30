extends Control
# Screen-space rain is deliberately presentation-only, with stable particle IDs.
var strength: float=0
var clock: float=0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()
func update_weather(dt: float,amount: float,reduced: bool,inside: bool,quality: String) -> void:
	strength=0.0 if reduced or inside or quality=="classic" else amount
	visible=strength>0.02
	if visible:
		clock+=minf(dt,0.06)
		queue_redraw()
func _draw() -> void:
	if not visible or size.x<=1 or size.y<=1: return
	var count: int=roundi(95*strength)
	for i in range(count):
		var x: float=fposmod(i*137.31+clock*(105.0+float(i%7)*7.0),size.x+40.0)-20.0
		var y: float=fposmod(i*89.13+clock*(620.0+float(i%5)*35.0),size.y+36.0)-18.0
		var opacity: float=(0.12+float(i%4)*0.045)*strength
		draw_line(Vector2(x,y),Vector2(x-5-float(i%3),y-13-float(i%5)*2),Color(0.75,0.86,0.94,opacity),1.0,true)

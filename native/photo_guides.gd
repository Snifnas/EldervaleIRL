extends Control
# A composition aid, not part of the rendered scene or exported PNG.
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _draw() -> void:
	var ink:=Color(1.0,1.0,1.0,0.36)
	for part in [1.0/3.0,2.0/3.0]:
		draw_line(Vector2(size.x*part,0),Vector2(size.x*part,size.y),ink,1.0,true)
		draw_line(Vector2(0,size.y*part),Vector2(size.x,size.y*part),ink,1.0,true)
	var center: Vector2=size*0.5
	draw_line(center-Vector2(7,0),center+Vector2(7,0),ink,1.0,true)
	draw_line(center-Vector2(0,7),center+Vector2(0,7),ink,1.0,true)

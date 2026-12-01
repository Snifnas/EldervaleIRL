extends Control
# One explicitly requested, isolated native-model portrait. No gameplay or writes.
const CREATURE=preload("res://combat_creature.gd")
const UI=preload("res://interface_style.gd")
var dialog: AcceptDialog
var viewport: SubViewport
var creature: Node3D
var inspected_id: String=""
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func close_inspector() -> void:
	if is_instance_valid(dialog):
		dialog.hide()
		dialog.queue_free()
	dialog=null
	viewport=null
	creature=null
	inspected_id=""

func inspect(definition: Dictionary) -> void:
	close_inspector()
	if DisplayServer.get_name()=="headless": return
	inspected_id=str(definition.get("id",""))
	dialog=AcceptDialog.new()
	dialog.title=str(definition.get("name","Creature"))
	dialog.ok_button_text="Close"
	dialog.theme=UI.THEME
	add_child(dialog)
	dialog.confirmed.connect(close_inspector)
	dialog.canceled.connect(close_inspector)
	dialog.close_requested.connect(close_inspector)
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size=Vector2(340,350)
	dialog.add_child(stack)
	var panel:=SubViewportContainer.new()
	panel.custom_minimum_size=Vector2(320,270)
	panel.stretch=true
	stack.add_child(panel)
	viewport=SubViewport.new()
	viewport.size=Vector2i(400,340)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	panel.add_child(viewport)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#202b28")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#dce4da")
	env.environment.ambient_light_energy=0.65
	viewport.add_child(env)
	for angle in [Vector3(-35,-30,0),Vector3(-25,150,0)]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=angle
		light.light_energy=1.2
		viewport.add_child(light)
	creature=CREATURE.new()
	viewport.add_child(creature)
	if not bool(creature.call("build",definition,false)):
		panel.hide()
		UI.label(stack,"Native creature model is not available in this build.",15,UI.AMBER)
	else:
		var height: float=maxf(0.4,float(creature.get("visual_height")))
		var bounds: Vector3=creature.get("visual_size")
		var extent: float=maxf(height,maxf(bounds.x,bounds.z))
		var camera:=Camera3D.new()
		viewport.add_child(camera)
		camera.position=Vector3(extent*0.9,height*0.9,extent*2.7)
		camera.look_at(Vector3(0,height*0.48,0))
		camera.fov=38.0
		camera.current=true
		var rotate:=HSlider.new()
		rotate.min_value=-180
		rotate.max_value=180
		rotate.step=1
		stack.add_child(rotate)
		rotate.value_changed.connect(func(angle: float):
			if is_instance_valid(creature): creature.rotation_degrees.y=angle)
		UI.label(stack,"Rotate model",13,UI.MUTED)
	dialog.popup_centered()

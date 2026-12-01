extends SceneTree
# GPU-only fixture: validates actual captured pixels and lifecycle, not
# dummy renderer math. Readbacks are confined to this test script.
func _initialize() -> void:
	call_deferred("_render")

func _box(stage: Node3D,p: Vector3,size: Vector3,color: Color,layer: int=1) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=size
	node.mesh=shape
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	node.material_override=mat
	node.layers=layer
	stage.add_child(node)
	node.position=p
	return node

func _render() -> void:
	if RenderingServer.get_current_rendering_method()!="forward_plus":
		push_error("R1.3 Forward+ required")
		quit(1)
		return
	root.size=Vector2i(640,360)
	var stage:=Node3D.new()
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,0,3)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	var material:=ShaderMaterial.new()
	material.shader=preload("res://architectural_glass.gdshader")
	var engine=preload("res://planar_window_capture.gd").new()
	stage.add_child(engine)
	engine.setup(material)
	# Behind mirror plane: red should be clipped. On glass layer in front:
	# yellow should be excluded. Visible reflected target: blue.
	_box(stage,Vector3(0,0,-0.5),Vector3(2,2,0.1),Color.RED)
	_box(stage,Vector3(0,0,0.3),Vector3(2,2,0.1),Color.YELLOW,128)
	_box(stage,Vector3(0,0,2),Vector3(2,2,0.1),Color.BLUE)
	await process_frame
	engine.tick([{"point":Vector3.ZERO,"normal":Vector3.BACK,"area":1.0}],camera,Vector3.ZERO,"high")
	for i in range(6): await process_frame
	if engine.published.is_empty() or not bool(material.get_shader_parameter("planar_active")):
		push_error("R1.3 capture was not published")
		quit(1)
		return
	var frame: Image=engine.view.get_texture().get_image()
	var sample: Color=frame.get_pixel(frame.get_width()/2,frame.get_height()/2)
	if not (sample.b>sample.r+0.15 and sample.b>sample.g+0.15):
		push_error("R1.3 mirror clipping or layer isolation failed: "+str(sample))
		quit(1)
		return
	# A second capture must keep the first texture/metadata published
	# while the alternate viewport renders.
	var first: Texture2D=material.get_shader_parameter("planar_image")
	engine.next_capture=0
	engine.tick([{"point":Vector3.ZERO,"normal":Vector3.BACK,"area":1.0}],camera,Vector3.ZERO,"ultra")
	if not engine.pending or material.get_shader_parameter("planar_image")!=first or engine.slots.size()!=2:
		push_error("R1.4 published buffer changed before rendering")
		quit(1)
		return
	for i in range(6): await process_frame
	if engine.captures!=2 or engine.pending or material.get_shader_parameter("planar_image")==first:
		push_error("R1.4 alternate buffer not published")
		quit(1)
		return
	engine.next_capture=0
	engine.tick([{"point":Vector3.ZERO,"normal":Vector3.BACK,"area":1.0}],camera,Vector3.ZERO,"high")
	if not engine.pending or engine.slots.size()!=2:
		push_error("R1.4 existing capture buffer not reused")
		quit(1)
		return
	engine.stop()
	for i in range(4): await process_frame
	if engine.captures!=2 or not engine.published.is_empty():
		push_error("R1.4 cancelled capture was published")
		quit(1)
		return
	if bool(material.get_shader_parameter("planar_active")) or engine.view.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		push_error("R1.3 reflection shutdown failed")
		quit(1)
		return
	print("R1_PLANAR_RENDER_OK: ",sample)
	quit(0)

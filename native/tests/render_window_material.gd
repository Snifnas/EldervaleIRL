extends SceneTree
# Real-renderer test independent of streamed world and external assets.
func _initialize() -> void:
	call_deferred("_render")

func _sample() -> Color:
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	return image.get_pixel(image.get_width()/2,image.get_height()/2)

func _render() -> void:
	root.size=Vector2i(320,240)
	var stage:=Node3D.new()
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,0,3)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	var image:=Image.create_empty(192,96,false,Image.FORMAT_RGBA8)
	image.fill(Color(0.2,0.55,0.85,1.0))
	var material:=ShaderMaterial.new()
	material.shader=preload("res://architectural_glass.gdshader")
	material.set_shader_parameter("street_atlas",ImageTexture.create_from_image(image))
	var points:=PackedVector3Array([Vector3(-1,-1,0),Vector3(1,1,0),Vector3(1,-1,0),Vector3(-1,-1,0),Vector3(-1,1,0),Vector3(1,1,0)])
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var flags:=PackedVector2Array()
	for i in range(6):
		normals.append(Vector3.BACK)
		uv.append(Vector2.ZERO)
		flags.append(Vector2(14,1))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=flags
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var pane:=MeshInstance3D.new()
	pane.mesh=mesh
	pane.material_override=material
	stage.add_child(pane)
	material.set_shader_parameter("reflection_debug",3)
	var raw: Color=await _sample()
	material.set_shader_parameter("reflection_debug",0)
	var day: Color=await _sample()
	material.set_shader_parameter("daylight",0.0)
	var night: Color=await _sample()
	material.set_shader_parameter("reflection_debug",6)
	var face: Color=await _sample()
	if not (raw.b>raw.r+0.15 and day.b>day.r+0.03 and night.r>night.b and face.g>face.r+0.2):
		push_error("R1.2 material render mismatch: raw=%s day=%s night=%s face=%s" % [raw,day,night,face])
		quit(1)
		return
	print("R1_GLASS_RENDER_OK: ",RenderingServer.get_current_rendering_method()," ",day," ",night)
	quit(0)

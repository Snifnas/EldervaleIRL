extends SceneTree
# A bounded real renderer smoke test: exercises every material branch with
# tiny in-memory textures, without streaming the entire world or requiring RTX.
func _initialize() -> void:
	call_deferred("_render")

func _array(kind: String,count: int=16) -> Texture2DArray:
	var images: Array[Image]=[]
	for i in range(count):
		var im:=Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var t: float=0.5+0.5*sin(float(x)*0.4+float(i))*cos(float(y)*0.37)
				var col:=Color(0.25+float(i%4)*0.10,0.33+t*0.15,0.20+float(i%5)*0.08)
				if kind=="normal": col=Color(0.48+t*0.06,0.5,1.0,1.0)
				elif kind=="surface": col=Color(0.72+t*0.25,0.65,t,0.0)
				im.set_pixel(x,y,col)
		im.generate_mipmaps()
		images.append(im)
	var result:=Texture2DArray.new()
	if result.create_from_images(images)!=OK: return null
	return result

func _render() -> void:
	root.size=Vector2i(640,360)
	var land:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	var biome:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var u: float=float(x)/63.0
			var v: float=float(y)/63.0
			land.set_pixel(x,y,Color(u,1.0-v,v*0.5,0.6))
			biome.set_pixel(x,y,Color(0.32,0.24,0.16,0.17))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ground_surface.gdshader")
	mat.set_shader_parameter("land_field",ImageTexture.create_from_image(land))
	mat.set_shader_parameter("biome_field",ImageTexture.create_from_image(biome))
	mat.set_shader_parameter("has_biome_field",true)
	mat.set_shader_parameter("edge",4.0)
	var albedo: Texture2DArray=_array("albedo")
	var normal: Texture2DArray=_array("normal")
	var packed: Texture2DArray=_array("surface")
	if albedo==null or normal==null or packed==null:
		push_error("I4 fixture texture creation failed")
		quit(1)
		return
	mat.set_shader_parameter("photo_albedo",albedo)
	mat.set_shader_parameter("photo_normal",normal)
	mat.set_shader_parameter("photo_surface",packed)
	mat.set_shader_parameter("has_photos",true)
	mat.set_shader_parameter("aaa_albedo",_array("albedo",4))
	mat.set_shader_parameter("aaa_normal",_array("normal",4))
	mat.set_shader_parameter("aaa_surface",_array("surface",4))
	mat.set_shader_parameter("has_aaa",true)
	mat.set_shader_parameter("quality",1.0)
	mat.set_shader_parameter("parallax",0.038)
	mat.set_shader_parameter("wetness",0.85)
	mat.set_shader_parameter("snow_cover",0.3)
	var scene:=Node3D.new()
	root.add_child(scene)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(8.0,8.0)
	plane.subdivide_width=16
	plane.subdivide_depth=16
	var mesh:=MeshInstance3D.new()
	mesh.mesh=plane
	mesh.material_override=mat
	scene.add_child(mesh)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-58,-30,0)
	light.light_energy=1.2
	scene.add_child(light)
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.position=Vector3(0,7,5)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var frame: Image=root.get_texture().get_image()
	if frame==null or frame.get_width()<320:
		push_error("I4 fixture render unavailable")
		quit(1)
		return
	var colors: Dictionary={}
	for y in range(90,270,5):
		for x in range(160,480,5):
			var col: Color=frame.get_pixel(x,y)
			colors[col.to_html(false)]=true
	if colors.size()<30:
		push_error("I4 terrain render lacks material variation")
		quit(1)
		return
	mat.set_shader_parameter("has_aaa",false)
	for i in range(3): await process_frame
	await RenderingServer.frame_post_draw
	var legacy: Image=root.get_texture().get_image()
	var changed: int=0
	if legacy!=null:
		for y in range(90,270,5):
			for x in range(160,480,5):
				var a: Color=frame.get_pixel(x,y)
				var b: Color=legacy.get_pixel(x,y)
				if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.025: changed+=1
	if changed<12:
		push_error("AAA4 premium shader branch has no visible effect")
		quit(1)
		return
	print("AAA4_RENDER_OK: ",changed," changed sample pixels")
	print("I4_RENDER_OK: ",colors.size()," rendered colors")
	# Exercise actual world chunks and GPU-backed MultiMesh readback; never use
	# dummy-renderer values to validate visual geometry.
	if DisplayServer.get_name()=="headless":
		push_error("I4 real renderer required")
		quit(1)
		return
	root.remove_child(scene)
	scene.free()
	var source: Node3D=preload("res://source_world.gd").new()
	root.add_child(source)
	if not bool(source.call("open",{})):
		push_error("I4 real world fixture failed to open")
		quit(1)
		return
	# Load only the ground chunks in a bounded 5x5 neighbourhood; no NPCs,
	# full scene streaming or screenshot overhead for this buffer check.
	for z in range(-2,3):
		for x in range(-2,3):
			for chunk in source.get("chunks_by_cell").get(Vector2i(x,z),[]):
				if chunk["kind"]=="ground": source.call("_load_chunk",chunk)
	var checked: Dictionary=preload("res://tests/ground_art_cases.gd").check_instances(source)
	if not str(checked["error"]).is_empty():
		push_error(str(checked["error"]))
		quit(1)
		return
	print("I4_INSTANCE_RENDER_OK: ",checked["instances"]," instances in ",checked["chunks"]," actual ground chunks")
	quit(0)

extends SceneTree
# A bounded real renderer smoke test: exercises every material branch with
# tiny in-memory textures, without streaming the entire world or requiring RTX.
func _initialize() -> void:
	call_deferred("_render")

func _array(kind: String) -> Texture2DArray:
	var images: Array[Image]=[]
	for i in range(16):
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
	print("I4_RENDER_OK: ",colors.size()," rendered colors")
	quit(0)

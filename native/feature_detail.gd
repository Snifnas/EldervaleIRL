extends RefCounted
# Small local assets generated once; no runtime network or external licences.
static var smoke_texture: ImageTexture
static var drop_mesh: SphereMesh
static var cloth_meshes: Dictionary={}
static var cloth_materials: Dictionary={}

static func smoke() -> ImageTexture:
	if smoke_texture!=null: return smoke_texture
	var image:=Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	var noise:=FastNoiseLite.new()
	noise.seed=62841
	noise.frequency=0.047
	noise.fractal_octaves=4
	for y in range(128):
		for x in range(128):
			var p:=Vector2((float(x)+0.5)/64.0-1.0,(float(y)+0.5)/64.0-1.0)
			var n: float=0.5+noise.get_noise_2d(float(x),float(y))*0.5
			var edge: float=1.0-smoothstep(0.12,0.96,p.length()+0.16*(n-0.5))
			var wisps: float=0.5+noise.get_noise_2d(float(x)*1.8+33.0,float(y)*1.8-18.0)*0.5
			var a: float=edge*edge*smoothstep(0.19,0.75,n+0.12*(wisps-0.5))
			image.set_pixel(x,y,Color(1.0,1.0,1.0,a))
	smoke_texture=ImageTexture.create_from_image(image)
	return smoke_texture

static func droplet() -> SphereMesh:
	if drop_mesh==null:
		drop_mesh=SphereMesh.new()
		drop_mesh.radius=0.014
		drop_mesh.height=0.028
		drop_mesh.radial_segments=8
		drop_mesh.rings=4
	return drop_mesh

# Both ends of the top edge are fixed. Subdivisions permit actual bending,
# not rotating an entire rigid triangle or awning strip.
static func cloth(width: float,height: float,triangle: bool) -> ArrayMesh:
	var key: String="%0.4f:%0.4f:%s" % [width,height,str(triangle)]
	if cloth_meshes.has(key): return cloth_meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(8):
		for col in range(4):
			var a:=Vector2(float(col)/4.0,float(row)/8.0)
			var b:=a+Vector2(0.25,0)
			var c:=a+Vector2(0,0.125)
			var d:=a+Vector2(0.25,0.125)
			for uv in [a,c,b,b,c,d]:
				var taper: float=maxf(0.015,1.0-uv.y) if triangle else 1.0
				st.set_uv(uv)
				st.add_vertex(Vector3((uv.x-0.5)*width*taper,-uv.y*height,0.0))
	st.generate_normals()
	var mesh: ArrayMesh=st.commit()
	if cloth_meshes.size()>=48: cloth_meshes.erase(cloth_meshes.keys()[0])
	cloth_meshes[key]=mesh
	return mesh

static func fabric(tint: Color) -> ShaderMaterial:
	var key: String=tint.to_html()
	if cloth_materials.has(key): return cloth_materials[key]
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/feature_fabric.gdshader")
	mat.set_shader_parameter("tint",tint)
	cloth_materials[key]=mat
	return mat

static func smoke_position(phase: float,wind: Vector2) -> Vector3:
	var t: float=clampf(phase,0.0,1.0)
	var flow: Vector2=wind.limit_length(2.0)
	return Vector3(flow.x*t*t*1.8+sin(t*5.0)*t*0.13,0.06+t*2.15,flow.y*t*t*1.8+sin(t*7.0)*t*0.12)

static func smoke_alpha(phase: float) -> float:
	return smoothstep(0.0,0.13,phase)*(1.0-smoothstep(0.38,1.0,phase))*0.19

static func fountain_position(phase: float,angle: float) -> Vector3:
	var t: float=clampf(phase,0.0,1.0)
	return preload("res://aaa7_water.gd").jet_point(t,angle)

static func effect_distance(quality: String) -> float:
	return 14.0 if quality=="classic" else 19.0 if quality=="balanced" else 28.0 if quality in ["ultra","cinematic"] else 24.0

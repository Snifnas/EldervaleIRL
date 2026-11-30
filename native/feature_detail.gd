extends RefCounted
# Small local assets generated once; no runtime network or external licences.
static var smoke_texture: ImageTexture
static var drop_mesh: SphereMesh
static var cloth_meshes: Dictionary={}
static var cloth_materials: Dictionary={}

static func smoke() -> ImageTexture:
	if smoke_texture!=null: return smoke_texture
	var image:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var p:=Vector2((float(x)+0.5)/32.0-1.0,(float(y)+0.5)/32.0-1.0)
			var n: float=0.56+0.20*sin(p.x*11.0+p.y*7.0)+0.14*cos(p.x*19.0-p.y*13.0)+0.10*sin(p.y*26.0+p.x*4.0)
			var a: float=pow(maxf(0.0,1.0-p.length_squared()),2.0)*clampf(n,0.12,1.0)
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
	return Vector3(flow.x*t*t*1.6,0.06+t*1.45,flow.y*t*t*1.6)

static func smoke_alpha(phase: float) -> float:
	return smoothstep(0.0,0.13,phase)*(1.0-smoothstep(0.48,1.0,phase))*0.54

static func fountain_position(phase: float,angle: float) -> Vector3:
	var t: float=clampf(phase,0.0,1.0)
	var r: float=0.045+0.40*t
	return Vector3(cos(angle)*r,1.24+0.53*t-0.80*t*t,sin(angle)*r)

static func effect_distance(quality: String) -> float:
	return 14.0 if quality=="classic" else 19.0 if quality=="balanced" else 28.0 if quality in ["ultra","cinematic"] else 24.0

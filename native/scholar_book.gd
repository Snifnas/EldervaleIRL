extends RefCounted
# Real-scale three-dimensional closed textbook. The account-private cover
# is never distributed in the public repository. Optional local HD override.
const WIDTH=0.200
const HEIGHT=0.283
const DEPTH=0.028
const LOCAL_COVER="user://scholarly_shea_cover.png"
static func material(color: Color,rough: float,metal: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=rough
	m.metallic=metal
	return m

static func cover(s: Dictionary) -> Texture2D:
	var im:=Image.new()
	if FileAccess.file_exists(LOCAL_COVER):
		if im.load(LOCAL_COVER)==OK and im.get_width()<=4096 and im.get_height()<=4096 and not im.is_empty():
			im.generate_mipmaps()
			return ImageTexture.create_from_image(im)
	var encoded: String=str(s.get("scholarlyV1",{}).get("sheaCoverWebp",""))
	if encoded.is_empty() or encoded.length()>100000: return null
	var bytes: PackedByteArray=Marshalls.base64_to_raw(encoded)
	if im.load_webp_from_buffer(bytes)!=OK or im.is_empty() or im.get_width()>2048 or im.get_height()>2048: return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func box(parent: Node3D,pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=pos
	return node

static func quad(parent: Node3D,pos: Vector3,size: Vector2,rot: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=QuadMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=pos
	node.rotation=rot
	return node

static func page_material(horizontal: bool) -> StandardMaterial3D:
	var im:=Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(256):
			var k: int=y if horizontal else x
			var grain: float=float((x*13+y*7+(x*y)%17)%11)/1100.0
			var shade: float=0.90-float((k*17)%19)/500.0-grain-(0.045 if k%4==0 else 0.0)
			im.set_pixel(x,y,Color(shade,shade*0.975,shade*0.92))
	im.generate_mipmaps()
	var m:=material(Color.WHITE,0.94)
	m.albedo_texture=ImageTexture.create_from_image(im)
	return m

static func label(parent: Node3D,caption: String,pos: Vector3,rot: Vector3,pixel: float) -> void:
	var text:=Label3D.new()
	text.text=caption
	text.font_size=42
	text.pixel_size=pixel
	text.modulate=Color("#f4e8d8")
	text.outline_size=0
	text.position=pos
	text.rotation=rot
	parent.add_child(text)

static func build(s: Dictionary,stand: bool=true) -> Node3D:
	var root:=Node3D.new()
	root.name="SheaPsychiatricInterviewing"
	var board:=material(Color("#352044"),0.48)
	var edge:=material(Color("#21182c"),0.62)
	var paper:=material(Color("#e4dcc7"),0.92)
	var wood:=material(Color("#70442b"),0.64)
	var brass:=material(Color("#a98a56"),0.36,0.72)
	var book:=Node3D.new()
	root.add_child(book)
	book.position.y=0.023 if stand else 0.0
	book.rotation.x=-0.10 if stand else 0.0
	var center:=Vector3(0,HEIGHT*0.5,0)
	# Separate boards, inset paper block, rounded binding spine and joints.
	box(book,center+Vector3(0.003,0,0),Vector3(WIDTH-0.010,HEIGHT-0.007,DEPTH-0.005),paper)
	for side in [-1.0,1.0]:
		box(book,center+Vector3(0,0,side*(DEPTH*0.5-0.0015)),Vector3(WIDTH,HEIGHT,0.003),board)
		box(book,center+Vector3(-WIDTH*0.5+0.006,0,side*(DEPTH*0.5+0.0004)),Vector3(0.0017,HEIGHT-0.006,0.001),edge)
	var spine:=CylinderMesh.new()
	spine.top_radius=DEPTH*0.5
	spine.bottom_radius=DEPTH*0.5
	spine.height=HEIGHT
	spine.radial_segments=24
	spine.rings=1
	var binding:=MeshInstance3D.new()
	binding.mesh=spine
	binding.material_override=board
	book.add_child(binding)
	binding.position=center+Vector3(-WIDTH*0.5+0.006,0,0)
	binding.scale.x=0.56
	var front:=material(Color.WHITE,0.48)
	var artwork: Texture2D=cover(s)
	if artwork!=null:
		front.albedo_texture=artwork
	else:
		front.albedo_color=Color("#39254d")
	quad(book,center+Vector3(0.001,0,DEPTH*0.5+0.0002),Vector2(WIDTH-0.008,HEIGHT-0.004),Vector3.ZERO,front)
	if artwork==null: label(book,"PSYCHIATRIC\nINTERVIEWING\nShawn Christopher Shea",center+Vector3(0,0,DEPTH*0.5+0.001),Vector3.ZERO,0.00012)
	var pages_side:=page_material(false)
	var pages_top:=page_material(true)
	quad(book,center+Vector3(WIDTH*0.5-0.0019,0,0),Vector2(DEPTH-0.006,HEIGHT-0.007),Vector3(0,PI*0.5,0),pages_side)
	quad(book,Vector3(0.003,HEIGHT-0.0034,0),Vector2(WIDTH-0.010,DEPTH-0.006),Vector3(-PI*0.5,0,0),pages_top)
	quad(book,Vector3(0.003,0.0034,0),Vector2(WIDTH-0.010,DEPTH-0.006),Vector3(PI*0.5,0,0),pages_top)
	# Reconstructed spine and back, not claimed as scans.
	label(book,"PSYCHIATRIC INTERVIEWING  ·  SHEA",center+Vector3(-WIDTH*0.5-0.002,0,0),Vector3(0,-PI*0.5,PI*0.5),0.000115)
	label(book,"THIRD EDITION\nSHAWN CHRISTOPHER SHEA",center+Vector3(0,0,-DEPTH*0.5-0.0005),Vector3(0,PI,0),0.00011)
	if stand:
		box(root,Vector3(0,0.008,0),Vector3(0.245,0.016,0.110),wood)
		box(root,Vector3(0,0.024,0.030),Vector3(0.225,0.017,0.012),wood)
		box(root,Vector3(0,0.019,0.037),Vector3(0.16,0.010,0.003),brass)
		for x in [-0.073,0.073]:
			var brace:=box(root,Vector3(x,0.075,-0.034),Vector3(0.012,0.125,0.012),wood)
			brace.rotation.x=-0.13
	return root

static func inspector(parent: Control,s: Dictionary) -> void:
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(260,240)
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.stretch=true
	parent.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var model: Node3D=build(s,false)
	vp.add_child(model)
	model.rotation.y=0.20
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#27222c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e2d6e8")
	env.ambient_light_energy=0.70
	world.environment=env
	vp.add_child(world)
	var lamp:=DirectionalLight3D.new()
	lamp.light_color=Color("#fff0dc")
	lamp.light_energy=1.15
	vp.add_child(lamp)
	lamp.rotation_degrees=Vector3(-35,-35,0)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0.24,0.25,0.70)
	camera.look_at(Vector3(0,HEIGHT*0.5,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.37
	camera.current=true
	var rotate:=HSlider.new()
	rotate.min_value=-180
	rotate.max_value=180
	rotate.step=1
	rotate.value=12
	rotate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(rotate)
	var redraw:=func(): vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.resized.connect(redraw)
	host.visibility_changed.connect(func():
		if host.is_visible_in_tree(): redraw.call())
	rotate.value_changed.connect(func(value: float):
		model.rotation.y=deg_to_rad(value)
		redraw.call())

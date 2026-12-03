extends RefCounted
# SL3: edition-scale paperback, built once and instanced using cached resources.
# X width, Y height, Z thickness; no cover assets distributed with the game.
const C=preload("res://sublime_catalog.gd")
const S=preload("res://scholar_book.gd")
const RENDER=preload("res://scholarly_render.gd")
static var _import_revision: int=0
const WIDTH=0.153
const HEIGHT=0.234
const DEPTH=0.048
const ISBN="9781788168298"
const SOURCE="Profile Books export paperback · ISBN "+ISBN
const ART_SOURCE="Viking ebook cover or your own edition scans"
const FACE_PATHS={"front":"user://scholarly_greene_front.png","spine":"user://scholarly_greene_spine.png","back":"user://scholarly_greene_back.png"}
const COVER_THICKNESS=0.00055
const SPINE_RADIUS=0.0045
const JOIN=-WIDTH*0.5+SPINE_RADIUS
static var _meshes: Dictionary={}
static var _materials: Dictionary={}
static var _texture_cache: Dictionary={}
static var _texture_keys: Dictionary={}

static func dimensions() -> Vector3:
	return Vector3(WIDTH,HEIGHT,DEPTH)

static func texture_signature() -> String:
	var keys:=PackedStringArray()
	for face in FACE_PATHS:
		var path: String=FACE_PATHS[face]
		keys.append(str(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else "missing")
	return ":".join(keys)+":"+str(_import_revision)

static func _valid_image(im: Image,face: String) -> bool:
	if im==null or im.is_empty() or im.get_width()>4096 or im.get_height()>4096 or im.get_width()<32 or im.get_height()<64: return false
	var ratio: float=float(im.get_width())/float(im.get_height())
	return ratio>=0.10 and ratio<=0.38 if face=="spine" else ratio>=0.48 and ratio<=0.82

static func import_face(face: String,path: String) -> bool:
	if not FACE_PATHS.has(face) or not FileAccess.file_exists(path): return false
	var input: FileAccess=FileAccess.open(path,FileAccess.READ)
	if input==null or input.get_length()>16*1024*1024: return false
	input.close()
	var im:=Image.new()
	if im.load(path)!=OK or not _valid_image(im,face): return false
	im.convert(Image.FORMAT_RGB8)
	if im.save_png(FACE_PATHS[face])!=OK: return false
	_import_revision+=1
	_texture_keys.erase(face)
	_texture_cache.erase(face)
	_materials.erase("face:"+face)
	return true

static func _texture(face: String) -> Texture2D:
	var path: String=FACE_PATHS[face]
	var key: String=str(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else "missing"
	if _texture_keys.get(face,"")!=key:
		_texture_keys[face]=key
		_texture_cache.erase(face)
		_materials.erase("face:"+face)
		if key!="missing":
			var file: FileAccess=FileAccess.open(path,FileAccess.READ)
			if file!=null and file.get_length()<=16*1024*1024:
				var im:=Image.new()
				if im.load(path)==OK and _valid_image(im,face):
					_texture_cache[face]=RENDER.texture(im,RENDER.SPINE_LONG_EDGE if face=="spine" else RENDER.COVER_LONG_EDGE)
	return _texture_cache.get(face)

static func _plain(key: String,color: Color,rough: float,metal: float=0.0) -> StandardMaterial3D:
	if not _materials.has(key): _materials[key]=S.material(color,rough,metal)
	return _materials[key]

static func _face_mat(face: String) -> StandardMaterial3D:
	var tex: Texture2D=_texture(face)
	var key: String="face:"+face
	if not _materials.has(key):
		var mat: StandardMaterial3D=S.material(Color.WHITE if tex!=null else Color("#e8e4d8"),0.54)
		mat.albedo_texture=tex
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[key]=mat
	return _materials[key]

static func _page_mat() -> StandardMaterial3D:
	if _materials.has("pages"): return _materials["pages"]
	# 352 very fine leaf grooves (704 printed pages in the dimensions listing).
	# One shared mipmapped texture; avoids hundreds of geometry strips.
	var image:=Image.create(2048,32,false,Image.FORMAT_RGB8)
	for x in range(2048):
		var t: float=float(x)*352.0/2048.0
		var line: float=pow(1.0-absf(2.0*fmod(t,1.0)-1.0),5.0)
		var grain: float=float(posmod(x*31,17))/1200.0
		for y in range(32):
			var shade: float=0.94-line*0.075-grain-float(posmod(x*7+y*13,19))/1600.0
			image.set_pixel(x,y,Color(shade,shade*0.974,shade*0.924))
	image.generate_mipmaps()
	var mat: StandardMaterial3D=S.material(Color.WHITE,0.93)
	mat.albedo_texture=ImageTexture.create_from_image(image)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials["pages"]=mat
	return mat

static func _vertex(st: SurfaceTool,p: Vector3,n: Vector3,uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)

static func _quad(st: SurfaceTool,p: Array,n: Vector3,uv: Array) -> void:
	# Godot's front face winding is clockwise.
	for i in [0,1,2,0,2,3]: _vertex(st,p[i],n,uv[i])

static func _cover_mesh(side: float) -> ArrayMesh:
	var key: String="front_mesh" if side>0.0 else "back_mesh"
	if _meshes.has(key): return _meshes[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Thin, flexible cover, subtly curled inward at the fore edge.
	for i in range(12):
		var a: float=float(i)/12.0
		var b: float=float(i+1)/12.0
		var xa: float=lerpf(JOIN,WIDTH*0.5,a)
		var xb: float=lerpf(JOIN,WIDTH*0.5,b)
		var za: float=side*(DEPTH*0.5-0.00065*pow(a,9.0))
		var zb: float=side*(DEPTH*0.5-0.00065*pow(b,9.0))
		var n:=Vector3(0,0,side)
		if side>0.0:
			_quad(st,[Vector3(xa,0,za),Vector3(xa,HEIGHT,za),Vector3(xb,HEIGHT,zb),Vector3(xb,0,zb)],n,[Vector2(a,1),Vector2(a,0),Vector2(b,0),Vector2(b,1)])
		else:
			_quad(st,[Vector3(xb,0,zb),Vector3(xb,HEIGHT,zb),Vector3(xa,HEIGHT,za),Vector3(xa,0,za)],n,[Vector2(1-b,1),Vector2(1-b,0),Vector2(1-a,0),Vector2(1-a,1)])
	_meshes[key]=st.commit()
	return _meshes[key]

static func _spine_mesh() -> ArrayMesh:
	if _meshes.has("spine"): return _meshes["spine"]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(32):
		var a: float=PI*float(i)/32.0
		var b: float=PI*float(i+1)/32.0
		var xa: float=JOIN-SPINE_RADIUS*sin(a)
		var xb: float=JOIN-SPINE_RADIUS*sin(b)
		var za: float=DEPTH*0.5*cos(a)
		var zb: float=DEPTH*0.5*cos(b)
		var na:=Vector3(-sin(a)/SPINE_RADIUS,0,cos(a)/(DEPTH*0.5)).normalized()
		var nb:=Vector3(-sin(b)/SPINE_RADIUS,0,cos(b)/(DEPTH*0.5)).normalized()
		var u: float=float(i)/32.0
		var v: float=float(i+1)/32.0
		# From front toward back; outward normals are smooth across the binding.
		_vertex(st,Vector3(xa,0,za),na,Vector2(1-u,1))
		_vertex(st,Vector3(xb,0,zb),nb,Vector2(1-v,1))
		_vertex(st,Vector3(xb,HEIGHT,zb),nb,Vector2(1-v,0))
		_vertex(st,Vector3(xa,0,za),na,Vector2(1-u,1))
		_vertex(st,Vector3(xb,HEIGHT,zb),nb,Vector2(1-v,0))
		_vertex(st,Vector3(xa,HEIGHT,za),na,Vector2(1-u,0))
	_meshes["spine"]=st.commit()
	return _meshes["spine"]

static func _binding_ends() -> ArrayMesh:
	if _meshes.has("binding_ends"): return _meshes["binding_ends"]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for end in [0.0,HEIGHT]:
		var n:=Vector3.UP if end>0.0 else Vector3.DOWN
		for i in range(32):
			var a: float=PI*float(i)/32.0
			var b: float=PI*float(i+1)/32.0
			var p:=Vector3(JOIN-SPINE_RADIUS*sin(a),end,DEPTH*0.5*cos(a))
			var q:=Vector3(JOIN-SPINE_RADIUS*sin(b),end,DEPTH*0.5*cos(b))
			var center:=Vector3(JOIN,end,0)
			for point in ([center,p,q] if end>0.0 else [center,q,p]):
				_vertex(st,point,n,Vector2.ZERO)
	_meshes["binding_ends"]=st.commit()
	return _meshes["binding_ends"]

static func _part(root: Node3D,part_name: String,mesh: Mesh,mat: Material,at: Vector3=Vector3.ZERO,rotation: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=part_name
	node.mesh=mesh
	node.material_override=mat
	node.position=at
	node.rotation=rotation
	root.add_child(node)
	return node

static func _box(root: Node3D,part_name: String,size: Vector3,at: Vector3,mat: Material) -> MeshInstance3D:
	var key: String="box:"+str(size)
	if not _meshes.has(key):
		var mesh:=BoxMesh.new()
		mesh.size=size
		_meshes[key]=mesh
	return _part(root,part_name,_meshes[key],mat,at)

static func _page_edges(root: Node3D) -> void:
	var w: float=WIDTH-SPINE_RADIUS-0.0016
	var h: float=HEIGHT-0.0016
	var d: float=DEPTH-2.0*COVER_THICKNESS-0.0005
	var mid: float=JOIN+w*0.5
	var mat: StandardMaterial3D=_page_mat()
	var paper: StandardMaterial3D=_plain("paper",Color("#e6dfce"),0.93)
	_box(root,"PaperBlock",Vector3(w,h,d),Vector3(mid,HEIGHT*0.5,0),paper)
	# Face quads offset only 0.08 mm from the page block to prevent z-fighting.
	var key: String="page_fore"
	if not _meshes.has(key):
		var m:=QuadMesh.new()
		m.size=Vector2(d,h)
		_meshes[key]=m
	_part(root,"ForeEdge",_meshes[key],mat,Vector3(JOIN+w+0.00008,HEIGHT*0.5,0),Vector3(0,PI*0.5,0))
	key="page_ends"
	if not _meshes.has(key):
		var m:=QuadMesh.new()
		m.size=Vector2(d,w)
		_meshes[key]=m
	_part(root,"HeadEdge",_meshes[key],mat,Vector3(mid,HEIGHT-0.00072,0),Vector3(-PI*0.5,0,PI*0.5))
	_part(root,"TailEdge",_meshes[key],mat,Vector3(mid,0.00072,0),Vector3(PI*0.5,0,PI*0.5))

static func _fallback(root: Node3D,face: String) -> void:
	# Typographic identification only; not a facsimile or a fabricated scan.
	var label:=Label3D.new()
	label.name="Reconstructed_"+face
	label.font_size=42
	label.outline_size=0
	label.modulate=Color("#35446f")
	label.no_depth_test=false
	match face:
		"front":
			label.text="THE LAW OF THE SUBLIME\n\nROBERT GREENE"
			label.position=Vector3(0,HEIGHT*0.55,DEPTH*0.5+0.0003)
			label.pixel_size=0.000075
		"back":
			label.text="ROBERT GREENE\n\nTHE LAW OF THE SUBLIME\n\nPaperback · "+ISBN
			label.position=Vector3(0,HEIGHT*0.5,-DEPTH*0.5-0.0003)
			label.rotation.y=PI
			label.pixel_size=0.000075
		"spine":
			label.text="THE LAW OF THE SUBLIME · ROBERT GREENE"
			label.position=Vector3(-WIDTH*0.5-0.0003,HEIGHT*0.5,0)
			label.rotation=Vector3(0,-PI*0.5,PI*0.5)
			label.pixel_size=0.000070
	root.add_child(label)

static func build(s: Dictionary,stand: bool=true) -> Node3D:
	var root:=Node3D.new()
	root.name="GreeneLawOfTheSublime"
	if not C.earned(s): return root
	var book:=Node3D.new()
	book.name="Paperback"
	root.add_child(book)
	book.position.y=0.018 if stand else 0.0
	book.rotation.x=-0.08 if stand else 0.0
	_page_edges(book)
	_part(book,"BindingEnds",_binding_ends(),_plain("binding_end",Color("#d5c9b0"),0.84))
	for face in ["front","back","spine"]:
		var mesh: Mesh=_spine_mesh() if face=="spine" else _cover_mesh(1.0 if face=="front" else -1.0)
		_part(book,face.capitalize()+"Cover",mesh,_face_mat(face))
		if _texture(face)==null: _fallback(book,face)
	if stand:
		var wood: StandardMaterial3D=_plain("stand_wood",Color("#68462e"),0.65)
		var brass: StandardMaterial3D=_plain("stand_brass",Color("#a88b53"),0.35,0.75)
		_box(root,"StandBase",Vector3(0.180,0.014,0.095),Vector3(0,0.007,0),wood)
		_box(root,"StandLip",Vector3(0.172,0.012,0.008),Vector3(0,0.018,0.034),wood)
		_box(root,"StandInset",Vector3(0.110,0.006,0.0015),Vector3(0,0.017,0.039),brass)
		for x in [-0.052,0.052]:
			var brace: MeshInstance3D=_box(root,"StandBrace",Vector3(0.009,0.105,0.010),Vector3(x,0.065,-0.032),wood)
			brace.rotation.x=-0.08
	return root

static func inspector(parent: Control,s: Dictionary) -> void:
	if not C.earned(s): return
	var container:=VBoxContainer.new()
	parent.add_child(container)
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(280,280)
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.stretch=true
	container.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var pivot:=Node3D.new()
	vp.add_child(pivot)
	var model: Node3D=build(s,false)
	pivot.add_child(model)
	model.position.y=-HEIGHT*0.5
	pivot.rotation_degrees.y=18
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#24262c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e6e5df")
	env.ambient_light_energy=0.68
	world.environment=env
	vp.add_child(world)
	var lamp:=DirectionalLight3D.new()
	lamp.light_color=Color("#fff0dd")
	lamp.light_energy=1.25
	lamp.rotation_degrees=Vector3(-35,-35,0)
	vp.add_child(lamp)
	var fill:=DirectionalLight3D.new()
	fill.light_color=Color("#dce8ff")
	fill.light_energy=0.35
	fill.rotation_degrees=Vector3(-20,145,0)
	vp.add_child(fill)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0,0,0.7)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.32
	camera.current=true
	var redraw: Callable=preload("res://scholarly_render.gd").attach(host,vp)
	var rotation:=HSlider.new()
	rotation.min_value=-180
	rotation.max_value=180
	rotation.step=1
	rotation.value=18
	rotation.tooltip_text="Rotate to inspect front, back and spine"
	container.add_child(rotation)
	rotation.value_changed.connect(func(value: float):
		pivot.rotation_degrees.y=value
		redraw.call())
	var zoom:=HSlider.new()
	zoom.min_value=0.7
	zoom.max_value=1.7
	zoom.step=0.05
	zoom.value=1.0
	zoom.tooltip_text="Zoom"
	container.add_child(zoom)
	zoom.value_changed.connect(func(value: float):
		camera.size=0.32/value
		redraw.call())
	var status:=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	container.add_child(status)
	var update_status:=func():
		var present:=PackedStringArray()
		for face in FACE_PATHS:
			if _texture(face)!=null: present.append(face)
		status.text="Private artwork: "+(", ".join(present) if not present.is_empty() else "none installed")+". Missing faces use reconstructed identification."
	update_status.call()
	var import_row:=HFlowContainer.new()
	container.add_child(import_row)
	for face in ["front","spine","back"]:
		var button:=Button.new()
		button.text="Import "+face
		import_row.add_child(button)
		button.pressed.connect(func():
			var dialog:=FileDialog.new()
			dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
			dialog.access=FileDialog.ACCESS_FILESYSTEM
			dialog.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; Image files"])
			container.add_child(dialog)
			dialog.file_selected.connect(func(path: String):
				if import_face(face,path):
					for child in pivot.get_children():
						pivot.remove_child(child)
						child.queue_free()
					var replacement: Node3D=build(s,false)
					pivot.add_child(replacement)
					replacement.position.y=-HEIGHT*0.5
					update_status.call()
					redraw.call()
				else: status.text="Image rejected: check format, dimensions and file size."
				dialog.queue_free())
			dialog.canceled.connect(dialog.queue_free)
			dialog.popup_centered_ratio(0.7))

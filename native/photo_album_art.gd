extends RefCounted
# PA3/PA5. Static cottage furnishing; no viewport, polling or per-frame updates.
const BOOK=preload("res://scholar_book.gd")
const SITE=preload("res://record_player.gd")
static var mats: Dictionary={}

static func _mat(key: String,tint: Color,rough: float,metal: float=0.0) -> Material:
	if not mats.has(key): mats[key]=BOOK.material(tint,rough,metal)
	return mats[key]

static func placement(plan: Dictionary) -> Dictionary:
	return SITE.site(plan)

static func build(site: Dictionary) -> Node3D:
	var root:=Node3D.new()
	root.name="PhotographersChronicle"
	var p: Vector2=site["position"]
	root.position=Vector3(p.x,0,p.y)
	root.rotation.y=float(site["rotation"])
	var wood: Material=_mat("wood",Color("#624530"),0.84)
	var trim: Material=_mat("trim",Color("#302319"),0.80)
	var leather: Material=_mat("leather",Color("#47382c"),0.88)
	var brass: Material=_mat("brass",Color("#b28a4b"),0.53,0.64)
	var paper: Material=_mat("mat",Color("#d3c09d"),0.95)
	BOOK.box(root,Vector3(0,0.79,0),Vector3(0.82,0.07,0.54),wood)
	for x in [-0.34,0.34]:
		for z in [-0.20,0.20]: BOOK.box(root,Vector3(x,0.365,z),Vector3(0.055,0.73,0.055),wood)
		BOOK.box(root,Vector3(x,0.22,0),Vector3(0.035,0.045,0.39),trim)
	var album:=Node3D.new()
	root.add_child(album)
	album.position=Vector3(0,0.83,0)
	album.rotation.y=-0.08
	BOOK.box(album,Vector3(0,0.006,0),Vector3(0.36,0.012,0.33),leather)
	BOOK.box(album,Vector3(0.008,0.035,0),Vector3(0.335,0.046,0.306),paper)
	BOOK.box(album,Vector3(0,0.066,0),Vector3(0.36,0.012,0.33),leather)
	BOOK.box(album,Vector3(-0.174,0.036,0),Vector3(0.014,0.072,0.33),trim)
	for x in [-0.164,0.164]:
		for z in [-0.15,0.15]: BOOK.box(album,Vector3(x,0.075,z),Vector3(0.025,0.006,0.025),brass)
	BOOK.label(album,"PHOTOGRAPHER'S\nCHRONICLE",Vector3(0,0.078,0),Vector3(-PI/2,0,0),0.00072)
	# Four small frames on a dedicated backboard; never displace another wall furnishing.
	BOOK.box(root,Vector3(0,1.43,-0.25),Vector3(0.82,0.84,0.055),wood)
	for i in range(4):
		var x: float=-0.20 if i%2==0 else 0.20
		var y: float=1.61 if i<2 else 1.24
		var frame:=Node3D.new()
		frame.name="Frame"+str(i+1)
		frame.position=Vector3(x,y,-0.214)
		root.add_child(frame)
		BOOK.box(frame,Vector3.ZERO,Vector3(0.34,0.30,0.035),trim)
		BOOK.box(frame,Vector3(0,0,0.019),Vector3(0.30,0.26,0.009),paper)
		var plane:=QuadMesh.new()
		plane.size=Vector2(0.27,0.23)
		var photo:=MeshInstance3D.new()
		photo.name="Photo"
		photo.mesh=plane
		photo.position.z=0.027
		photo.hide()
		frame.add_child(photo)
	return root

static func set_frame(root: Node3D,slot: int,image: Image) -> void:
	if not is_instance_valid(root) or slot<1 or slot>4: return
	var photo: MeshInstance3D=root.get_node_or_null("Frame"+str(slot)+"/Photo")
	if photo==null: return
	photo.hide()
	photo.material_override=null
	if image==null or image.is_empty(): return
	var ratio: float=float(image.get_width())/float(image.get_height())
	var size:=Vector2(minf(0.27,0.23*ratio),minf(0.23,0.27/ratio))
	var mesh:=QuadMesh.new()
	mesh.size=size
	photo.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(image)
	mat.roughness=0.95
	photo.material_override=mat
	photo.show()

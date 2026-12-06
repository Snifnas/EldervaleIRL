extends RefCounted
# Compact writing desk with a closed leather manuscript. Reuses cached meshes
# and page material; no viewport, process callback or live text texture.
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
	root.name="WritersGrimoireDesk"
	var p: Vector2=site["position"]
	root.position=Vector3(p.x,0,p.y)
	root.rotation.y=float(site["rotation"])
	var wood: Material=_mat("wood",Color("#624530"),0.87)
	var edge: Material=_mat("edge",Color("#3a281e"),0.82)
	var leather: Material=_mat("leather",Color("#543323"),0.89)
	var brass: Material=_mat("brass",Color("#ab8550"),0.53,0.64)
	BOOK.box(root,Vector3(0,0.79,0),Vector3(0.82,0.07,0.54),wood)
	BOOK.box(root,Vector3(0,0.745,0),Vector3(0.78,0.025,0.50),edge)
	for x in [-0.34,0.34]:
		for z in [-0.20,0.20]:
			BOOK.box(root,Vector3(x,0.365,z),Vector3(0.055,0.73,0.055),wood)
		BOOK.box(root,Vector3(x,0.22,0),Vector3(0.035,0.045,0.39),edge)
	BOOK.box(root,Vector3(0,0.64,-0.23),Vector3(0.70,0.17,0.045),wood)
	var volume:=Node3D.new()
	root.add_child(volume)
	volume.position=Vector3(0.04,0.827,0)
	volume.rotation.y=0.10
	BOOK.box(volume,Vector3(0,0.004,0),Vector3(0.25,0.008,0.33),leather)
	BOOK.box(volume,Vector3(0.004,0.029,0),Vector3(0.234,0.042,0.313),BOOK.page_material(true))
	BOOK.box(volume,Vector3(0,0.054,0),Vector3(0.25,0.008,0.33),leather)
	BOOK.box(volume,Vector3(-0.122,0.029,0),Vector3(0.012,0.058,0.33),leather)
	for x in [-0.111,0.111]:
		for z in [-0.151,0.151]:
			BOOK.box(volume,Vector3(x,0.060,z),Vector3(0.023,0.004,0.023),brass)
	for z in [-0.10,0.10]:
		BOOK.box(volume,Vector3(-0.124,0.029,z),Vector3(0.015,0.061,0.014),edge)
	BOOK.label(volume,"WRITER'S\nGRIMOIRE",Vector3(0,0.061,0),Vector3(-PI/2,0,0),0.00072)
	return root

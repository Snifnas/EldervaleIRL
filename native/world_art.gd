extends RefCounted
const ROOT = "res://assets/art/"
const HF_ARTIST=preload("res://hf_artist_models.gd")
const ARCH=preload("res://hf2_architecture_assets.gd")
const FRONTIER_ARCH={
	"FrontierHearth":["small_chimneyhearth",""],
	"FrontierWall":["fort","modular_fort_01_wall_thin_straight_04"],
	"FrontierGate":["fort","modular_fort_01_wall_thin_gate_01"]
}
static func frontier_mesh(id: String) -> ArrayMesh:
	if not FRONTIER_ARCH.has(id): return null
	var spec: Array=FRONTIER_ARCH[id]
	return ARCH.source(spec[0],spec[1])
static var cache: Dictionary = {}
static func place(parent: Node3D,id: String,p: Vector3,width: float,angle: float,tint: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position=p
	root.rotation.y=angle
	if FRONTIER_ARCH.has(id):
		var source: ArrayMesh=frontier_mesh(id)
		if source==null: return root
		var b: AABB=source.get_aabb()
		var extent: float=maxf(b.size.x,b.size.z)
		if not HF_ARTIST.valid_box(b) or extent<=0.001: return root
		var factor: float=width/extent
		var art:=MeshInstance3D.new()
		art.mesh=source
		art.scale=Vector3.ONE*factor
		art.position=Vector3(-b.get_center().x*factor,-b.position.y*factor,-b.get_center().z*factor)
		art.set_meta("hf2_artist_authored",true)
		root.add_child(art)
		return root
	var packed: PackedScene=HF_ARTIST.for_prop(id)
	if packed==null:
		if not cache.has(id):
			var path: String=ROOT+id+".glb"
			cache[id]=load(path) if ResourceLoader.exists(path) else null
		packed=cache.get(id)
	if packed==null:
		return root
	var model: Node3D=packed.instantiate() as Node3D
	if model==null: return root
	var box: AABB=HF_ARTIST.bounds(model,true)
	if not HF_ARTIST.valid_box(box):
		model.free()
		return root
	var factor: float=width/maxf(box.size.x,box.size.z)
	if not is_finite(factor) or factor<=0.0:
		model.free()
		return root
	var fit:=Node3D.new()
	fit.scale=Vector3.ONE*factor
	fit.position=Vector3(-box.get_center().x*factor,-box.position.y*factor,-box.get_center().z*factor)
	root.add_child(fit)
	fit.add_child(model)
	return root

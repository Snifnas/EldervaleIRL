extends RefCounted
const ROOT = "res://assets/art/"
const HF_ARTIST=preload("res://hf_artist_models.gd")
static var cache: Dictionary = {}
static func place(parent: Node3D,id: String,p: Vector3,width: float,angle: float,tint: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position=p
	root.rotation.y=angle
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

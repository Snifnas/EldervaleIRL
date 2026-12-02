extends RefCounted
const ROOT = "res://assets/art/"
const HF_ARTIST=preload("res://hf_artist_models.gd")
static var cache: Dictionary = {}
static func place(parent: Node3D,id: String,p: Vector3,width: float,angle: float,tint: Color) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position=p
	root.rotation.y=angle
	if not cache.has(id):
		var path: String = ROOT+id+".glb"
		cache[id]=load(path)
	var packed: PackedScene = HF_ARTIST.for_prop(id)
	if packed==null: packed=cache.get(id)
	if packed==null:
		return root
	var model := packed.instantiate() as Node3D
	root.add_child(model)
	var bounds := AABB()
	var found := false
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var box: AABB = (root.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
	if found:
		var factor: float = width/maxf(maxf(bounds.size.x,bounds.size.z),0.01)
		model.scale*=factor
		model.position=Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-bounds.get_center().z*factor)
	return root

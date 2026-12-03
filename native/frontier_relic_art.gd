extends RefCounted
# Authored original-model replicas, uniformly scaled from measured bounds.
const RELICS=preload("res://frontier_relics.gd")
const HF=preload("res://hf_artist_models.gd")
const ART=preload("res://world_art.gd")
static func place(parent: Node3D,id: String,point: Vector3,angle: float,scale_multiplier: float=1.0) -> Node3D:
	var row: Dictionary=RELICS.definition(id)
	if row.is_empty() or not is_finite(scale_multiplier) or scale_multiplier<=0.0: return null
	var width: float=float(row["width"])*scale_multiplier
	var root: Node3D
	if row.has("model"):
		root=ART.place(parent,row["model"],point,width,angle,Color.WHITE)
		if root.get_child_count()==0:
			root.queue_free()
			return null
	else:
		var packed: PackedScene=HF.scene_for(row["artist"])
		if packed==null: return null
		var model: Node3D=packed.instantiate() as Node3D
		if model==null: return null
		var bounds: AABB=HF.bounds(model,true)
		if not HF.valid_box(bounds):
			model.free()
			return null
		var factor: float=width/maxf(bounds.size.x,bounds.size.z)
		if not is_finite(factor) or factor<=0.0:
			model.free()
			return null
		# Cap vertical size as well, so lanterns fit the existing display shelf.
		factor=minf(factor,0.27*scale_multiplier/bounds.size.y)
		root=Node3D.new()
		parent.add_child(root)
		root.position=point
		root.rotation.y=angle
		var fit:=Node3D.new()
		fit.scale=Vector3.ONE*factor
		fit.position=Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-bounds.get_center().z*factor)
		root.add_child(fit)
		fit.add_child(model)
	root.set_meta("frontier_relic",id)
	return root

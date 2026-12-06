extends SceneTree
const ART=preload("res://ec3_accessories.gd")
func _initialize() -> void:
	var nodes: Array[Node3D]=[]
	for name in ART.NECK: nodes.append(ART.necklace(name,PackedVector3Array(),Color("#78a6b0"),true))
	for name in ART.RINGS: nodes.append(ART.ring(name,Color("#8d7cb9"),0.010))
	for name in ART.WAIST: nodes.append(ART.waist(name,PackedVector3Array(),false))
	nodes.append(ART.headphones(1.0,1.0,Color("#857596")))
	var names: Dictionary={}
	for n in nodes:
		assert(n!=null and n.get_child_count()>=3 and n.get_child_count()<=8)
		assert(not names.has(n.name))
		names[n.name]=true
		for child in n.get_children():
			var p:=child as MeshInstance3D
			assert(p!=null and p.mesh!=null and p.mesh.get_aabb().size.length()>0.001)
			assert(p.material_override is StandardMaterial3D)
		n.free()
	assert(ART.necklace("Unknown",PackedVector3Array(),Color.WHITE,false)==null)
	assert(ART.ring("Unknown",Color.WHITE,0.01)==null)
	assert(ART.waist("Unknown",PackedVector3Array(),false)==null)
	print("EC3_ACCESSORIES_OK")
	quit()

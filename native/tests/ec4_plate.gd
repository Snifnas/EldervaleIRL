extends SceneTree
const ART=preload("res://ec4_plate.gd")
func _initialize() -> void:
	var sizes: Dictionary={}
	for family in ART.PROFILES:
		assert(ART.profile(family+" full helm","head")==family)
		assert(ART.profile(family+" platebody","body")==family)
		var nodes: Array[Node3D]=[ART.helmet(family),ART.torso(family)]
		for kind in ["Pauldron","Vambrace","Cuisses","Greave","Knee","Boot"]: nodes.append(ART.limb(family,kind,0.25))
		var vertices: int=0
		for n in nodes:
			assert(n.get_child_count()>0 and n.get_child_count()<20)
			for child in n.get_children():
				var p:=child as MeshInstance3D
				assert(p!=null and p.mesh!=null and p.mesh.get_aabb().size.length()>0.02 and p.mesh.get_aabb().size.length()<1.0)
				assert(p.material_override is StandardMaterial3D)
				if p.mesh is ArrayMesh: vertices+=p.mesh.surface_get_array_len(0)
			n.free()
		sizes[family]=vertices
		assert(vertices>1000 and vertices<30000)
	assert(sizes["Iron"]!=sizes["Rune"])
	assert(ART.point(Vector4(0.15,0,0.12,0.12),0.0,0.023).z>ART.point(Vector4(0.15,0,0.12,0.12),0.0,0.006).z)
	assert(ART.finish("Rune","#ff0000").albedo_color==Color("#ff0000"))
	assert(ART.profile("Unknown platebody","body").is_empty())
	print("EC4_PLATE_OK")
	quit()

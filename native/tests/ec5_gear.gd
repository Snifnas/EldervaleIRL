extends SceneTree
const GEAR=preload("res://ec5_gear.gd")
func _initialize() -> void:
	var meshes: Dictionary={}
	for name in GEAR.ITEMS:
		var mesh: ArrayMesh=GEAR.gear_mesh(name)
		assert(mesh!=null and mesh.get_surface_count()>2 and mesh.get_surface_count()<32)
		assert(mesh.get_aabb().size.length()>0.1 and mesh.get_aabb().size.length()<2.0)
		assert(mesh==GEAR.gear_mesh(name))
		if GEAR.ITEMS[name][1] in ["sword","scimitar","staff","resonance"]:
			assert(mesh.get_aabb().position.y<0 and mesh.get_aabb().end.y>0.6)
		for s in range(mesh.get_surface_count()):
			assert(mesh.surface_get_material(s) is StandardMaterial3D)
		meshes[name]=mesh
	assert(meshes["Rune sword"]!=meshes["Dragon sword"])
	assert(meshes["Dragon scimitar"].get_aabb().size.x>meshes["Dragon sword"].get_aabb().size.x)
	for kind in GEAR.TROPHIES:
		for prefix in ["","Rare "]:
			var n: String=prefix+kind+" trophy"
			var mesh: ArrayMesh=GEAR.trophy_mesh(n)
			assert(mesh!=null and mesh.get_aabb().size.y>0.05 and mesh.get_aabb().size.y<0.25)
			assert(GEAR.trophy_kind(n)==kind)
	assert(GEAR.build("unknown")==null and GEAR.trophy_kind("Rare fake trophy").is_empty())
	var node: MeshInstance3D=GEAR.build("Rune sword")
	assert(node.mesh==meshes["Rune sword"])
	node.free()
	print("EC5_GEAR_OK")
	quit()

extends RefCounted
# Presentation-only: never add blockers, doors or quest sites.
const PBR=preload("res://pbr_library.gd")
const PALETTE=[
	["timber","#9a7958"],["timber","#674c36"],["timber","#c1a17a"],
	["stone_wall","#a39d8b"],["plaster","#c4b8a1"],["clay_roof","#a47a61"],
	["floorboards","#af9579"],["cobble","#a99d88"],["cobble","#969587"],
	["cobble","#979384"],["cobble","#b3a995"],["cobble","#8f9388"],
	["linen","#9d5a4f"],["linen","#657f83"],["linen","#9d8c50"],["linen","#78668a"],["linen","#55745d"],["linen","#c2a876"]
]
static var materials: Dictionary={}
static func classify(color: Color,section: String,source_name: String,metal: float) -> String:
	var name: String=source_name.to_lower()
	if "glass" in name or "flame" in name or "leaf" in name or "paper" in name or "book" in name or "ceramic" in name: return ""
	if "fireplace" in name or "chimney" in name or "hearthstone" in name: return "stone_wall"
	if "fire" in name: return ""
	if "floorwood" in name: return "floorboards"
	if "floortile" in name or "floorstone" in name: return "cobble"
	if "plaster" in name: return "plaster"
	if "brick" in name: return "clay_roof"
	if "stone" in name: return "stone_wall"
	if "wood" in name or "timber" in name or "oak" in name: return "timber"
	if "mantel" in name: return "timber"
	if "mortar" in name: return "stone_wall"
	if "cloth" in name or "linen" in name or "fabric" in name or "rug" in name: return "linen"
	if metal>0.45: return "iron" if color.b>color.r*0.8 else ""
	if "furniture" in section and absf(color.r-color.g)<0.065 and absf(color.g-color.b)<0.075 and color.r>0.23 and color.r<0.78: return "stone_wall"
	var best: float=0.075
	var result: String=""
	for entry in PALETTE:
		var id: String=entry[0]
		# Protect paper, books, ceramics and painted collectibles: the six cloth
		# colours are also used by other materials in the original browser.
		if id=="linen": continue
		var candidate:=Color(entry[1])
		var distance: float=Vector3(color.r-candidate.r,color.g-candidate.g,color.b-candidate.b).length()
		if distance<best:
			best=distance
			result=id
	if section=="floor" and result=="timber": result="floorboards"
	if section!="floor" and result=="cobble": result="stone_wall"
	return result

static func room_profile(kind: String) -> Dictionary:
	if kind in ["forge","workshop","brick","salvage","laboratory"]: return {"warm":"#ffad69","fill":"#c7c1af","fire":2.25,"lamp":0.95,"range":5.5}
	if kind in ["inn","kitchen","home","player-home","clothier"]: return {"warm":"#ffb873","fill":"#e0d4bd","fire":1.65,"lamp":0.95,"range":5.8}
	if kind in ["library","tower","arcane","maproom","detective","post","museum","observatory"]: return {"warm":"#ffe1b5","fill":"#b9d1e4","fire":1.65,"lamp":1.35,"range":6.5}
	if kind in ["infirmary","herbal","glasshouse","aviary"]: return {"warm":"#fff0c8","fill":"#c4dec9","fire":1.50,"lamp":1.45,"range":6.8}
	if kind in ["music","musicroom"]: return {"warm":"#ffc4a0","fill":"#c5b7df","fire":1.85,"lamp":1.25,"range":6.5}
	if kind in ["cave","vault","shrine","keep"]: return {"warm":"#ffba83","fill":"#a7bac9","fire":1.85,"lamp":0.95,"range":5.4}
	return {"warm":"#ffdfac","fill":"#d1d6c6","fire":1.80,"lamp":1.15,"range":6.0}

static func surface_material(id: String,color: Color,rough: float) -> Material:
	var key: String=id+"|"+color.to_html()+"|"+str(roundi(rough*20.0))
	if materials.has(key): return materials[key]
	var bundle: Dictionary=PBR.get_bundle()
	if bundle.is_empty() or not bundle["names"].has(id): return null
	var m:=ShaderMaterial.new()
	m.shader=preload("res://architecture_interior.gdshader")
	var tex: Array=bundle["textures"]
	m.set_shader_parameter("photo_albedo",tex[0])
	m.set_shader_parameter("photo_normal",tex[1])
	m.set_shader_parameter("photo_surface",tex[2])
	m.set_shader_parameter("layer",float(bundle["names"][id]))
	var entry: Dictionary=bundle["manifest"]["materials"][int(bundle["names"][id])]
	m.set_shader_parameter("repeat_m",float(entry["repeat_m"]))
	m.set_shader_parameter("original_tint",color)
	m.set_shader_parameter("original_rough",rough)
	m.set_shader_parameter("surface_kind",1 if id=="floorboards" else 2 if id=="timber" else 3 if id in ["stone_wall","cobble"] else 4 if id=="plaster" else 5 if id=="linen" else 6 if id=="leather" else 0)
	if materials.size()>=256: materials.erase(materials.keys()[0])
	materials[key]=m
	return m

static func dress_interior(root: Node3D) -> int:
	var count: int=0
	if PBR.get_bundle().is_empty(): return count
	for part in root.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=part as MeshInstance3D
		if mesh.mesh==null or mesh.material_override!=null: continue
		var section: String=(str(mesh.get_parent().name)+" "+str(mesh.name)).to_lower().replace("_","-")
		for i in range(mesh.mesh.get_surface_count()):
			var mat: Material=mesh.get_active_material(i)
			if not mat is StandardMaterial3D: continue
			if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled or mat.albedo_texture!=null: continue
			var id: String=classify(mat.albedo_color,section,mat.resource_name,mat.metallic)
			if id.is_empty(): continue
			var replacement: Material=surface_material(id,mat.albedo_color,mat.roughness)
			if replacement==null: continue
			mesh.set_surface_override_material(i,replacement)
			count+=1
	return count

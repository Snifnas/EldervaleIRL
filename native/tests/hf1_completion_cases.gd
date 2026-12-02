extends RefCounted
const G=preload("res://hf1_ground_models.gd")
const N=preload("res://source_nature.gd")
const REG=preload("res://region_environment.gd")
const GROUND=preload("res://ground_art.gd")
const REQUIRED_SCANS=["boulder","root","log","stump","moss","weed","leaf","bark_debris","stone_set","planter","white_flower","shell","oak","birch","willow","mushroom","cone","wheat","cattail","orchid","hay","feather","quartz"]

static func run(source: Node3D) -> String:
	for id in REQUIRED_SCANS:
		var model: ArrayMesh=G.source(id)
		if model==null: return "HF1 missing validated artist source "+id
		if id in ["oak","birch","willow"] and not G.has_living_crown(model): return "HF1 living crown missing: "+id
		if id=="birch" and model.get_surface_count()!=2: return "HF1 birch display-scene geometry leaked into runtime"
	var nature: Node3D=source.get("nature")
	var matrix: Array=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]
	var seen: Dictionary={}
	for raw in nature.get("templates"):
		var key: String=str(raw)
		var kind: String=key.get_slice(":",0)
		if not kind in N.HF1_NATURAL or not key.ends_with(":near"): continue
		var species_list: Array=["oak","birch","willow"] if kind=="oak" else [kind]
		for species in species_list:
			var group:=Node3D.new()
			nature.add_child(group)
			nature.call("_build_batch",group,key,[{"matrix":matrix,"_terrain_origin":Vector3.ZERO}],species)
			var batch: MultiMeshInstance3D=group.get_node_or_null("HF1Authored") as MultiMeshInstance3D
			var okay: bool=bool(group.get_meta("artist_direct",false)) and group.get_child_count()==1 and is_instance_valid(batch) and batch.multimesh.mesh!=null
			if species in ["oak","birch","willow"]: okay=okay and group.get_meta("hf1_source","")=="scan"
			group.free()
			if not okay: return "HF1 unconverted natural template "+key+" / "+str(species)
			seen[kind]=true
	var ground: RefCounted=source.get("ground_art")
	for kind in GROUND.KINDS:
		if ground.call("mesh_for",kind)==null or not ground.get("hf1_seen").has(kind): return "HF1 uncovered ground detail "+kind
	if G.fit("root",AABB(Vector3(-0.45,0,-0.45),Vector3(0.9,0.22,0.9)))==null: return "HF1 no authored exposed-root model"
	var region: Node3D=source.get("regional_environment")
	for id in region.get("profiles"):
		var profile: Dictionary=region.get("profiles")[id]
		for motif in range(profile["motifs"].size()):
			var kind: String=str(profile["motifs"][motif])
			if kind not in REG.HF1_NATURAL: continue
			if region.call("_mesh_for",id,motif)==null or not region.get("hf1_seen").has(kind): return "HF1 uncovered regional detail "+kind
	if not nature.get("hf1_missing").is_empty() or not ground.get("hf1_missing").is_empty() or not region.get("hf1_missing").is_empty():
		return "HF1 artist coverage errors "+str(nature.get("hf1_missing"))+" / "+str(ground.get("hf1_missing"))+" / "+str(region.get("hf1_missing"))
	print("HF1_ARTIST_ONLY_OK: ",seen.size()," source families, ",REQUIRED_SCANS.size()," validated source models, all ground and regional natural motifs")
	return ""

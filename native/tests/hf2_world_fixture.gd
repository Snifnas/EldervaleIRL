extends SceneTree
const AAA=preload("res://aaa2_architecture.gd")
class FixtureWorld extends Node3D:
	var values: PackedFloat32Array
	var edge: float
	var step: float
	var side: int
	func base_height(x: float,z: float) -> float:
		var gx: float=clampf((x+edge)/step,0.0,float(side-1))
		var gz: float=clampf((z+edge)/step,0.0,float(side-1))
		var ix: int=mini(floori(gx),side-2)
		var iz: int=mini(floori(gz),side-2)
		var fx: float=gx-float(ix)
		var fz: float=gz-float(iz)
		return lerpf(lerpf(values[iz*side+ix],values[iz*side+ix+1],fx),lerpf(values[(iz+1)*side+ix],values[(iz+1)*side+ix+1],fx),fz)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	var catalog: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not data is Dictionary or not catalog is Dictionary:
		quit(1)
		return
	var world:=FixtureWorld.new()
	root.add_child(world)
	world.edge=float(data["edge"])
	world.step=float(data["gridStep"])
	world.side=int(data["gridSize"])
	var raw: PackedByteArray=FileAccess.get_file_as_bytes("res://assets/world/world.heights.gz").decompress_dynamic(20*1024*1024,FileAccess.COMPRESSION_GZIP)
	world.values=raw.to_float32_array()
	if world.values.size()!=world.side*world.side:
		quit(1)
		return
	var arch: Node3D=AAA.new()
	world.add_child(arch)
	arch.call("build",world,data,catalog,catalog.get("base",{}))
	var converted: Dictionary=arch.get("hf2_status")
	var missing: Array=arch.call("coverage_errors",data["rooms"])
	for row in data["rooms"]:
		var id: String=str(row["id"])
		if converted.get(id,"")!="artist":
			continue
		var node: Node3D=arch.get("buildings")[id]
		var shell: Node3D=node.get_child(0) as Node3D
		if not shell.get_meta("hf2_artist_shell",false) or node.get_node_or_null("AAA2_ActualRoom")==null:
			missing.append([id,"missing complete shell/interior"])
			continue
		for part in shell.find_children("*","MeshInstance3D",true,false):
			if not part.get_meta("hf2_artist_authored",false) and not part.get_meta("real_glazing",false): missing.append([id,"legacy shell"])
	for quality in ["classic","balanced","high","ultra","cinematic"]:
		arch.call("presentation",Vector3.ZERO,0.45,quality)
		for id in arch.get("buildings"):
			if not arch.get("buildings")[id].visible: missing.append([id,quality+" shell hidden"])
	print("HF2_RUNTIME_WORLD ",data["rooms"].size()-missing.size(),"/",data["rooms"].size()," ",missing)
	if missing.is_empty(): print("HF2_ARTIST_ONLY_ROOMS_OK")
	world.free()
	quit(0 if missing.is_empty() else 1)

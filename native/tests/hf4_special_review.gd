extends SceneTree
# Report actual candidate geometry and provisional fit, never mark unreviewed
# GLBs as installed. Source names and closeups guide selection of single parts.
const S=preload("res://hf4_special.gd")
const STREET=preload("res://hf4_street.gd")
const HF=preload("res://hf_artist_models.gd")
var stage: Node3D
var camera: Camera3D
func _initialize() -> void: call_deferred("_run")

func _view(mesh: ArrayMesh,id: String) -> bool:
	var b: AABB=mesh.get_aabb()
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=-b.get_center()
	stage.add_child(node)
	var distance: float=maxf(0.1,b.size.length()*1.7)
	for side in [1.0,-1.0]:
		camera.position=Vector3(0.65*side,0.42,side).normalized()*distance
		camera.look_at(Vector3.ZERO)
		for frame in range(5): await process_frame
		await RenderingServer.frame_post_draw
		var shot: Image=root.get_texture().get_image()
		if shot==null or shot.is_empty() or shot.save_png("res://review/"+id+("-front.png" if side>0 else "-rear.png"))!=OK:
			node.free()
			return false
	node.free()
	return true

func _probe(row: Dictionary,mesh: ArrayMesh,family: String) -> Node3D:
	match family:
		"well","fountain":
			return S.water(row,mesh,str(row["kind"]),{"compatible_original_water":true})
		"stall":
			return S.stall(row,mesh)
		"fence","rail":
			return S.run(row,mesh,row.get("ground",[]))
		_:
			return S.single(row,mesh)

func _run() -> void:
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(S.CANDIDATES+"manifest.json"))
	var world: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	if not manifest is Dictionary or not world is Dictionary or STREET.valid_owners(world).is_empty():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	stage=Node3D.new()
	root.add_child(stage)
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b7c8d6")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e2e8ed")
	env.ambient_light_energy=0.65
	sky.environment=env
	stage.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-35,0)
	sun.light_energy=1.3
	sun.shadow_enabled=true
	stage.add_child(sun)
	camera=Camera3D.new()
	stage.add_child(camera)
	camera.fov=35
	camera.current=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://review"))
	var result: Dictionary={"sources":[],"rejected":manifest.get("rejected",[]),"door_leaf":[],"unresolved":[]}
	var rows: Array=world.get("hf4Inventory",[])
	var rails: Dictionary={}
	for row in rows:
		if row["kind"]=="curiosity_door_leaf" and row.get("owned",false):
			var door: Node3D=S.door_leaf(row)
			result["door_leaf"].append({"site":row["site"],"compatible":door!=null})
			if door!=null: door.free()
		if row["kind"]=="bridge_rail" and row.get("owned",false):
			var side: String=str(row["site"])
			var b: AABB=S.box(row)
			rails[side]=b if not rails.has(side) else (rails[side] as AABB).merge(b)
	for side in rails:
		var b: AABB=rails[side]
		var at: Vector3=b.get_center()
		at.y=b.position.y
		rows.append({"kind":"bridge_rail_run","owned":true,"id":"rail-"+str(side),"site":side,"anchor":[at.x,at.y,at.z],"size":[b.size.x,b.size.y,b.size.z],"segments":5,"angle":0.0})
	var accepted: int=0
	for candidate in manifest.get("models",[]):
		var id: String=str(candidate["candidate_file"])
		var packed: PackedScene=load(S.CANDIDATES+id+".glb") as PackedScene
		if packed==null:
			result["rejected"].append({"uid":candidate["uid"],"reason":"Godot import failed"})
			continue
		var original: Node3D=packed.instantiate() as Node3D
		if original==null: continue
		var parts: Array=[]
		for child in original.find_children("*","MeshInstance3D",true,false):
			var part: MeshInstance3D=child as MeshInstance3D
			if part.mesh==null: continue
			var b: AABB=part.mesh.get_aabb()
			parts.append({"name":str(part.name),"bounds":[b.size.x,b.size.y,b.size.z],"surfaces":part.mesh.get_surface_count()})
		original.free()
		var mesh: ArrayMesh=S.flatten(packed)
		if mesh==null:
			result["rejected"].append({"uid":candidate["uid"],"reason":"no valid textured original mesh"})
			continue
		var b: AABB=mesh.get_aabb()
		var family: String=str(candidate["name"])
		var fits: Array=[]
		var checked: int=0
		for row in rows:
			if not row.get("owned",false): continue
			var kind: String=str(row["kind"])
			var target: String={"well":"well","fountain_shell":"fountain","stall_shell":"stall","fence":"fence","bridge_rail_run":"rail","curiosity_model":str(row.get("subtype",""))}.get(kind,"")
			if target!=family: continue
			# Whole staging scenes can be expensive; use up to 5 distinct
			# representative sites, including both fountain/rail sites.
			if checked>=5: break
			checked+=1
			var fitted: Node3D=_probe(row,mesh,family)
			fits.append({"id":row["id"],"site":row.get("site",""),"geometrically_compatible":fitted!=null})
			if fitted!=null: fitted.free()
		var rendered: bool=await _view(mesh,id)
		if not rendered:
			quit(1)
			return
		result["sources"].append({"uid":candidate["uid"],"family":family,"sha256":candidate["sha256"],"bounds":[b.size.x,b.size.y,b.size.z],"parts":parts,"fits":fits,"visual_approved":false})
		accepted+=1
	for row in rows:
		if str(row["kind"]) in ["well","fountain_shell","fence","stall_shell","bridge_rail_run","curiosity_model","stall_sign"]:
			result["unresolved"].append({"id":row["id"],"kind":row["kind"],"site":row.get("site",""),"subtype":row.get("subtype",""),"owned":row.get("owned",false)})
	var out:=FileAccess.open("res://hf4-special-review.json",FileAccess.WRITE)
	if out==null or accepted==0:
		quit(1)
		return
	out.store_string(JSON.stringify(result,"  "))
	out.close()
	print("HF4_SPECIAL_REVIEW_OK ",accepted," original candidates; visual approval still required")
	quit(0)

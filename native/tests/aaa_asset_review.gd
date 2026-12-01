extends SceneTree
# Standalone asset lab, not a production scene. Real geometry and material
# resources are reviewed independently of gameplay, navigation or cloud state.
const ROOT="res://assets/aaa/"
var stage: Node3D
var camera: Camera3D
var floor_mesh: MeshInstance3D
var display: Node3D
var label: Label
var results: Array[Dictionary]=[]
var out_dir: String=""

func _initialize() -> void:
	call_deferred("_review")

func _require(ok: bool,message: String) -> bool:
	if not ok:
		push_error("AAA1 review: "+message)
		quit(1)
	return ok

func _bounds(node: Node3D) -> AABB:
	var box:=AABB()
	var first: bool=true
	for child in node.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=child as MeshInstance3D
		if mesh.mesh==null: continue
		var b: AABB=mesh.global_transform*mesh.get_aabb()
		if first:
			box=b
			first=false
		else: box=box.merge(b)
	return box

func _stage() -> void:
	root.size=Vector2i(960,640)
	stage=Node3D.new()
	root.add_child(stage)
	var world_environment:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#242a2d")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#cad5e0")
	environment.ambient_light_energy=0.55
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	world_environment.environment=environment
	stage.add_child(world_environment)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-42,-32,0)
	key.light_color=Color("#fff1d8")
	key.light_energy=1.6
	key.shadow_enabled=true
	stage.add_child(key)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,145,0)
	fill.light_color=Color("#b7cde6")
	fill.light_energy=0.36
	stage.add_child(fill)
	floor_mesh=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(100,100)
	floor_mesh.mesh=plane
	var floor_material:=StandardMaterial3D.new()
	floor_material.albedo_color=Color("#62635f")
	floor_material.roughness=0.85
	floor_mesh.material_override=floor_material
	stage.add_child(floor_mesh)
	camera=Camera3D.new()
	camera.fov=38.0
	stage.add_child(camera)
	camera.current=true
	var layer:=CanvasLayer.new()
	root.add_child(layer)
	label=Label.new()
	label.position=Vector2(24,18)
	label.add_theme_font_size_override("font_size",24)
	layer.add_child(label)

func _clear_display() -> void:
	if is_instance_valid(display):
		stage.remove_child(display)
		display.queue_free()
	display=Node3D.new()
	stage.add_child(display)

func _material(id: String) -> StandardMaterial3D:
	var folder: String=ROOT+"materials/"+id+"/"
	var albedo: Texture2D=load(folder+"albedo.png") as Texture2D
	var normal: Texture2D=load(folder+"normal.png") as Texture2D
	var surface: Texture2D=load(folder+"surface.png") as Texture2D
	if albedo==null or normal==null or surface==null: return null
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=albedo
	mat.normal_enabled=true
	mat.normal_texture=normal
	mat.roughness=1.0
	mat.roughness_texture=surface
	mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic=1.0
	mat.metallic_texture=surface
	mat.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
	mat.ao_enabled=true
	mat.ao_texture=surface
	mat.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	return mat

func _capture(id: String,box: AABB,kind: String) -> bool:
	var extent: float=maxf(0.1,maxf(box.size.x,maxf(box.size.y,box.size.z)))
	var target: Vector3=box.get_center()
	camera.position=target+Vector3(1.0,0.65,1.35).normalized()*extent*3.1
	camera.look_at(target)
	camera.near=maxf(0.005,extent*0.002)
	camera.far=maxf(100.0,extent*12.0)
	floor_mesh.position=Vector3(target.x,box.position.y-0.01,target.z)
	floor_mesh.scale=Vector3.ONE*maxf(0.1,extent)
	label.text="AAA1   /   "+id.replace("_"," ").capitalize()+"   /   "+kind
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var frame: Image=root.get_texture().get_image()
	if frame==null or frame.is_empty(): return false
	if not out_dir.is_empty() and frame.save_png(out_dir.path_join(id+".png"))!=OK: return false
	return true

func _review() -> void:
	out_dir=OS.get_environment("AAA_REVIEW_DIR")
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not _require(manifest is Dictionary and manifest.get("assets",[]).size()>0,"missing generated manifest"): return
	_stage()
	for row in manifest["assets"]:
		_clear_display()
		var id: String=str(row["id"])
		var kind: String=str(row["kind"])
		if kind=="models":
			var scene: PackedScene=load(ROOT+"models/"+id+"/model.glb") as PackedScene
			if not _require(scene!=null,"missing model "+id): return
			var instance: Node=scene.instantiate()
			if not _require(instance is Node3D,"not a 3D model "+id):
				instance.free()
				return
			display.add_child(instance)
		else:
			var mat: StandardMaterial3D=_material(id)
			if not _require(mat!=null,"missing material maps "+id): return
			var sphere:=MeshInstance3D.new()
			var mesh:=SphereMesh.new()
			mesh.radius=0.6
			mesh.height=1.2
			mesh.radial_segments=64
			mesh.rings=32
			sphere.mesh=mesh
			sphere.position.y=0.6
			sphere.material_override=mat
			display.add_child(sphere)
		var box: AABB=_bounds(display)
		if not _require(box.size.is_finite() and box.position.is_finite() and box.size.length()>0.01,"invalid scene bounds "+id): return
		results.append({"id":id,"kind":kind,"scene_dimensions_m":[box.size.x,box.size.y,box.size.z],"origin_m":[box.position.x,box.position.y,box.position.z]})
		var captured: bool=await _capture(id,box,kind)
		if not _require(captured,"could not capture "+id): return
		if kind=="materials":
			# Ensure each review plate uses a fresh material, with no permanent
			# accumulation of the independent high-resolution texture sets.
			await process_frame
	if not out_dir.is_empty():
		var file:=FileAccess.open(out_dir.path_join("scene-bounds.json"),FileAccess.WRITE)
		if not _require(file!=null,"could not write review report"): return
		file.store_string(JSON.stringify(results,"\t"))
	print("AAA1_REVIEW_OK: ",results.size()," assets, ",RenderingServer.get_current_rendering_method())
	quit()

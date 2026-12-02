extends SceneTree
const G=preload("res://hf1_ground_models.gd")
const HF=preload("res://hf1_trees.gd")
var stage: Node3D
var hf=HF.new()
func _initialize() -> void:
	call_deferred("_run")

func put_scan(id: String,position: Vector3,size: Vector3,yaw: float=0.0) -> bool:
	var mesh: ArrayMesh=G.fit(id,AABB(Vector3(-size.x*0.5,0,-size.z*0.5),size))
	if mesh==null: return false
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=position
	node.rotation.y=yaw
	stage.add_child(node)
	return true

func put_plant(key: String,position: Vector3,size: Vector3,yaw: float=0.0) -> bool:
	var ref:=BoxMesh.new()
	ref.size=size
	var mesh: ArrayMesh=hf.fit(key,[ref])
	if mesh==null: return false
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=position+Vector3.UP*size.y*0.5
	node.rotation.y=yaw
	stage.add_child(node)
	return true

func _run() -> void:
	root.size=Vector2i(1280,720)
	stage=Node3D.new()
	root.add_child(stage)
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b0c7d8")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dce8f4")
	env.ambient_light_energy=0.7
	sky.environment=env
	stage.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-44,-36,0)
	sun.light_energy=1.3
	sun.shadow_enabled=true
	stage.add_child(sun)
	var terrain:=PlaneMesh.new()
	terrain.size=Vector2(45,34)
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=terrain
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#596d43")
	material.roughness=0.94
	floor_node.material_override=material
	stage.add_child(floor_node)
	var okay: bool=true
	okay=put_scan("oak",Vector3(-5,0,-1),Vector3(5,6,5),0.4) and okay
	okay=put_scan("birch",Vector3(-1,0,-3),Vector3(4,6,4),1.2) and okay
	okay=put_scan("willow",Vector3(4,0,-2),Vector3(6,5,6),-0.8) and okay
	okay=put_plant("pine:0:near",Vector3(0,0,-6),Vector3(3.2,6.8,3.2)) and okay
	for i in range(12):
		okay=put_plant("grass:"+str(i%3)+":near",Vector3(-5.4+float(i)*0.9,0,2.9+sin(float(i))*0.4),Vector3(0.65,0.28,0.65),float(i)*1.7) and okay
	for i in range(5):
		okay=put_plant("flowers:"+str(i%2)+":near",Vector3(-4+float(i)*2,0,1.8),Vector3(0.55,0.48,0.55),float(i)) and okay
	okay=put_plant("fern:0:near",Vector3(-2,0,1),Vector3(0.8,0.65,0.8)) and okay
	okay=put_scan("boulder",Vector3(-6,0,1.4),Vector3(2.2,1.1,1.7),0.6) and okay
	okay=put_scan("root",Vector3(-4.5,0,0.7),Vector3(1.3,0.25,1.2)) and okay
	okay=put_scan("log",Vector3(2.7,0,1.3),Vector3(2.2,0.6,0.7),0.3) and okay
	okay=put_scan("stump",Vector3(0.8,0,1.6),Vector3(0.8,0.7,0.8)) and okay
	okay=put_scan("mushroom",Vector3(-0.2,0,2.1),Vector3(0.55,0.55,0.55)) and okay
	okay=put_scan("cattail",Vector3(5.2,0,1.3),Vector3(0.9,1.4,0.9)) and okay
	if not okay:
		push_error("HF1 gallery asset missing")
		quit(1)
		return
	hf.climate(Vector2(0.35,0.15),true,0.0,0.0)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,3.6,15.2)
	camera.fov=43.0
	camera.look_at(Vector3(0,2.2,-1.0))
	camera.current=true
	for i in range(20): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png("res://hf1-day.png")!=OK:
		quit(1)
		return
	env.background_color=Color("#263d62")
	env.ambient_light_color=Color("#637da5")
	env.ambient_light_energy=0.6
	sun.light_color=Color("#e2af82")
	sun.light_energy=0.42
	sun.rotation_degrees=Vector3(-12,-52,0)
	for i in range(20): await process_frame
	await RenderingServer.frame_post_draw
	image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png("res://hf1-dusk.png")!=OK:
		quit(1)
		return
	print("HF1_GALLERY_OK")
	quit(0)

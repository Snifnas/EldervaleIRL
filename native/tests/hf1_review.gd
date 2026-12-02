extends SceneTree
const HF=preload("res://hf1_trees.gd")
func _initialize() -> void:
	call_deferred("_render")
func _render() -> void:
	var bank=HF.new()
	if not bank.available():
		quit(1)
		return
	var stage:=Node3D.new()
	root.add_child(stage)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b2c7d7")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e4ecf1")
	env.ambient_light_energy=0.65
	world.environment=env
	stage.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-35,0)
	sun.light_energy=1.2
	sun.shadow_enabled=true
	stage.add_child(sun)
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(24,18)
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=floor_mesh
	var ground:=StandardMaterial3D.new()
	ground.albedo_color=Color("#708363")
	ground.roughness=0.92
	floor_node.material_override=ground
	stage.add_child(floor_node)
	var keys=["oak:0:near","oak:1:near","pine:0:near"]
	for i in range(keys.size()):
		var proxy:=BoxMesh.new()
		proxy.size=Vector3(3.2,4.6 if i==2 else 4.0,3.2)
		var fitted: ArrayMesh=bank.fit(keys[i],[proxy])
		if fitted==null:
			quit(1)
			return
		var node:=MeshInstance3D.new()
		node.mesh=fitted
		node.position=Vector3((i-1)*3.9,proxy.size.y*0.5,0)
		stage.add_child(node)
	for row in [["fern:0:near",-2.5],["bush:0:near",2.5],["grass:0:near",-0.8],["flowers:0:near",0.8]]:
		if not bank.eligible(row[0]): continue
		var proxy:=BoxMesh.new()
		proxy.size=Vector3(0.9,0.65,0.9)
		var fitted: ArrayMesh=bank.fit(row[0],[proxy])
		if fitted==null: continue
		var node:=MeshInstance3D.new()
		node.mesh=fitted
		node.position=Vector3(float(row[1]),0.325,2.4)
		stage.add_child(node)
	bank.climate(Vector2(0.3,0.12),true,0.0,0.0)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0.0,3.3,13.4)
	camera.look_at(Vector3(0,2.15,0))
	camera.current=true
	for i in range(24): await process_frame
	await RenderingServer.frame_post_draw
	var img: Image=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png("res://hf1-review.png")!=OK:
		quit(1)
		return
	quit(0)

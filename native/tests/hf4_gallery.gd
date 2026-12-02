extends SceneTree
const S=preload("res://hf4_street.gd")
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	root.size=Vector2i(1280,720)
	var stage:=Node3D.new()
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
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.fov=35
	cam.current=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://hf4-review"))
	for id in S.MODELS:
		var packed: PackedScene=S.scene_for(id)
		if packed==null:
			quit(1)
			return
		var node: Node3D=packed.instantiate() as Node3D
		stage.add_child(node)
		var b: AABB=HF.bounds(node,true)
		if not HF.valid_box(b):
			quit(1)
			return
		for side in [1.0,-1.0]:
			cam.position=b.get_center()+Vector3(0.65*side,0.42,side).normalized()*b.size.length()*1.75
			cam.look_at(b.get_center())
			for i in range(5): await process_frame
			await RenderingServer.frame_post_draw
			var shot: Image=root.get_texture().get_image()
			if shot==null or shot.is_empty() or shot.save_png("res://hf4-review/"+str(id)+("-front.png" if side>0 else "-rear.png"))!=OK:
				quit(1)
				return
		node.free()
	print("HF4_GALLERY_OK")
	quit(0)

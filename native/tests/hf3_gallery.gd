extends SceneTree
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	root.size=Vector2i(1280,720)
	var stage:=Node3D.new()
	root.add_child(stage)
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b7c0c5")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e4e6ed")
	env.ambient_light_energy=0.65
	sky.environment=env
	stage.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,-35,0)
	sun.light_energy=1.35
	sun.shadow_enabled=true
	stage.add_child(sun)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.fov=35.0
	camera.current=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://hf3-review"))
	for id in HF.NAMES:
		var packed: PackedScene=HF.scene_for(id)
		if packed==null:
			quit(1)
			return
		var model: Node3D=packed.instantiate() as Node3D
		if model==null:
			quit(1)
			return
		stage.add_child(model)
		var box: AABB=HF.bounds(model,true)
		if not HF.valid_box(box):
			quit(1)
			return
		var distance: float=box.size.length()*1.75
		for view in ["front","rear"]:
			var direction:=Vector3(0.65,0.42,1.0) if view=="front" else Vector3(-0.65,0.42,-1.0)
			camera.position=box.get_center()+direction.normalized()*distance
			camera.look_at(box.get_center())
			for i in range(5): await process_frame
			await RenderingServer.frame_post_draw
			var shot: Image=root.get_texture().get_image()
			if shot==null or shot.is_empty() or shot.save_png("res://hf3-review/"+str(id)+"-"+view+".png")!=OK:
				quit(1)
				return
		model.free()
	print("HF3_GALLERY_OK ",HF.NAMES.size())
	quit(0)

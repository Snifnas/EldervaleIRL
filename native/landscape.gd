extends Node3D
# Offline rendering experiment; not the migrated Alderwick map.
func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color("#577c9c")
	material.sky_horizon_color = Color("#cbd5ba")
	material.ground_horizon_color = Color("#b4bfa5")
	material.ground_bottom_color = Color("#3d5541")
	sky.sky_material = material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#bac8bc")
	env.fog_density = 0.008
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("#ffe4b2")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var terrain := MeshInstance3D.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-48, 48):
		for x in range(-48, 48):
			var a := _point(x, z)
			var b := _point(x + 1, z)
			var c := _point(x, z + 1)
			var d := _point(x + 1, z + 1)
			for vertex in [a, b, c, b, d, c]:
				surface.set_color(Color("#63834d").lerp(Color("#9aa368"), clampf((vertex.y + 2.0) / 5.0, 0.0, 1.0)))
				surface.add_vertex(vertex)
	surface.generate_normals()
	terrain.mesh = surface.commit()
	var ground := StandardMaterial3D.new()
	ground.vertex_color_use_as_albedo = true
	ground.roughness = 0.95
	ground.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = ground
	add_child(terrain)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(15, 11, 23)
	camera.look_at(Vector3(0, 0, 0))
	camera.current = true
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var label := Label.new()
	label.position = Vector2(24, 20)
	label.text = "ALDERWICK  /  TERRAIN STUDY\nOffline rendering test — Esc to return"
	overlay.add_child(label)
	var back := Button.new()
	back.text = "Return to character preview"
	back.position = Vector2(24, 82)
	overlay.add_child(back)
	back.pressed.connect(_back)

func _point(x: int, z: int) -> Vector3:
	var h := sin(float(x) * 0.12) * 1.1 + cos(float(z) * 0.15) * 1.3 + sin(float(x + z) * 0.09) * 0.8
	return Vector3(x, h, z)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()

func _back() -> void:
	get_tree().change_scene_to_file("res://main.tscn")

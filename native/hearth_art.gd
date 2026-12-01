extends RefCounted
const FIRE_SHADER=preload("res://hearth_flame.gdshader")
const EMBER_SHADER=preload("res://hearth_ember.gdshader")

static func build(parent: Node3D,base: Vector3,size: Vector3) -> Node3D:
	var root:=Node3D.new()
	root.name="LayeredHearth"
	parent.add_child(root)
	root.position=base
	var ember:=ShaderMaterial.new()
	ember.shader=EMBER_SHADER
	var bed:=MeshInstance3D.new()
	var shape:=SphereMesh.new()
	shape.radius=0.5
	shape.height=0.35
	shape.radial_segments=16
	shape.rings=6
	bed.mesh=shape
	bed.material_override=ember
	bed.scale=Vector3(size.x,0.17,size.z)
	bed.position.y=0.035
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed)
	var bark:=ShaderMaterial.new()
	bark.shader=preload("res://hearth_log.gdshader")
	for i in range(3):
		var log_mesh:=CylinderMesh.new()
		log_mesh.top_radius=0.044
		log_mesh.bottom_radius=0.052
		log_mesh.height=size.x*0.72
		log_mesh.radial_segments=16
		log_mesh.rings=2
		var log_node:=MeshInstance3D.new()
		log_node.mesh=log_mesh
		log_node.material_override=bark
		root.add_child(log_node)
		log_node.position=Vector3(0,0.06+float(i%2)*0.035,(float(i)-1.0)*size.z*0.22)
		log_node.rotation=Vector3(0,float(i)*0.32,PI*0.5)
	var flame:=ShaderMaterial.new()
	flame.shader=FIRE_SHADER
	root.set_meta("flame",flame)
	root.set_meta("ember",ember)
	var layers: Array[MeshInstance3D]=[]
	for i in range(3):
		var plane:=QuadMesh.new()
		plane.size=Vector2(maxf(size.x,size.z)*1.08,size.y*1.12)
		var layer:=MeshInstance3D.new()
		layer.mesh=plane
		layer.material_override=flame
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(layer)
		layer.position.y=size.y*0.56+0.025
		layer.rotation.y=float(i)*PI/3.0
		layer.set_instance_shader_parameter("phase",float(i)*2.17)
		layers.append(layer)
	root.set_meta("fallback_layers",layers)
	var volume_material:=ShaderMaterial.new()
	volume_material.shader=preload("res://hearth_volume.gdshader")
	var volume:=MeshInstance3D.new()
	volume.name="AAA10FlameVolume"
	var proxy:=BoxMesh.new()
	proxy.size=Vector3.ONE
	volume.mesh=proxy
	volume.material_override=volume_material
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(volume)
	volume.position=Vector3(0,size.y*0.58+0.025,0)
	volume.scale=Vector3(size.x*1.08,size.y*1.12,size.z*1.12)
	volume.hide()
	var sparks:=GPUParticles3D.new()
	sparks.name="Sparks"
	sparks.amount=9
	sparks.lifetime=1.45
	sparks.visibility_aabb=AABB(Vector3(-0.7,-0.1,-0.7),Vector3(1.4,2.0,1.4))
	var movement:=ParticleProcessMaterial.new()
	movement.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	movement.emission_box_extents=Vector3(size.x*0.20,0.02,size.z*0.20)
	movement.direction=Vector3.UP
	movement.spread=24.0
	movement.initial_velocity_min=0.32
	movement.initial_velocity_max=0.75
	movement.gravity=Vector3(0,-0.12,0)
	movement.scale_min=0.35
	movement.scale_max=0.75
	sparks.process_material=movement
	var speck:=SphereMesh.new()
	speck.radius=0.009
	speck.height=0.018
	speck.radial_segments=5
	speck.rings=2
	var glow:=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("#ffb35a")
	glow.emission_enabled=true
	glow.emission=Color("#ff8c35")
	glow.emission_energy_multiplier=1.4
	speck.material=glow
	sparks.draw_pass_1=speck
	sparks.emitting=false
	root.add_child(sparks)
	sparks.position.y=size.y*0.24
	return root

static func presentation(root: Node3D,quality: String,reduce: bool) -> void:
	var flame: ShaderMaterial=root.get_meta("flame")
	var ember: ShaderMaterial=root.get_meta("ember")
	flame.set_shader_parameter("animate",not reduce)
	ember.set_shader_parameter("animate",not reduce)
	var volume: MeshInstance3D=root.get_node("AAA10FlameVolume")
	var premium: bool=quality in ["high","ultra","cinematic"] and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	volume.visible=premium
	for layer in root.get_meta("fallback_layers"): layer.visible=not premium
	var volume_mat: ShaderMaterial=volume.material_override
	volume_mat.set_shader_parameter("animate",not reduce)
	volume_mat.set_shader_parameter("detail",0.65 if quality=="high" else 1.0)
	var sparks: GPUParticles3D=root.get_node("Sparks")
	var wanted: bool=not reduce and quality in ["high","ultra","cinematic"] and root.is_visible_in_tree() and DisplayServer.get_name()!="headless"
	if sparks.emitting!=wanted: sparks.emitting=wanted

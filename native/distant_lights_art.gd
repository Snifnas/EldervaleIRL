extends RefCounted
# Visual effect only; three static camera-facing soft motes share one texture,
# mesh and material. No dynamic lights, particles, shadows or CPU animation.
static var shared_mesh: QuadMesh
static var shared_material: StandardMaterial3D
static func build() -> Node3D:
	if shared_mesh==null:
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0.0,0.12,0.32,0.65,1.0])
		gradient.colors=PackedColorArray([Color(0.94,1.0,1.0,0.98),Color(0.74,0.94,1.0,0.85),Color(0.36,0.76,1.0,0.35),Color(0.20,0.48,0.85,0.08),Color(0.10,0.3,0.7,0.0)])
		var texture:=GradientTexture2D.new()
		texture.width=64
		texture.height=64
		texture.gradient=gradient
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(0.5,0.5)
		texture.fill_to=Vector2(1.0,0.5)
		shared_material=StandardMaterial3D.new()
		shared_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		shared_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		shared_material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		shared_material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		shared_material.albedo_texture=texture
		shared_mesh=QuadMesh.new()
		shared_mesh.size=Vector2(0.75,0.75)
		shared_mesh.material=shared_material
	var root:=Node3D.new()
	root.name="DistantLights"
	for offset in [Vector3(-0.65,1.45,0.12),Vector3(0,1.80,-0.05),Vector3(0.66,1.50,0.15)]:
		var mote:=MeshInstance3D.new()
		mote.mesh=shared_mesh
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mote.position=offset
		root.add_child(mote)
	return root

extends RefCounted
# Small native-only accessory meshes authored in the rig's original rest space.
# The avatar binds the entire assembly to the appropriate rest bone.
static func metal(color: Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=0.82
	m.roughness=0.29
	return m

static func _add_mesh(root: Node3D,shape: Mesh,material: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=shape
	part.material_override=material
	part.position=at
	root.add_child(part)
	return part

# Continuous smooth tubes with shared radius, rather than disconnected bars.
static func tube(paths: Array, radius: float, sides: int=8) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path in paths:
		var points: PackedVector3Array=path
		if points.size()<2: continue
		var rings: Array[PackedVector3Array]=[]
		var normals: Array[PackedVector3Array]=[]
		for i in range(points.size()):
			var tangent: Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
			if tangent.length_squared()<0.5: tangent=Vector3.UP
			var reference: Vector3=Vector3.FORWARD if absf(tangent.dot(Vector3.FORWARD))<0.92 else Vector3.UP
			var u: Vector3=tangent.cross(reference).normalized()
			var v: Vector3=tangent.cross(u).normalized()
			var ring:=PackedVector3Array()
			var ns:=PackedVector3Array()
			for k in range(sides):
				var angle: float=TAU*float(k)/float(sides)
				var normal: Vector3=u*cos(angle)+v*sin(angle)
				ns.append(normal)
				ring.append(points[i]+normal*radius)
			rings.append(ring)
			normals.append(ns)
		for i in range(rings.size()-1):
			for k in range(sides):
				var next: int=(k+1)%sides
				for pair in [Vector2i(i,k),Vector2i(i+1,k),Vector2i(i,next),Vector2i(i,next),Vector2i(i+1,k),Vector2i(i+1,next)]:
					st.set_normal(normals[pair.x][pair.y])
					st.add_vertex(rings[pair.x][pair.y])
	return st.commit()

static func eyewear(width: float, depth: float, nose: float, goggles: bool) -> Node3D:
	var root:=Node3D.new()
	root.name="FittedEyewear"
	var w: float=clampf(width,0.75,1.3)
	var d: float=clampf(depth,0.75,1.3)
	# The native face shader places the iris centres at x=±0.028, y=1.699,
	# z≈0.073. Match these rather than the much larger browser head.
	var eye_y: float=1.699
	var centre_x: float=0.028*w
	var radius_x: float=(0.026 if goggles else 0.023)*w
	var radius_y: float=0.023 if goggles else 0.020
	var front: float=0.095*d+0.006
	var paths: Array=[]
	for sign_x in [-1.0,1.0]:
		var rim:=PackedVector3Array()
		for i in range(33):
			var a: float=TAU*float(i)/32.0
			rim.append(Vector3(sign_x*centre_x+cos(a)*radius_x,eye_y+sin(a)*radius_y,front-0.007*cos(a)*sign_x))
		paths.append(rim)
		paths.append(PackedVector3Array([
			Vector3(sign_x*(centre_x+radius_x),eye_y,front-0.007),
			Vector3(sign_x*0.067*w,eye_y+0.003,0.044*d),
			Vector3(sign_x*0.070*w,eye_y+0.003,-0.025*d),
			Vector3(sign_x*0.067*w,eye_y-0.020,-0.044*d)]))
	var bridge_z: float=maxf(front+0.005,0.106*d+(clampf(nose,0.75,1.3)-1.0)*0.07)
	paths.append(PackedVector3Array([
		Vector3(-centre_x+radius_x,eye_y,front+0.007),
		Vector3(-0.005*w,eye_y+0.006,bridge_z),
		Vector3(0,eye_y+0.008,bridge_z+0.002),
		Vector3(0.005*w,eye_y+0.006,bridge_z),
		Vector3(centre_x-radius_x,eye_y,front+0.007)]))
	_add_mesh(root,tube(paths,0.0038 if goggles else 0.0019,8),metal(Color("#a88a53") if goggles else Color("#bc9a60")))
	return root

static func chest_depth(vertices: PackedVector3Array, x: float,y: float, fallback: float, plated: bool) -> float:
	var z: float=-1.0
	for p in vertices:
		if absf(p.x-x)<0.035 and absf(p.y-y)<0.035 and p.z>0.0:
			z=maxf(z,p.z)
	var front: float=clampf(z if z>0.0 else fallback,0.025,0.25)
	# Procedural plate cuirass is outside the skinned base mesh.
	if plated:
		var plate: float=lerpf(0.175,0.080,smoothstep(1.34,1.48,y))
		front=maxf(front,plate)
	return front+0.006

static func necklace(vertices: PackedVector3Array,jewel_color: Color,plated: bool,sublime: bool=false) -> Node3D:
	var root:=Node3D.new()
	root.name="FittedPendant"
	var gold: StandardMaterial3D=metal(Color("#bcc7d1") if sublime else Color("#b89758"))
	var chain:=PackedVector3Array()
	for i in range(33):
		var t: float=-1.0+2.0*float(i)/32.0
		var x: float=0.086*t
		var y: float=1.30+0.16*pow(absf(t),1.5)
		var fallback: float=lerpf(0.105,0.056,smoothstep(1.34,1.46,y))
		chain.append(Vector3(x,y,chest_depth(vertices,x,y,fallback,plated)))
	# Wrap continuously around the collar rather than ending on the breastplate.
	var end_z: float=chain[chain.size()-1].z
	var start_z: float=chain[0].z
	for i in range(1,25):
		var t: float=float(i)/24.0
		var a: float=PI*t
		chain.append(Vector3(0.086*cos(a),1.46+0.025*sin(a),lerpf(end_z,start_z,t)-0.125*sin(a)))
	var centre: Vector3=chain[16]
	var bail:=PackedVector3Array()
	for i in range(17):
		var a: float=TAU*float(i)/16.0
		bail.append(centre+Vector3(0.006*cos(a),-0.008+0.008*sin(a),0.002))
	_add_mesh(root,tube([chain,bail],0.0028,8),gold)
	var pendant_y: float=centre.y-0.030
	var pendant_z: float=maxf(centre.z,chest_depth(vertices,0.0,pendant_y,0.105,plated))+0.006
	var pendant_at:=Vector3(0,pendant_y,pendant_z)
	var bezel:=SphereMesh.new()
	bezel.radius=0.020
	bezel.height=0.036
	bezel.radial_segments=12
	bezel.rings=5
	var mount: MeshInstance3D=_add_mesh(root,bezel,gold,pendant_at)
	mount.scale.z=0.34
	var gem:=SphereMesh.new()
	gem.radius=0.015
	gem.height=0.028
	gem.radial_segments=8
	gem.rings=3
	var stone:=StandardMaterial3D.new()
	stone.albedo_color=jewel_color
	stone.metallic=0.12
	stone.roughness=0.20
	var jewel: Material=stone
	if sublime:
		var iridescent:=ShaderMaterial.new()
		iridescent.shader=preload("res://shaders/sublime_stone.gdshader")
		jewel=iridescent
		var frame:=PackedVector3Array()
		for i in range(49):
			var a: float=TAU*float(i)/48.0
			frame.append(pendant_at+Vector3(cos(a)*0.019,sin(a)*0.017,0.005))
		_add_mesh(root,tube([frame],0.0014,6),gold)
	var cut: MeshInstance3D=_add_mesh(root,gem,jewel,pendant_at+Vector3(0,0,0.006))
	cut.scale.z=0.42
	return root

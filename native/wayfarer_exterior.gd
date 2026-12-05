extends Node3D
# Static material-batched timber lodge; no per-frame animation, light or capture.
const SITE=preload("res://wayfarer_site.gd")
const HD=preload("res://architecture_hd.gd")
var batches: Dictionary={}
var materials: Dictionary={}

func finish(key: String,id: String,tint: Color,rough: float) -> void:
	var mat: Material=HD.surface_material(id,tint,rough)
	if mat==null:
		var fallback:=StandardMaterial3D.new()
		fallback.albedo_color=tint
		fallback.roughness=rough
		mat=fallback
	materials[key]=mat

func part(key: String,p: Vector3,size: Vector3,rot: Vector3=Vector3.ZERO) -> void:
	if not batches.has(key): batches[key]=[]
	batches[key].append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))

func flush() -> void:
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	for key in batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=box
		mm.instance_count=batches[key].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i,batches[key][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=materials[key]
		add_child(node)
		# Bounds are static; no need to recompute them from each instance on the renderer.
		var bounds:=AABB()
		for i in range(mm.instance_count):
			var local: AABB=batches[key][i]*box.get_aabb()
			bounds=local if i==0 else bounds.merge(local)
		mm.custom_aabb=bounds.grow(0.01)
	batches.clear()

func build(world: Node3D) -> void:
	name="WayfarerArchiveExterior"
	var high: float=-INF
	var low: float=INF
	for x in [-2.4,0.0,2.4]:
		for z in [-1.6,0.0,1.6]:
			var h: float=world.call("height",SITE.CENTRE.x+x,SITE.CENTRE.y+z)
			high=maxf(high,h)
			low=minf(low,h)
	position=Vector3(SITE.CENTRE.x,high+0.02,SITE.CENTRE.y)
	finish("stone","stone_wall",Color("#817a6b"),0.92)
	finish("wood","timber",Color("#75513b"),0.86)
	finish("trim","timber",Color("#3c2b21"),0.77)
	finish("roof","clay_roof",Color("#514b43"),0.88)
	finish("door","timber",Color("#946e48"),0.8)
	var glass:=StandardMaterial3D.new()
	glass.albedo_color=Color("#695c42")
	glass.roughness=0.31
	glass.emission_enabled=true
	glass.emission=Color("#c99152")
	glass.emission_energy_multiplier=0.15
	materials["glass"]=glass
	var iron:=StandardMaterial3D.new()
	iron.albedo_color=Color("#574535")
	iron.metallic=0.6
	iron.roughness=0.48
	materials["iron"]=iron
	var depth: float=high-low+0.34
	part("stone",Vector3(0,0.10-depth*0.5,0),Vector3(4.8,depth,3.2))
	part("stone",Vector3(0,0.28,0),Vector3(4.77,0.46,3.18))
	part("wood",Vector3(0,1.6,0),Vector3(4.58,2.25,2.98))
	for i in range(12):
		var y: float=0.57+float(i)*0.18
		for z in [-1.52,1.52]: part("wood",Vector3(0,y,z),Vector3(4.64,0.17,0.13))
		for x in [-2.32,2.32]: part("wood",Vector3(x,y,0),Vector3(0.13,0.17,3.10))
	for x in [-2.34,2.34]:
		for z in [-1.54,1.54]: part("trim",Vector3(x,1.61,z),Vector3(0.18,2.40,0.18))
	for z in [-1.55,1.55]: part("trim",Vector3(0,2.72,z),Vector3(4.83,0.15,0.16))
	# Roof rises toward the long ridge, with overlapping courses and closed gables.
	for side in [-1.0,1.0]:
		var angle: float=side*0.46
		part("roof",Vector3(0,3.15,side*0.86),Vector3(5.05,0.18,1.98),Vector3(angle,0,0))
		for i in range(8):
			var t: float=(float(i)+0.5)/8.0
			part("roof",Vector3(0,3.58-t*0.86,side*t*1.83),Vector3(5.08,0.075,0.12),Vector3(angle,0,0))
		for i in range(9):
			var z: float=side*(float(i)+0.5)*0.17
			var h: float=maxf(0.10,0.85-absf(z)*0.50)
			for x in [-2.30,2.30]: part("wood",Vector3(x,2.75+h*0.5,z),Vector3(0.14,h,0.18))
	part("trim",Vector3(0,3.66,0),Vector3(5.1,0.15,0.18))
	part("stone",Vector3(-1.72,3.30,-0.75),Vector3(0.48,1.4,0.46))
	part("stone",Vector3(-1.72,4.03,-0.75),Vector3(0.61,0.14,0.61))
	# Recess-like dark timber frames, six individual panes and projecting sills.
	for x in [-1.44,1.44]:
		part("trim",Vector3(x,1.64,1.60),Vector3(1.02,1.12,0.14))
		for i in range(2):
			for j in range(3): part("glass",Vector3(x+(float(i)-0.5)*0.43,1.64+(float(j)-1.0)*0.32,1.685),Vector3(0.40,0.29,0.025))
		part("trim",Vector3(x,1.03,1.68),Vector3(1.08,0.09,0.23))
		for side in [-1,1]: part("door",Vector3(x+float(side)*0.62,1.64,1.63),Vector3(0.22,1.03,0.10))
	part("trim",Vector3(0,1.22,1.61),Vector3(1.22,2.02,0.16))
	for i in range(6): part("door",Vector3((float(i)-2.5)*0.166,1.22,1.71),Vector3(0.16,1.89,0.065))
	for y in [0.60,1.60]: part("iron",Vector3(0,y,1.75),Vector3(1.03,0.055,0.025))
	part("iron",Vector3(0.38,1.09,1.77),Vector3(0.075,0.075,0.07))
	# Small canopy and a threshold whose bottom meets the sampled terrain.
	part("trim",Vector3(0,2.43,1.75),Vector3(1.65,0.10,0.38),Vector3(0.18,0,0))
	for x in [-0.73,0.73]: part("trim",Vector3(x,2.23,1.69),Vector3(0.08,0.32,0.11),Vector3(0.3,0,0))
	var ground: float=world.call("height",SITE.DOOR.x,SITE.DOOR.y)
	var bottom: float=minf(ground-position.y,0.02)
	part("stone",Vector3(0,(bottom+0.16)*0.5,1.84),Vector3(1.40,maxf(0.12,0.16-bottom),0.38))
	part("trim",Vector3(0,2.83,1.62),Vector3(2.45,0.39,0.13))
	part("door",Vector3(0,2.83,1.70),Vector3(2.31,0.30,0.035))
	flush()
	var sign_label:=Label3D.new()
	sign_label.text="WAYFARER'S ARCHIVE"
	sign_label.font_size=42
	sign_label.pixel_size=0.0024
	sign_label.outline_size=0
	sign_label.modulate=Color("#f0d7a4")
	add_child(sign_label)
	sign_label.position=Vector3(0,2.83,1.73)

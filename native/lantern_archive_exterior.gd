extends Node3D
const SITE=preload("res://lantern_archive_site.gd")
const HD=preload("res://architecture_hd.gd")
const FIT=preload("res://accessory_fit.gd")
var reel: Node3D
var lights: Array[OmniLight3D]=[]
var panes: Array[StandardMaterial3D]=[]
var glow: StandardMaterial3D
var clock: float=0.0
var last_lighting: Array=[]

static func finish(id: String,tint: Color,rough: float) -> Material:
	var pbr: Material=HD.surface_material(id,tint,rough)
	if pbr!=null: return pbr
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=rough
	return mat

func _box(parent: Node3D,at: Vector3,size: Vector3,mat: Material,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	node.rotation=rot
	return node

func _tube(parent: Node3D,paths: Array,r: float,mat: Material) -> void:
	var node:=MeshInstance3D.new()
	node.mesh=FIT.tube(paths,r,8)
	node.material_override=mat
	parent.add_child(node)

func _cylinder(parent: Node3D,at: Vector3,r: float,depth: float,mat: Material,rotation_value: Vector3=Vector3.ZERO) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=depth
	mesh.radial_segments=24
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	node.rotation=rotation_value

func _arch(x: float,y: float,z: float,w: float,h: float,mat: Material) -> void:
	var path:=PackedVector3Array()
	var r: float=w*0.5
	path.append(Vector3(x-r,y-h*0.5,z))
	for i in range(25):
		var a: float=PI-PI*float(i)/24.0
		path.append(Vector3(x+cos(a)*r,y+h*0.5-r+sin(a)*r,z))
	path.append(Vector3(x+r,y-h*0.5,z))
	_tube(self,[path],0.045,mat)

func _window(x: float,y: float,z: float,wood: Material,brass: Material) -> void:
	_box(self,Vector3(x,y,z),Vector3(0.94,1.26,0.075),wood)
	var palette: Array[Color]=[Color("#71534e"),Color("#cba66a"),Color("#5b7772"),Color("#8d5968"),Color("#b28a58"),Color("#68857c")]
	for iy in range(3):
		for ix in range(2):
			var c: Color=palette[iy*2+ix]
			var glass:=StandardMaterial3D.new()
			glass.albedo_color=c.darkened(0.22)
			glass.roughness=0.19
			glass.metallic=0.24
			glass.emission_enabled=true
			glass.emission=c
			glass.emission_energy_multiplier=0.10
			panes.append(glass)
			_box(self,Vector3(x+(float(ix)-0.5)*0.405,y+(float(iy)-1.0)*0.365,z+0.05),Vector3(0.389,0.347,0.022),glass)
	_arch(x,y,z+0.08,0.94,1.35,brass)
	_box(self,Vector3(x,y,z+0.078),Vector3(0.024,1.14,0.04),brass)
	_box(self,Vector3(x,y-0.64,z+0.06),Vector3(1.05,0.10,0.24),wood)

func _lantern(at: Vector3,brass: Material) -> void:
	_box(self,at+Vector3(0,0.20,-0.05),Vector3(0.11,0.07,0.25),brass)
	_box(self,at,Vector3(0.16,0.24,0.16),glow)
	for x in [-0.095,0.095]:
		for z in [-0.095,0.095]:
			_box(self,at+Vector3(x,0,z),Vector3(0.025,0.27,0.025),brass)
	_box(self,at+Vector3(0,0.15,0),Vector3(0.23,0.055,0.23),brass)
	_box(self,at-Vector3(0,0.15,0),Vector3(0.22,0.045,0.22),brass)
	var light:=OmniLight3D.new()
	light.light_color=Color("#ffd19a")
	light.light_energy=0.0
	light.omni_range=4.0
	light.shadow_enabled=false
	light.light_volumetric_fog_energy=0.0
	add_child(light)
	light.position=at+Vector3(0,0,0.22)
	lights.append(light)

func build(world: Node3D) -> void:
	name="LanternArchiveExterior"
	var centre: Vector2=SITE.CENTRE
	var high: float=-INF
	var low: float=INF
	for x in [-2.7,0.0,2.7]:
		for z in [-2.25,0.0,2.25]:
			var h: float=world.call("height",centre.x+x,centre.y+z)
			high=maxf(high,h)
			low=minf(low,h)
	position=Vector3(centre.x,high+0.035,centre.y)
	var stone: Material=finish("stone_wall",Color("#817464"),0.91)
	var pale: Material=finish("plaster",Color("#c3b39a"),0.93)
	var timber: Material=finish("timber",Color("#382c2b"),0.72)
	var door_wood: Material=finish("timber",Color("#624238"),0.72)
	var roof: Material=finish("clay_roof",Color("#534047"),0.86)
	var velvet: Material=finish("linen",Color("#762f42"),0.88)
	var brass: Material=FIT.metal(Color("#b69a60"))
	var iron: Material=FIT.metal(Color("#48464a"))
	glow=StandardMaterial3D.new()
	glow.albedo_color=Color("#e6bc7c")
	glow.emission_enabled=true
	glow.emission=Color("#ffc879")
	glow.emission_energy_multiplier=0.20
	# Foundation extends down to the actual sampled terrain, not a floating slab.
	var depth: float=high-low+0.38
	_box(self,Vector3(0,-depth*0.5+0.11,0),Vector3(5.4,depth,4.50),stone)
	_box(self,Vector3(0,0.35,0),Vector3(5.35,0.55,4.43),stone)
	_box(self,Vector3(0,1.72,0),Vector3(5.22,2.28,4.30),pale)
	_box(self,Vector3(0,2.92,0),Vector3(5.42,0.15,4.48),timber)
	for x in [-2.58,2.58]:
		for z in [-2.12,2.12]:
			_box(self,Vector3(x,1.55,z),Vector3(0.18,2.78,0.18),timber)
	for z in [-2.17,2.17]:
		for x in [-1.25,1.25]:
			_box(self,Vector3(x,1.74,z),Vector3(0.12,2.34,0.15),timber)
		_box(self,Vector3(0,0.65,z),Vector3(5.35,0.15,0.16),timber)
		_box(self,Vector3(0,2.52,z),Vector3(5.35,0.12,0.16),timber)
	for x in [-2.64,2.64]:
		_box(self,Vector3(x,1.6,0),Vector3(0.16,2.6,0.13),timber)
		_box(self,Vector3(x,2.5,0),Vector3(0.16,0.15,4.35),timber)
		for z in [-1.1,1.1]:
			_box(self,Vector3(x,2.17,z),Vector3(0.15,0.13,1.62),timber,Vector3(z*0.39,0,0))
	# Raised gable and overlapping slate-like roof courses, with restrained trim.
	for side in [-1.0,1.0]:
		var slant: float=side*0.43
		_box(self,Vector3(side*1.40,3.54,0),Vector3(3.08,0.19,4.8),roof,Vector3(0,0,-slant))
		for i in range(9):
			var t: float=(float(i)+0.5)/9.0
			var x: float=side*(0.14+t*2.61)
			var y: float=4.17-t*1.18
			_box(self,Vector3(x,y,0),Vector3(0.11,0.055,4.76),roof,Vector3(0,0,-slant))
		for z in [-2.34,2.34]:
			_box(self,Vector3(side*1.39,3.54,z),Vector3(3.12,0.17,0.14),timber,Vector3(0,0,-slant))
		for i in range(5):
			var x: float=side*(0.26+float(i)*0.48)
			var h: float=maxf(0.12,1.12-absf(x)*0.43)
			for z in [-2.12,2.12]: _box(self,Vector3(x,2.95+h*0.5,z),Vector3(0.47,h,0.11),pale)
	_box(self,Vector3(0,4.19,0),Vector3(0.20,0.15,4.82),timber)
	_box(self,Vector3(-1.72,3.65,-0.90),Vector3(0.57,1.24,0.59),stone)
	_box(self,Vector3(-1.72,4.29,-0.90),Vector3(0.73,0.14,0.73),stone)
	# Symmetric front windows and a deep timber door with carved arch.
	for x in [-1.83,1.83]: _window(x,1.66,2.20,timber,brass)
	_box(self,Vector3(0,1.20,2.19),Vector3(1.42,2.04,0.19),timber)
	for i in range(7):
		_box(self,Vector3((float(i)-3.0)*0.174,1.13,2.30),Vector3(0.169,1.88,0.08),door_wood)
	_arch(0,1.24,2.36,1.42,2.19,timber)
	for y in [0.54,1.58]: _box(self,Vector3(0,y,2.37),Vector3(1.24,0.085,0.04),iron)
	_cylinder(self,Vector3(0.42,1.10,2.40),0.045,0.035,brass,Vector3(PI*0.5,0,0))
	# Burgundy awning uses narrow sewn panels and a scalloped edge.
	for i in range(9):
		var x: float=(float(i)-4.0)*0.205
		_box(self,Vector3(x,2.42,2.35),Vector3(0.202,0.045,0.53),velvet,Vector3(0.28,0,0))
		_box(self,Vector3(x,2.31,2.60),Vector3(0.20,0.14,0.035),velvet)
	_box(self,Vector3(0,2.24,2.61),Vector3(1.85,0.028,0.032),brass)
	# Hanging sign and open-work reel, not a printed logo.
	_box(self,Vector3(0,2.79,2.29),Vector3(2.47,0.44,0.12),timber)
	_box(self,Vector3(0,2.79,2.37),Vector3(2.37,0.35,0.045),velvet)
	for y in [2.59,2.99]: _box(self,Vector3(0,y,2.40),Vector3(2.46,0.035,0.04),brass)
	var sign_text:=Label3D.new()
	sign_text.text="THE LANTERN ARCHIVE"
	sign_text.font_size=42
	sign_text.pixel_size=0.0024
	sign_text.outline_size=0
	sign_text.modulate=Color("#e6cf9b")
	sign_text.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	sign_text.no_depth_test=false
	add_child(sign_text)
	sign_text.position=Vector3(0,2.79,2.405)
	reel=Node3D.new()
	reel.name="BrassFilmReel"
	add_child(reel)
	reel.position=Vector3(0,3.55,2.24)
	for radius in [0.39,0.32]:
		var ring:=PackedVector3Array()
		for i in range(49):
			var a: float=TAU*float(i)/48.0
			ring.append(Vector3(cos(a)*radius,sin(a)*radius,0))
		_tube(reel,[ring],0.025,brass)
	for i in range(6):
		var a: float=TAU*float(i)/6.0
		_box(reel,Vector3(cos(a)*0.19,sin(a)*0.19,0),Vector3(0.34,0.055,0.055),brass,Vector3(0,0,a))
	_cylinder(reel,Vector3.ZERO,0.10,0.09,brass,Vector3(PI*0.5,0,0))
	_cylinder(reel,Vector3(0,0,0.055),0.048,0.04,iron,Vector3(PI*0.5,0,0))
	for x in [-0.99,0.99]: _lantern(Vector3(x,1.86,2.27),brass)
	# Ground-hugging threshold and footpath, sampled at the actual terrain.
	for i in range(3):
		var z: float=2.28+float(i)*0.13
		var ground: float=world.call("height",centre.x,centre.y+z)
		var y: float=ground-position.y
		var top: float=lerpf(0.10,y+0.025,float(i)/2.0)
		var height_value: float=maxf(0.05,top-y)
		_box(self,Vector3(0,y+height_value*0.5,z),Vector3(1.45,height_value,0.15),stone)
	visible=true

func presentation(player: Vector3,daylight: float,quality: String,reduce: bool,dt: float) -> void:
	var dist: float=Vector2(player.x-global_position.x,player.z-global_position.z).length()
	var near: bool=dist<38.0
	visible=dist<65.0
	if near and not reduce and is_instance_valid(reel):
		clock=fposmod(clock+minf(dt,0.08)*0.40,TAU)
		reel.rotation.z=clock
	var night: float=1.0-smoothstep(0.12,0.65,daylight)
	var signature: Array=[near,quality,roundi(night*100.0)]
	if signature==last_lighting: return
	last_lighting=signature
	if glow!=null: glow.emission_energy_multiplier=0.18+night*0.9
	for pane in panes: pane.emission_energy_multiplier=0.07+night*0.46
	for light in lights:
		light.visible=near and night>0.08 and quality!="classic"
		light.light_energy=night*0.72

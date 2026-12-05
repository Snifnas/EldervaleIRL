extends Node3D
const HD=preload("res://architecture_hd.gd")
const FIT=preload("res://accessory_fit.gd")
const SCREEN=preload("res://archive_screen.gdshader")
const BEAM=preload("res://archive_beam.gdshader")
var materials: Dictionary={}
var batches: Dictionary={}
var static_groups: Dictionary={}
var batch_meshes: Dictionary={}
var partitions: Array[Dictionary]=[]
var reels: Array[Node3D]=[]
var screen_mat: ShaderMaterial
var beam_mat: ShaderMaterial
var screen: MeshInstance3D
var beam: MeshInstance3D
var projector_light: SpotLight3D
var lamp_mesh: StandardMaterial3D
var projector_anchor:=Vector3(-2.15,1.36,3.36)
var active: bool=true
var clock: float=0.0
var reel_angle: float=0.0
var evidence_surface: Node3D
var evidence_cards: Node3D
var evidence_key: String=""
var evidence_count: int=0
const COLLECTIBLE_ART=preload("res://media_collectible_art.gd")
var canisters: Node3D
var canister_key: String=""

func _finish(id: String,tint: String,rough: float) -> Material:
	var color:=Color(tint)
	var material: Material=HD.surface_material(id,color,rough)
	if material==null:
		var fallback:=StandardMaterial3D.new()
		fallback.albedo_color=color
		fallback.roughness=rough
		return fallback
	return material

func _materials() -> void:
	materials={"walnut":_finish("timber","#44302b",0.76),"oak":_finish("timber","#78543a",0.78),"velvet":_finish("linen","#6e243a",0.90),"velvet_dark":_finish("linen","#481c2b",0.94),"leather":_finish("leather","#50362e",0.72),"plaster":_finish("plaster","#afa18b",0.91),"carpet":_finish("linen","#572a38",0.93),"paper":_finish("linen","#d3c4a0",0.91),"brass":FIT.metal(Color("#ad8853")),"iron":FIT.metal(Color("#454347"))}
	lamp_mesh=StandardMaterial3D.new()
	lamp_mesh.albedo_color=Color("#e7bd7d")
	lamp_mesh.emission_enabled=true
	lamp_mesh.emission=Color("#ffc789")
	lamp_mesh.emission_energy_multiplier=0.48
	materials["lamp"]=lamp_mesh

func _shape(parent: Node3D,mesh: Mesh,material: Material,at: Vector3,scale_value: Vector3=Vector3.ONE,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	parent.add_child(node)
	node.position=at
	node.scale=scale_value
	node.rotation=rot
	return node

func _instance(parent: Node3D,shape: String,at: Vector3,size: Vector3,key: String,rot: Vector3) -> void:
	var transform_value:=Transform3D(Basis.from_euler(rot).scaled_local(size),at)
	var mesh: Mesh=_unit_mesh(shape)
	if parent==self or static_groups.has(parent.get_instance_id()):
		var batch_key: String=shape+"|"+key
		if not batches.has(batch_key): batches[batch_key]=[]
		batches[batch_key].append(transform_value if parent==self else parent.transform*transform_value)
	else:
		var node:=MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=materials[key]
		parent.add_child(node)
		node.transform=transform_value

func _unit_mesh(shape: String) -> Mesh:
	if batch_meshes.has(shape): return batch_meshes[shape]
	var mesh: Mesh
	if shape=="sphere":
		var sphere:=SphereMesh.new()
		sphere.radius=0.5
		sphere.height=1.0
		sphere.radial_segments=12
		sphere.rings=6
		mesh=sphere
	elif shape=="cylinder":
		var cylinder:=CylinderMesh.new()
		cylinder.top_radius=0.5
		cylinder.bottom_radius=0.5
		cylinder.height=1.0
		cylinder.radial_segments=20
		mesh=cylinder
	else:
		var box:=BoxMesh.new()
		box.size=Vector3.ONE
		mesh=box
	batch_meshes[shape]=mesh
	return mesh

func _box(parent: Node3D,at: Vector3,size: Vector3,key: String,rot: Vector3=Vector3.ZERO) -> void:
	_instance(parent,"box",at,size,key,rot)

func _rounded(parent: Node3D,at: Vector3,size: Vector3,key: String,rot: Vector3=Vector3.ZERO) -> void:
	_instance(parent,"sphere",at,size,key,rot)

func _cylinder(parent: Node3D,at: Vector3,r: float,h: float,key: String,rot: Vector3=Vector3.ZERO) -> void:
	_instance(parent,"cylinder",at,Vector3(r*2.0,h,r*2.0),key,rot)

func _label(at: Vector3,label: String,angle: float=0.0) -> void:
	var node:=Label3D.new()
	node.text=label
	node.font_size=42
	node.pixel_size=0.0016
	node.modulate=Color("#e1cba0")
	node.outline_size=0
	add_child(node)
	node.position=at
	node.rotation.y=angle

func _seat(p: Vector3,w: float,d: float,leather: bool=false) -> void:
	var cushion: String="leather" if leather else "velvet"
	var back: String="leather" if leather else "velvet_dark"
	for x in [-1.0,1.0]:
		_box(self,p+Vector3(x*w*0.36,0.26,0),Vector3(0.07,0.52,d*0.81),"walnut")
		_box(self,p+Vector3(x*w*0.43,0.63,0.02),Vector3(0.10,0.10,d*0.83),"oak")
		_rounded(self,p+Vector3(x*w*0.43,0.70,0.02),Vector3(0.12,0.09,d*0.83),cushion)
	_box(self,p+Vector3(0,0.40,0),Vector3(w*0.88,0.15,d*0.83),"walnut")
	_rounded(self,p+Vector3(0,0.52,-0.05),Vector3(w*0.81,0.22,d*0.88),cushion)
	_box(self,p+Vector3(0,0.75,d*0.36),Vector3(w*0.88,0.78,0.12),"walnut",Vector3(-0.09,0,0))
	_rounded(self,p+Vector3(0,0.85,d*0.28),Vector3(w*0.88,0.82,0.23),back,Vector3(-0.09,0,0))
	for x in [-0.19,0.0,0.19]:
		_rounded(self,p+Vector3(x*w,0.86,d*0.15),Vector3(0.032,0.032,0.020),"brass")

func _table(p: Vector3,w: float,d: float,h: float=0.80) -> void:
	_box(self,p+Vector3(0,h,0),Vector3(w,0.11,d),"oak")
	_box(self,p+Vector3(0,h-0.10,0),Vector3(w*0.95,0.12,d*0.94),"walnut")
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			_box(self,p+Vector3(x*w*0.40,h*0.44,z*d*0.38),Vector3(0.095,h*0.88,0.095),"walnut")
			_box(self,p+Vector3(x*w*0.40,0.07,z*d*0.38),Vector3(0.11,0.10,0.11),"brass")

func _reel(parent: Node3D,at: Vector3,r: float) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	root.position=at
	var rings: Array=[]
	for z in [-0.027,0.027]:
		var points:=PackedVector3Array()
		for i in range(41):
			var a: float=TAU*float(i)/40.0
			points.append(Vector3(cos(a)*r,sin(a)*r,z))
		rings.append(points)
	var ring_mesh: Mesh=FIT.tube(rings,0.014,7)
	_shape(root,ring_mesh,materials["brass"],Vector3.ZERO)
	for i in range(5):
		var a: float=TAU*float(i)/5.0
		_box(root,Vector3(cos(a)*r*0.48,sin(a)*r*0.48,0),Vector3(r*0.96,0.035,0.045),"brass",Vector3(0,0,a))
	_cylinder(root,Vector3.ZERO,r*0.24,0.08,"iron",Vector3(PI*0.5,0,0))
	_cylinder(root,Vector3.ZERO,r*0.73,0.047,"iron",Vector3(PI*0.5,0,0))
	return root

func _projector(p: Vector3) -> void:
	_table(p,1.15,0.85,0.83)
	var housing: Vector3=p+Vector3(0,1.13,0)
	_box(self,housing,Vector3(0.54,0.43,0.54),"iron")
	_box(self,housing+Vector3(0,0.23,0),Vector3(0.50,0.07,0.51),"brass")
	for y in range(4):
		_box(self,housing+Vector3(0.277,-0.10+float(y)*0.065,0),Vector3(0.025,0.018,0.31),"brass")
	for x in [-0.19,0.19]:
		_box(self,housing+Vector3(x,-0.23,0),Vector3(0.13,0.06,0.50),"walnut")
	_cylinder(self,projector_anchor+Vector3(0,0,-0.12),0.11,0.22,"brass",Vector3(PI*0.5,0,0))
	_cylinder(self,projector_anchor+Vector3(0,0,-0.24),0.085,0.04,"iron",Vector3(PI*0.5,0,0))
	_cylinder(self,projector_anchor+Vector3(0,0,-0.27),0.064,0.018,"lamp",Vector3(PI*0.5,0,0))
	reels.append(_reel(self,p+Vector3(-0.18,1.69,0.03),0.28))
	reels.append(_reel(self,p+Vector3(0.27,1.52,0.03),0.18))
	# Projected image is original procedural art, never video or a TV frame.
	screen_mat=ShaderMaterial.new()
	screen_mat.shader=SCREEN
	var quad:=QuadMesh.new()
	quad.size=Vector2(4.65,2.18)
	screen=_shape(self,quad,screen_mat,Vector3(-2.15,1.68,-4.30))
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lens_point: Vector3=projector_anchor+Vector3(0,0,-0.28)
	var screen_point: Vector3=Vector3(-2.15,1.68,-4.25)
	var delta: Vector3=screen_point-lens_point
	var cone:=CylinderMesh.new()
	cone.bottom_radius=0.055
	cone.top_radius=1.24
	cone.height=delta.length()
	cone.radial_segments=32
	beam_mat=ShaderMaterial.new()
	beam_mat.shader=BEAM
	beam=_shape(self,cone,beam_mat,(lens_point+screen_point)*0.5)
	beam.quaternion=Quaternion(Vector3.UP,delta.normalized())
	# Wide horizontal image, vertically constrained beam.
	beam.scale=Vector3(1.7,1.0,0.80)
	beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	projector_light=SpotLight3D.new()
	add_child(projector_light)
	projector_light.position=lens_point
	projector_light.look_at(to_global(screen_point),Vector3.UP)
	projector_light.light_color=Color("#ffead0")
	projector_light.light_energy=0.55
	projector_light.spot_range=8.1
	projector_light.spot_angle=17.0
	projector_light.shadow_enabled=false
	projector_light.light_volumetric_fog_energy=0.0

func _screen_frame(p: Vector3) -> void:
	_box(self,p+Vector3(0,1.68,0),Vector3(5.15,2.59,0.16),"walnut")
	_box(self,p+Vector3(0,0.34,0),Vector3(5.46,0.24,0.58),"oak")
	for side in [-1.0,1.0]:
		for i in range(8):
			var x: float=side*(2.27+float(i)*0.057)
			_box(self,p+Vector3(x,1.70,0.19+0.035*sin(float(i)*1.7)),Vector3(0.065,2.62,0.12),"velvet" if i%2==0 else "velvet_dark")
		_box(self,p+Vector3(side*2.50,1.22,0.31),Vector3(0.40,0.055,0.05),"brass")
	_box(self,p+Vector3(0,2.98,0.20),Vector3(5.50,0.16,0.31),"velvet_dark")
	_box(self,p+Vector3(0,2.87,0.37),Vector3(5.45,0.032,0.036),"brass")

func _case(p: Vector3,w: float,d: float,turn: bool) -> void:
	var root:=Node3D.new()
	add_child(root)
	root.position=p
	root.rotation.y=0.0 if turn else -PI*0.5
	static_groups[root.get_instance_id()]=true
	var length: float=w if turn else d
	var depth: float=d if turn else w
	_box(root,Vector3(0,1.32,-depth*0.42),Vector3(length,2.64,0.08),"walnut")
	for x in [-1.0,1.0]: _box(root,Vector3(x*(length*0.5-0.04),1.32,0),Vector3(0.08,2.64,depth),"oak")
	for row in range(5):
		var y: float=0.16+float(row)*0.52
		_box(root,Vector3(0,y,0),Vector3(length,0.075,depth),"oak")
		for i in range(maxi(1,floori(length/0.33))):
			var x: float=-length*0.5+0.19+float(i)*0.33
			_cylinder(root,Vector3(x,y+0.18,0.05),0.137,0.055,"iron",Vector3(PI*0.5,0,0))
			_cylinder(root,Vector3(x,y+0.18,0.085),0.115,0.018,"brass",Vector3(PI*0.5,0,0))
			_cylinder(root,Vector3(x,y+0.18,0.097),0.033,0.013,"walnut",Vector3(PI*0.5,0,0))
	_box(root,Vector3(0,2.67,0),Vector3(length+0.06,0.12,depth+0.05),"walnut")

func _paper(p: Vector3,w: float,d: float,angle: float=0.0) -> void:
	_box(self,p,Vector3(w,0.012,d),"paper",Vector3(0,angle,0))
	for i in range(4):
		var off:=Vector3(0,0.008,-d*0.30+float(i)*d*0.18).rotated(Vector3.UP,angle)
		_box(self,p+off,Vector3(w*0.63,0.002,0.008),"walnut",Vector3(0,angle,0))

func _board(p: Vector3) -> void:
	var root:=Node3D.new()
	add_child(root)
	root.position=p+Vector3(0,1.75,0)
	root.rotation.y=-PI*0.5
	static_groups[root.get_instance_id()]=true
	_box(root,Vector3.ZERO,Vector3(1.94,1.30,0.12),"walnut")
	_box(root,Vector3(0,0,0.07),Vector3(1.81,1.17,0.035),"oak")
	evidence_surface=root
	refresh_evidence([])

func refresh_evidence(cards: Array) -> void:
	if not is_instance_valid(evidence_surface): return
	# Latest eight covered entries, oldest to newest across the display.
	# Public room art never shows personal theory text.
	var display: Array=cards.slice(maxi(0,cards.size()-8))
	var key: String=str(display.map(func(row: Dictionary): return row["id"]))
	if is_instance_valid(evidence_cards) and evidence_key==key and evidence_count==cards.size(): return
	evidence_key=key
	evidence_count=cards.size()
	if is_instance_valid(evidence_cards):
		evidence_surface.remove_child(evidence_cards)
		evidence_cards.queue_free()
	evidence_cards=Node3D.new()
	evidence_cards.name="CoveredEpisodeCards"
	evidence_surface.add_child(evidence_cards)
	var thread:=StandardMaterial3D.new()
	thread.albedo_color=Color("#802e36")
	thread.roughness=0.87
	var links: Array=[]
	var positions: Array[Vector3]=[]
	for i in range(display.size()):
		var x: float=-0.65+float(i%4)*0.43
		var y: float=0.29-float(floori(float(i)/4.0))*0.54
		var at:=Vector3(x,y,0.12)
		positions.append(at)
		_box(evidence_cards,at,Vector3(0.35,0.43,0.013),"paper",Vector3(0,0,float(i%3-1)*0.05))
		_rounded(evidence_cards,at+Vector3(0,0.18,0.022),Vector3(0.035,0.035,0.027),"brass")
		var tag:=Label3D.new()
		tag.text=str(display[i]["id"]).to_upper()
		tag.font_size=32
		tag.pixel_size=0.00155
		tag.modulate=Color("#382820")
		tag.outline_size=0
		evidence_cards.add_child(tag)
		tag.position=at+Vector3(0,0.10,0.022)
		for j in range(3):
			_box(evidence_cards,at+Vector3(0,-0.01-float(j)*0.043,0.018),Vector3(0.23-float(j)*0.035,0.008,0.003),"walnut")
		# Thread indicates a shared explicitly mentioned topic, not guilt.
		for prev in range(i-1,-1,-1):
			var shared: bool=false
			for topic in display[i]["topics"]:
				if topic!="Jane" and display[prev]["topics"].has(topic): shared=true
			if shared:
				var p: Vector3=positions[prev]+Vector3(0,0.18,0.035)
				var q: Vector3=at+Vector3(0,0.18,0.035)
				links.append(PackedVector3Array([p,p.lerp(q,0.5)+Vector3(0,-0.035,0.015),q]))
				break
	if not links.is_empty(): _shape(evidence_cards,FIT.tube(links,0.006,5),thread,Vector3.ZERO)
	if display.is_empty():
		var label:=Label3D.new()
		label.text="THE SCARLET ARCHIVE\nAwaiting observations"
		label.font_size=32
		label.pixel_size=0.002
		label.modulate=Color("#ead4a6")
		label.outline_size=0
		evidence_cards.add_child(label)
		label.position=Vector3(0,0,0.14)

func _wall(row: Dictionary) -> void:
	var group:=Node3D.new()
	add_child(group)
	group.position=Vector3(row["x"],0,row["z"])
	var w: float=row["w"]
	var d: float=row["d"]
	_box(self,group.position+Vector3(0,0.07,0),Vector3(w+0.03,0.14,d+0.03),"walnut")
	_box(group,Vector3(0,1.47,0),Vector3(w,2.68,d),"plaster")
	_box(group,Vector3(0,0.46,0),Vector3(w+0.03,0.68,d+0.03),"walnut")
	_box(group,Vector3(0,2.86,0),Vector3(w+0.06,0.16,d+0.06),"oak")
	partitions.append({"node":group,"axis":0 if w<d else 1,"value":group.position.x if w<d else group.position.z})

func _flush() -> void:
	for key in batches:
		var rows: Array=batches[key]
		var shape: String=str(key).get_slice("|",0)
		var material_key: String=str(key).get_slice("|",1)
		var mesh: Mesh=_unit_mesh(shape)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=rows.size()
		for i in range(rows.size()): mm.set_instance_transform(i,rows[i])
		var node:=MultiMeshInstance3D.new()
		node.name="Archive_"+str(key)
		node.multimesh=mm
		node.material_override=materials[material_key]
		node.layers=node.layers|(1<<18)
		add_child(node)
	batches.clear()

func build(plan: Dictionary) -> void:
	_materials()
	_box(self,Vector3(-2.15,0.012,0.1),Vector3(1.52,0.024,8.85),"carpet")
	for x in [-2.88,-1.42]:
		_box(self,Vector3(x,0.027,0.1),Vector3(0.035,0.006,8.75),"brass")
	for row in plan["walls"]: _wall(row)
	for item in plan["items"]:
		var p:=Vector3(item["x"],0,item["z"])
		var w: float=item["w"]
		var d: float=item["d"]
		match str(item["kind"]):
			"screen": _screen_frame(p)
			"seat": _seat(p,w,d)
			"armchair": _seat(p,w,d,true)
			"projector": _projector(p)
			"reelcase": _case(p,w,d,bool(item.get("turn",false)))
			"catalogue","desk":
				_table(p,w,d)
				_paper(p+Vector3(-0.22,0.865,0.02),0.37,0.28,0.12)
				_paper(p+Vector3(0.25,0.865,-0.12),0.24,0.32,-0.18)
				_cylinder(self,p+Vector3(0.32,0.97,0.19),0.075,0.18,"brass")
				_rounded(self,p+Vector3(0.32,1.07,0.19),Vector3(0.19,0.11,0.19),"lamp")
			"board": _board(p)
	for z in [-3.6,-0.7,2.0]:
		_box(self,Vector3(-5.77,1.94,z),Vector3(0.12,0.32,0.25),"brass")
		_rounded(self,Vector3(-5.61,1.94,z),Vector3(0.25,0.38,0.25),"lamp")
	_label(Vector3(4.18,2.75,-4.34),"REEL LIBRARY")
	_label(Vector3(4.15,2.77,4.78),"INVESTIGATION STUDY",PI)
	_flush()

func refresh_collectibles(chapters: Array) -> void:
	var key: String=str(chapters)
	if is_instance_valid(canisters) and key==canister_key: return
	canister_key=key
	if is_instance_valid(canisters):
		remove_child(canisters)
		canisters.queue_free()
	canisters=Node3D.new()
	canisters.name="CompletedChapterCanisters"
	add_child(canisters)
	# On top of the existing side reel cabinet, inside its collision footprint.
	for i in range(chapters.size()):
		var model: Node3D=COLLECTIBLE_ART.canister(int(chapters[i]))
		canisters.add_child(model)
		model.position=Vector3(5.28,2.735,-3.78+float(i)*0.31)
		model.rotation.y=-PI*0.5

func set_running(value: bool) -> void:
	active=value
	if screen_mat!=null: screen_mat.set_shader_parameter("running",active)
	if is_instance_valid(beam): beam.visible=active
	if is_instance_valid(projector_light): projector_light.visible=active

func presentation(dt: float,quality: String,reduce: bool) -> void:
	if active and not reduce:
		clock=fposmod(clock+minf(dt,0.08),4096.0)
		reel_angle=fposmod(reel_angle+minf(dt,0.08)*1.9,TAU)
		for i in range(reels.size()): reels[i].rotation.z=reel_angle*(1.0 if i==0 else -1.35)
	if screen_mat!=null: screen_mat.set_shader_parameter("film_clock",clock)
	if beam_mat!=null: beam_mat.set_shader_parameter("film_clock",clock)
	if is_instance_valid(beam): beam.visible=active and quality!="classic"
	if is_instance_valid(projector_light): projector_light.visible=active and quality!="classic"

func cutaway(camera: Vector3,viewer: Vector3) -> void:
	var c: Vector3=to_local(camera)
	var p: Vector3=to_local(viewer)
	for wall in partitions:
		var axis: int=0 if wall["axis"]==0 else 2
		var v: float=wall["value"]
		wall["node"].visible=(c[axis]-v)*(p[axis]-v)>=0.0

func show_partitions() -> void:
	for wall in partitions:
		var node: Node3D=wall.get("node")
		if is_instance_valid(node) and not node.visible: node.show()

func sound_anchor() -> Vector3:
	return to_global(projector_anchor) if active else Vector3.INF

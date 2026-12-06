extends RefCounted
# VA8: original bounded display geometry. No network, physics bodies, reward writes,
# per-frame scripts, private note text, external cover art, or runtime asset downloads.
const C=preload("res://veiled_archive_catalog.gd")
const TITLE="The Veiled Archive"
const ID=C.ID
const COLORS=["#51465b","#b19b7c","#b59a55","#842b3c","#aa925e","#648b9b","#512b41"]
const SHELF_IDS=["jung","branches"]
static var materials: Dictionary={}
static var meshes: Dictionary={}

static func earned(s: Dictionary,name: String,reward: String) -> bool:
	if str(s.get("name","")).to_lower()!=C.OWNER: return false
	var record: Variant=s.get("questCompletions",{}).get(name)
	return record is Dictionary and record.get("item")==reward and record.get("t") is String and not str(record["t"]).is_empty() and s.get("quests",{}).get(name,0)==1

static func records(s: Dictionary) -> Array:
	var result: Array=[]
	for i in range(C.ROWS.size()):
		var row: Array=C.ROWS[i]
		if earned(s,row[0],row[5]): result.append({"index":i,"quest":row[0],"name":row[5],"color":row[9]})
	for i in range(C.BRANCH_ROWS.size()):
		var row: Array=C.BRANCH_ROWS[i]
		if earned(s,row[2],row[6]): result.append({"index":7+i,"quest":row[2],"name":row[6],"color":"#a39470"})
	return result

static func signature(s: Dictionary) -> String:
	var keys:=PackedStringArray()
	for row in records(s): keys.append(str(row["index"]))
	return ",".join(keys)

static func mat(hex: String,metal: float=0.0,rough: float=0.75) -> StandardMaterial3D:
	var key: String=hex+":"+str(metal)+":"+str(rough)
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.metallic=metal
		m.roughness=rough
		materials[key]=m
	return materials[key]

static func box(root: Node3D,p: Vector3,size: Vector3,material: Material) -> MeshInstance3D:
	var key: String="box:"+str(size)
	if not meshes.has(key):
		var mesh:=BoxMesh.new()
		mesh.size=size
		meshes[key]=mesh
	var part:=MeshInstance3D.new()
	part.mesh=meshes[key]
	part.material_override=material
	root.add_child(part)
	part.position=p
	return part

static func ring(root: Node3D,p: Vector3,r: float,t: float,material: Material) -> MeshInstance3D:
	var key: String="ring:"+str(r)+":"+str(t)
	if not meshes.has(key):
		var mesh:=TorusMesh.new()
		mesh.inner_radius=r-t
		mesh.outer_radius=r+t
		mesh.rings=24
		mesh.ring_segments=12
		meshes[key]=mesh
	var part:=MeshInstance3D.new()
	part.mesh=meshes[key]
	part.material_override=material
	root.add_child(part)
	part.position=p
	return part

static func label(root: Node3D,text: String,p: Vector3,size: int=28,scale_px: float=0.0015) -> Label3D:
	var l:=Label3D.new()
	l.text=text
	l.font_size=size
	l.pixel_size=scale_px
	l.modulate=Color("#e4c891")
	l.outline_size=3
	root.add_child(l)
	l.position=p
	return l

# Upright, edition-like fictional volume. Front cover is original geometric foil,
# not a reproduction of Jung's actual Red Book or another published cover.
static func book(title: String,color: String,width: float=0.19,height: float=0.26,depth: float=0.055) -> Node3D:
	var root:=Node3D.new()
	root.name="ArchiveVolume"
	var leather: Material=mat(color)
	var foil: Material=mat("#bfa36b",0.48,0.42)
	box(root,Vector3(0,height*0.5,0),Vector3(width-0.012,height-0.016,depth-0.010),mat("#d8c8a9"))
	for side in [-1.0,1.0]:
		box(root,Vector3(0,height*0.5,float(side)*depth*0.5),Vector3(width,height,0.004),leather)
	box(root,Vector3(-width*0.5+0.006,height*0.5,0),Vector3(0.012,height,depth+0.004),leather)
	for y in [0.018,height-0.018]:
		box(root,Vector3(0,y,depth*0.5+0.003),Vector3(width-0.028,0.002,0.002),foil)
	for x in [-width*0.5+0.014,width*0.5-0.014]:
		box(root,Vector3(x,height*0.5,depth*0.5+0.003),Vector3(0.002,height-0.036,0.002),foil)
	var emblem:=box(root,Vector3(0,height*0.60,depth*0.5+0.004),Vector3(0.037,0.037,0.002),foil)
	emblem.rotation.z=PI*0.25
	var short_title: String=title if title.length()<=21 else title.substr(0,20)+"…"
	label(root,short_title,Vector3(0,height*0.27,depth*0.5+0.006),22,0.00032)
	for i in range(5):
		box(root,Vector3(-width*0.5-0.0005,0.035+float(i)*(height-0.07)/4.0,0),Vector3(0.002,0.003,depth),foil)
	return root

static func artifact(index: int,name: String,color: String) -> Node3D:
	if index==0 or index==3 or index>=7: return book(name,color,0.20 if index==3 else 0.18,0.28 if index==3 else 0.24,0.060 if index==3 else 0.045)
	var root:=Node3D.new()
	root.name="ArchiveArtefact"
	var gold: Material=mat("#c4a46a",0.72,0.35)
	var dark: Material=mat(color)
	box(root,Vector3(0,0.018,0),Vector3(0.20,0.036,0.14),mat("#382c27"))
	match index:
		1:
			# Fragment, cut from an authored oval porcelain mask.
			var m:=SphereMesh.new()
			m.radius=0.095
			m.height=0.19
			m.radial_segments=24
			m.rings=12
			var mask:=MeshInstance3D.new()
			mask.mesh=m
			mask.material_override=dark
			root.add_child(mask)
			mask.position=Vector3(0,0.14,0)
			mask.scale=Vector3(0.78,1.1,0.23)
			for x in [-0.032,0.032]:
				var eye:=box(root,Vector3(x,0.162,0.021),Vector3(0.035,0.012,0.007),mat("#302721"))
				eye.rotation.z=float(x)*4.0
		2:
			var disc:=ring(root,Vector3(0,0.135,0),0.087,0.008,gold)
			disc.rotation.x=PI*0.5
			for i in range(3):
				var rod:=box(root,Vector3(0,0.135,0),Vector3(0.006,0.14,0.008),gold)
				rod.rotation.z=float(i)*PI/3.0
		4:
			var band:=ring(root,Vector3(0,0.115,0),0.038,0.009,gold)
			band.rotation.x=PI*0.5
			box(root,Vector3(0,0.158,0),Vector3(0.045,0.028,0.03),dark)
			box(root,Vector3(0,0.174,0),Vector3(0.024,0.004,0.019),gold)
		5:
			var frame:=ring(root,Vector3(-0.02,0.15,0),0.064,0.008,gold)
			frame.rotation.x=PI*0.5
			var lens:=mat("#8fbac8",0.1,0.18)
			var lens_mesh:=CylinderMesh.new()
			lens_mesh.top_radius=0.055
			lens_mesh.bottom_radius=0.055
			lens_mesh.height=0.009
			lens_mesh.radial_segments=24
			var glass:=MeshInstance3D.new()
			glass.mesh=lens_mesh
			glass.material_override=lens
			root.add_child(glass)
			glass.position=Vector3(-0.02,0.15,0)
			glass.rotation.x=PI*0.5
			var handle:=box(root,Vector3(0.043,0.083,0),Vector3(0.016,0.11,0.018),mat("#51403a"))
			handle.rotation.z=0.62
		6:
			# Folded ceremonial cloth, not a second equipable inventory object.
			for i in range(3):
				box(root,Vector3(0,0.048+0.018*float(i),0),Vector3(0.17-0.012*float(i),0.018,0.11),dark)
			box(root,Vector3(0,0.098,0),Vector3(0.14,0.002,0.008),gold)
	return root

static func furniture(root: Node3D,p: Vector3,size: Vector3) -> void:
	var wood: Material=mat("#49342c")
	var trim: Material=mat("#75563d")
	box(root,p+Vector3(0,size.y*0.5,0),size,wood)
	box(root,p+Vector3(0,size.y+0.025,0),Vector3(size.x+0.08,0.05,size.z+0.08),trim)
	for x in [-size.x*0.5+0.055,size.x*0.5-0.055]:
		box(root,p+Vector3(x,size.y*0.5,size.z*0.5+0.005),Vector3(0.08,size.y,0.025),trim)

static func floor_plan() -> Dictionary:
	var items: Array=[
		{"kind":"collection","x":0.0,"z":-3.85,"w":5.4,"d":0.7},
		{"kind":"branchcase","x":0.0,"z":-2.45,"w":3.8,"d":0.65},
		{"kind":"Shelf_Large","x":-4.3,"z":-2.55,"w":1.55,"d":0.95,"angle":PI*0.5},
		{"kind":"Shelf_Large","x":4.3,"z":-2.55,"w":1.55,"d":0.95,"angle":-PI*0.5},
		{"kind":"Table_RoundLarge","x":-2.9,"z":0.25,"w":1.35,"d":1.35,"angle":0.0},
		{"kind":"Table_RoundLarge","x":2.9,"z":0.25,"w":1.35,"d":1.35,"angle":0.0},
		{"kind":"Chair_1","x":-2.9,"z":1.38,"w":0.55,"d":0.55,"angle":0.0},
		{"kind":"Chair_1","x":2.9,"z":1.38,"w":0.55,"d":0.55,"angle":0.0}
	]
	var blocks: Array=[]
	for i in items: blocks.append({"x":i["x"],"z":i["z"],"w":i["w"],"d":i["d"]})
	return {"f":0,"w":11.0,"d":9.0,"name":TITLE,"theme":TITLE,"material":"wood","blocks":blocks,"walls":[],"doors":[],"items":items,"rooms":[{"name":"Hall of inquiry","x":0.0,"z":2.5},{"name":"Manuscript gallery","x":0.0,"z":-1.25}],"spawn":{"x":0.0,"z":3.7},"npc":{"x":-1.4,"z":2.5},"spots":[{"x":0.0,"z":-3.15,"label":"The Jung collection","action":"veiled_collection","text":"Confirmed artefacts from the first investigation."},{"x":0.0,"z":-1.68,"label":"Six paths and the Codex","action":"veiled_collection","text":"Research records are added as each objective is completed."},{"x":-1.8,"z":0.25,"label":"Reading desk","action":"inspect","text":"Distinguish historical evidence from interpretation. The private evidence ledger is available through the Archivist."},{"x":1.8,"z":0.25,"label":"Synthesis desk","action":"inspect","text":"An unfinished question is better than an unsupported certainty."}],"lights":[],"validation":{"unreachable":[]}}

static func room_record(point: Vector2) -> Dictionary:
	return {"id":ID,"name":TITLE,"type":"library","gate":"alderwick","x":point.x,"z":point.y,"w":4.0,"d":3.0,"door":1,"native_veiled":true,"plans":[floor_plan()]}

static func display(root: Node3D,s: Dictionary) -> void:
	for row in records(s):
		var index: int=row["index"]
		var p: Vector3
		if index<7: p=Vector3(-2.28+0.76*float(index),0.98,-3.85)
		else: p=Vector3(-1.68+0.28*float(index-7),0.83,-2.45)
		var model: Node3D=artifact(index,row["name"],row["color"])
		root.add_child(model)
		model.position=p
		# Branch books are compact, on a separate low case, never on a walkable surface.
		if index>=7: model.scale=Vector3.ONE*0.84
		if index<7: label(root,row["name"],p+Vector3(0,0.33,0.16),25,0.0012)

static func cottage_book(s: Dictionary,id: String) -> Node3D:
	var i: int=3 if id=="veiled:folio" else 19 if id=="veiled:codex" else -1
	for row in records(s):
		if row["index"]==i: return artifact(i,row["name"],row["color"])
	return null

static func inspector(parent: Control,s: Dictionary,id: String) -> void:
	var model: Node3D=cottage_book(s,id)
	if model==null: return
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(280,280)
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.stretch=true
	parent.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var pivot:=Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(model)
	model.position.y=-0.13
	pivot.rotation_degrees.y=18
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#24262c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e6e5df")
	env.ambient_light_energy=0.68
	world.environment=env
	vp.add_child(world)
	var lamp:=DirectionalLight3D.new()
	lamp.light_color=Color("#fff0dd")
	lamp.light_energy=1.25
	lamp.rotation_degrees=Vector3(-35,-35,0)
	vp.add_child(lamp)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0,0,0.7)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.36
	camera.current=true
	var redraw: Callable=preload("res://scholarly_render.gd").attach(host,vp)
	var rotation:=HSlider.new()
	rotation.min_value=-180
	rotation.max_value=180
	rotation.step=1
	rotation.value=18
	rotation.tooltip_text="Rotate the volume"
	parent.add_child(rotation)
	rotation.value_changed.connect(func(value: float):
		pivot.rotation_degrees.y=value
		redraw.call())
	var zoom:=HSlider.new()
	zoom.min_value=0.8
	zoom.max_value=1.6
	zoom.step=0.05
	zoom.value=1.0
	zoom.tooltip_text="Zoom"
	parent.add_child(zoom)
	zoom.value_changed.connect(func(value: float):
		camera.size=0.36/value
		redraw.call())

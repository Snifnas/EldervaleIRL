extends RefCounted
const A=preload("res://hf2_architecture_assets.gd")
# Preserve specialized building typologies until a matching authored kit
# passes its own aperture and footprint checks.
const SPECIAL=["glasshouse","tower","observatory","arcane","aviary","kite"]
const ROLE_FRAMES=["interior_windows_windowsrectdoubleblackframe","interior_windows_windowsdoubleplasterframe","interior_windows_windowtavernframe"]
static func _module(root: Node3D,id: String,box: AABB,angle: float=0.0,uniform: bool=false) -> bool:
	var model: MeshInstance3D=A.fitted(A.source(id),box,angle,uniform)
	if model==null: return false
	model.name="HF2_"+id
	root.add_child(model,true)
	return true

static func _box(center: Vector3,size: Vector3) -> AABB:
	return AABB(center-size*0.5,size)

static func _pane(root: Node3D,center: Vector3,width: float,height: float,side: int) -> void:
	# Technical transparent glazing; actual modeled trim is imported artwork.
	var panel:=PlaneMesh.new()
	panel.orientation=PlaneMesh.FACE_Z
	panel.size=Vector2(width,height)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(0.81,0.92,0.96,0.10)
	mat.metallic=0.0
	mat.metallic_specular=0.40
	mat.roughness=0.14
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var node:=MeshInstance3D.new()
	node.name="AAA2_TransparentPane"
	node.mesh=panel
	node.material_override=mat
	node.position=center
	node.rotation.y=PI*0.5 if side%2==1 else 0.0
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("real_glazing",true)
	root.add_child(node,true)

# The fort kit's gate is an actual arched opening through the stone mesh.
# These named parts have been checked individually, never the staging scene.
static func _keep(row: Dictionary,inventory: Dictionary) -> Node3D:
	var w: float=float(row.get("w",0.0))
	var d: float=float(row.get("d",0.0))
	if minf(w,d)<1.2: return null
	var h: float=2.88
	var bounds: Dictionary=inventory.get("bounds",{})
	if bounds.has("min") and bounds.has("max"):
		h=clampf(float(bounds["max"][1])-float(bounds["min"][1]),2.0,5.0)
	var gate: ArrayMesh=A.source("fort","modular_fort_01_wall_thin_gate_01")
	var stone: ArrayMesh=A.source("fort","modular_fort_01_wall_thin_straight_04")
	if gate==null or stone==null: return null
	var root:=Node3D.new()
	root.name="HF2_ArtistKeep"
	var t: float=minf(w,d)*0.18
	var sign_value: float=1.0 if int(row.get("door",1))>=0 else -1.0
	for entry in [[gate,_box(Vector3(0,h*0.5,sign_value*(d-t)*0.5),Vector3(w,h,t)),PI*0.5],[stone,_box(Vector3(0,h*0.5,-sign_value*(d-t)*0.5),Vector3(w,h,t)),PI*0.5],[stone,_box(Vector3((w-t)*0.5,h*0.5,0),Vector3(t,h,d-2.0*t)),0.0],[stone,_box(Vector3(-(w-t)*0.5,h*0.5,0),Vector3(t,h,d-2.0*t)),0.0]]:
		var part: MeshInstance3D=A.fitted(entry[0],entry[1],float(entry[2]))
		if part==null:
			root.free()
			return null
		part.name="HF2_FortPart"
		root.add_child(part,true)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_wall_height",h)
	root.set_meta("hf2_apertures",1)
	root.set_meta("hf2_wall_source","fort:modular_fort_01_wall_thin_gate_01")
	return root

static func build(row: Dictionary,inventory: Dictionary) -> Node3D:
	var type: String=str(row.get("type",""))
	if type=="keep": return _keep(row,inventory)
	if type in SPECIAL: return null
	var w: float=float(row.get("w",0.0))
	var d: float=float(row.get("d",0.0))
	if minf(w,d)<1.6: return null
	var variant: int=posmod(str(row["id"]).hash(),3)
	var large: bool=w/d>1.45
	var prefix: String="medium_housemedium" if large else "small_housesmall"
	var brick: String="brick" if type in ["forge","brick","workshop"] or variant==0 else ""
	var wall: String=prefix+"wallslower"+brick
	var holes: Array=A.openings(wall)
	var door_side: int=-1
	var windows: int=0
	for hole in holes:
		if bool(hole["door"]):
			var r: Rect2=hole["rect"]
			if absf(r.get_center().x-0.5)<0.13 and int(hole["side"])%2==0: door_side=int(hole["side"])
		else: windows+=1
	if door_side<0 or windows<1: return null
	var root:=Node3D.new()
	root.name="HF2_ArtistShell"
	var h: float=2.62
	if inventory.get("bounds",{}) is Dictionary:
		var bounds: Dictionary=inventory.get("bounds",{})
		if bounds.has("min") and bounds.has("max"):
			h=clampf((float(bounds["max"][1])-float(bounds["min"][1]))*0.57,2.1,3.8)
	var shell_box:=AABB(Vector3(-w*0.5,0,-d*0.5),Vector3(w,h,d))
	var stage:=Node3D.new()
	root.add_child(stage)
	# The artist wall already has physical openings. Its entire floor shell is
	# fitted as one coherent unit, with the original roof/upper story modules.
	if not _module(stage,wall,shell_box):
		root.free();return null
	var upper: String=prefix+"wallsupper"+brick
	var roof: String=prefix+"roof"
	var frame: String=prefix+"roofframe"
	var beams: String=prefix+"beamslower"
	var upper_beams: String=prefix+"beamsupper"
	var separator: String=prefix+"separatorupper"
	var upper_height: float=h*(0.78 if row.get("plans",[]).size()<=1 else 1.28)
	var roof_height: float=clampf(h*0.62,1.05,2.35)
	var upper_box:=AABB(Vector3(-w*0.53,h-0.035,-d*0.53),Vector3(w*1.06,upper_height,d*1.06))
	var roof_box:=AABB(Vector3(-w*0.61,h+upper_height-roof_height,-d*0.61),Vector3(w*1.22,roof_height,d*1.22))
	for entry in [[beams,AABB(Vector3(-w*0.52,0,-d*0.52),Vector3(w*1.04,h,d*1.04))],[upper,upper_box],[upper_beams,upper_box],[separator,AABB(Vector3(-w*0.55,h-0.075,-d*0.55),Vector3(w*1.10,0.15,d*1.10))],[roof,roof_box],[frame,roof_box]]:
		if not _module(stage,str(entry[0]),entry[1]):
			root.free();return null
	var front: int=0 if int(row.get("door",1))>=0 else 2
	stage.rotation.y=0.0 if front==door_side else PI
	for hole in holes:
		var side: int=int(hole["side"])
		var rect: Rect2=hole["rect"]
		var span: float=w if side%2==0 else d
		var center_u: float=(rect.get_center().x-0.5)*span
		var center_y: float=rect.get_center().y*h
		var size_x: float=rect.size.x*span
		var size_y: float=rect.size.y*h
		var sign_value: float=1.0 if side in [0,1] else -1.0
		var center:=Vector3(center_u,center_y,sign_value*d*0.5) if side%2==0 else Vector3(sign_value*w*0.5,center_y,center_u)
		var angle: float=0.0 if side%2==0 else PI*0.5
		if bool(hole["door"]):
			var door_box: AABB=_box(center,Vector3(size_x,size_y,0.12) if side%2==0 else Vector3(0.12,size_y,size_x))
			var door: MeshInstance3D=A.fitted(A.source("doors_door1"),door_box,angle)
			if door==null:
				root.free();return null
			door.name="HF2_ArtistDoor"
			stage.add_child(door,true)
			var door_frame: AABB=_box(center,Vector3(size_x*1.10,size_y*1.06,0.24) if side%2==0 else Vector3(0.24,size_y*1.06,size_x*1.10))
			if not _module(stage,"doors_door1frame",door_frame,angle):
				root.free();return null
		else:
			var frame_box: AABB=_box(center,Vector3(size_x*1.10,size_y*1.10,0.14) if side%2==0 else Vector3(0.14,size_y*1.10,size_x*1.10))
			if not _module(stage,ROLE_FRAMES[variant],frame_box,angle):
				root.free();return null
			_pane(stage,center,size_x,size_y,side)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_wall_height",h)
	root.set_meta("hf2_apertures",holes.size())
	root.set_meta("hf2_wall_source",wall)
	return root

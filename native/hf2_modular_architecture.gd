extends RefCounted
const A=preload("res://hf2_architecture_assets.gd")
const HD=preload("res://architecture_hd.gd")
const PBR=preload("res://pbr_library.gd")
# Preserve specialized building typologies until a matching authored kit
# passes its own aperture and footprint checks.
const SPECIAL=["glasshouse","tower","observatory","arcane"]
const ROLE_FRAMES=["interior_windows_windowsrectdoubleblackframe","interior_windows_windowsdoubleplasterframe","interior_windows_windowtavernframe"]
# Keep artist geometry and modernize the original diffuse-only kit with
# licensed photographic normals, roughness, AO and albedo.
static func _finish(node: MeshInstance3D,variant: int) -> void:
	if PBR.get_bundle().is_empty(): return
	for i in range(node.mesh.get_surface_count()):
		var material: StandardMaterial3D=node.mesh.surface_get_material(i) as StandardMaterial3D
		if material==null or material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var name: String=material.resource_name.to_lower()
		var id: String=""
		var tint:=Color.WHITE
		var rough: float=0.90
		if "roof" in name:
			id="clay_roof" if variant==2 else "slate"
			tint=Color("#9a6850") if variant==2 else Color("#646964")
		elif "brick" in name:
			id="stone_wall"
			tint=Color(["#969080","#a19a8e","#8b8174"][variant%3])
		elif "plaster" in name:
			id="plaster"
			tint=Color(["#c2b49a","#d2c3a6","#b7aa93"][variant%3])
		elif "wood" in name or "logedge" in name:
			id="timber"
			tint=Color(["#72513c","#86684d","#604736"][variant%3])
		elif "rustedmetal" in name:
			id="iron"
			tint=Color("#615b53")
			rough=0.76
		if not id.is_empty():
			var new_material: Material=HD.surface_material(id,tint,rough)
			if new_material!=null: node.set_surface_override_material(i,new_material)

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
	if type=="glasshouse": return _glasshouse(row,inventory)
	if type in ["tower","observatory","arcane"]: return _tower(row,inventory)
	var w: float=float(row.get("w",0.0))
	var d: float=float(row.get("d",0.0))
	if minf(w,d)<1.6: return null
	var variant: int=clampi(int(row.get("ae7_variant",posmod(str(row["id"]).hash(),3))),0,2)
	var large: bool=bool(row.get("ae7_large",w/d>1.45 or type in ["inn","guild","library","museum","musicroom"]))
	var prefix: String="medium_housemedium" if large else "small_housesmall"
	var brick: String="brick" if bool(row.get("ae7_brick",type in ["forge","brick","workshop"] or variant==0)) else ""
	var wall: String=prefix+"wallslower"+brick
	var holes: Array=A.openings(wall)
	var door_side: int=-1
	var entrance:=Rect2()
	var windows: int=0
	for hole in holes:
		if bool(hole["door"]):
			var r: Rect2=hole["rect"]
			if int(hole["side"])%2==0 and door_side<0:
				door_side=int(hole["side"])
				entrance=r
		else: windows+=1
	if door_side<0 or windows<1: return null
	var root:=Node3D.new()
	root.name="HF2_ArtistShell"
	var h: float=2.62
	var bounds: Dictionary=inventory.get("bounds",{})
	if bounds.has("min") and bounds.has("max"):
		h=clampf((float(bounds["max"][1])-float(bounds["min"][1]))*0.55,2.0,3.25)
	var shell_box:=AABB(Vector3(-w*0.5,0,-d*0.5),Vector3(w,h,d))
	var stage:=Node3D.new()
	root.add_child(stage)
	# The artist wall already has physical openings. Its entire floor shell is
	# fitted as one coherent unit, with the original roof/upper story modules.
	var raw: ArrayMesh=A.source(wall)
	var beams: ArrayMesh=A.source(prefix+"beamslower")
	if raw==null or beams==null:
		root.free();return null
	var reference: AABB=raw.get_aabb()
	for index in range(2):
		var original: ArrayMesh=raw if index==0 else beams
		var key: String="ae7_aligned:"+wall+":"+str(index)+":"+str(entrance)
		var aligned: ArrayMesh=A.cache.get(key) if row.has("ae7_variant") else null
		if aligned==null:
			aligned=A.recentered(original,reference,entrance.position.x,entrance.end.x)
			if aligned!=null and row.has("ae7_variant"): A.cache[key]=aligned
		var node: MeshInstance3D=A.relative(aligned,reference,shell_box)
		if node==null:
			root.free();return null
		node.name="HF2_AlignedArtistWall"
		stage.add_child(node,true)
	# The medium roof variant 2 is complete on both slopes; variant 1 is
	# a half-roof source and must never be treated as a complete roof.
	var upper_variant: String="2" if large else ""
	var upper: String=prefix+"wallsupper"+upper_variant+brick
	var upper_mesh: ArrayMesh=A.source(upper)
	var roof: String=prefix+"roof"+upper_variant
	var frame: String=prefix+"roofframe"+upper_variant
	var upper_beams: String=prefix+"beamsupper"+upper_variant
	var separator: String=prefix+"separatorupper"
	if upper_mesh==null:
		root.free();return null
	var upper_height: float=h*(0.66 if row.get("plans",[]).size()<=1 else 0.91)
	if bounds.has("min") and bounds.has("max"):
		var available: float=float(bounds["max"][1])-float(bounds["min"][1])-h
		upper_height=clampf(minf(upper_height,available*0.94),0.8,upper_height)
	var upper_box:=AABB(Vector3(-w*0.53,h-0.035,-d*0.53),Vector3(w*1.06,upper_height,d*1.06))
	var upper_ref: AABB=upper_mesh.get_aabb()
	for id in [upper,upper_beams,roof,frame]:
		var node: MeshInstance3D=A.relative(A.source(id),upper_ref,upper_box)
		if node==null:
			root.free();return null
		node.name="HF2_"+id
		stage.add_child(node,true)
	if not _module(stage,separator,AABB(Vector3(-w*0.55,h-0.075,-d*0.55),Vector3(w*1.10,0.15,d*1.10))):
		root.free();return null
	var front: int=0 if int(row.get("door",1))>=0 else 2
	stage.rotation.y=0.0 if front==door_side else PI
	for hole in holes:
		var side: int=int(hole["side"])
		var rect: Rect2=hole["rect"]
		if side%2==0:
			var left: float=A.recenter_x(rect.position.x,entrance.position.x,entrance.end.x)
			var right: float=A.recenter_x(rect.end.x,entrance.position.x,entrance.end.x)
			rect=Rect2(left,rect.position.y,right-left,rect.size.y)
		var span: float=w if side%2==0 else d
		var center_u: float=(rect.get_center().x-0.5)*span
		var center_y: float=rect.get_center().y*h
		var size_x: float=rect.size.x*span
		var size_y: float=rect.size.y*h
		var sign_value: float=1.0 if side in [0,1] else -1.0
		var center:=Vector3(center_u,center_y,sign_value*d*0.5) if side%2==0 else Vector3(sign_value*w*0.5,center_y,center_u)
		var angle: float=0.0 if side%2==0 else PI*0.5
		if bool(hole["door"]):
			# The original OGA door leaf failed texture export. Use the
			# verified textured Poly Haven door pieces, each with its own pivot.
			for i in range(2):
				var u: float=(-0.25 if i==0 else 0.25)*size_x
				var offset:=Vector3(u,0,0) if side%2==0 else Vector3(0,0,u)
				var door_box: AABB=_box(center+offset,Vector3(size_x*0.5,size_y,0.12) if side%2==0 else Vector3(0.12,size_y,size_x*0.5))
				var part: String="large_castle_door_left" if i==0 else "large_castle_door_right"
				var door: MeshInstance3D=A.fitted(A.source("castle_door",part),door_box,angle)
				if door==null:
					root.free();return null
				door.name="HF2_ArtistDoor"
				stage.add_child(door,true)
			var door_frame: AABB=_box(center,Vector3(size_x*1.10,size_y*1.06,0.24) if side%2==0 else Vector3(0.24,size_y*1.06,size_x*1.10))
			var door_trim: MeshInstance3D=A.fitted(A.source("castle_door","large_castle_door_frame"),door_frame,angle)
			if door_trim==null:
				root.free();return null
			door_trim.name="HF2_ArtistDoorFrame"
			stage.add_child(door_trim,true)
		else:
			var frame_box: AABB=_box(center,Vector3(size_x*1.10,size_y*1.10,0.14) if side%2==0 else Vector3(0.14,size_y*1.10,size_x*1.10))
			if not _module(stage,ROLE_FRAMES[variant],frame_box,angle):
				root.free();return null
			_pane(stage,center,size_x,size_y,side)
	# Upper authored walls may contain genuine apertures as well. Fit
	# individual upper frames and technical panes only to those openings.
	for hole in A.openings(upper):
		if bool(hole["door"]): continue
		var side: int=int(hole["side"])
		var rect: Rect2=hole["rect"]
		var span: float=upper_box.size.x if side%2==0 else upper_box.size.z
		var u: float=(rect.get_center().x-0.5)*span
		var yy: float=upper_box.position.y+rect.get_center().y*upper_box.size.y
		var sx: float=rect.size.x*span
		var sy: float=rect.size.y*upper_box.size.y
		var sign_value: float=1.0 if side in [0,1] else -1.0
		var center:=Vector3(u,yy,sign_value*upper_box.size.z*0.5) if side%2==0 else Vector3(sign_value*upper_box.size.x*0.5,yy,u)
		var angle: float=0.0 if side%2==0 else PI*0.5
		var box: AABB=_box(center,Vector3(sx*1.10,sy*1.10,0.12) if side%2==0 else Vector3(0.12,sy*1.10,sx*1.10))
		if not _module(stage,ROLE_FRAMES[variant],box,angle):
			root.free();return null
		_pane(stage,center,sx,sy,side)
	for part in stage.find_children("*","MeshInstance3D",true,false):
		if part.get_meta("hf2_artist_authored",false): _finish(part,variant)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_wall_height",h)
	root.set_meta("hf2_apertures",holes.size())
	root.set_meta("hf2_wall_source",wall)
	root.set_meta("hf2_entry_centered",true)
	return root

static func add_chimney(root: Node3D,point: Vector3) -> bool:
	var shaft: ArrayMesh=A.upper_section(A.source("small_chimneyhearth"),0.55)
	var top: ArrayMesh=A.source("small_chimneyhearthtop")
	if shaft==null or top==null: return false
	var height: float=maxf(0.7,point.y-float(root.get_meta("hf2_wall_height",2.5))*0.85)
	var body: MeshInstance3D=A.fitted(shaft,_box(point-Vector3.UP*(height*0.5+0.12),Vector3(0.48,height,0.47)))
	var cap: MeshInstance3D=A.fitted(top,_box(point-Vector3.UP*0.065,Vector3(0.55,0.13,0.53)))
	if body==null or cap==null:
		if body!=null: body.free()
		if cap!=null: cap.free()
		return false
	body.name="HF2_ArtistChimney"
	cap.name="HF2_ArtistChimneyCap"
	_finish(body,0);_finish(cap,0)
	root.add_child(body,true);root.add_child(cap,true)
	return true

static func _height(inventory: Dictionary,default_height: float) -> float:
	var bounds: Dictionary=inventory.get("bounds",{})
	if bounds.has("min") and bounds.has("max"):
		return clampf(float(bounds["max"][1])-float(bounds["min"][1]),1.8,7.0)
	return default_height

static func _glasshouse(row: Dictionary,inventory: Dictionary) -> Node3D:
	var w: float=float(row["w"])
	var d: float=float(row["d"])
	var h: float=_height(inventory,2.4)
	var frame: ArrayMesh=A.parts("glasshouse",["Object_14","Object_18","Object_16"])
	var panes: ArrayMesh=A.parts("glasshouse",["Object_32"])
	if frame==null or panes==null: return null
	var reference: AABB=frame.get_aabb()
	var target:=AABB(Vector3(-w*0.5,0,-d*0.5),Vector3(w,h,d))
	var root:=Node3D.new()
	root.name="HF2_ArtistGlasshouse"
	var stage:=Node3D.new()
	root.add_child(stage)
	# Source entrance faces -Z. Maintain the original game's door direction.
	stage.rotation.y=PI if int(row.get("door",1))>=0 else 0.0
	var shell: MeshInstance3D=A.relative(frame,reference,target)
	var glass_node: MeshInstance3D=A.relative(panes,reference,target)
	if shell==null or glass_node==null:
		if shell!=null: shell.free()
		if glass_node!=null: glass_node.free()
		root.free();return null
	shell.name="HF2_GreenhouseOriginal"
	stage.add_child(shell)
	var glass:=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(0.82,0.93,0.96,0.13)
	glass.metallic=0.0
	glass.roughness=0.17
	glass.metallic_specular=0.42
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass_node.name="AAA2_TransparentPane_Greenhouse"
	glass_node.material_override=glass
	glass_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_node.set_meta("real_glazing",true)
	stage.add_child(glass_node)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_entry_centered",true)
	root.set_meta("hf2_wall_height",h*0.78)
	root.set_meta("hf2_wall_source","glasshouse")
	return root

static func _tower(row: Dictionary,inventory: Dictionary) -> Node3D:
	var w: float=float(row["w"])
	var d: float=float(row["d"])
	var type: String=str(row["type"])
	var h: float=_height(inventory,4.2 if type=="tower" else 3.6)
	var root:=Node3D.new()
	root.name="HF2_ArtistTower" if type=="tower" else "HF2_ArtistObservatory"
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.rotation.y=0.0 if int(row.get("door",1))>=0 else PI
	# The author has separate door, stone shaft, framing, windows and roof.
	# Ground_Ground_0 is a display plane and is deliberately never imported.
	var body: ArrayMesh=A.parts("tower",["TowerBase_low_Tower_0","WoodCircle_low_Tower_0","Wood_low_Tower_0","Door1_low_Tower_0","Door2_low_Tower_0"])
	if body==null:
		root.free();return null
	var reference: AABB=body.get_aabb()
	# Original window centers measured from the author's separate window
	# meshes. The closed shutters are replaced with actual artist frames.
	var centers: Array[Vector3]=[Vector3(2.14,5.30,0.63),Vector3(-1.63,5.30,1.53),Vector3(-0.52,5.30,-2.17)]
	var shaft_key: String="hf2_tower_openings"
	if A.cache.has(shaft_key):
		body=A.cache[shaft_key]
	else:
		for point in centers:
			var radial:=Vector3(point.x,0,point.z).normalized()
			var turn:=Basis(Vector3.UP,atan2(radial.x,radial.z))
			body=A.window_cut(body,point-radial*0.55,turn,Vector3(0.39,0.67,1.35))
			if body==null:
				root.free();return null
		for point in centers:
			var radial:=Vector3(point.x,0,point.z).normalized()
			if not A.clear_ray(body,point+radial*0.65,point-radial*0.95):
				root.free();return null
		A.cache[shaft_key]=body
	var base_h: float=h*(0.68 if type=="tower" else 0.66)
	var box:=AABB(Vector3(-w*0.5,0,-d*0.5),Vector3(w,base_h,d))
	var shaft: MeshInstance3D=A.relative(body,reference,box)
	if shaft==null:
		root.free();return null
	shaft.name="HF2_OriginalTowerShaft"
	stage.add_child(shaft)
	var roof: ArrayMesh
	if type=="tower":
		roof=A.parts("tower",["Roof_low_Tower_0"])
	else:
		# Use only the observed upper dome triangles from the licensed
		# observatory shell; remove the modern base and attached equipment.
		var original: ArrayMesh=A.parts("observatory",["Object_2"],Basis(Vector3.RIGHT,-PI*0.5))
		roof=A.upper_section(original,0.62)
	var top: MeshInstance3D=A.fitted(roof,AABB(Vector3(-w*0.58,base_h-0.05,-d*0.58),Vector3(w*1.16,h-base_h+0.05,d*1.16)))
	if top==null:
		root.free();return null
	top.name="HF2_ArtistTowerRoof"
	stage.add_child(top)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_entry_centered",true)
	root.set_meta("hf2_wall_height",base_h)
	root.set_meta("hf2_wall_source","tower" if type=="tower" else "tower+observatory")
	var scale_value: Vector3=box.size/reference.size
	for point in centers:
		var radial:=Vector3(point.x,0,point.z).normalized()
		var center: Vector3=shaft.transform*point
		var direction: Vector3=(radial*scale_value).normalized()
		var angle: float=atan2(direction.x,direction.z)
		var turn:=Basis(Vector3.UP,angle)
		var sx: float=0.78*Vector3(scale_value.x,0,scale_value.z).length()/sqrt(2.0)
		var sy: float=1.34*scale_value.y
		var frame: MeshInstance3D=A.fitted(A.source("interior_windows_windowssinglehigh1frame"),_box(Vector3.ZERO,Vector3(sx*1.14,sy*1.14,0.09)))
		if frame==null:
			root.free();return null
		frame.name="HF2_ArtistTowerWindow"
		frame.transform=Transform3D(turn,center+direction*0.02)*frame.transform
		stage.add_child(frame,true)
		_pane(stage,center,sx,sy,0)
		var pane: MeshInstance3D=stage.get_child(stage.get_child_count()-1) as MeshInstance3D
		pane.rotation.y=angle
	root.set_meta("hf2_apertures",centers.size())
	return root

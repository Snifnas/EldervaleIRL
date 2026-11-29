extends Node3D
# A single precompiled, uncompressed rig avoids the browser-only meshopt imports.
# All attachments also work with the old knight while the converted rig is unavailable.
const MASTER = "res://assets/generated/avatar.glb"
const LEGACY = preload("res://assets/adventurer.glb")
const PALETTE = preload("res://equipment_palette.gd")
const ART = "res://assets/art/"
var model: Node3D
var target: Skeleton3D
var controller: AnimationPlayer
var clips: Dictionary = {}
var gear: Dictionary = {}
var model_status: String = "Not initialised"
var weapon: Node3D
var shield: Node3D
var helmet: Node3D
var cuirass: Node3D
var cape: MeshInstance3D
var cape_mat: ShaderMaterial
var tool: Node3D
var leg_plates: Array[Node3D] = []
var pace: float = 0.0
var built: bool = false

func _first(root: Node, kind: String) -> Node:
	var children := root.find_children("*",kind,true,false)
	return children[0] if not children.is_empty() else null

func build(data: Dictionary) -> bool:
	gear=data.duplicate(true)
	var packed: PackedScene = null
	if ResourceLoader.exists(MASTER):
		packed=load(MASTER) as PackedScene
	if packed!=null:
		model=packed.instantiate() as Node3D
		add_child(model)
		target=_first(model,"Skeleton3D") as Skeleton3D
		controller=_first(model,"AnimationPlayer") as AnimationPlayer
		if target!=null and controller!=null:
			model_status="Modular adventurer"
			_select_outfit()
			_configure_clips()
		if target==null or controller==null or clips.size()<3:
			remove_child(model)
			model.queue_free()
			model=null
	if model==null:
		model=LEGACY.instantiate() as Node3D
		add_child(model)
		_fit(model,1.78,true)
		target=_first(model,"Skeleton3D") as Skeleton3D
		controller=_first(model,"AnimationPlayer") as AnimationPlayer
		model_status="Equipped fallback • converted rig unavailable"
		_configure_clips()
		if target==null:
			return false
	_build_equipment()
	built=true
	process_priority=30
	move_animation("idle",0.0)
	_update_attachments()
	return true

func _configure_clips() -> void:
	clips.clear()
	if controller==null:
		return
	for clip in controller.get_animation_list():
		var lower: String = str(clip).to_lower().replace("|","_").replace("/","_")
		for mode in ["idle","walk","run"]:
			var n: String = str(mode)
			var alternate: String = "walking" if n=="walk" else n
			if lower==n or lower==alternate or lower.ends_with("_"+alternate):
				clips[n]=clip
				var anim: Animation = controller.get_animation(clip)
				if anim!=null:
					anim.loop_mode=Animation.LOOP_LINEAR

func _metal_item(item: String) -> bool:
	var n: String = item.to_lower()
	for word in ["plate","helm","iron","steel","bronze","mithril","adamant","rune","black metal","dragon","sentinel","armour","armor","greathelm"]:
		if word in n:
			return true
	return false

func _ranger_item(item: String) -> bool:
	var n: String = item.to_lower()
	return not n.is_empty() and not ("peasant" in n or "novice" in n or "linen" in n)

func _select_outfit() -> void:
	var body_name: String = str(gear.get("body",""))
	var legs_name: String = str(gear.get("legs",""))
	var feet_name: String = str(gear.get("feet",""))
	var head_name: String = str(gear.get("head","")).to_lower()
	var ranger: bool = _ranger_item(body_name)
	var hood: bool = "hood" in head_name or "cowl" in head_name
	for node in model.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var n: String = str(part.name).to_lower()
		var slot: String = ""
		var show_part: bool = true
		if n.begins_with("ev_body_"):
			slot="body"
			show_part=("ranger" in n)==ranger
		elif n.begins_with("ev_arms_"):
			slot="hands"
			show_part=("ranger" in n)==ranger
		elif n.begins_with("ev_legs_"):
			slot="legs"
			show_part=("ranger" in n)==_ranger_item(legs_name)
		elif n.begins_with("ev_feet_"):
			slot="feet"
			show_part=("ranger" in n)==not feet_name.is_empty()
		elif n.begins_with("ev_hood_"):
			slot="head"
			show_part=hood
		elif n.begins_with("ev_hair_"):
			show_part=not hood and not _metal_item(head_name)
		elif n.begins_with("ev_pauldron_"):
			slot="body"
			show_part=ranger and not _metal_item(body_name)
		part.visible=show_part
		if show_part and not slot.is_empty():
			_tint(part,str(gear.get(slot,"")),0.55)

func _item_color(name: String) -> Color:
	if PALETTE.COLORS.has(name):
		return Color(str(PALETTE.COLORS[name]))
	var n: String = name.to_lower()
	if "iron" in n: return Color("#8f9699")
	if "steel" in n: return Color("#aeb6ba")
	if "bronze" in n: return Color("#aa784e")
	if "black" in n: return Color("#25292e")
	if "archivist" in n: return Color("#385a83")
	if "sentinel" in n: return Color("#4c545b")
	if "harvest" in n: return Color("#647b42")
	if "wayfarer" in n: return Color("#526b42")
	if "astral" in n: return Color("#655681")
	return Color.WHITE

func _tint(mesh: MeshInstance3D,name: String,strength: float) -> void:
	if name.is_empty() or mesh.mesh==null:
		return
	var tint: Color = _item_color(name)
	if tint==Color.WHITE:
		return
	for i in range(mesh.mesh.get_surface_count()):
		var mat: Material = mesh.get_active_material(i)
		if not mat is StandardMaterial3D:
			continue
		var copy := mat.duplicate() as StandardMaterial3D
		var n: String = copy.resource_name.to_lower()
		if "skin" in n or "eye" in n or "hair" in n:
			continue
		copy.albedo_color=copy.albedo_color.lerp(tint,strength)
		if _metal_item(name):
			copy.metallic=maxf(copy.metallic,0.28)
			copy.roughness=0.46
		mesh.set_surface_override_material(i,copy)

func _fit(root: Node3D,size: float,by_height: bool=false,grip: float=0.5) -> void:
	var bounds := AABB()
	var found: bool = false
	for node in root.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var box: AABB = (root.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
	if not found:
		return
	var span: float = bounds.size.y if by_height else maxf(maxf(bounds.size.x,bounds.size.y),bounds.size.z)
	var factor: float = size/maxf(span,0.001)
	root.scale*=factor
	var center: Vector3 = bounds.get_center()
	center.y=bounds.position.y+bounds.size.y*grip
	root.position=-center*factor

func _prop(id: String,size: float,name: String,grip: float=0.5) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var path: String = ART+id+".glb"
	if not ResourceLoader.exists(path):
		root.queue_free()
		return null
	var packed := load(path) as PackedScene
	if packed==null:
		root.queue_free()
		return null
	var item := packed.instantiate() as Node3D
	root.add_child(item)
	_fit(item,size,false,grip)
	for node in item.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		if mesh.mesh==null:
			continue
		for i in range(mesh.mesh.get_surface_count()):
			var mat: Material = mesh.get_active_material(i)
			if not mat is StandardMaterial3D:
				continue
			var copy := mat.duplicate() as StandardMaterial3D
			var n: String = copy.resource_name.to_lower()
			if "blade" in n or "metal" in n or "steel" in n or "iron" in n or "armor" in id.to_lower():
				copy.albedo_color=copy.albedo_color.lerp(_item_color(name),0.7)
				copy.metallic=0.65
				copy.roughness=0.39
				mesh.set_surface_override_material(i,copy)
	return root

func _metal_material(item: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tint: Color = _item_color(item)
	m.albedo_color=Color("#828b91") if tint==Color.WHITE else tint
	m.metallic=0.72
	m.roughness=0.37
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func _mesh(parent: Node3D,shape: Mesh,material: Material,at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=shape
	n.material_override=material
	parent.add_child(n)
	n.position=at
	return n

func _helmet_mesh(name: String) -> Node3D:
	# Hand-authored rounded greathelm profile, recessed visor, cheek plates and rivets.
	var root := Node3D.new()
	add_child(root)
	var metal := _metal_material(name)
	var dark := StandardMaterial3D.new()
	dark.albedo_color=Color("#111820")
	dark.roughness=0.74
	var rings: Array[Vector3] = [Vector3(0.135,-0.09,0.125),Vector3(0.148,-0.04,0.149),Vector3(0.152,0.045,0.153),Vector3(0.153,0.075,0.155),Vector3(0.145,0.13,0.148),Vector3(0.113,0.19,0.115),Vector3(0.045,0.225,0.047),Vector3(0.0,0.235,0.0)]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size()-1):
		for k in range(32):
			var a: float = TAU*float(k)/32.0
			var b: float = TAU*float(k+1)/32.0
			var mid: float = (a+b)*0.5
			# Narrow slit only on the front, leaves a structural nose bridge.
			if row==2 and cos(mid)>0.36 and absf(sin(mid))>0.10:
				continue
			var r0: Vector3 = rings[row]
			var r1: Vector3 = rings[row+1]
			var p0 := Vector3(sin(a)*r0.x,r0.y,cos(a)*r0.z)
			var p1 := Vector3(sin(b)*r0.x,r0.y,cos(b)*r0.z)
			var p2 := Vector3(sin(a)*r1.x,r1.y,cos(a)*r1.z)
			var p3 := Vector3(sin(b)*r1.x,r1.y,cos(b)*r1.z)
			for p in [p0,p2,p1,p1,p2,p3]: s.add_vertex(p)
	s.generate_normals()
	_mesh(root,s.commit(),metal,Vector3.ZERO)
	var inner := SphereMesh.new()
	inner.radius=0.129
	inner.height=0.27
	_mesh(root,inner,dark,Vector3(0,0.043,0))
	for k in range(12):
		var a: float = TAU*float(k)/12.0
		var rivet := SphereMesh.new()
		rivet.radius=0.009
		rivet.height=0.018
		rivet.radial_segments=8
		rivet.rings=4
		_mesh(root,rivet,metal,Vector3(sin(a)*0.149,-0.04,cos(a)*0.15))
	return root

func _greave(name: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var mat := _metal_material(name)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Curved, tapered half-shell rather than an oversized cylinder.
	for j in range(3):
		var y0: float = -0.14+float(j)*0.093
		var y1: float = y0+0.093
		var r0: float = 0.058+float(j)*0.009
		var r1: float = r0+0.009
		for k in range(14):
			var a: float = -1.32+2.64*float(k)/14.0
			var b: float = -1.32+2.64*float(k+1)/14.0
			var p0 := Vector3(sin(a)*r0,y0,cos(a)*r0+0.018)
			var p1 := Vector3(sin(b)*r0,y0,cos(b)*r0+0.018)
			var p2 := Vector3(sin(a)*r1,y1,cos(a)*r1+0.018)
			var p3 := Vector3(sin(b)*r1,y1,cos(b)*r1+0.018)
			for p in [p0,p2,p1,p1,p2,p3]: st.add_vertex(p)
	st.generate_normals()
	_mesh(root,st.commit(),mat,Vector3.ZERO)
	return root

func _build_equipment() -> void:
	var head: String = str(gear.get("head",""))
	if _metal_item(head):
		helmet=_helmet_mesh(head)
	var body: String = str(gear.get("body",""))
	if _metal_item(body):
		cuirass=_prop("Armor_Metal",0.52,body)
	var legs: String = str(gear.get("legs",""))
	if _metal_item(legs):
		for i in range(2):
			leg_plates.append(_greave(legs))
	var weapon_name: String = str(gear.get("weapon",""))
	var n: String = weapon_name.to_lower()
	var id: String = ""
	var length: float = 0.9
	if "bow" in n: id="Bow_Wooden"
	elif "dagger" in n: id="Dagger"; length=0.48
	elif "spear" in n: id="Spear"; length=1.45
	elif "hammer" in n or "mace" in n: id="Hammer_Small"; length=0.75
	elif "scythe" in n: id="Scythe"; length=1.25
	elif "axe" in n: id="Axe"
	elif "sword" in n or "sabre" in n or "cutlass" in n or "blade" in n: id="Sword"
	if not id.is_empty():
		weapon=_prop(id,length,weapon_name,0.16 if id=="Sword" or id=="Dagger" else 0.35)
	var shield_name: String = str(gear.get("shield",""))
	if not shield_name.is_empty():
		shield=_prop("Shield_Round" if "wooden" in shield_name.to_lower() or "round" in shield_name.to_lower() else "Shield_Heater",0.56,shield_name)
	var cape_name: String = str(gear.get("cape",""))
	if not cape_name.is_empty():
		_make_cape(cape_name)
	var tool_name: String = str(gear.get("tool",""))
	if not tool_name.is_empty() and ("quill" in tool_name.to_lower() or "book" in tool_name.to_lower() or "journal" in tool_name.to_lower()):
		tool=_prop("Parchment" if "quill" in tool_name.to_lower() else "Book1_Closed",0.19,tool_name)

func _bone_position(names: Array[String],fallback: Vector3) -> Vector3:
	if target==null:
		return fallback
	for name in names:
		var idx: int = target.find_bone(name)
		if idx>=0:
			return to_local(target.to_global(target.get_bone_global_pose(idx).origin))
	return fallback

func _update_attachments() -> void:
	var head: Vector3 = _bone_position(["Head","head"],Vector3(0,1.58,0))
	var neck: Vector3 = _bone_position(["neck_01","Neck"],Vector3(0,1.45,0))
	var hip: Vector3 = _bone_position(["pelvis","Hips","Body"],Vector3(0,0.9,0))
	var left: Vector3 = _bone_position(["hand_l","Palm.L"],Vector3(-0.31,0.9,0))
	var right: Vector3 = _bone_position(["hand_r","Palm.R"],Vector3(0.31,0.9,0))
	if helmet!=null:
		helmet.position=head+Vector3(0,0.07,0.012)
	if cuirass!=null:
		cuirass.position=neck.lerp(hip,0.44)+Vector3(0,0,0.018)
	if leg_plates.size()==2:
		var knee_l: Vector3 = _bone_position(["calf_l","LowerLeg.L"],Vector3(-0.12,0.5,0))
		var ankle_l: Vector3 = _bone_position(["foot_l","Foot.L"],Vector3(-0.12,0.13,0))
		var knee_r: Vector3 = _bone_position(["calf_r","LowerLeg.R"],Vector3(0.12,0.5,0))
		var ankle_r: Vector3 = _bone_position(["foot_r","Foot.R"],Vector3(0.12,0.13,0))
		_fit_leg(leg_plates[0],knee_l,ankle_l)
		_fit_leg(leg_plates[1],knee_r,ankle_r)
	if weapon!=null:
		weapon.position=right
		weapon.rotation=Vector3(-1.06,0.15,-0.12)
	if shield!=null:
		shield.position=left+Vector3(-0.08,0.03,0.025)
		shield.rotation=Vector3(0,-0.75,0.08)
	if cape!=null:
		cape.position=neck+Vector3(0,-0.015,-0.13)
		cape_mat.set_shader_parameter("pace",pace)
	if tool!=null:
		tool.position=hip+Vector3(0.20,-0.05,0.03)
		tool.rotation=Vector3(0,0,0.28)

func _fit_leg(node: Node3D,knee: Vector3,ankle: Vector3) -> void:
	node.position=knee.lerp(ankle,0.48)
	var axis: Vector3 = (knee-ankle).normalized()
	if axis.length_squared()>0.1:
		node.quaternion=Quaternion(Vector3.UP,axis)

func move_animation(mode: String,speed: float) -> void:
	pace=speed
	if controller==null:
		return
	var clip: StringName = clips.get(mode,clips.get("idle",&""))
	if clip==&"":
		return
	if controller.current_animation!=clip or not controller.is_playing():
		controller.play(clip,0.18)
	controller.speed_scale=1.0 if mode=="idle" else clampf(speed/(5.6 if mode=="run" else 3.0),0.55,1.4)

func _process(_delta: float) -> void:
	if built:
		_update_attachments()

func _make_cape(name: String) -> void:
	cape=MeshInstance3D.new()
	add_child(cape)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(16):
		for col in range(16):
			var a := Vector2(float(col)/16.0,float(row)/16.0)
			var b := a+Vector2(1.0/16.0,0)
			var c := a+Vector2(0,1.0/16.0)
			var d := a+Vector2(1.0/16.0,1.0/16.0)
			for uv in [a,b,c,b,d,c]:
				s.set_uv(uv)
				var fold: float = sin(uv.x*TAU*3.0)*0.027*uv.y
				s.add_vertex(Vector3((uv.x-0.5)*lerpf(0.43,0.68,uv.y),-uv.y*0.94,-0.035-uv.y*0.09+fold))
	s.generate_normals()
	cape.mesh=s.commit()
	cape_mat=ShaderMaterial.new()
	cape_mat.shader=preload("res://cape.gdshader")
	var color: Color = _item_color(name)
	cape_mat.set_shader_parameter("cloth",Color("#526946") if color==Color.WHITE else color)
	cape.material_override=cape_mat

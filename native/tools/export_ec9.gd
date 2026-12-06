extends SceneTree
# EC9: isolated build-time export of original EC3/4/5 geometry, never player data.
const ACC=preload("res://ec3_accessories.gd")
const PLATE=preload("res://ec4_plate.gd")
const GEAR=preload("res://ec5_gear.gd")
var spec: Dictionary
var output: String
var entries: Dictionary={}
var records: PackedByteArray
var count: int=0
var dye_base: Material
var dye_trim: Material
var failed: bool=false

func v(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func transform_from(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0],a[1],a[2]),Vector3(a[4],a[5],a[6]),Vector3(a[8],a[9],a[10])),Vector3(a[12],a[13],a[14]))

func bone(name: String,pose: bool=false) -> Transform3D:
	var table: Dictionary=spec["pose" if pose else "rest"]
	if not table.has(name):
		push_error("Missing EC9 bone "+name)
		failed=true
		return Transform3D.IDENTITY
	var t: Transform3D=transform_from(table[name])
	return Transform3D(t.basis.orthonormalized(),t.origin)

func bound(t: Transform3D,name: String) -> Transform3D:
	return bone(name,true)*bone(name).affine_inverse()*t

func vertices(group: String) -> PackedVector3Array:
	var out:=PackedVector3Array()
	for p in spec["meshes"][group]["vertices"]: out.append(v(p))
	return out

func mesh_frame(group: String) -> Transform3D:
	return transform_from(spec["meshes"][group]["matrix"])

func frame_for(a: Vector3,b: Vector3) -> Basis:
	var y: Vector3=(b-a).normalized()
	var z: Vector3=Vector3.BACK-y*y.z
	if z.length_squared()<0.05: z=Vector3.UP-y*y.y
	z=z.normalized()
	return Basis(y.cross(z).normalized(),y,z)

func emit(node: Node3D,t: Transform3D) -> void:
	var local: Transform3D=t*node.transform
	if node is MeshInstance3D:
		var mesh: Mesh=node.mesh
		if mesh!=null:
			for s in range(mesh.get_surface_count()):
				var a: Array=mesh.surface_get_arrays(s)
				var pos: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
				var normals: Variant=a[Mesh.ARRAY_NORMAL]
				var indices: Variant=a[Mesh.ARRAY_INDEX]
				var mat: Material=node.material_override if node.material_override!=null else mesh.surface_get_material(s)
				var c: Color=Color.WHITE
				var metallic: float=0.0
				var roughness: float=0.75
				if mat is StandardMaterial3D:
					c=mat.albedo_color
					metallic=mat.metallic
					roughness=mat.roughness
				else:
					push_error("Unsupported EC9 material")
					failed=true
				var mask: int=1 if dye_base!=null and mat==dye_base else 2 if dye_trim!=null and mat==dye_trim else 0
				var n: int=indices.size() if indices is PackedInt32Array and not indices.is_empty() else pos.size()
				if n%3!=0 or count+n>150000:
					push_error("EC9 triangle budget")
					failed=true
					return
				var normal_basis: Basis=local.basis.inverse().transposed()
				var start: int=records.size()
				records.resize(start+n*16)
				for k in range(n):
					var i: int=indices[k] if indices is PackedInt32Array and not indices.is_empty() else k
					var p: Vector3=local*pos[i]
					var normal: Vector3=(normal_basis*normals[i]).normalized() if normals is PackedVector3Array and normals.size()==pos.size() else Vector3.UP
					if not p.is_finite() or not normal.is_finite() or maxf(absf(p.x),maxf(absf(p.y),absf(p.z)))>=3.99:
						push_error("Invalid EC9 vertex")
						failed=true
						return
					var o: int=start+k*16
					for j in range(3):
						records.encode_s16(o+j*2,roundi(p[j]*8192.0))
						records.encode_s8(o+6+j,roundi(clampf(normal[j],-1,1)*127.0))
					records[o+9]=roundi(clampf(c.r,0,1)*255)
					records[o+10]=roundi(clampf(c.g,0,1)*255)
					records[o+11]=roundi(clampf(c.b,0,1)*255)
					records[o+12]=roundi(clampf(metallic,0,1)*255)
					records[o+13]=roundi(clampf(roughness,0,1)*255)
					records[o+14]=mask
					records[o+15]=0
				count+=n
	for child in node.get_children():
		if child is Node3D: emit(child,local)

func add(node: Node3D,t: Transform3D) -> void:
	if node==null:
		failed=true
		push_error("Missing EC9 authored mesh")
		return
	emit(node,t)
	node.free()

func start_item(family: String="") -> void:
	records=PackedByteArray()
	count=0
	dye_base=PLATE.finish(family) if not family.is_empty() else null
	dye_trim=PLATE.finish(family,"",true) if not family.is_empty() else null

func save_item(name: String,variant: String="default") -> void:
	if count<3 or failed: return
	var id: String="authored-"+str(entries.size())+"-"+str(variant)+".bin"
	# IDs must be unique even for the second fit variant of the same item.
	id="authored-"+name.sha256_text().substr(0,16)+"-"+variant+".bin"
	var file:=FileAccess.open(output.path_join(id),FileAccess.WRITE)
	if file==null:
		failed=true
		return
	file.store_32(0x39434545)
	file.store_32(count)
	file.store_buffer(records)
	file.close()
	if not entries.has(name): entries[name]={}
	entries[name][variant]={"file":id,"count":count,"format":"ec9-v1"}

func segment(family: String,kind: String,first: String,distal: String) -> void:
	var a: Vector3=bone(first).origin
	var b: Vector3=bone(distal).origin
	add(PLATE.limb(family,kind,a.distance_to(b)),bound(Transform3D(frame_for(a,b),a),first))

func palm(side: String,grip: bool=false) -> Vector3:
	var w: Transform3D=bone("hand_"+side,true)
	var centre:=Vector3.ZERO
	for finger in ["middle","index","ring"]: centre+=bone(finger+"_01_"+side,true).origin/3.0
	var p: Vector3=w.origin.lerp(centre,0.79)
	if grip: p+=w.basis.x*(0.019 if side=="l" else -0.019)
	return p

func export_gear() -> void:
	var right_sign: float=1.0 if bone("hand_r",true).origin.x>=bone("hand_l",true).origin.x else -1.0
	for name in GEAR.ITEMS:
		var item: Dictionary=spec["items"][name]
		var family: String=GEAR.ITEMS[name][0]
		start_item(family)
		var t:=Transform3D.IDENTITY
		match str(item["slot"]):
			"weapon":
				t=Transform3D(Basis.from_euler(Vector3(0,0,right_sign*0.10)).scaled_local(Vector3(right_sign,1,1)),palm("r",true))
			"shield":
				t=Transform3D(Basis.from_euler(Vector3(0,-right_sign*0.16,0)).scaled_local(Vector3(right_sign,1,1)),palm("l").lerp(bone("lowerarm_l",true).origin,0.27)+Vector3(-right_sign*0.035,0,0.072))
			"tool":
				t=Transform3D(Basis.from_euler(Vector3(0,0,-0.05)),bone("pelvis",true).origin+Vector3(0,0.23,-0.20))
			_:
				failed=true
		add(GEAR.build(name),t)
		save_item(name)

func export_plate() -> void:
	var face: PackedVector3Array=vertices("face")
	var box:=AABB(face[0],Vector3.ZERO)
	for p in face: box=box.expand(p)
	for family in PLATE.PROFILES:
		for slot in PLATE.SUFFIX:
			start_item(family)
			match slot:
				"head":
					add(PLATE.helmet(family),bound(mesh_frame("face")*Transform3D(Basis.IDENTITY,box.get_center()),"Head"))
				"body":
					var center: Vector3=bone("pelvis").origin.lerp(bone("neck_01").origin,0.58)
					add(PLATE.torso(family),bound(Transform3D(Basis.IDENTITY,center),"spine_03"))
					for side in ["l","r"]:
						segment(family,"Pauldron","upperarm_"+side,"lowerarm_"+side)
						segment(family,"Vambrace","lowerarm_"+side,"hand_"+side)
				"legs":
					for side in ["l","r"]:
						segment(family,"Cuisses","thigh_"+side,"calf_"+side)
						segment(family,"Greave","calf_"+side,"foot_"+side)
						segment(family,"Knee","calf_"+side,"foot_"+side)
				"feet":
					for side in ["l","r"]:
						var b: String="foot_"+side
						add(PLATE.limb(family,"Boot",0.15),bound(Transform3D(Basis.IDENTITY,bone(b).origin+Vector3(0,-0.035,0.025)),b))
			save_item(family+" "+PLATE.SUFFIX[slot])

func export_accessories() -> void:
	for name in ACC.NECK+ACC.WAIST:
		var color:=Color(spec["items"][name]["color"])
		for variant in ["cloth","plated"]:
			var group: String="ranger" if variant=="plated" else "cloth"
			var plated: bool=variant=="plated"
			start_item()
			var n: Node3D=ACC.necklace(name,vertices(group),color,plated) if name in ACC.NECK else ACC.waist(name,vertices(group),plated)
			add(n,bound(mesh_frame(group),"spine_03" if name in ACC.NECK else "pelvis"))
			save_item(name,variant)
	for name in ACC.RINGS:
		start_item()
		var a: Vector3=bone("ring_01_r").origin
		var b: Vector3=bone("ring_02_r").origin
		add(ACC.ring(name,Color(spec["items"][name]["color"]),clampf(a.distance_to(b)*0.28,0.008,0.013)),bound(Transform3D(frame_for(a,b),a.lerp(b,0.32)),"ring_01_r"))
		save_item(name)
	start_item()
	# Match the rest face mesh; morphology scaling is addressed by device QA.
	add(ACC.headphones(1.0,1.0,Color(spec["items"][ACC.HEAD]["color"])),bound(mesh_frame("face"),"Head"))
	save_item(ACC.HEAD)

func _initialize() -> void:
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if args.size()!=2:
		quit(2)
		return
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary:
		quit(2)
		return
	spec=parsed
	output=args[1]
	export_gear()
	export_plate()
	export_accessories()
	if failed or entries.size()!=32:
		push_error("EC9 export incomplete: "+str(entries.size()))
		quit(1)
		return
	var f:=FileAccess.open(output.path_join("authored.json"),FileAccess.WRITE)
	if f==null:
		quit(1)
		return
	f.store_string(JSON.stringify(entries))
	f.close()
	print("EC9_AUTHORED_OK ",entries.size())
	quit()

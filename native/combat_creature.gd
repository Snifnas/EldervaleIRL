extends Node3D
# Original licensed skeletal models. No placeholder procedural mesh.
const ROOT="res://assets/combat/"
var model: Node3D
var fit: Node3D
var controller: AnimationPlayer
var clips: Dictionary={}
var active: String=""
var loaded: bool=false
var identity: String=""
var last_serial: int=-1
var rest_heading: float=0
var manifest: Dictionary={}

static func read_manifest() -> Dictionary:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	return parsed if parsed is Dictionary else {}

func _first(root: Node,type: String) -> Node:
	var children: Array[Node]=root.find_children("*",type,true,false)
	return children[0] if not children.is_empty() else null

func _clip(name: String) -> StringName:
	var wanted: String=name.to_lower().replace(" ","_")
	for key in controller.get_animation_list():
		var lower: String=str(key).to_lower().replace(" ","_")
		if lower==wanted or lower.ends_with("/"+wanted) or lower.ends_with("_"+wanted): return key
	return &""

func _find_role(role: String) -> StringName:
	var keywords: Dictionary={"idle":["idle","stand","breath","hover"],"walk":["walk","swim","crawl","fly","run","move","gallop"],"run":["run","gallop","sprint"],"attack":["attack","slash","punch","bite","snap","cast","strike","shoot","gore","lunge"],"hit":["hit","hurt","damage","flinch","react"],"death":["death","die","dead"],"guard":["block","guard","defend"]}
	for word in keywords[role]:
		for key in controller.get_animation_list():
			if word in str(key).to_lower(): return key
	return &""

func build(def: Dictionary,rare: bool=false) -> bool:
	manifest=read_manifest()
	var selected: Variant=manifest.get("coverage",{}).get(def["id"])
	if not selected is Dictionary: return false
	identity=selected["id"]
	var info: Dictionary=manifest.get("models",{}).get(identity,{})
	var path: String=ROOT+str(info.get("file",""))
	if not ResourceLoader.exists(path): return false
	var packed: PackedScene=load(path) as PackedScene
	if packed==null: return false
	fit=Node3D.new()
	add_child(fit)
	model=packed.instantiate() as Node3D
	if model==null: return false
	fit.add_child(model)
	controller=_first(model,"AnimationPlayer") as AnimationPlayer
	if controller==null: return false
	# Original ranged single-clip packs: create the same source frame segments.
	if info.get("ranges") is Array and controller.get_animation_list().size()==1:
		_slice_ranges(info)
	for role in ["idle","walk","run","attack","hit","death","guard"]:
		var key: StringName=_clip(str(info.get("roles",{}).get(role,""))) if info.get("roles",{}).has(role) else &""
		if key==&"": key=_find_role(role)
		if key==&"" and role=="idle": key=controller.get_animation_list()[0]
		if key!=&"":
			clips[role]=key
			controller.get_animation(key).loop_mode=Animation.LOOP_LINEAR if role in ["idle","walk","run"] else Animation.LOOP_NONE
	if not clips.has("idle"): return false
	pose("idle")
	controller.advance(0)
	var bounds:=AABB()
	var first: bool=true
	for n in model.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=n
		if mesh.mesh==null: continue
		var b: AABB=(fit.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=b if first else bounds.merge(b)
		first=false
	if first or bounds.size.y<0.001 or not bounds.size.is_finite(): return false
	var long_body: bool=def["shape"] in ["wolf","fox","rat","boar","spider","crab","fish","leech","serpent","dragon","hornet"]
	var h: float=float(def["size"])*(1.26 if identity=="field-mimic" and def["boss"] else 0.96 if identity=="field-mimic" else 1.19 if def["id"]=="alderwick-2" else 1.18 if long_body else 1.75)
	var factor: float=h/bounds.size.y
	if long_body: factor=minf(factor,float(def["size"])*3.1/maxf(bounds.size.x,bounds.size.z))
	factor*=1.12 if rare else 1.0
	model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	fit.scale=Vector3.ONE*factor
	loaded=true
	return true

func _slice_ranges(info: Dictionary) -> void:
	var original: Animation=controller.get_animation(controller.get_animation_list()[0])
	var lib:=AnimationLibrary.new()
	for row in info["ranges"]:
		var start: float=float(row["from"])/float(info.get("fps",24))
		var finish: float=minf(original.length,float(row["to"]+1)/float(info.get("fps",24)))
		if finish<=start: continue
		var anim:=Animation.new()
		anim.length=finish-start
		for i in range(original.get_track_count()):
			var type: int=original.track_get_type(i)
			if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]: continue
			var idx: int=anim.add_track(type)
			anim.track_set_path(idx,original.track_get_path(i))
			for frame in range(int(row["from"]),int(row["to"])+2):
				var t: float=minf(finish,float(frame)/float(info.get("fps",24)))
				var value: Variant
				match type:
					Animation.TYPE_POSITION_3D: value=original.position_track_interpolate(i,t)
					Animation.TYPE_ROTATION_3D: value=original.rotation_track_interpolate(i,t)
					_: value=original.scale_track_interpolate(i,t)
				anim.track_insert_key(idx,t-start,value)
				if t>=finish: break
		lib.add_animation(row["name"],anim)
	controller.add_animation_library("segments",lib)

func attack_rate(wind: float) -> float:
	if controller==null or not clips.has("attack"): return 1.0
	return clampf(controller.get_animation(clips["attack"]).length*0.48/maxf(0.15,wind),0.4,2.4)

func pose(role: String,rate: float=1.0,serial: int=-1) -> void:
	if controller==null: return
	var key: StringName=clips.get(role,clips.get("idle",&""))
	if key==&"": return
	if active!=role or (role=="attack" and serial!=last_serial):
		controller.play(key,0.12)
		active=role
		last_serial=serial
	controller.speed_scale=rate

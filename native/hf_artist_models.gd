extends RefCounted
# Optional original artist-model bank. Preserve legacy objects until a validated
# local asset is available and the exact existing object bounds fit.
const ROOT="res://assets/hf_artist/"
const NAMES=["chair","cask","chest","crate_a","crate_b","stool"]
const PROPS={"Chair_1":"chair","Barrel":"cask","Crate":"crate_a","Stool":"stool"}
const TAGGED={"chair":"chair","barrel":"cask","chest":"chest"}
static var cache: Dictionary={}
static var approved: Dictionary={}
static var attempted: bool=false

static func _load_manifest() -> void:
	if attempted: return
	attempted=true
	if not FileAccess.file_exists(ROOT+"manifest.json"): return
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not parsed is Dictionary or int(parsed.get("schema",0))!=1 or parsed.get("license","")!="CC0-1.0": return
	for entry in parsed.get("models",[]):
		if not entry is Dictionary: continue
		var id: String=str(entry.get("name",""))
		if id not in NAMES or entry.get("quality","")!="original-1k" or str(entry.get("sha256","")).length()!=64: continue
		approved[id]=true

static func scene_for(id: String) -> PackedScene:
	_load_manifest()
	if not approved.has(id): return null
	if cache.has(id): return cache[id] as PackedScene
	var path: String=ROOT+id+".glb"
	if not ResourceLoader.exists(path): return null
	var packed: PackedScene=load(path) as PackedScene
	if packed!=null: cache[id]=packed
	return packed

static func for_prop(id: String) -> PackedScene:
	return scene_for(str(PROPS.get(id,"")))

static func _collect(node: Node3D, xf: Transform3D, boxes: Array[AABB]) -> void:
	if node is MeshInstance3D:
		var part: MeshInstance3D=node as MeshInstance3D
		if part.mesh!=null: boxes.append(xf*part.get_aabb())
	for child in node.get_children():
		if child is Node3D:
			var spatial: Node3D=child as Node3D
			_collect(spatial,xf*spatial.transform,boxes)

static func bounds(node: Node3D, include_transform: bool=false) -> AABB:
	var boxes: Array[AABB]=[]
	_collect(node,node.transform if include_transform else Transform3D.IDENTITY,boxes)
	if boxes.is_empty(): return AABB()
	var result: AABB=boxes[0]
	for i in range(1,boxes.size()): result=result.merge(boxes[i])
	return result

static func valid_box(box: AABB) -> bool:
	return box.position.is_finite() and box.size.is_finite() and minf(box.size.x,minf(box.size.y,box.size.z))>0.001

# Uniform scale protects authored proportions; reject a poor fit.
static func fitted(source: PackedScene,target: AABB,angle: float) -> Node3D:
	if source==null or not valid_box(target): return null
	var model: Node3D=source.instantiate() as Node3D
	if model==null: return null
	var original: AABB=bounds(model,true)
	if not valid_box(original):
		model.free()
		return null
	var rotation_basis:=Basis(Vector3.UP,angle)
	var rotated: AABB=Transform3D(rotation_basis,Vector3.ZERO)*original
	if not valid_box(rotated):
		model.free()
		return null
	var ratios: Vector3=target.size/rotated.size
	var factor: float=minf(ratios.x,minf(ratios.y,ratios.z))
	if not is_finite(factor) or factor<=0.0 or factor>100.0 or factor<0.01:
		model.free()
		return null
	var coverage: Vector3=rotated.size*factor/target.size
	if minf(coverage.x,minf(coverage.y,coverage.z))<0.60:
		model.free()
		return null
	var wrapper:=Node3D.new()
	wrapper.name="HFArtistReplacement"
	var center: Vector3=target.get_center()-rotated.get_center()*factor
	center.y=target.position.y-rotated.position.y*factor
	wrapper.transform=Transform3D(rotation_basis.scaled(Vector3.ONE*factor),center)
	wrapper.add_child(model)
	return wrapper

static func replace_tagged(root: Node3D) -> int:
	var replaced: int=0
	for child_group in root.find_children("*","Node3D",true,false):
		var group: Node3D=child_group as Node3D
		var label: String=str(group.name).to_lower().replace("_","-")
		if not label.begins_with("hf-artist-"): continue
		var parts: PackedStringArray=label.split("-")
		if parts.size()!=5 or not parts[3].is_valid_int() or parts[4] not in ["0","1"]: continue
		if not TAGGED.has(parts[2]) or group.has_node("HFArtistReplacement"): continue
		var packed: PackedScene=scene_for(str(TAGGED[parts[2]]))
		if packed==null: continue
		var candidate: Node3D=fitted(packed,bounds(group),PI*0.5 if parts[4]=="1" else 0.0)
		if candidate==null: continue
		for child in group.get_children():
			if child is Node3D: child.hide()
		group.add_child(candidate)
		replaced+=1
	return replaced

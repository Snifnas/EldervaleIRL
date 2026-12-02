extends RefCounted
# Shared original artist-model bank. During migration, unsuccessful exact fits
# remain explicitly reported, never counted as artist coverage.
const ROOT="res://assets/hf_artist/"
const NAMES=["chair","cask","chest","crate_a","crate_b","stool","chair_b","bench","table","table_b","round_table","shelf","shelf_b","cabinet","bed","basket","bucket","bowl","lantern"]
const PROPS={"Chair_1":"chair","Barrel":"cask","Crate":"crate_a","Stool":"stool","Bench_1":"bench","Table_RoundLarge":"round_table","Bookshelf":"shelf","Shelf_Large":"shelf"}
const TAGGED={"chair":["chair","chair_b"],"barrel":["cask"],"chest":["chest"],"bench":["bench"],"tablebase":["table","table_b"]}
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
		if id not in NAMES or entry.get("quality","") not in ["original-1k","original-2k"] or str(entry.get("sha256","")).length()!=64: continue
		approved[id]=entry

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

# Select the best compatible authored proportions. Tables have separately
# exported decorations: do not leave plates, candles or paperwork floating.
static func best_fit(kind: String,target: AABB,angle: float,identity: int) -> Node3D:
	if not TAGGED.has(kind) or not valid_box(target): return null
	var options: Array=TAGGED[kind].duplicate()
	if options.size()>1 and posmod(identity,options.size())!=0: options.reverse()
	var best: Node3D=null
	var score: float=-1.0
	for id in options:
		var candidate: Node3D=fitted(scene_for(str(id)),target,angle)
		if candidate==null: continue
		var b: AABB=bounds(candidate,true)
		var ratio: Vector3=b.size/target.size
		if kind=="tablebase" and (absf(b.end.y-target.end.y)>0.045 or minf(ratio.x,ratio.z)<0.80):
			candidate.free()
			continue
		var quality: float=minf(ratio.x,minf(ratio.y,ratio.z))
		if quality>score+0.035:
			if best!=null: best.free()
			best=candidate
			score=quality
			best.set_meta("hf3_model",str(id))
		else: candidate.free()
	return best

static func replace_tagged_report(root: Node3D) -> Dictionary:
	var result: Dictionary={"replaced":0,"already":0,"unconverted":[],"families":{}}
	for child_group in root.find_children("*","Node3D",true,false):
		if not is_instance_valid(child_group): continue
		var group: Node3D=child_group as Node3D
		var label: String=str(group.name).to_lower().replace("_","-")
		if not label.begins_with("hf-artist-"): continue
		var parts: PackedStringArray=label.split("-")
		if parts.size()!=5 or not parts[3].is_valid_int() or parts[4] not in ["0","1"] or not TAGGED.has(parts[2]):
			result["unconverted"].append([label,"unrecognized exact group"])
			continue
		var kind: String=parts[2]
		result["families"][kind]=int(result["families"].get(kind,0))+1
		if group.has_node("HFArtistReplacement"):
			result["already"]+=1
			continue
		if group is MeshInstance3D or group.get_child_count()==0:
			result["unconverted"].append([label,"invalid ownership container"])
			continue
		var candidate: Node3D=best_fit(kind,bounds(group),PI*0.5 if parts[4]=="1" else 0.0,int(parts[3]))
		if candidate==null:
			result["unconverted"].append([label,"missing asset or incompatible proportions"])
			continue
		for child in group.get_children():
			group.remove_child(child)
			child.free()
		group.add_child(candidate)
		group.set_meta("hf3_replaced",true)
		result["replaced"]+=1
	return result

static func replace_tagged(root: Node3D) -> int:
	var report: Dictionary=replace_tagged_report(root)
	root.set_meta("hf3_coverage",report)
	return int(report["replaced"])

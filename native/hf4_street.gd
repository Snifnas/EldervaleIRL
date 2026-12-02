extends Node3D
# HF4: artist meshes installed only after exact source ownership and
# uniform proportion/anchor checks. Unconverted families stay explicit.
const HF=preload("res://hf_artist_models.gd")
const ROOT="res://assets/hf4_props/"
const MODELS=["bench","barrel","crate","crate_b","picnic_table","lantern","bucket","basket","axe","hammer","pomegranate","bowl","jug","cutting_board","lemon","onion"]
const FAMILIES={"bench:backless":["bench"],"barrel":["barrel"],"crate:floor":["crate","crate_b"],"basket:floor":["basket"],"food:lemon":["lemon"],"food:onion":["onion"],"food:jug":["jug"],"food:lantern":["lantern"]}
const SHARED={"bench":"bench","barrel":"cask","crate":"crate_a","crate_b":"crate_b"}
# Source identity matters: never turn a wooden medieval barrel into an
# industrial oil drum or cover market goods with a closed container.
static func family_key(row: Dictionary) -> String:
	var kind: String=str(row.get("kind",""))
	if kind in ["bench","crate","basket"]: return kind+":"+str(row.get("subtype",""))
	if kind=="food": return kind+":"+str(row.get("site",""))
	return kind
var installed: Dictionary={}
var status: Dictionary={}
static var approved: Dictionary={}
static var cache: Dictionary={}
static var checked: bool=false

static func scene_for(id: String) -> PackedScene:
	if not checked:
		checked=true
		var m: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json")) if FileAccess.file_exists(ROOT+"manifest.json") else null
		if m is Dictionary and m.get("schema",0)==1 and m.get("license","")=="CC0-1.0":
			for row in m.get("models",[]):
				var name: String=str(row.get("name",""))
				if name in MODELS and row.get("quality","") in ["original-1k","original-2k"] and str(row.get("sha256","")).length()==64:
					approved[name]=true
	if not approved.has(id): return null
	if cache.has(id): return cache[id] as PackedScene
	var path: String=ROOT+id+".glb"
	if not ResourceLoader.exists(path): return null
	var packed: PackedScene=load(path) as PackedScene
	if packed!=null: cache[id]=packed
	return packed

static func valid_owners(data: Dictionary) -> Dictionary:
	if int(data.get("hf4Version",0))!=2: return {}
	var totals: Dictionary={}
	var declared: Dictionary=data.get("hf4Counts",{})
	for chunk in data.get("chunks",[]):
		var last: int=0
		for span in chunk.get("hf4Owners",[]):
			if not span is Array or span.size()!=3: return {}
			if chunk.get("kind")!="objects": return {}
			if not span[1] is int and not span[1] is float: return {}
			if not span[2] is int and not span[2] is float: return {}
			var start: int=int(span[1])
			var count: int=int(span[2])
			if float(start)!=float(span[1]) or float(count)!=float(span[2]) or start<last or count<=0 or start+count>int(chunk["triangles"]): return {}
			for other in chunk.get("aaa2Owners",[]):
				if not other is Array or other.size()!=3: return {}
				if start<int(other[1])+int(other[2]) and int(other[1])<start+count: return {}
			last=start+count
			var id: String=str(span[0])
			totals[id]=int(totals.get(id,0))+count
	if totals.size()!=declared.size(): return {}
	for id in totals:
		if int(totals[id])<12 or int(totals[id])!=int(declared.get(id,0)): return {}
	return totals

static func removal_mask(chunk: Dictionary,active: Dictionary) -> PackedByteArray:
	var result:=PackedByteArray()
	if active.is_empty() or chunk.get("hf4Owners",[]).is_empty(): return result
	result.resize(int(chunk["triangles"]))
	for span in chunk["hf4Owners"]:
		if not active.has(str(span[0])): continue
		for i in range(int(span[1]),int(span[1])+int(span[2])): result[i]=1
	return result

static func combine_masks(a: PackedByteArray,b: PackedByteArray) -> PackedByteArray:
	if a.is_empty(): return b
	if b.is_empty(): return a
	if a.size()!=b.size(): return a
	for i in range(a.size()):
		if b[i]!=0: a[i]=1
	return a

static func fit_prop(row: Dictionary) -> Node3D:
	var kind: String=family_key(row)
	if not FAMILIES.has(kind): return null
	var size: Array=row.get("size",[])
	var anchor: Array=row.get("anchor",[])
	if size.size()!=3 or anchor.size()!=3: return null
	var dimensions:=Vector3(float(size[0]),float(size[1]),float(size[2]))
	var p:=Vector3(float(anchor[0]),float(anchor[1]),float(anchor[2]))
	var angle: float=float(row.get("angle",0.0))
	if not p.is_finite() or not dimensions.is_finite() or not is_finite(angle) or minf(dimensions.x,minf(dimensions.y,dimensions.z))<0.01: return null
	var target:=AABB(Vector3(-dimensions.x*0.5,0,-dimensions.z*0.5),dimensions)
	var best: Node3D=null
	var score: float=-1.0
	var chosen: String=""
	for id in FAMILIES[kind]:
		var packed: PackedScene=scene_for(str(id))
		if packed==null and SHARED.has(id):
			# Shared original asset, never the low-poly legacy art bank.
			packed=HF.scene_for(str(SHARED[id]))
		if packed==null: continue
		for turn in [0.0,PI*0.5]:
			var candidate: Node3D=HF.fitted(packed,target,float(turn))
			if candidate==null: continue
			var b: AABB=HF.bounds(candidate,true)
			var ratio: Vector3=b.size/dimensions
			var fit: float=minf(ratio.x,minf(ratio.y,ratio.z))
			if fit<0.72 or fit<=score:
				candidate.free()
				continue
			if best!=null: best.free()
			best=candidate
			score=fit
			chosen=str(id)
	if best==null: return null
	var root:=Node3D.new()
	root.name="HF4_"+str(row["id"]).replace(":","_")
	root.position=p
	root.rotation.y=-angle
	root.add_child(best)
	root.set_meta("hf4_artist_authored",true)
	root.set_meta("hf4_model",chosen)
	return root

func build(data: Dictionary) -> void:
	var owners: Dictionary=valid_owners(data)
	for row in data.get("hf4Inventory",[]):
		var id: String=str(row.get("id",""))
		var kind: String=family_key(row)
		if id.is_empty() or status.has(id): continue
		if not row.get("owned",false) or not owners.has(id):
			status[id]=str(row.get("reason","no exact ownership"))
			continue
		if not FAMILIES.has(kind):
			status[id]="awaiting reviewed family asset"
			continue
		var candidate: Node3D=fit_prop(row)
		if candidate==null:
			status[id]="missing model or proportion mismatch"
			continue
		add_child(candidate,true)
		installed[id]=candidate
		status[id]="artist"

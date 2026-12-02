extends Node3D
# HF4: artist meshes installed only after exact source ownership and
# uniform proportion/anchor checks. Unconverted families stay explicit.
const HF=preload("res://hf_artist_models.gd")
const ARCH=preload("res://hf2_architecture_assets.gd")
const SPECIAL=preload("res://hf4_special.gd")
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
var installed_sites: Dictionary={}
var well_installed: bool=false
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
	if int(data.get("hf4Version",0))!=4: return {}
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

# The original CC0 pier bank was imported in run 46918088736, with
# a separately named modular_wooden_pier_planks mesh. Use only that piece,
# not the staging scene or the tall supports. Trim authored triangles at
# seams without stretching the grain or changing the navigation surface.
static func bridge_deck(rows: Array) -> Node3D:
	if rows.size()!=16: return null
	var spans: Array[AABB]=[]
	for row in rows:
		var s: Array=row.get("size",[])
		var a: Array=row.get("anchor",[])
		if s.size()!=3 or a.size()!=3 or absf(float(row.get("angle",0.0)))>0.001: return null
		var size:=Vector3(float(s[0]),float(s[1]),float(s[2]))
		var at:=Vector3(float(a[0]),float(a[1]),float(a[2]))
		if not at.is_finite() or not HF.valid_box(AABB(at,size)): return null
		var b:=AABB(at-Vector3(size.x*0.5,0,size.z*0.5),size)
		if absf(b.end.y-0.34)>0.025: return null
		spans.append(b)
	spans.sort_custom(func(a: AABB,b: AABB): return a.position.x<b.position.x)
	var envelope: AABB=spans[0]
	for i in range(1,spans.size()):
		var prev: AABB=spans[i-1]
		var current: AABB=spans[i]
		var gap: float=current.position.x-prev.end.x
		if gap<-0.025 or gap>0.08 or absf(current.position.z-prev.position.z)>0.025 or absf(current.end.z-prev.end.z)>0.025: return null
		envelope=envelope.merge(current)
	var raw: ArrayMesh=ARCH.source("wooden_pier","modular_wooden_pier_planks")
	if raw==null: return null
	var original: AABB=raw.get_aabb()
	if not HF.valid_box(original): return null
	# Cover the full existing width; subdivide and trim the length equally
	# rather than squash a single pier module across the whole river.
	var scale_factor: float=envelope.size.z/original.size.z
	if scale_factor<0.25 or scale_factor>5.0: return null
	var count: int=ceili(envelope.size.x/(original.size.x*scale_factor))
	if count<2 or count>12: return null
	var segment: float=envelope.size.x/float(count)
	var half: float=segment/(2.0*scale_factor)
	var center: float=original.get_center().x
	var trimmed: ArrayMesh=ARCH.clipped(raw,[[Vector3.RIGHT,center+half],[Vector3.LEFT,-center+half]],false)
	if trimmed==null: return null
	var bounds: AABB=trimmed.get_aabb()
	if not HF.valid_box(bounds) or absf(bounds.size.x*scale_factor-segment)>0.025 or absf(bounds.size.z*scale_factor-envelope.size.z)>0.04: return null
	var root:=Node3D.new()
	root.name="HF4_ArtistBridgeDeck"
	for i in range(count):
		var node:=MeshInstance3D.new()
		node.name="HF4_PierPlanks"
		node.mesh=trimmed
		node.scale=Vector3.ONE*scale_factor
		node.position=Vector3(envelope.position.x+(float(i)+0.5)*segment-bounds.get_center().x*scale_factor,envelope.end.y-bounds.end.y*scale_factor,envelope.get_center().z-bounds.get_center().z*scale_factor)
		node.set_meta("hf4_artist_authored",true)
		root.add_child(node,true)
	root.set_meta("hf4_artist_authored",true)
	root.set_meta("hf4_model","wooden_pier:modular_wooden_pier_planks")
	root.set_meta("hf4_walk_height",0.35)
	root.set_meta("hf4_deck_top",envelope.end.y)
	return root

func build(data: Dictionary) -> void:
	var owners: Dictionary=valid_owners(data)
	var deck_rows: Array=[]
	var rail_rows: Dictionary={}
	var scale_value: float=float(data.get("scale",1.0))
	for row in data.get("hf4Inventory",[]):
		var id: String=str(row.get("id",""))
		var kind: String=family_key(row)
		if id.is_empty() or status.has(id): continue
		if not row.get("owned",false) or not owners.has(id):
			status[id]=str(row.get("reason","no exact ownership"))
			continue
		if kind=="bridge_deck":
			deck_rows.append(row)
			status[id]="bridge deck pending assembly"
			continue
		if kind=="bridge_rail":
			var side: String=str(row.get("site",""))
			if not rail_rows.has(side): rail_rows[side]=[]
			rail_rows[side].append(row)
			status[id]="awaiting complete rail run"
			continue
		var candidate: Node3D=fit_prop(row) if FAMILIES.has(kind) else SPECIAL.build(row)
		if candidate==null:
			status[id]="missing model or proportion mismatch"
			continue
		add_child(candidate,true)
		installed[id]=candidate
		status[id]="artist"
		if kind=="well": well_installed=true
		installed_sites[kind+":"+str(row.get("site",""))]=candidate
	if not deck_rows.is_empty():
		var deck: Node3D=bridge_deck(deck_rows)
		if deck!=null:
			add_child(deck)
			for row in deck_rows:
				var id: String=str(row["id"])
				installed[id]=deck
				status[id]="artist"
		else:
			for row in deck_rows: status[str(row["id"]) ]="bridge module or seam validation failed"

	# Rail assemblies are transactional per side. All original rail
	# posts, caps, rails and braces must be covered by the same model run.
	for side in rail_rows:
		var rows: Array=rail_rows[side]
		if rows.size()!=33: continue
		var bounds: AABB=SPECIAL.box(rows[0])
		for row in rows:
			var b: AABB=SPECIAL.box(row)
			if not HF.valid_box(b): continue
			bounds=bounds.merge(b)
		var at: Vector3=bounds.get_center()
		at.y=bounds.position.y
		var run_row: Dictionary={"kind":"bridge_rail_run","anchor":[at.x,at.y,at.z],"size":[bounds.size.x,bounds.size.y,bounds.size.z],"angle":0.0,"segments":5,"site":side}
		var rail: Node3D=SPECIAL.build(run_row)
		if rail==null: continue
		add_child(rail,true)
		for row in rows:
			var id: String=str(row["id"])
			installed[id]=rail
			status[id]="artist"

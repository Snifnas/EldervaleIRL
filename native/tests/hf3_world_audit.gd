extends SceneTree
# Audit actual export, including all 4 cottage tiers. Existing scans and
# unowned furniture are reported separately from successful exact replacements.
const HF=preload("res://hf_artist_models.gd")
const TABLES=["table","desk","map","workbench","lab"]
const WHOLE=["chair","bench","barrel","chest"]
var totals: Dictionary={"files":0,"expected":0,"replaced":0,"existing_scan":0,"unowned":0,"failed_fit":0}
var rows: Array=[]
func _initialize() -> void: call_deferred("_run")

func _load(path: String) -> Node3D:
	if not FileAccess.file_exists(path): return null
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(path).decompress_dynamic(100*1024*1024,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	return doc.generate_scene(state) as Node3D

func _audit(path: String,room: String,items: Array,tier: int) -> bool:
	var scene: Node3D=_load(path)
	if scene==null:
		push_error("HF3 cannot read "+path)
		return false
	var names: Dictionary={}
	for child in scene.find_children("*","Node3D",true,false):
		names[str(child.name).to_lower().replace("_","-")]=child
	var report: Dictionary=HF.replace_tagged_report(scene)
	var row: Dictionary={"file":path,"room":room,"tier":tier,"expected":0,"replaced":0,"existing_scan":0,"unowned":[],"failed_fit":[],"deferred":{}}
	if tier<=0:
		for i in range(items.size()):
			var item: Dictionary=items[i]
			var kind: String=str(item.get("kind",""))
			var tag: String=kind
			if kind not in WHOLE:
				if kind in TABLES and room!="player-home": tag="tablebase"
				else:
					row["deferred"][kind]=int(row["deferred"].get(kind,0))+1
					continue
			row["expected"]+=1
			var scan: String="hf3-scan-"+kind+"-"+str(i)
			var exact: String="hf-artist-"+tag+"-"+str(i)+"-"+("1" if item.get("turn",false) else "0")
			if names.has(scan):
				row["existing_scan"]+=1
			elif not names.has(exact):
				row["unowned"].append([i,kind,exact])
			else:
				var owned: Node3D=names[exact] as Node3D
				if is_instance_valid(owned) and owned.has_node("HFArtistReplacement"):
					row["replaced"]+=1
				else: row["failed_fit"].append([i,kind,exact])
	else:
		# Higher tiers contain only home-slot partitions. They must not
		# replace unrelated base furniture or duplicate ownership.
		if int(report["replaced"])!=0 or not report["families"].is_empty():
			scene.free()
			push_error("HF3 cottage tier contains unexpected base furniture "+path)
			return false
	row["tag_report"]=report
	totals["files"]+=1
	for key in ["expected","replaced","existing_scan"]: totals[key]+=int(row[key])
	for key in ["unowned","failed_fit"]: totals[key]+=row[key].size()
	rows.append(row)
	scene.free()
	return true

func _run() -> void:
	var world: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	var catalog: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not world is Dictionary or not catalog is Dictionary or world.get("rooms",[]).size()<56:
		quit(1)
		return
	var home_plans: Array=[]
	for room in world["rooms"]:
		var id: String=str(room["id"])
		if id=="player-home": home_plans=room["plans"]
		for plan in room["plans"]:
			if int(plan.get("hf3OwnershipVersion",0))!=1 or not _audit("res://assets/world/"+str(plan["file"]),id,plan["items"],-1):
				quit(1)
				return
	var variants: Array=catalog.get("home",{}).get("variants",{}).get("floors",[])
	if variants.size()!=home_plans.size() or variants.is_empty():
		quit(1)
		return
	for floor in range(variants.size()):
		if variants[floor].size()!=4:
			quit(1)
			return
		for tier in range(4):
			if not _audit("res://data/"+str(variants[floor][tier]["file"]),"player-home",home_plans[floor]["items"],tier):
				quit(1)
				return
	if totals["expected"]<100 or totals["replaced"]==0 or totals["expected"]!=totals["replaced"]+totals["existing_scan"]+totals["unowned"]+totals["failed_fit"]:
		push_error("HF3 invalid audit accounting")
		quit(1)
		return
	var out:=FileAccess.open("res://hf3-world-audit.json",FileAccess.WRITE)
	if out==null:
		quit(1)
		return
	out.store_string(JSON.stringify({"totals":totals,"rooms":rows,"complete":totals["failed_fit"]==0 and totals["unowned"]==0}, "  "))
	out.close()
	print("HF3_WORLD_AUDIT_OK ",JSON.stringify(totals))
	# Completion is an independent gate. A successful report is not a
	# claim that every room's legacy furniture has been converted.
	quit(0)

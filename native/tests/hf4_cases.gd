extends SceneTree
const S=preload("res://hf4_street.gd")
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	if S.family_key({"kind":"bench","subtype":"backed"}) in S.FAMILIES or S.family_key({"kind":"crate","subtype":"filled"}) in S.FAMILIES or S.family_key({"kind":"food","site":"fish"}) in S.FAMILIES:
		push_error("HF4 semantically incorrect substitution")
		quit(1)
		return
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf4_props/manifest.json"))
	if not manifest is Dictionary or manifest.get("models",[]).size()!=S.MODELS.size():
		quit(1)
		return
	for entry in manifest["models"]:
		var id: String=str(entry["name"])
		var packed: PackedScene=S.scene_for(id)
		if packed==null or entry.get("quality")!="original-2k" or entry.get("textureDimensions",[]).is_empty() or int(entry["triangles"])!=int(entry["sourceTriangles"]):
			push_error("HF4 missing original model "+id)
			quit(1)
			return
		var model: Node3D=packed.instantiate() as Node3D
		if model==null or not HF.valid_box(HF.bounds(model,true)):
			quit(1)
			return
		var textured: bool=false
		for part in model.find_children("*","MeshInstance3D",true,false):
			if part.mesh==null: continue
			for i in range(part.mesh.get_surface_count()):
				var material: Material=part.get_active_material(i)
				if material is StandardMaterial3D and material.albedo_texture!=null: textured=true
		model.free()
		if not textured:
			quit(1)
			return
	var chunk: Dictionary={"kind":"objects","triangles":40,"aaa2Owners":[["room",0,12]],"hf4Owners":[["prop",15,12]]}
	var synthetic: Dictionary={"hf4Version":3,"hf4Counts":{"prop":12},"chunks":[chunk]}
	if S.valid_owners(synthetic).size()!=1:
		quit(1)
		return
	var combined: PackedByteArray=S.combine_masks(PackedByteArray(),S.removal_mask(chunk,{"prop":true}))
	for i in range(combined.size()):
		if bool(combined[i])!=(i>=15 and i<27):
			quit(1)
			return
	chunk["hf4Owners"]=[["prop",5,12]]
	if not S.valid_owners(synthetic).is_empty():
		quit(1)
		return
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	if not data is Dictionary or S.valid_owners(data).is_empty():
		quit(1)
		return
	var street: Node3D=S.new()
	street.call("build",data)
	var status: Dictionary=street.get("status")
	var installed: Dictionary=street.get("installed")
	var report: Dictionary={"families":{},"rows":[]}
	for row in data["hf4Inventory"]:
		var id: String=str(row["id"])
		var kind: String=str(row["kind"])
		var result: String=str(status.get(id,"missing"))
		if not report["families"].has(kind): report["families"][kind]={"total":0,"artist":0}
		report["families"][kind]["total"]+=1
		if installed.has(id):
			var node: Node3D=installed[id]
			if not node.get_meta("hf4_artist_authored",false) or result!="artist":
				quit(1)
				return
			report["families"][kind]["artist"]+=1
		report["rows"].append({"id":id,"kind":kind,"site":row.get("site",""),"subtype":row.get("subtype",""),"status":result})
	var deck: Dictionary=report["families"].get("bridge_deck",{})
	if int(deck.get("total",0))!=16 or int(deck.get("artist",0))!=16:
		push_error("HF4 exact authored bridge deck did not assemble")
		quit(1)
		return
	var out:=FileAccess.open("res://hf4-audit.json",FileAccess.WRITE)
	if out==null or installed.is_empty():
		quit(1)
		return
	out.store_string(JSON.stringify(report,"  "))
	out.close()
	street.free()
	print("HF4_WORLD_AUDIT_OK ",JSON.stringify(report["families"]))
	quit(0)

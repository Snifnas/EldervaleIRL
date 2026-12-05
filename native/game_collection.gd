extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const ART=preload("res://game_case_art.gd")
const HOME=preload("res://home_rules.gd")
const CENTRE=Vector2(-4.25,4.78)
const APPROACH=Vector2(-4.25,3.98)
const WIDTH=1.10
const DEPTH=0.20
const LEVELS=[1.02,1.31]
const GAP=0.023
const TURN=PI

static func rows(s: Dictionary) -> Array:
	var result: Array=[]
	for id in C.ROUTES:
		if not ART.earned(s,id): continue
		var route: Dictionary=C.route(id)
		var row: Dictionary=P.record(s,id)
		var receipts: Array=row["completed"]
		var totals: Dictionary={}
		var gp: int=0
		var qp: int=0
		for i in range(receipts.size()):
			var budget: Dictionary=C.reward(id,int(row["archived"])+i)
			for skill in budget["xp"]: totals[skill]=int(totals.get(skill,0))+int(budget["xp"][skill])
			gp+=int(budget["gp"])
			qp+=int(budget["qp"])
		result.append({"id":route["case_id"],"route":id,"name":route["title"],"quest":route["quest"],"date":receipts[-1]["at"],"accepted":row["accepted_at"],"xp_budget":totals,"gp":gp,"qp":qp,"review":row.get("review",{}).duplicate(true)})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["date"])+":"+str(a["route"])<str(b["date"])+":"+str(b["route"]))
	return result

static func owned(c: Dictionary,s: Dictionary) -> Array:
	return rows(s) if HOME.state(c,s)["claimed"] else []

static func layout(entries: Array,spine_out: bool=false) -> Dictionary:
	var placed: Array=[]
	var overflow: Array=[]
	var span: float=ART.DEPTH if spine_out else ART.WIDTH
	var per_level: int=maxi(1,floori((WIDTH-0.09+GAP)/(span+GAP)))
	for i in range(entries.size()):
		if i>=per_level*LEVELS.size():
			overflow.append(entries[i].duplicate(true))
			continue
		var level: int=floori(float(i)/float(per_level))
		var count: int=mini(per_level,entries.size()-level*per_level)
		var row: Dictionary=entries[i].duplicate(true)
		row["level"]=level
		row["offset"]=(float(i%per_level)-float(count-1)*0.5)*(span+GAP)
		row["turn"]=PI*0.5 if spine_out else 0.0
		placed.append(row)
	return {"placed":placed,"overflow":overflow}

static func signature(entries: Array,s: Dictionary,spine_out: bool=false) -> String:
	var parts:=PackedStringArray([str(spine_out)])
	for row in entries: parts.append(str(row["id"])+":"+ART.texture_signature(s,row["route"]))
	return "|".join(parts)

static func clear_site(plan: Dictionary) -> bool:
	var half:=Vector2(float(plan.get("w",0))*0.5,float(plan.get("d",0))*0.5)
	if absf(CENTRE.x)+WIDTH*0.5>half.x-0.1 or CENTRE.y+DEPTH*0.5>half.y-0.02: return false
	if absf(APPROACH.x)>half.x-0.38 or absf(APPROACH.y)>half.y-0.38: return false
	for b in plan.get("blocks",[]):
		var p:=Vector2(float(b["x"]),float(b["z"]))
		var size:=Vector2(float(b["w"]),float(b["d"]))*0.5
		var delta: Vector2=(CENTRE-p).abs()
		if delta.x<size.x+WIDTH*0.5+0.07 and delta.y<size.y+DEPTH*0.5+0.07: return false
		delta=(APPROACH-p).abs()
		if delta.x<size.x+0.18 and delta.y<size.y+0.18: return false
	return true

static func preference(s: Dictionary) -> bool:
	return FileAccess.file_exists("user://game-covers/"+P.owner(s).sha256_text()+"/spine-display")

static func set_preference(s: Dictionary,spine_out: bool) -> void:
	var folder: String="user://game-covers/"+P.owner(s).sha256_text()
	if P.owner(s).is_empty() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK: return
	var path: String=folder+"/spine-display"
	if spine_out:
		var file: FileAccess=FileAccess.open(path,FileAccess.WRITE)
		if file!=null: file.store_string("1")
	elif FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func build(entries: Array,s: Dictionary,spine_out: bool=false) -> Node3D:
	var root:=Node3D.new()
	root.name="GamingChroniclesShelf"
	var wood: Material=ART.mat("game_shelf_wood",Color("#624732"),0.84)
	var edge: Material=ART.mat("game_shelf_edge",Color("#3b2b21"),0.77)
	ART.box(root,"Backboard",Vector3(WIDTH,0.64,0.028),Vector3(0,1.22,-0.075),wood)
	for y in LEVELS:
		ART.box(root,"ShelfBoard",Vector3(WIDTH,0.032,DEPTH),Vector3(0,float(y)-0.016,0),wood)
		ART.box(root,"FrontTrim",Vector3(WIDTH,0.026,0.012),Vector3(0,float(y)-0.009,DEPTH*0.5),edge)
	for x in [-WIDTH*0.5+0.014,WIDTH*0.5-0.014]:
		ART.box(root,"EndSupport",Vector3(0.028,0.60,DEPTH),Vector3(x,1.22,0),edge)
	var fit: Dictionary=layout(entries,spine_out)
	for row in fit["placed"]:
		var model: Node3D=ART.build(s,row["route"],true)
		root.add_child(model)
		model.position=Vector3(float(row["offset"]),float(LEVELS[row["level"]])+0.001,0.001)
		model.rotation.y=row["turn"]
	ART.label(root,"CollectionLabel","GAMING CHRONICLES",Vector3(0,1.49,-0.058),Vector3.ZERO,0.00034)
	return root

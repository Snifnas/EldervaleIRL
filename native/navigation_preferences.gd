extends RefCounted
const LOCAL_IO=preload("res://local_preference_io.gd")
# Presentation preferences are local; no cloud state, account credentials or XP.
const DEFAULTS={"Quests":KEY_J,"Skills":KEY_K,"Inventory":KEY_I,"Daily":KEY_L,"Map":KEY_M,"Talk":KEY_F,"Inspect":KEY_G,"Enter":KEY_H,"Encounter":KEY_B,"Recovery":KEY_U,"Habits":KEY_N,"Guide":KEY_P}
const RESERVED=[KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_Z,KEY_C,KEY_V,KEY_R,KEY_T,KEY_Y]
const SETTINGS="user://navigation-ui.cfg"
const LIMIT=24

static func bindings(raw: Variant) -> Dictionary:
	var result: Dictionary=DEFAULTS.duplicate()
	if not raw is Dictionary: return result
	var used: Array=[]
	for action in DEFAULTS:
		var value: Variant=raw.get(action,DEFAULTS[action])
		if not value is int or value<KEY_A or value>KEY_Z or value in RESERVED or value in used: return DEFAULTS.duplicate()
		# G is shared with combat guard, but only Inspect may use it.
		if value==KEY_G and action!="Inspect": return DEFAULTS.duplicate()
		used.append(value)
		result[action]=value
	return result

static func available(action: String,current: Dictionary) -> Array:
	var result: Array=[]
	if not DEFAULTS.has(action): return result
	for key in range(KEY_A,KEY_Z+1):
		if key in RESERVED or (key==KEY_G and action!="Inspect"): continue
		var taken: bool=false
		for other in current:
			if other!=action and current[other]==key: taken=true
		if not taken: result.append(key)
	return result

static func load_ui() -> Dictionary:
	var c:=ConfigFile.new()
	if c.load(SETTINGS)!=OK: return {"keys":DEFAULTS.duplicate(),"minimap":true,"range":24}
	var radius: Variant=c.get_value("navigation","range",24)
	var visible: Variant=c.get_value("navigation","minimap",true)
	return {"keys":bindings(c.get_value("navigation","keys",{})),"minimap":visible if visible is bool else true,"range":int(radius) if radius in [16,24,40] else 24}

static func save_ui(keys: Dictionary,visible: bool,radius: int) -> bool:
	var c:=ConfigFile.new()
	c.set_value("navigation","keys",bindings(keys))
	c.set_value("navigation","minimap",visible)
	c.set_value("navigation","range",radius if radius in [16,24,40] else 24)
	return c.save(SETTINGS)==OK

static func path(owner: String) -> String:
	return "user://bookmarks-"+owner.sha256_text()+".cfg"

static func valid_bookmarks(raw: Variant,edge: float) -> Array:
	var result: Array=[]
	if not raw is Array or not is_finite(edge) or edge<=0: return result
	for record in raw:
		if result.size()>=LIMIT: break
		if not record is Dictionary: continue
		var point: Variant=record.get("point")
		var name: Variant=record.get("name")
		if not point is Vector2 or not point.is_finite() or maxf(absf(point.x),absf(point.y))>=edge or not name is String: continue
		var clean: String=name.strip_edges().replace("\n"," ").replace("\r"," ").left(48)
		if clean.is_empty(): continue
		var exists: bool=false
		for existing in result:
			if existing["point"].distance_to(point)<0.5: exists=true
		if not exists: result.append({"name":clean,"point":point})
	return result

static func load_bookmarks(owner: String,practice: bool,edge: float) -> Array:
	if owner.is_empty() or practice: return []
	var c:=ConfigFile.new()
	if c.load(path(owner))!=OK: return []
	return valid_bookmarks(c.get_value("navigation","bookmarks",[]),edge)

static func save_bookmarks(owner: String,practice: bool,edge: float,records: Array) -> bool:
	if owner.is_empty() or practice: return false
	var c:=ConfigFile.new()
	c.set_value("navigation","bookmarks",valid_bookmarks(records,edge))
	return LOCAL_IO.replace_config(c,path(owner))

# Same-region walkable snapping; never route through a locked region or
# silently redirect to a neighbouring region.
static func destination(world: Node,p: Vector2,edge: float) -> Variant:
	if not is_instance_valid(world) or not p.is_finite() or maxf(absf(p.x),absf(p.y))>=edge: return null
	var gate: String=world.call("gate",p)
	if not world.call("unlocked",gate): return null
	if world.call("walkable",p): return p
	for radius in [0.5,1.0,2.0,3.0,5.0]:
		for i in range(16):
			var angle: float=float(i)*TAU/16.0
			var q: Vector2=p+Vector2(cos(angle),sin(angle))*float(radius)
			if maxf(absf(q.x),absf(q.y))<edge and world.call("gate",q)==gate and world.call("walkable",q): return q
	return null

# Separate account-local annex bookmarks; never overwrite layout-29 records.
static func annex_path(owner: String) -> String:
	return "user://bookmarks-ae11-"+owner.sha256_text()+".cfg"

static func valid_annex_bookmarks(raw: Variant,world: Node) -> Array:
	var result: Array=[]
	if not is_instance_valid(world) or not world.has_method("ae4_live_available"): return result
	if not world.call("ae4_live_available") and not world.get("annex_practice"): return result
	var infra: RefCounted=world.get("infrastructure")
	if not raw is Array: return result
	var west: Array=raw.filter(func(record: Variant): return record is Dictionary and record.get("point") is Vector2 and record.point.x< -98.0)
	for record in valid_bookmarks(west,192.0):
		var p: Vector2=record.point
		if p.x>=-98.0 or infra.call("layer_pose","annex",p).is_empty(): continue
		result.append(record)
	return result

static func load_annex_bookmarks(owner: String,practice: bool,world: Node) -> Array:
	if owner.is_empty() or practice: return []
	var c:=ConfigFile.new()
	if c.load(annex_path(owner))!=OK: return []
	return valid_annex_bookmarks(c.get_value("navigation","bookmarks",[]),world)

static func save_annex_bookmarks(owner: String,practice: bool,world: Node,records: Array) -> bool:
	if owner.is_empty() or practice or not is_instance_valid(world) or not world.call("ae4_live_available"): return false
	var c:=ConfigFile.new()
	c.set_value("navigation","bookmarks",valid_annex_bookmarks(records,world))
	return LOCAL_IO.replace_config(c,annex_path(owner))

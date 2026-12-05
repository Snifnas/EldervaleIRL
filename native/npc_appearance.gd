extends RefCounted
# NPC identity is stable across outdoor and indoor scenes. No save mutation.
const PATH="res://assets/generated/npc_wardrobe.json"
const VOSS=preload("res://lantern_archivist.gd")
const SILAS=preload("res://wayfarer_chronicler.gd")
const SLOTS=["head","body","cape","tool","weapon","shield","hands","feet","neck","legs"]
static var wardrobe: Dictionary={}
static var attempted: bool=false

static func tables() -> Dictionary:
	if not attempted:
		attempted=true
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else {}
		if parsed is Dictionary and int(parsed.get("schema",0))==1: wardrobe=parsed
	return wardrobe

static func hash_identity(id: String) -> int:
	var h: int=2166136261
	for i in range(id.length()): h=((h^id.unicode_at(i))*16777619)&0xffffffff
	return h

static func profile(data: Dictionary,items: Dictionary) -> Dictionary:
	var id: String=str(data.get("id",data.get("name","npc")))
	var label: String=str(data.get("name",id))
	var role: String=str(data.get("role",""))
	var h: int=hash_identity(id+"|"+label)
	var db: Dictionary=tables()
	var styles: Dictionary=db.get("styles",{})
	var style: Dictionary=styles.get(id.trim_prefix("hub:"),{})
	var outfit: Dictionary={"head":str(data.get("head","")),"body":str(data.get("body","")),"feet":"Leather boots"}
	var primary: String=str(data.get("color","#82734e"))
	var accents: Array=["#c4ae80","#9e7052","#758d87","#a5a4a1"]
	var accent: String=accents[(h>>15)%4]
	var merchant_rows: Array=db.get("merchants",[])
	if id.begins_with("merchant-"):
		# The browser's merchant table is ordered by its own source catalogue;
		# an explicit source index is passed by the caller when available.
		var ix: int=int(data.get("_merchant_index",-1))
		if ix>=0 and ix<merchant_rows.size():
			var row: Array=merchant_rows[ix]
			primary=str(row[0])
			outfit["head"]=row[2]
			if row[1]!=null: outfit["cape"]=row[1]
		var lower: String=role.to_lower()
		if "grower" in lower or "provisioner" in lower: outfit["body"]="Grower's linen apron"
		elif "chandler" in lower or "quartermaster" in lower: outfit["body"]="Harbour master's coat"
		elif "arcane" in lower or "curator" in lower: outfit["body"]="Frostpine study robe"
		elif "armourer" in lower: outfit["body"]="Greywatch brigandine"
	for slot in SLOTS:
		if style.has(slot): outfit[slot]=style[slot]
	for slot in outfit.keys():
		var name: String=str(outfit[slot]) if outfit[slot]!=null else ""
		if name.is_empty() or not items.has(name) or str(items[name].get("slot",items[name].get("s","")))!=slot: outfit.erase(slot)
	var skins: Array=["#c89c78","#b98764","#e1b395","#916448","#d2a27d","#a67455","#e0ba98"]
	var hairs: Array=["#352a22","#674832","#8f623b","#42322b","#a18b68","#584033","#292823","#b3aba0"]
	var irises: Array=["#57422e","#6e6041","#465e62","#556b45","#74513b"]
	var age: float=0.15+float((h>>16)%65)/100.0
	if "retired" in role.to_lower() or "caretaker" in role.to_lower(): age=maxf(age,0.75)
	var result: Dictionary={"id":id,"hash":h,"outfit":outfit,"primary":str(style.get("primary",primary)),"accent":str(style.get("accent",accent)),"skin":skins[(h>>3)%7],"hair":str(style.get("hair",hairs[(h>>9)%8])),"iris":irises[(h>>11)%5],"height":clampf(float(style.get("height",0.94+float(h%13)*0.009)),0.9,1.12),"width":clampf(float(style.get("width",0.92+float((h>>6)%13)*0.013)),0.87,1.15),"age":age,"phase":float(h%997)/997.0}
	if VOSS.identity(data):
		result.merge(VOSS.look(),true)
	elif SILAS.identity(data):
		result.merge(SILAS.look(),true)
	return result

static func equipment(data: Dictionary,catalog: Dictionary) -> Dictionary:
	var person: Dictionary=data.duplicate()
	var merchants: Array=catalog.get("merchants",[])
	for i in range(merchants.size()):
		if str(data.get("id",""))=="merchant-"+str(merchants[i].get("id","")): person["_merchant_index"]=i
	var look: Dictionary=profile(person,catalog.get("items",{}))
	var result: Dictionary=look["outfit"].duplicate()
	result.merge({"_npc":true,"_identity":look["id"],"_tint":look["primary"],"_look":look},true)
	if VOSS.identity(data): result["_archivist"]=true
	if SILAS.identity(data): result["_wayfarer"]=true
	return result

extends RefCounted
const V=preload("res://lantern_archivist.gd")
const A=preload("res://npc_appearance.gd")
const ART=preload("res://archivist_accessories.gd")
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")

static func run() -> String:
	var data: Dictionary=V.person()
	if not V.identity(data) or V.identity({"id":V.ID}) or data["gate"]!="alderwick": return "I11.2 stable NPC identity"
	var look: Dictionary=A.equipment(data,{"items":{}})
	if not look.get("_archivist") or look.get("head")!=V.GLASSES or look.get("body")!=V.COAT: return "I11.2 outfit resolution"
	if A.equipment({"name":"Other"},{}).has("_archivist"): return "I11.2 costume leaked to other NPC"
	var owner: Dictionary=V.conversation("nuninhooo")
	if not str(owner["assignment"]).begins_with("S4E13") or not str(owner["status"]).contains("not yet saved"): return "I11.2 catch-up preview"
	if not str(V.conversation("other")["assignment"]).begins_with("S1E01"): return "I11.2 fresh account isolation"
	if str(owner).contains("Cheap Burgundy") or str(owner).contains("s04e17"): return "I11.2 dialogue leaked future titles"
	var route: Dictionary=C.get_route(V.ROUTE)
	var state: Dictionary=P.archive(route,P.fresh(route),"s04e11")["state"]
	state=P.complete(route,state,"s04e13","fixture")["state"]
	if not str(V.conversation("nuninhooo",state)["assignment"]).begins_with("S4E16"): return "I11.2 recorded progress dialogue"
	var watch: Node3D=ART.watch(PackedVector3Array())
	if watch.get_child_count()!=4:
		watch.free()
		return "I11.2 pocket watch geometry"
	watch.free()
	return ""

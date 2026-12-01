extends RefCounted
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")

static func run() -> String:
	var route: Dictionary=C.get_route("the-mentalist")
	if not P.validate_route(route) or route["episodes"].size()!=72: return "I11.1 catalogue validation"
	if not C.get_route("unknown").is_empty(): return "I11.1 unknown route"
	var state: Dictionary=P.fresh(route)
	if P.view(route,state)["current"]["id"]!="s01e01": return "I11.1 fresh route"
	if C.suggested_checkpoint("other","the-mentalist")!="" or C.suggested_checkpoint(" NUNINHOOO ","the-mentalist")!="s04e11": return "I11.1 owner isolation"
	var archived: Dictionary=P.archive(route,state,C.suggested_checkpoint("nuninhooo","the-mentalist"))
	if not archived.get("ok") or archived.get("reward_eligible") or not state["archived_through"].is_empty(): return "I11.1 archive mutation/reward"
	state=archived["state"]
	var view: Dictionary=P.view(route,state)
	if view["current"]["id"]!="s04e13" or view["viewed"]!=0 or view["archived"]!=27: return "I11.1 resume boundary"
	if str(view).contains("Cheap Burgundy") or str(view).contains("s04e17") or str(view).contains("The Unwritten Pages"): return "I11.1 future spoiler leak"
	for gap in view["recap_gaps"]:
		if int(gap["season"])>4 or (gap["season"]==4 and int(gap["episode"])>11): return "I11.1 future recap leak"
	if P.archive(route,state,"s04e13").get("ok") or P.complete(route,state,"s04e17","fixture").get("ok"): return "I11.1 archive or sequence bypass"
	var result: Dictionary=P.complete(route,state,"s04e13","2026-12-01T00:00:00Z")
	if not result.get("ok") or result.get("reward_eligible") or state["viewed"].size()!=0: return "I11.1 completion mutation"
	state=result["state"]
	if P.complete(route,state,"s04e13","fixture").get("ok") or P.view(route,state)["current"]["id"]!="s04e16": return "I11.1 duplicate completion"
	var corrupt: Dictionary=state.duplicate(true)
	corrupt["viewed"].append({"id":"s07e13","at":"fixture"})
	if P.valid_state(route,corrupt) or P.view(route,corrupt).get("ok"): return "I11.1 corrupt state accepted"
	while not P.view(route,state)["finished"]:
		var id: String=P.view(route,state)["current"]["id"]
		result=P.complete(route,state,id,"fixture")
		if not result.get("ok"): return "I11.1 traversal failed"
		state=result["state"]
	view=P.view(route,state)
	if not view["current"].is_empty() or view["viewed"]+view["archived"]!=view["total"] or P.complete(route,state,"s07e13","fixture").get("ok"): return "I11.1 terminal state"
	return ""

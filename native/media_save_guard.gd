extends RefCounted
# Structural append-only progression guard at the transport boundary. This
# is client validation, not a server-side anti-cheat guarantee.
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")
const I=preload("res://media_investigation.gd")
const M=preload("res://media_collectibles.gd")

static func transition(before: Dictionary,after: Dictionary) -> bool:
	var a: Variant=before.get(M.FIELD,{})
	var b: Variant=after.get(M.FIELD)
	if not a is Dictionary or not b is Dictionary: return false
	for key in a:
		if not b.has(key): return false
		if key!=M.ROUTE and a[key]!=b[key]: return false
	for key in b:
		if key!=M.ROUTE and not a.has(key): return false
	var view: Dictionary=M.view(after)
	if not view.get("ok"): return false
	var row: Dictionary=b[M.ROUTE]
	var route: Dictionary=C.get_route(M.ROUTE)
	var owner: String=str(after.get("name","")).strip_edges().to_lower()
	var checkpoint: String=str(row["archived_through"])
	if not checkpoint.is_empty() and checkpoint!=C.suggested_checkpoint(owner,M.ROUTE): return false
	if not I.read(row,view).get("ok"): return false
	var prefs: Variant=row.get(M.PREF,{})
	if not prefs is Dictionary: return false
	var earned: Dictionary={}
	for item in M.earned(after): earned[item["id"]]=true
	for id in prefs:
		if not earned.has(id) or not prefs[id] is bool: return false
	if not a.has(M.ROUTE):
		return row["viewed"].is_empty() and prefs.is_empty() and I.read(row,view)["notes"].is_empty()
	var previous: Variant=a[M.ROUTE]
	if not previous is Dictionary or not P.valid_state(route,previous) or not M.view(before).get("ok"): return false
	for key in previous:
		if not row.has(key): return false
		if key not in ["viewed",I.FIELD,M.PREF] and previous[key]!=row[key]: return false
	var old_views: Array=previous["viewed"]
	var new_views: Array=row["viewed"]
	if new_views.size()<old_views.size() or new_views.size()>old_views.size()+1: return false
	for i in range(old_views.size()):
		if old_views[i]!=new_views[i]: return false
	# Completion may not silently change other media domain fields.
	if new_views.size()>old_views.size():
		if previous.get(I.FIELD)!=row.get(I.FIELD) or previous.get(M.PREF)!=row.get(M.PREF): return false
	return true

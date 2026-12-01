extends RefCounted
const STORE = preload("res://state_store.gd")

static func run(catalog: Dictionary) -> String:
	var initial: Dictionary = catalog["base"].duplicate(true)
	initial["name"] = "fixture"
	initial["future"] = {"nested": [{"untouched": true}]}
	var row: Dictionary = {"user_id": "fixture-owner", "username": "fixture", "season": 15, "updated_at": "rev1", "state": initial}
	var store = STORE.new()
	if not store.adopt("fixture-owner", row, catalog["skills"]):
		return "adopt rejected valid fixture"
	var snapshot: Dictionary = store.snapshot()
	snapshot["state"]["future"]["nested"][0]["untouched"] = false
	if store.snapshot()["state"] != initial:
		return "snapshot aliases internal state"
	var next: Dictionary = initial.duplicate(true)
	next["coins"] += 1
	var disk: Dictionary = {}
	var save = func(d: Dictionary):
		disk["draft"] = d
		return true
	var erase = func(id: String):
		if disk.get("draft", {}).get("id") != id:
			return false
		disk.clear()
		return true
	if store.stage(next, func(_d): return false) or store.phase() != "confirmed":
		return "failed durable write accepted"
	if not store.stage(next, save) or store.stage(next, save) or store.clear():
		return "pending command not isolated"
	if store.snapshot()["state"] != initial or disk.is_empty():
		return "unconfirmed candidate leaked"
	next["coins"] += 5
	var request: Dictionary = store.begin_attempt("rev2")
	if request.is_empty() or not store.begin_attempt("rev3").is_empty() or request["body"]["state"] != disk["draft"]["state"] or not request["path"].contains("updated_at=eq.rev1"):
		return "CAS attempt malformed or duplicated"
	if store.acknowledge("wrong-id", [], erase) or not store.uncertain(request["attempt_id"]):
		return "stale acknowledgement accepted"
	var wrong: Dictionary = row.duplicate(true)
	wrong["user_id"] = "different-owner"
	if store.reconcile("fixture-owner", wrong, erase) != "invalid":
		return "cross-account row accepted"
	if store.reconcile("fixture-owner", row, erase) != "retry_same_revision":
		return "safe retry rejected"
	var old_attempt: String = request["attempt_id"]
	request = store.begin_attempt("rev2")
	if request["attempt_id"] == old_attempt or store.acknowledge(old_attempt, [], erase):
		return "late response from prior attempt accepted"
	if store.acknowledge(request["attempt_id"], [], erase) or store.phase() != "reconcile":
		return "zero-row PATCH accepted"
	var committed: Dictionary = row.duplicate(true)
	committed["state"] = disk["draft"]["state"].duplicate(true)
	committed["updated_at"] = "rev2"
	var restarted = STORE.new()
	if not restarted.adopt("fixture-owner", committed, catalog["skills"]) or not restarted.restore(disk["draft"]):
		return "restart recovery failed"
	if restarted.reconcile("fixture-owner", committed, func(_id): return false) != "cleanup_required":
		return "cleanup failure hidden"
	if restarted.reconcile("fixture-owner", committed, erase) != "already_applied" or restarted.phase() != "confirmed" or not disk.is_empty():
		return "lost acknowledgement recovery failed"
	if restarted.snapshot()["state"]["future"] != initial["future"]:
		return "unknown nested field lost"
	var stale = STORE.new()
	if not stale.adopt("fixture-owner", row, catalog["skills"]) or not stale.stage(committed["state"], save):
		return "race fixture setup failed"
	request = stale.begin_attempt("rev3")
	stale.uncertain(request["attempt_id"])
	var newer: Dictionary = row.duplicate(true)
	newer["updated_at"] = "rev4"
	newer["state"]["coins"] += 99
	if stale.reconcile("fixture-owner", newer, erase) != "conflict" or not stale.begin_attempt("rev5").is_empty() or stale.clear():
		return "conflicting cloud save allowed overwrite"
	var id: String=stale.pending_info()["id"]
	if stale.discard_conflict("fixture-owner",newer,"wrong-id",erase)!="invalid" or stale.discard_conflict("other-owner",newer,id,erase)!="invalid" or stale.discard_conflict("fixture-owner",row,id,erase)!="review_required":
		return "unsafe conflict discard"
	if stale.discard_conflict("fixture-owner",newer,id,erase)!="discarded" or stale.phase()!="confirmed" or not disk.is_empty() or stale.snapshot()["state"]!=newer["state"]:
		return "explicit fresh cloud adoption failed"
	return ""

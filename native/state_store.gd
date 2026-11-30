extends RefCounted
# P1 state lifecycle. Only confirmed server state is exposed to gameplay.
# No production mutation call site: use the transport specification in fixture tests.
const CONTRACT = preload("res://save_contract.gd")
var _owner: String = ""
var _revision: String = ""
var _username: String = ""
var _state: Dictionary = {}
var _skills: Array = []
var _pending: Dictionary = {}
var _phase: String = "empty"
var _attempt: String = ""

func phase() -> String:
	return _phase

# Only identifiers and revisions leave the store during conflict review;
# the candidate and original state remain in the encrypted journal.
func pending_info() -> Dictionary:
	if _pending.is_empty(): return {}
	return {"id":_pending["id"],"revision":_pending["revision"],"phase":_phase}

func snapshot() -> Dictionary:
	if _state.is_empty():
		return {}
	return {"username": _username, "equipment": _state["equip"].duplicate(true), "state": _state.duplicate(true), "revision": _revision}

func clear() -> bool:
	if not _pending.is_empty():
		return false
	_owner = ""
	_revision = ""
	_username = ""
	_state = {}
	_skills = []
	_phase = "empty"
	return true

func _valid_row(owner: String, row: Dictionary, skills: Array) -> bool:
	return not owner.is_empty() and row.get("user_id") == owner and row.get("season") == 15 and row.get("username") is String and not str(row.get("username")).is_empty() and row.get("updated_at") is String and not str(row.get("updated_at")).is_empty() and CONTRACT.valid_state(row.get("state"), skills) and row["state"].get("name") == row["username"]

func adopt(owner: String, row: Dictionary, skills: Array) -> bool:
	if not _pending.is_empty() or (not _owner.is_empty() and _owner != owner) or not _valid_row(owner, row, skills):
		return false
	_owner = owner
	_revision = row["updated_at"]
	_username = row["username"]
	_state = row["state"].duplicate(true)
	_skills = skills.duplicate(true)
	_phase = "confirmed"
	return true

# Domain reducers must construct candidates from snapshot(), never from a UI DTO.
# durable_save receives the entire immutable draft; false means no command accepted.
func stage(candidate: Dictionary, durable_save: Callable) -> bool:
	if _phase != "confirmed" or not _pending.is_empty() or CONTRACT.same_json(candidate, _state) or not durable_save.is_valid():
		return false
	var draft: Dictionary = CONTRACT.prepare(_owner, _revision, _state, candidate, _skills)
	if draft.is_empty():
		return false
	draft["id"] = Crypto.new().generate_random_bytes(16).hex_encode()
	draft["format"] = 1
	if durable_save.call(draft.duplicate(true)) != true:
		return false
	_pending = draft
	_phase = "pending"
	return true

# Restart recovery must first adopt a fresh authenticated row. Never overwrite it
# with the persisted draft; a comparison determines the next safe action.
func restore(draft: Dictionary) -> bool:
	if _phase != "confirmed" or not _pending.is_empty() or draft.get("format") != 1 or draft.get("owner") != _owner or not draft.get("id") is String or str(draft["id"]).length() != 32:
		return false
	if not draft.get("revision") is String or not draft.get("previous") is Dictionary or not draft.get("state") is Dictionary:
		return false
	if CONTRACT.prepare(_owner, draft["revision"], draft["previous"], draft["state"], _skills).is_empty():
		return false
	if draft["previous"].get("name") != _username or CONTRACT.same_json(draft["previous"], draft["state"]):
		return false
	_pending = draft.duplicate(true)
	_phase = "reconcile"
	_attempt = ""
	return true

# One in-flight attempt. A retry is possible only after a fresh server read
# confirms that both the base revision and the full base state are unchanged.
func begin_attempt(stamp: String) -> Dictionary:
	if _phase != "pending" or _pending.is_empty() or stamp.is_empty() or stamp == _pending["revision"]:
		return {}
	_phase = "in_flight"
	_attempt = Crypto.new().generate_random_bytes(16).hex_encode()
	return {"id": _pending["id"], "attempt_id": _attempt, "owner": _owner, "revision": _pending["revision"], "stamp": stamp, "path": "/rest/v1/adventurers?user_id=eq." + _owner.uri_encode() + "&updated_at=eq." + str(_pending["revision"]).uri_encode() + "&select=user_id,username,season,state,updated_at", "headers": {"Prefer": "return=representation"}, "body": {"state": _pending["state"].duplicate(true), "updated_at": stamp}}

func require_reconcile() -> bool:
	if _phase != "pending":
		return false
	_phase = "reconcile"
	return true

func uncertain(attempt_id: String) -> bool:
	if _phase != "in_flight" or _attempt != attempt_id:
		return false
	_phase = "reconcile"
	_attempt = ""
	return true

# A successful PATCH must return exactly one complete row. A timeout, zero/multiple
# rows, malformed response or wrong owner is not success; perform an authenticated GET.
func acknowledge(attempt_id: String, rows: Variant, durable_clear: Callable) -> bool:
	if _phase != "in_flight" or _attempt != attempt_id:
		return false
	_phase = "reconcile"
	_attempt = ""
	if not rows is Array or rows.size() != 1 or not rows[0] is Dictionary:
		return false
	var row: Dictionary = rows[0]
	if not _valid_row(_owner, row, _skills) or not CONTRACT.same_json(row["state"], _pending["state"]) or row["updated_at"] == _pending["revision"]:
		return false
	return _confirm(row, durable_clear)

func reconcile(owner: String, row: Dictionary, durable_clear: Callable) -> String:
	if _phase not in ["reconcile", "conflict", "cleanup_required"] or owner != _owner or not _valid_row(owner, row, _skills):
		return "invalid"
	var remote: Dictionary = {"owner": owner, "revision": row["updated_at"], "state": row["state"]}
	var decision: String = CONTRACT.classify(_pending, remote)
	if decision == "already_applied":
		if row["updated_at"] == _pending["revision"]:
			_phase = "conflict"
			return "conflict"
		return "already_applied" if _confirm(row, durable_clear) else "cleanup_required"
	if decision == "retry_same_revision" and _phase == "reconcile":
		_phase = "pending"
		return decision
	_phase = "conflict"
	return "conflict"

# Explicit discard only after a fresh owner-bound row proves a conflict.
# Never rebase or replace a competing save, and never discard a draft whose
# outcome is still uncertain. If it actually committed, reconcile normally.
func discard_conflict(owner: String, row: Dictionary, id: String, durable_clear: Callable) -> String:
	if _phase!="conflict" or _pending.get("id")!=id or owner!=_owner or not _valid_row(owner,row,_skills):
		return "invalid"
	var decision: String=CONTRACT.classify(_pending,{"owner":owner,"revision":row["updated_at"],"state":row["state"]})
	if decision=="already_applied" and row["updated_at"]!=_pending["revision"]:
		return "already_applied" if _confirm(row,durable_clear) else "cleanup_required"
	if decision!="conflict": return "review_required"
	return "discarded" if _confirm(row,durable_clear) else "cleanup_required"

func _confirm(row: Dictionary, durable_clear: Callable) -> bool:
	# Do not release the command until its durable journal is cleared. If the
	# process dies here, restart reconciliation can recognize the applied state.
	if not durable_clear.is_valid() or durable_clear.call(str(_pending["id"])) != true:
		_phase = "cleanup_required"
		return false
	_pending = {}
	return adopt(_owner, row, _skills)

extends RefCounted
# Orchestrates the state store and durable journal. No timers and no blind replay.
# Callers must opt into each retry; the production adapter refuses PATCH.
const STORE = preload("res://state_store.gd")
var store = STORE.new()
var _owner: String = ""
var _skills: Array = []
var _journal: RefCounted
var _read: Callable
var _patch: Callable
var _busy: bool = false
var _ready: bool = false
var _blocked: String = ""

func configure(owner: String, skills: Array, journal: RefCounted, read: Callable, patch: Callable) -> bool:
	if _busy or not _owner.is_empty() or owner.is_empty() or journal == null or not read.is_valid() or not patch.is_valid():
		return false
	if not journal.has_method("save") or not journal.has_method("clear") or not journal.has_method("load_for"):
		return false
	_owner = owner
	_skills = skills.duplicate(true)
	_journal = journal
	_read = read
	_patch = patch
	return true

func phase() -> String:
	return "busy" if _busy else (_blocked if not _blocked.is_empty() else store.phase())

func snapshot() -> Dictionary:
	return store.snapshot() if _ready and not _busy and _blocked.is_empty() and store.phase() in ["confirmed", "pending"] else {}

func pending_info() -> Dictionary:
	return store.pending_info()

# A deliberate choice to use the fresh cloud version; not an overwrite.
func discard_conflict(id: String) -> String:
	if _busy: return "busy"
	if not _blocked.is_empty() or store.phase()!="conflict" or store.pending_info().get("id")!=id:
		return "invalid"
	_busy=true
	var row: Dictionary=_row(await _read.call())
	var result: String="offline"
	if row.is_empty():
		_ready=false
	else:
		result=store.discard_conflict(_owner,row,id,_clear)
		_ready=result in ["discarded","already_applied"]
	_busy=false
	return result

func _clear(id: String) -> bool:
	return _journal.clear(_owner, id)

func _row(response: Variant) -> Dictionary:
	if not response is Dictionary or response.get("ok") != true:
		return {}
	var rows: Variant = response.get("data")
	if not rows is Array or rows.size() != 1 or not rows[0] is Dictionary:
		return {}
	return rows[0]

# Can be used after main's existing auth GET, without issuing a second network request.
func observe(row: Dictionary) -> String:
	if _busy:
		return "busy"
	return _observe(row)

func _observe(row: Dictionary) -> String:
	_ready = false
	_blocked = ""
	if store.phase() in ["pending", "in_flight"]:
		# A fresh read before another attempt is mandatory even for a staged draft.
		if not store.require_reconcile():
			return "busy"
	if store.phase() in ["reconcile", "conflict", "cleanup_required"]:
		var decision: String = store.reconcile(_owner, row, _clear)
		_ready = decision != "invalid"
		return decision
	if not store.adopt(_owner, row, _skills):
		_blocked = "invalid_row"
		return _blocked
	var saved: Dictionary = _journal.load_for(_owner)
	var journal_status: String = str(saved.get("status", "invalid"))
	if journal_status == "absent":
		_ready = true
		return "confirmed"
	if journal_status != "ready" or not saved.get("draft") is Dictionary or not store.restore(saved["draft"]):
		_blocked = "journal_" + journal_status if journal_status != "ready" else "journal_invalid"
		return _blocked
	var result: String = store.reconcile(_owner, row, _clear)
	_ready = result != "invalid"
	return result

func refresh() -> String:
	if _busy:
		return "busy"
	_busy = true
	var row: Dictionary = _row(await _read.call())
	var result: String = "offline"
	if row.is_empty():
		_ready = false
	else:
		result = _observe(row)
	_busy = false
	return result

# Stage is synchronous and durable. No speculative state or reward notification.
func stage(candidate: Dictionary) -> bool:
	return _ready and not _busy and _blocked.is_empty() and store.stage(candidate, _journal.save)

# At most one PATCH per invocation. On uncertainty, GET and classify; if the
# revision is unchanged, leave it pending for a later explicit retry.
func flush(stamp: String) -> String:
	if _busy:
		return "busy"
	if not _blocked.is_empty() or store.phase() not in ["pending", "reconcile", "cleanup_required"]:
		return phase()
	_busy = true
	var row: Dictionary = _row(await _read.call())
	if row.is_empty():
		_ready = false
		_busy = false
		return "offline"
	var before: String = _observe(row)
	if before != "retry_same_revision":
		_busy = false
		return before
	var command: Dictionary = store.begin_attempt(stamp)
	if command.is_empty():
		_busy = false
		return "invalid_stamp"
	var response: Variant = await _patch.call(command)
	if response is Dictionary and response.get("ok") == true:
		if store.acknowledge(command["attempt_id"], response.get("data"), _clear):
			_ready = true
			_busy = false
			return "confirmed"
	else:
		store.uncertain(command["attempt_id"])
	# Never retry from the error response alone (including auth expiry and 5xx).
	row = _row(await _read.call())
	if row.is_empty():
		_ready = false
		_busy = false
		return "uncertain"
	var after: String = _observe(row)
	_busy = false
	return after

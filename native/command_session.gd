extends RefCounted
# N2: fixture-only domain command orchestration. The production read-only
# client cannot configure this controller; there is no UI or live-write flag.
const COORDINATOR=preload("res://save_coordinator.gd")
const TRANSPORT=preload("res://save_transport.gd")
const REDUCER=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
const ECONOMY=preload("res://economy_commands.gd")
var _coordinator=COORDINATOR.new()
var _catalog: Dictionary={}
var _configured: bool=false
var _busy: bool=false
var _rng:=RandomNumberGenerator.new()
var _last_stamp_us: int=0

func configure_fixture(owner: String,catalog: Dictionary,journal: RefCounted,api: Node) -> bool:
	if _configured or owner.is_empty() or not is_instance_valid(api) or api.get_script()!=TRANSPORT or not bool(api.call("fixture_bound",owner)): return false
	if not catalog.get("skills") is Array or not catalog.get("base") is Dictionary: return false
	if not _coordinator.configure(owner,catalog["skills"],journal,Callable(api,"read_row"),Callable(api,"patch")): return false
	_catalog=catalog.duplicate(true)
	_rng.randomize()
	_configured=true
	return true

func phase() -> String:
	return "disabled" if not _configured else "busy" if _busy else _coordinator.phase()

func snapshot() -> Dictionary:
	if not _configured or _busy: return {}
	var s: Dictionary=_coordinator.snapshot()
	if not s.is_empty(): s["equipment"]=ECONOMY.visual(_catalog,s["state"])
	return s

func pending_info() -> Dictionary:
	return _coordinator.pending_info() if _configured and not _busy else {}

func refresh() -> String:
	if not _configured: return "disabled"
	if _busy: return "busy"
	_busy=true
	var result: String=await _coordinator.refresh()
	_busy=false
	return result

func _stamp() -> String:
	# Microsecond UTC stamp, strictly increasing within this controller even
	# across rapid submissions. Server-side monotonic revisions are a cutover gate.
	var current: int=int(Time.get_unix_time_from_system()*1000000.0)
	current=maxi(current,_last_stamp_us+1)
	_last_stamp_us=current
	var seconds: int=floori(float(current)/1000000.0)
	return Time.get_datetime_string_from_unix_time(seconds)+".%06dZ" % (current%1000000)

func _result(status: String,reason: String="") -> Dictionary:
	return {"status":status,"reason":reason,"confirmed":false,"reward":{}}

# Accept a domain command and exact revision of the displayed confirmed state,
# never a caller-provided full state, time, XP, reward or random roll.
func submit(command: Dictionary,expected_revision: String) -> Dictionary:
	if not _configured: return _result("disabled")
	if _busy: return _result("busy")
	if _coordinator.phase()!="confirmed": return _result("blocked",_coordinator.phase())
	var before: Dictionary=_coordinator.snapshot()
	if before.is_empty() or expected_revision.is_empty() or before["revision"]!=expected_revision: return _result("rejected","stale_snapshot")
	if not SAVE.valid_json(command): return _result("rejected","invalid_command")
	_busy=true
	var unix: int=int(Time.get_unix_time_from_system())
	var action_stamp: String=Time.get_datetime_string_from_unix_time(unix)+".000Z"
	var result: Dictionary=REDUCER.apply(_catalog,before["state"],command.duplicate(true),action_stamp,unix,_rng.randf_range(0.0,0.999999),_rng.randf_range(0.0,0.999999))
	if not result.get("ok",false):
		_busy=false
		return _result("rejected",str(result.get("reason","invalid_command")))
	if SAVE.same_json(before["state"],result["state"]):
		_busy=false
		return _result("rejected","no_change")
	if not _coordinator.stage(result["state"]):
		_busy=false
		return _result("rejected","durable_stage_failed")
	var outcome: String=await _coordinator.flush(_stamp())
	_busy=false
	# Only a verified durable commit may release the reward. A retry/restart
	# never re-runs the reducer or plays a duplicate reward notification.
	if outcome in ["confirmed","already_applied"]:
		return {"status":outcome,"reason":"","confirmed":true,"reward":result.get("reward",{}).duplicate(true)}
	return _result(outcome)

func retry_pending(id: String) -> Dictionary:
	if not _configured: return _result("disabled")
	if _busy: return _result("busy")
	if id.is_empty() or _coordinator.pending_info().get("id")!=id: return _result("rejected","unknown_command")
	if _coordinator.phase() not in ["pending","reconcile","cleanup_required"]: return _result("blocked",_coordinator.phase())
	_busy=true
	var result: String=await _coordinator.flush(_stamp())
	_busy=false
	return {"status":result,"reason":"","confirmed":result in ["confirmed","already_applied"],"reward":{}}

func use_cloud(id: String) -> String:
	if not _configured: return "disabled"
	if _busy: return "busy"
	_busy=true
	var result: String=await _coordinator.discard_conflict(id)
	_busy=false
	return result

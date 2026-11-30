extends RefCounted
const ROOT="https://github.com/Snifnas/EldervaleIRL"
const API="https://api.github.com/repos/Snifnas/EldervaleIRL/actions/workflows/native-godot.yml/runs?branch=native-godot&status=success&per_page=5"
const ARTIFACT="Eldervale-Windows-Preview"
const CHANNEL="native-preview"

static func valid_sha(value: Variant) -> bool:
	if not value is String or value.length()!=40: return false
	for i in range(value.length()):
		if not "0123456789abcdef".contains(value[i]): return false
	return true

static func read() -> Dictionary:
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://release_info.json"))
	if not raw is Dictionary: return {"version":"development","channel":CHANNEL,"source":"development","run_id":0}
	if raw.get("channel")!=CHANNEL or not raw.get("version") is String: return {"version":"development","channel":CHANNEL,"source":"development","run_id":0}
	return raw

static func positive_id(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or value<=0 or value>9007199254740991 or floorf(float(value))!=float(value): return 0
	return int(value)

static func candidates(raw: Variant) -> Array:
	var result: Array=[]
	if not raw is Dictionary or not raw.get("workflow_runs") is Array: return result
	for run in raw["workflow_runs"].slice(0,5):
		if not run is Dictionary or run.get("head_branch")!="native-godot" or run.get("status")!="completed" or run.get("conclusion")!="success" or not valid_sha(run.get("head_sha")): continue
		var id: int=positive_id(run.get("id"))
		if id>0: result.append({"id":id,"source":run["head_sha"]})
	return result

static func available(raw: Variant) -> bool:
	if not raw is Dictionary or not raw.get("artifacts") is Array: return false
	for item in raw["artifacts"]:
		if item is Dictionary and item.get("name")==ARTIFACT and item.get("expired")==false and positive_id(item.get("id"))>0: return true
	return false

static func run_url(id: int) -> String:
	return ROOT+"/actions/runs/"+str(id) if id>0 else ROOT+"/actions/workflows/native-godot.yml"

static func artifact_api(id: int) -> String:
	return "https://api.github.com/repos/Snifnas/EldervaleIRL/actions/runs/"+str(id)+"/artifacts?per_page=30"

static func status(installed: Dictionary,candidate: Dictionary) -> String:
	if installed.get("source")==candidate.get("source"): return "This source revision is already validated."
	if not valid_sha(installed.get("source")): return "A validated preview is available."
	if positive_id(installed.get("run_id"))>=positive_id(candidate.get("id")): return "No newer validated package found."
	return "A newer validated preview is available."

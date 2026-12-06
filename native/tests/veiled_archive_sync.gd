extends SceneTree
# Consumes the actual companion output; returns the native reducer's JSON state.
const SAVE=preload("res://save_contract.gd")
const C=preload("res://veiled_archive_catalog.gd")
const COMMANDS=preload("res://progress_commands.gd")
func _initialize() -> void:
	var path: String=OS.get_environment("ELDERVALE_VA9_FIXTURE")
	var value: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not value is Dictionary or not _run(value,path):
		push_error("VA9 cross-client fixture failed")
		quit(1)
		return
	print("VA9_NATIVE_HANDOFF_OK")
	quit()
func _run(f: Dictionary,path: String) -> bool:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=f["state"]
	var stamp: String=f["stamp"]
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	var first: String=C.ROWS[0][0]
	var second: String=C.ROWS[1][0]
	if not SAVE.valid_state(s,c["skills"]): return false
	var result: Dictionary=COMMANDS.apply(c,s,{"kind":"quest","quest":first,"step":0,"minutes":30,"effort":3,"finish":true},stamp,unix)
	if not result.get("ok") or result["reward"]["xp"]!=90: return false
	var finished: Dictionary=result["state"]
	if not SAVE.same_json(s["veiledArchiveV1"],finished["veiledArchiveV1"]): return false
	if SAVE.prepare("va9-fixture","r1",s,finished,c["skills"]).is_empty(): return false
	var tampered: Dictionary=finished.duplicate(true)
	tampered["veiledArchiveV1"]["position"]=0
	if not SAVE.prepare("va9-fixture","r1",s,tampered,c["skills"]).is_empty(): return false
	if COMMANDS.apply(c,finished,{"kind":"quest","quest":first,"step":0,"minutes":30,"effort":3,"finish":true},stamp,unix).get("ok"): return false
	var discovery: Dictionary=COMMANDS.apply(c,finished,{"kind":"discover","quest":second},stamp,unix)
	if not discovery.get("ok"): return false
	var partial: Dictionary=COMMANDS.apply(c,discovery["state"],{"kind":"quest","quest":second,"step":0,"minutes":10,"effort":3,"finish":false},stamp,unix)
	if not partial.get("ok") or partial["reward"]["xp"]!=0: return false
	if not SAVE.same_json(s["veiledArchiveV1"],partial["state"]["veiledArchiveV1"]): return false
	f["native"]=partial["state"]
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null: return false
	file.store_string(SAVE.browser_json(f))
	file.close()
	return true

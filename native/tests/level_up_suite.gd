extends SceneTree
# Independent LV regressions; no world assets, network, account or audio hardware.
func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	var c: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not c is Dictionary:
		push_error("LV suite catalogue missing")
		quit(1)
		return
	var results: Array[String]=[
		preload("res://tests/level_up_cases.gd").run(c),
		preload("res://tests/level_up_fx_cases.gd").run(),
		preload("res://tests/level_up_notification_cases.gd").run(),
		preload("res://tests/level_up_audio_cases.gd").run(),
		preload("res://tests/level_up_profile_cases.gd").run(c)]
	for result in results:
		if not result.is_empty():
			push_error(result)
			quit(1)
			return
	print("LV_SUITE_OK: LV1–LV6")
	quit()

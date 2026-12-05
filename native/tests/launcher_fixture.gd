extends SceneTree
# Offline launcher and release metadata fixture.
const RELEASE=preload("res://release_info.gd")
const TITLE=preload("res://title_music.gd")
func _initialize() -> void:
	call_deferred("_test")
func _require(ok: bool,reason: String) -> bool:
	if not ok:
		push_error("N7 launcher: "+reason)
		quit(1)
	return ok
func _test() -> void:
	var sha: String="0123456789abcdef0123456789abcdef01234567"
	var good: Dictionary={"head_branch":"native-godot","status":"completed","conclusion":"success","head_sha":sha,"id":123}
	var bad: Dictionary=good.duplicate()
	bad["conclusion"]="failure"
	var wrong: Dictionary=good.duplicate()
	wrong["head_branch"]="main"
	var unsafe: Dictionary=good.duplicate()
	unsafe["head_sha"]="../../invalid"
	var options: Array=RELEASE.candidates({"workflow_runs":[bad,wrong,unsafe,good]})
	if not _require(options.size()==1 and options[0]["id"]==123 and RELEASE.valid_sha(sha),"release run filtering"): return
	if not _require(RELEASE.available({"artifacts":[{"name":RELEASE.ARTIFACT,"expired":false,"id":9}]}) and not RELEASE.available({"artifacts":[{"name":RELEASE.ARTIFACT,"expired":true,"id":9}]}) and RELEASE.positive_id(1.5)==0,"artifact filtering"): return
	if not _require(RELEASE.status({"source":sha,"run_id":123},options[0])=="This source revision is already validated." and RELEASE.run_url(123).ends_with("/actions/runs/123"),"version status"): return
	var launcher: Control=preload("res://main.tscn").instantiate()
	root.add_child(launcher)
	if not _require(launcher.theme==preload("res://interface_style.gd").THEME and launcher.get_theme_default_font()==preload("res://interface_style.gd").BODY,"I5 launcher theme missing"): return
	if not _require(launcher.get("preview_only") and launcher.get("token")=="" and launcher.get("journal_button").disabled and not launcher.get("terrain_button").disabled and not launcher.get("loading_panel").visible,"offline startup state"): return
	if not _require(not launcher.get("cloud_play").button_pressed and launcher.get("cloud_play").disabled,"Offline launcher enabled production writes"): return
	if not _require(launcher.get("password").editable and launcher.get("password").focus_mode==Control.FOCUS_ALL,"Password field not editable or focusable"): return
	var title: AudioStreamPlayer=launcher.get("title_music")
	if not _require(is_instance_valid(title) and title.get("on_title") and not title.playing and ResourceLoader.exists(TITLE.TRACK),"title score resource or fixture isolation"): return
	if not _require(is_equal_approx(TITLE.title_gain(0.8,0.45),0.27) and TITLE.title_gain(0.0,1.0)==0.0 and TITLE.title_gain(1.0,0.0)==0.0,"title score gain"): return
	title.call("set_enabled",false)
	if not _require(not title.get("enabled") and not title.playing,"title mute"): return
	title.call("set_enabled",true)
	launcher.call("_open_practice")
	if not _require(launcher.get("launch_busy") and launcher.get("loading_panel").visible and launcher.get("practice_button").disabled,"loading stage missing"): return
	if not _require(title.get("on_title"),"title must remain active during loading"): return
	launcher.call("_open_world")
	for i in range(10): await process_frame
	var worlds: Array=[]
	for child in launcher.get_children():
		if child is Node3D: worlds.append(child)
	if not _require(worlds.size()==1 and worlds[0].get("practice_mode") and not launcher.visible and not launcher.get("launch_busy"),"duplicate launch or practice isolation"): return
	if not _require(not title.get("on_title") and not title.playing,"title music leaked into world"): return
	if not _require(not worlds[0].get("soundscape").get("initial_music_held"),"world score not released"): return
	# Exercise AE2 through the launcher and real, isolated practice map.
	var sector_error:=preload("res://tests/ae_sector_cases.gd").check_world(worlds[0].get("source_map"))
	if not _require(sector_error.is_empty(),sector_error): return
	# AE7: actual landscape entry/exit in offline practice only. Direct
	# fixture placement avoids replaying the long crossing in this test.
	var landscape: Node3D=worlds[0]
	var source: Node3D=landscape.get("source_map")
	var buildings: RefCounted=source.get("annex_buildings")
	if not _require(buildings!=null and buildings.get("ready"),"AE7 plan unavailable"): return
	var building: Dictionary=buildings.get("records").get("ae7:scholars_rise_01",{})
	if not _require(not building.is_empty(),"AE7 missing collegium"): return
	var point: Vector2=building.entry
	source.call("stream_at",point,true)
	for chunk in buildings.call("chunk_records"):
		if chunk.id==building.id: source.call("_load_chunk",chunk)
	var pose: Dictionary=source.get("infrastructure").call("layer_pose","annex",point)
	if not _require(not pose.is_empty(),"AE7 approach pose"): return
	landscape.set("ae4_layer","annex")
	landscape.set("ae4_armed",true)
	landscape.get("player").position=pose.position
	var entry: Dictionary=landscape.call("_ae7_nearest")
	if not _require(not entry.is_empty(),"AE7 actual entrance unavailable"): return
	landscape.call("_enter_interior",entry)
	if not _require(is_instance_valid(landscape.get("room")) and landscape.get("room").get_meta("ae7_furnished",false) and not source.get("outdoor_active"),"AE7 actual entry failed"): return
	await process_frame
	landscape.call("_leave_interior")
	if not _require(not is_instance_valid(landscape.get("room")) and landscape.get("ae4_layer")=="annex" and source.get("outdoor_active") and landscape.get("player").position.distance_to(pose.position)<0.02,"AE7 actual exit failed"): return
	# Complete original interiors: actual landscape entry, both stair actions,
	# and exact safe exterior return pose for each source building.
	var complete: RefCounted=buildings.get("complete")
	if not _require(complete.get("ready"),"CB3 exterior unavailable"): return
	for site in complete.get("records").values():
		var arrival: Vector2=site.approach_entry
		source.call("stream_at",arrival,true)
		for chunk in buildings.call("chunk_records"):
			if chunk.id==site.room: source.call("_load_chunk",chunk)
		var outside: Dictionary=source.get("infrastructure").call("layer_pose","annex",arrival)
		if not _require(not outside.is_empty(),"CB3 entrance pose"): return
		landscape.get("player").position=outside.position
		var authored: Dictionary=landscape.call("_ae7_nearest")
		if not _require(authored.get("room",{}).get("id")==site.room,"CB3 entrance binding"): return
		landscape.call("_enter_interior",authored)
		var indoor: Node3D=landscape.get("room")
		if not _require(is_instance_valid(indoor) and indoor.get_meta("cb3_original_room",false) and not source.get("outdoor_active"),"CB3 actual entry"): return
		await process_frame
		var detail: RefCounted=indoor.get("complete_room")
		for floor in range(2):
			var g: Dictionary=detail.get("grids")[floor]
			var q: Vector2=g.stair-detail.get("source_center")
			var world_q: Vector3=indoor.to_global(Vector3(q.x,0,q.y))
			world_q.y=float(indoor.call("floor_height",Vector2(world_q.x,world_q.z)))
			landscape.get("player").position=world_q
			if not _require(landscape.call("_complete_stair_action") and int(indoor.get("floor_index"))==1-floor,"CB3 stair action"): return
		landscape.call("_leave_interior")
		if not _require(not is_instance_valid(landscape.get("room")) and landscape.get("ae4_layer")=="annex" and source.get("outdoor_active") and landscape.get("player").position.distance_to(outside.position)<0.02,"CB3 return pose"): return
		await process_frame
	worlds[0].queue_free()
	await process_frame
	await process_frame
	if not _require(launcher.visible and launcher.get("launcher_shell").visible and not launcher.get("loading_panel").visible and not launcher.get("practice_button").disabled,"return to launcher"): return
	if not _require(title.get("on_title") and not title.playing,"title state not restored after leaving world"): return
	launcher.queue_free()
	await process_frame
	print("N7_LAUNCHER_OK: release filtering, offline startup, loading, duplicate guard, return")
	quit(0)

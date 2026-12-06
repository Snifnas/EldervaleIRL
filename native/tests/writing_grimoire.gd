extends SceneTree
# WR5 — synthetic content only; no cloud requests.
const STORE=preload("res://writing_grimoire_store.gd")
const BOOK=preload("res://writing_grimoire.gd")
const ART=preload("res://writing_grimoire_art.gd")

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> bool:
	if not value:
		push_error("WR5 fixture: "+message)
		quit(1)
	return value

func _run() -> void:
	if not _check(STORE.key_for("The Hundred-Word Tale")=="the-hundred-word-tale","legacy slug"): return
	if not _check(STORE.key_for("The Moon’s Missing Face")==STORE.key_for("The Moon's Missing Face"),"canonical alias"): return
	if not _check(STORE.key_for("../not-a-quest").is_empty(),"unknown path rejected"): return
	if not _check(STORE.word_count("Uma história\ncom três palavras")==5,"Unicode and whitespace count"): return
	if not _check(STORE.word_count(" \n\t")==0,"empty words"): return
	if not _check(STORE.valid_body("á".repeat(32768)) and not STORE.valid_body("á".repeat(32769)),"UTF-8 byte limit"): return
	if not _check(STORE.utc_date("2028-02-29","09:00")=="2028-02-29T09:00:00Z" and STORE.utc_date("2027-02-29","09:00").is_empty() and STORE.utc_date("2028-02-29","25:00").is_empty(),"UTC date validation"): return
	var plan: Dictionary={"w":10.0,"d":10.0,"blocks":[],"spots":[],"doors":[],"spawn":{"x":0.0,"z":4.0}}
	var site: Dictionary=ART.placement(plan)
	if not _check(not site.is_empty(),"clear desk placement"): return
	var desk: Node3D=ART.build(site)
	root.add_child(desk)
	if not _check(desk.name=="WritersGrimoireDesk" and desk.get_child_count()>8 and not desk.is_processing(),"static desk art"): return
	var p: Vector2=site["position"]
	var size: Vector2=site["size"]
	plan["blocks"].append({"x":p.x,"z":p.y,"w":size.x,"d":size.y})
	var next: Dictionary=ART.placement(plan)
	if not _check(next.is_empty() or next["position"]!=p,"reserved footprint not reused"): return
	desk.queue_free()
	var panel: Control=BOOK.new()
	root.add_child(panel)
	var empty: Array[String]=[]
	panel.call("configure",Callable(),"",empty,"",false)
	if not _check(not panel.get("page").editable and panel.get("save_button").disabled,"guest cannot edit"): return
	panel.call("request_close")
	await process_frame
	print("WR5_GRIMOIRE_OK")
	quit()

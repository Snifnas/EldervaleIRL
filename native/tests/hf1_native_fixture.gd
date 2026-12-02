extends SceneTree
const N=preload("res://source_nature.gd")
const GROUND=preload("res://ground_art.gd")
const REG=preload("res://region_environment.gd")
const CASES=preload("res://tests/hf1_completion_cases.gd")
class Fixture extends Node3D:
	var nature: Node3D
	var ground_art: RefCounted
	var regional_environment: Node3D

func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var fixture:=Fixture.new()
	root.add_child(fixture)
	fixture.nature=N.new()
	fixture.add_child(fixture.nature)
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	if not data is Dictionary or not data.has("natureCells"):
		push_error("HF1 actual exported world metadata missing")
		quit(1)
		return
	fixture.nature.call("open",data["natureCells"])
	fixture.nature.set("managed_streaming",true)
	fixture.ground_art=GROUND.new()
	fixture.regional_environment=REG.new()
	fixture.add_child(fixture.regional_environment)
	fixture.regional_environment.set("profiles",REG.read_profiles())
	fixture.regional_environment.set("managed_streaming",true)
	var failure: String=CASES.run(fixture)
	if not failure.is_empty():
		push_error(failure)
		quit(1)
		return
	fixture.free()
	print("HF1_FIXTURE_OK")
	quit(0)

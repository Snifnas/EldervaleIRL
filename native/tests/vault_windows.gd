extends SceneTree
func _initialize() -> void:
	var vault=load("res://session_vault.gd")
	if not vault.supported():
		print("Windows DPAPI unavailable; test requires Windows")
		quit(1)
		return
	var sample: String="fixture-token-not-a-real-credential"
	vault.erase()
	var saved: bool = vault.save_token(sample)
	var restored: String = vault.load_token()
	print("DPAPI fixture saved: ",saved,", encrypted bytes: ",FileAccess.get_file_as_string(vault.PATH).length() if vault.exists() else 0,", restored length: ",restored.length())
	if not saved or restored!=sample:
		push_error("DPAPI roundtrip failed")
		vault.erase()
		quit(1)
		return
	var encrypted: String=FileAccess.get_file_as_string(vault.PATH)
	vault.erase()
	if encrypted.contains(sample) or vault.exists():
		push_error("Credential storage or erase failed")
		quit(1)
		return
	print("Windows DPAPI roundtrip passed")
	var draft_failure: String = preload("res://tests/draft_journal_cases.gd").run()
	if not draft_failure.is_empty():
		push_error("Encrypted draft journal: " + draft_failure)
		quit(1)
		return
	print("Windows encrypted draft roundtrip, tampering and account isolation passed")
	quit(0)

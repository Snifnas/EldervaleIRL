extends RefCounted
const JOURNAL = preload("res://draft_journal.gd")
const CONTRACT = preload("res://save_contract.gd")
static func run() -> String:
	# Random fixture location: never touch a player's actual pending journal.
	var path: String = "user://draft-fixture-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
	var journal = JOURNAL.new(path)
	var draft: Dictionary = {"format": 1, "owner": "fixture-owner-not-real", "id": "0123456789abcdef0123456789abcdef", "state": {"private": "fixture-secret-α", "large": "abc".repeat(180000)}, "previous": {"large": "def".repeat(180000)}}
	if journal.load_for("fixture-owner-not-real").get("status") != "absent" or not journal.save(draft):
		return "encrypted draft could not be saved"
	var failure: String = ""
	var raw: String = FileAccess.get_file_as_string(path)
	var restored: Dictionary = JOURNAL.new(path).load_for(draft["owner"])
	if raw.contains("fixture-secret") or raw.contains(draft["owner"]) or raw.contains("abcdef0123456789"):
		failure = "plaintext leaked into envelope"
	elif restored.get("status") != "ready":
		failure = "encrypted journal read failed: " + str(restored.get("status")) + " / " + str(restored.get("reason", "unknown"))
	elif not CONTRACT.same_json(restored.get("draft"), draft):
		failure = "decrypted draft changed JSON values"
	elif journal.save(draft) or journal.load_for("another-owner").get("status") != "owner_mismatch" or journal.clear("another-owner", draft["id"]) or journal.clear(draft["owner"], "wrong-id"):
		failure = "pending command overwrite or wrong-owner access"
	else:
		var changed: Dictionary = JSON.parse_string(raw)
		var tag: PackedByteArray = Marshalls.base64_to_raw(changed["mac"])
		tag[0] = tag[0] ^ 1
		changed["mac"] = Marshalls.raw_to_base64(tag)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			failure = "tamper fixture could not open file"
		else:
			f.store_string(JSON.stringify(changed))
			f.close()
			if journal.load_for(draft["owner"]).get("status") != "invalid":
				failure = "tampered draft accepted"
			var restore_file := FileAccess.open(path, FileAccess.WRITE)
			if restore_file == null:
				failure = "tamper fixture could not restore file"
			else:
				restore_file.store_string(raw)
				restore_file.close()
				if not journal.clear(draft["owner"], draft["id"]) or journal.load_for(draft["owner"]).get("status") != "absent":
					failure = "confirmed journal clear failed"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return failure

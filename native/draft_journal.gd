extends RefCounted
# Windows-only encrypted immutable single-command journal. No production writer
# calls it yet. The envelope contains no plaintext owner, state, or credential.
# DPAPI protects a random 64-byte key; encrypt-then-MAC protects large drafts.
const VAULT = preload("res://session_vault.gd")
const CONTRACT = preload("res://save_contract.gd")
const DEFAULT_PATH = "user://pending-command.dpapi.json"
const MAX_PLAIN = 1200000
const MAX_ENVELOPE = 1700000
var _path: String

func _init(path: String = DEFAULT_PATH) -> void:
	_path = path

func _lock() -> bool:
	return DirAccess.make_dir_absolute(ProjectSettings.globalize_path(_path + ".lock")) == OK

func _unlock() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path + ".lock"))

func _mac(key: PackedByteArray, iv: PackedByteArray, cipher: PackedByteArray) -> PackedByteArray:
	var data: PackedByteArray = "eldervale-command-v1".to_utf8_buffer()
	data.append_array(iv)
	data.append_array(cipher)
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key, data)

func save(draft: Dictionary) -> bool:
	if not VAULT.supported() or not CONTRACT.valid_json(draft) or not draft.get("owner") is String or str(draft["owner"]).is_empty() or not draft.get("id") is String or str(draft["id"]).length() != 32 or not _lock():
		return false
	var result: bool = _save_locked(draft)
	_unlock()
	return result

func _save_locked(draft: Dictionary) -> bool:
	if FileAccess.file_exists(_path):
		return false
	var plain: PackedByteArray = JSON.stringify(draft, "", true, true).to_utf8_buffer()
	if plain.is_empty() or plain.size() > MAX_PLAIN:
		return false
	var crypto := Crypto.new()
	var keys: PackedByteArray = crypto.generate_random_bytes(64)
	var iv: PackedByteArray = crypto.generate_random_bytes(16)
	if keys.size() != 64 or iv.size() != 16:
		return false
	var wrapped: String = VAULT._transform(Marshalls.raw_to_base64(keys), true)
	if wrapped.is_empty():
		return false
	var pad: int = 16 - plain.size() % 16
	for i in range(pad):
		plain.append(pad)
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_ENCRYPT, keys.slice(0, 32), iv) != OK:
		return false
	var cipher: PackedByteArray = aes.update(plain)
	aes.finish()
	if cipher.size() != plain.size():
		return false
	var tag: PackedByteArray = _mac(keys.slice(32, 64), iv, cipher)
	if tag.size() != 32:
		return false
	var envelope: String = JSON.stringify({"format": 1, "key": wrapped, "iv": Marshalls.raw_to_base64(iv), "cipher": Marshalls.raw_to_base64(cipher), "mac": Marshalls.raw_to_base64(tag)})
	if envelope.length() > MAX_ENVELOPE:
		return false
	var temporary: String = _path + "." + crypto.generate_random_bytes(8).hex_encode() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(envelope)
	file.flush()
	var written: bool = file.get_error() == OK
	file.close()
	var result: bool = written and DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(_path)) == OK
	if not result:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return result

func load_for(owner: String) -> Dictionary:
	if not FileAccess.file_exists(_path):
		return {"status": "locked" if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(_path + ".lock")) else "absent"}
	if not VAULT.supported() or owner.is_empty():
		return {"status": "invalid", "reason": "platform_or_owner"}
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null or file.get_length() > MAX_ENVELOPE:
		return {"status": "invalid", "reason": "envelope_size"}
	var envelope: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not envelope is Dictionary or envelope.get("format") != 1:
		return {"status": "invalid", "reason": "envelope_format"}
	for field in ["key", "iv", "cipher", "mac"]:
		if not envelope.get(field) is String:
			return {"status": "invalid", "reason": "envelope_fields"}
	var unwrapped: String = VAULT._transform(envelope["key"], false)
	var keys: PackedByteArray = Marshalls.base64_to_raw(unwrapped)
	var iv: PackedByteArray = Marshalls.base64_to_raw(envelope["iv"])
	var cipher: PackedByteArray = Marshalls.base64_to_raw(envelope["cipher"])
	var tag: PackedByteArray = Marshalls.base64_to_raw(envelope["mac"])
	if keys.size() != 64 or iv.size() != 16 or tag.size() != 32 or cipher.is_empty() or cipher.size() % 16 != 0 or cipher.size() > MAX_PLAIN + 16:
		return {"status": "invalid", "reason": "key_or_cipher_size"}
	if not Crypto.new().constant_time_compare(tag, _mac(keys.slice(32, 64), iv, cipher)):
		return {"status": "invalid", "reason": "authentication_tag"}
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, keys.slice(0, 32), iv) != OK:
		return {"status": "invalid", "reason": "cipher_init"}
	var plain: PackedByteArray = aes.update(cipher)
	aes.finish()
	if plain.is_empty():
		return {"status": "invalid", "reason": "cipher_output"}
	var pad: int = plain[plain.size() - 1]
	if pad < 1 or pad > 16 or pad > plain.size():
		return {"status": "invalid", "reason": "padding_length"}
	for i in range(plain.size() - pad, plain.size()):
		if plain[i] != pad:
			return {"status": "invalid", "reason": "padding_content"}
	var draft: Variant = JSON.parse_string(plain.slice(0, plain.size() - pad).get_string_from_utf8())
	if not draft is Dictionary or not CONTRACT.valid_json(draft) or not draft.get("owner") is String or not draft.get("id") is String or str(draft["id"]).length() != 32:
		return {"status": "invalid", "reason": "draft_format"}
	if draft["owner"] != owner:
		return {"status": "owner_mismatch"}
	return {"status": "ready", "draft": draft}

# Never remove another account's draft or one with a different command ID.
func clear(owner: String, id: String) -> bool:
	if not _lock():
		return false
	var result: Dictionary = load_for(owner)
	var removed: bool = result.get("status") == "ready" and result["draft"]["id"] == id and DirAccess.remove_absolute(ProjectSettings.globalize_path(_path)) == OK
	_unlock()
	return removed

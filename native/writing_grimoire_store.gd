extends Node
# WR1 — bounded, account_owner-bound transport; no service credentials, logs or progression writes.
const MAX_TEXT: int = 65536
const MAX_PDF: int = 10485760
const TABLE: String = "/rest/v1/writing_grimoire"
const TITLES: Array[String] = [
	"The Hundred-Word Tale",
	"The Unreliable Narrator",
	"A Story Worth Keeping",
	"The Play That Ate Its Author",
	"The Unsent Letter",
	"Return to Sender",
	"The Address That Vanished",
	"Mail for the Future",
	"The Guestbook of Ordinary Days",
	"The Clockwork Diorama",
	"The Invisible City",
	"A Puzzle for the Ages",
	"The Scrolls of Tomorrow",
	"The Alderwick Dossier",
	"The Trial of the Missing Ring",
	"The Festival of False Endings",
	"The Locked Room Without a Lock",
	"A Message Across the Void",
	"The Museum of Failed Inventions",
	"The Letter to a Fictional Stranger",
	"The Great Migration",
	"The Pocket Field Guide",
	"The Moon’s Missing Face",
	"The Moon's Missing Face",
	"The Shield of Common Sense",
	"The Restless Ghost",
	"Language of Symptoms",
	"Art of Listening",
	"Unshaken Belief",
	"Tangled Thread",
	"Weight of Pain",
	"Tempest Within",
	"Aesthetic Cipher",
	"Grand Formulation",
	"Verdant Sentinel",
	"Living Chronicle",
	"The Hidden Clearing",
	"Campfire Without Fire",
	"The Astrologer's Error",
	"The Captain's Chart",
	"Margins of the Unwritten",
	"The Quiet Hour",
	"The Witness Who Lied",
	"The Merchant of Small Fortunes",
	"The Last Supper of the Fridge",
	"The Unburied Task",
	"The Spell of Forgetting",
	"The Compass of Borrowed Streets",
	"The Benchwright's Verdict",
	"The Orchard of Names",
	"The Cloudsmith's Register",
	"The Garden of Unwritten Hours",
	"The Memorial Without a Name",
	"A Letter from the Landscape",
	"The Ritual of the Passing Season",
	"The Journey of a Street Sign",
	"The Civic Courtesy Survey",
	"The Case of the Misleading Plaque",
	"The Blank Seventh Line",
	"The Petition Underwater",
	"The Last Good Day",
	"The Stormglass Log",
	"A Letter Outside Time",
	"The Last Unwritten Page",
	"Two Signatures",
	"A Signature in Pencil",
	"Beyond the Words I: The Guarded Patient",
	"Beyond the Words II: The Concealed Manic Episode",
	"Beyond the Words III: The Reluctant Patient",
	"Beyond the Words IV: The Ambiguous Voice",
	"Beyond the Words V: The Incomplete Risk Assessment",
	"Beyond the Words VI: The Ruptured Alliance",
	"The Unwritten",
	"Against the Author"
]
var api: String = ""
var public_key: String = ""
var account_owner: String = ""
var context: Callable
var busy: bool = false
static var _word_regex: RegEx
static var _slug_regex: RegEx

static func key_for(title: String) -> String:
	if title not in TITLES: return ""
	if _slug_regex == null:
		_slug_regex = RegEx.new()
		_slug_regex.compile("[^a-z0-9]+")
	return _slug_regex.sub(title.to_lower(), "-", true)

static func word_count(body: String) -> int:
	if _word_regex == null:
		_word_regex = RegEx.new()
		_word_regex.compile("\\S+")
	return _word_regex.search_all(body).size()

static func valid_body(body: String) -> bool:
	var bytes: PackedByteArray = body.to_utf8_buffer()
	return bytes.size() <= MAX_TEXT and not bytes.has(0)

func configure(base: String, key: String, expected_owner: String, provider: Callable) -> void:
	api = base.trim_suffix("/")
	public_key = key
	account_owner = expected_owner
	context = provider

func _session() -> Dictionary:
	if not context.is_valid() or account_owner.is_empty(): return {}
	var value: Variant = context.call()
	if not value is Dictionary or str(value.get("owner", "")) != account_owner: return {}
	if float(value.get("expires_at", 0)) <= Time.get_unix_time_from_system(): return {}
	if str(value.get("token", "")).is_empty(): return {}
	return value

func _request(path: String, method: HTTPClient.Method, payload: String = "", limit: int = 131072, preference: String = "") -> Dictionary:
	if busy or not api.begins_with("https://") or public_key.is_empty(): return {"ok": false, "code": 0}
	var session: Dictionary = _session()
	if session.is_empty(): return {"ok": false, "code": 401}
	busy = true
	var request := HTTPRequest.new()
	request.timeout = 20.0
	request.body_size_limit = limit
	request.max_redirects = 0
	add_child(request)
	var headers := PackedStringArray(["apikey: " + public_key, "Authorization: Bearer " + str(session["token"]), "Content-Type: application/json"])
	if not preference.is_empty(): headers.append("Prefer: " + preference)
	var start: Error = request.request(api + path, headers, method, payload)
	if start != OK:
		request.queue_free()
		busy = false
		return {"ok": false, "code": 0}
	var reply: Array = await request.request_completed
	request.queue_free()
	busy = false
	if _session().is_empty(): return {"ok": false, "code": 401}
	var code: int = int(reply[1])
	return {"ok": int(reply[0]) == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300, "code": code, "bytes": reply[3]}

func _row(reply: Dictionary, key: String) -> Dictionary:
	if not reply.get("ok", false): return {"ok": false, "code": reply.get("code", 0)}
	var rows: Variant = JSON.parse_string(reply["bytes"].get_string_from_utf8())
	if not rows is Array or rows.size() > 1: return {"ok": false, "code": 0}
	if rows.is_empty(): return {"ok": true, "exists": false}
	var row: Variant = rows[0]
	if not row is Dictionary or row.get("owner_id") != account_owner or row.get("quest_key") != key: return {"ok": false, "code": 0}
	if not row.get("body") is String or not valid_body(row["body"]) or int(row.get("revision", 0)) < 1: return {"ok": false, "code": 0}
	return {"ok": true, "exists": true, "row": row}

func load_entry(title: String) -> Dictionary:
	var key: String = key_for(title)
	if key.is_empty(): return {"ok": false, "code": 0}
	var reply: Dictionary = await _request(TABLE + "?owner_id=eq." + account_owner.uri_encode() + "&quest_key=eq." + key.uri_encode() + "&select=owner_id,quest_key,body,revision,updated_at,revisit_at,opened_at,notify_on_revisit", HTTPClient.METHOD_GET, "", 524288)
	return _row(reply, key)

func save_entry(title: String, body: String, revision: int) -> Dictionary:
	var key: String = key_for(title)
	if key.is_empty() or not valid_body(body) or revision < 0: return {"ok": false, "code": 0}
	var path: String = TABLE
	var method: HTTPClient.Method = HTTPClient.METHOD_POST
	var payload: Dictionary = {"owner_id": account_owner, "quest_key": key, "body": body}
	if revision > 0:
		method = HTTPClient.METHOD_PATCH
		path += "?owner_id=eq." + account_owner.uri_encode() + "&quest_key=eq." + key.uri_encode() + "&revision=eq." + str(revision)
		payload = {"body": body, "revision": revision + 1}
	var reply: Dictionary = await _request(path, method, JSON.stringify(payload), 524288, "return=representation")
	var result: Dictionary = _row(reply, key)
	if result.get("exists", false):
		var row: Dictionary = result["row"]
		if row["body"] == body and int(row["revision"]) == revision + 1: return result
	return {"ok": false, "code": 409 if result.get("ok", false) else result.get("code", 0)}

func legacy_info(title: String) -> Dictionary:
	var key: String = key_for(title)
	if key.is_empty(): return {"ok": false, "code": 0}
	var payload: Dictionary = {"prefix": account_owner + "/" + key, "limit": 10, "search": "manuscript.pdf"}
	var reply: Dictionary = await _request("/storage/v1/object/list/quest-manuscripts", HTTPClient.METHOD_POST, JSON.stringify(payload))
	if not reply.get("ok", false): return {"ok": false, "code": reply.get("code", 0)}
	var rows: Variant = JSON.parse_string(reply["bytes"].get_string_from_utf8())
	if not rows is Array: return {"ok": false, "code": 0}
	for row in rows:
		if row is Dictionary and row.get("name") == "manuscript.pdf":
			return {"ok": true, "exists": true, "uploaded_at": str(row.get("created_at", ""))}
	return {"ok": true, "exists": false}

func original_pdf(title: String) -> Dictionary:
	var key: String = key_for(title)
	if key.is_empty(): return {"ok": false, "code": 0}
	var reply: Dictionary = await _request("/storage/v1/object/authenticated/quest-manuscripts/" + account_owner.uri_encode() + "/" + key.uri_encode() + "/manuscript.pdf", HTTPClient.METHOD_GET, "", MAX_PDF)
	if not reply.get("ok", false): return {"ok": false, "code": reply.get("code", 0)}
	var bytes: PackedByteArray = reply["bytes"]
	if bytes.size() < 5 or bytes.slice(0, 5).get_string_from_utf8() != "%PDF-": return {"ok": false, "code": 0}
	return {"ok": true, "bytes": bytes}

func recover_original_text(title: String) -> Dictionary:
	var key: String = key_for(title)
	if key.is_empty(): return {"ok": false, "code": 0}
	var reply: Dictionary = await _request("/functions/v1/grimoire-recover", HTTPClient.METHOD_POST, JSON.stringify({"quest_key":key}), 524288)
	if not reply.get("ok", false): return {"ok": false, "code":reply.get("code",0)}
	var row: Variant = JSON.parse_string(reply["bytes"].get_string_from_utf8())
	if not row is Dictionary or row.get("quest_key") != key or not row.get("text") is String: return {"ok": false, "code":0}
	var body: String = row["text"]
	if not valid_body(body) or body.strip_edges().is_empty(): return {"ok":false,"code":0}
	return {"ok":true,"text":body}

# WR4: the native date picker is deliberately UTC, not the current local DST offset.
static func utc_date(day: String, clock: String) -> String:
	if day.length() != 10 or clock.length() != 5: return ""
	var raw: String = day + "T" + clock + ":00"
	var seconds: int = Time.get_unix_time_from_datetime_string(raw)
	if seconds <= 0 or Time.get_datetime_string_from_unix_time(seconds) != raw: return ""
	return raw + "Z"

func letter_metadata(title: String, revision: int, changes: Dictionary) -> Dictionary:
	var key: String = key_for(title)
	if key != "the-unsent-letter" or revision < 1: return {"ok": false}
	var payload: Dictionary = changes.duplicate()
	payload["revision"] = revision + 1
	var path: String = TABLE + "?owner_id=eq." + account_owner.uri_encode() + "&quest_key=eq." + key + "&revision=eq." + str(revision)
	var reply: Dictionary = await _request(path, HTTPClient.METHOD_PATCH, JSON.stringify(payload), 524288, "return=representation")
	return _row(reply, key)

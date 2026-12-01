extends Node
# Owner-bound REST adapter. Production writes require an explicitly selected cloud-play session.
var _endpoint: String
var _key: String
var _session: Callable
var _owner: String
var _production_enabled: bool=false
const LOCAL_FIXTURE_ENDPOINT = "http://127.0.0.1:3000"
const PRODUCTION_ENDPOINT = "https://tdnyfdtmmlrcbdtbtcez.supabase.co"
const ROW_FIELDS = "user_id,username,season,state,updated_at"
const CONTRACT = preload("res://save_contract.gd")

func configure(endpoint: String, key: String, owner: String, session: Callable) -> bool:
	if not _owner.is_empty() or endpoint not in [LOCAL_FIXTURE_ENDPOINT, PRODUCTION_ENDPOINT] or owner.is_empty() or not session.is_valid():
		return false
	_endpoint = endpoint
	_key = key
	_owner = owner
	_session = session
	return true

# This is a hard endpoint gate, not a feature flag or account preference.
func fixture_bound(owner: String) -> bool:
	return _endpoint==LOCAL_FIXTURE_ENDPOINT and _owner==owner and not owner.is_empty()

func _authorized() -> Dictionary:
	if not _session.is_valid():
		return {}
	var session: Variant = _session.call()
	if not session is Dictionary or session.get("owner") != _owner or not session.get("token") is String or str(session["token"]).is_empty():
		return {}
	return session

# Default is read-only. Only the authenticated Windows launcher opts in.
func enable_cloud_play(owner: String) -> bool:
	if _endpoint!=PRODUCTION_ENDPOINT or owner!=_owner or owner.is_empty() or _authorized().is_empty(): return false
	if not preload("res://session_vault.gd").supported(): return false
	_production_enabled=true
	return true

func disable_cloud_play() -> void:
	_production_enabled=false

func _write_allowed() -> bool:
	return _endpoint==LOCAL_FIXTURE_ENDPOINT or (_endpoint==PRODUCTION_ENDPOINT and _production_enabled)

func read_row() -> Dictionary:
	if _owner.is_empty():
		return {"ok": false, "code": 0}
	return await _send(HTTPClient.METHOD_GET, "/rest/v1/adventurers?select=" + ROW_FIELDS + "&user_id=eq." + _owner.uri_encode() + "&limit=2", "", false)

func patch(command: Dictionary) -> Dictionary:
	if not _write_allowed() or command.get("owner") != _owner or not command.get("revision") is String or not command.get("body") is Dictionary:
		return {"ok": false, "code": 0, "blocked": true}
	var body: Dictionary = command["body"]
	var revision: String = command["revision"]
	var stamp: Variant = body.get("updated_at")
	if revision.is_empty() or not stamp is String or stamp.is_empty() or stamp == revision or not body.get("state") is Dictionary or body.size() != 2:
		return {"ok": false, "code": 0, "blocked": true}
	# Reconstruct filters here; never trust a caller-supplied path or headers.
	var path: String = "/rest/v1/adventurers?user_id=eq." + _owner.uri_encode() + "&updated_at=eq." + revision.uri_encode() + "&select=" + ROW_FIELDS
	var encoded: String = CONTRACT.browser_json(body)
	if encoded.is_empty():
		return {"ok": false, "code": 0, "blocked": true}
	return await _send(HTTPClient.METHOD_PATCH, path, encoded, true, revision)

func _send(method: HTTPClient.Method, path: String, body: String, represent: bool, revision: String="") -> Dictionary:
	# Defence in depth: even a future direct caller cannot bypass patch().
	if method != HTTPClient.METHOD_GET and not (method == HTTPClient.METHOD_PATCH and _write_allowed() and represent and not revision.is_empty() and path=="/rest/v1/adventurers?user_id=eq."+_owner.uri_encode()+"&updated_at=eq."+revision.uri_encode()+"&select="+ROW_FIELDS):
		return {"ok": false, "code": 0, "blocked": true}
	var session: Dictionary = _authorized()
	if session.is_empty() or not is_inside_tree():
		return {"ok": false, "code": 0}
	var request := HTTPRequest.new()
	request.timeout = 20.0
	request.max_redirects = 0
	request.body_size_limit = 2200000
	add_child(request)
	var sent_token: String=session["token"]
	var headers := PackedStringArray(["Accept: application/json", "Content-Type: application/json", "Authorization: Bearer " + sent_token])
	if not _key.is_empty():
		headers.append("apikey: " + _key)
	if represent:
		headers.append("Prefer: return=representation")
	# Fixture uses raw PostgREST, whose table route lacks Supabase's gateway prefix.
	var route: String = path.trim_prefix("/rest/v1") if _endpoint == LOCAL_FIXTURE_ENDPOINT else path
	var error: Error = request.request(_endpoint + route, headers, method, body)
	if error != OK:
		request.queue_free()
		return {"ok": false, "code": 0}
	var response: Array = await request.request_completed
	request.queue_free()
	var code: int = response[1]
	var bytes: PackedByteArray = response[3]
	# Session may have been cleared or changed while waiting; reject the response.
	var current: Dictionary=_authorized()
	if current.is_empty() or current["token"]!=sent_token:
		return {"ok": false, "code": 0}
	return {"ok": response[0] == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300, "code": code, "data": JSON.parse_string(bytes.get_string_from_utf8())}

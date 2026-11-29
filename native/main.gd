extends Control
# v0.1: Authenticated read-only client. Never writes adventurer state.
const API = "https://tdnyfdtmmlrcbdtbtcez.supabase.co"
const PUBLIC_KEY = "sb_publishable_CxfW2exErWUHkiaiVdKtvw_pAmT_xXy"
var token: String = ""
var user_id: String = ""
var email: LineEdit
var password: LineEdit
var status: Label
var sign_in: Button
var refresh: Button
var sign_out: Button
var summary: RichTextLabel
var busy: bool = false
var character_snapshot: Dictionary = {}
const JOURNAL = preload("res://journal.gd")

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#101c19")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 32)
	add_child(margins)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margins.add_child(stack)
	var heading := Label.new()
	heading.text = "ELDERVALE  /  NATIVE"
	heading.add_theme_color_override("font_color", Color("#e5c992"))
	heading.add_theme_font_size_override("font_size", 32)
	stack.add_child(heading)
	var note := Label.new()
	note.text = "v0.5  •  Cloud character preview  •  Read-only progression"
	stack.add_child(note)
	var form := HBoxContainer.new()
	stack.add_child(form)
	email = LineEdit.new()
	email.placeholder_text = "Existing account email"
	email.custom_minimum_size.x = 280
	email.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(email)
	password = LineEdit.new()
	password.secret = true
	password.placeholder_text = "Password"
	password.custom_minimum_size.x = 160
	password.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(password)
	sign_in = Button.new()
	sign_in.text = "Sign in"
	form.add_child(sign_in)
	sign_in.pressed.connect(_login)
	password.text_submitted.connect(func(_value: String): _login())
	refresh = Button.new()
	refresh.text = "Refresh character"
	form.add_child(refresh)
	refresh.pressed.connect(_refresh)
	sign_out = Button.new()
	sign_out.text = "Disconnect"
	form.add_child(sign_out)
	sign_out.pressed.connect(_disconnect)
	status = Label.new()
	status.text = "Sign in with the same email and password as the browser game."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(status)
	summary = RichTextLabel.new()
	summary.bbcode_enabled = false
	summary.selection_enabled = true
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary.add_theme_font_size_override("normal_font_size", 18)
	stack.add_child(summary)
	summary.text = "No character loaded. This build cannot create, reset or update a character."
	var journal_button := Button.new()
	journal_button.text = "Open adventurer journal"
	stack.add_child(journal_button)
	journal_button.pressed.connect(_open_journal)
	var terrain_button := Button.new()
	terrain_button.text = "Explore Alderwick — offline preview"
	stack.add_child(terrain_button)
	terrain_button.pressed.connect(_open_world)
	_controls()

func _controls() -> void:
	sign_in.disabled = busy or not token.is_empty()
	email.editable = not busy and token.is_empty()
	password.editable = email.editable
	refresh.disabled = busy or token.is_empty()
	sign_out.disabled = busy or token.is_empty()

func _request(path: String, method: HTTPClient.Method, body: String = "", authorized: bool = false) -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 20.0
	add_child(request)
	var headers := PackedStringArray(["apikey: " + PUBLIC_KEY, "Accept: application/json", "Content-Type: application/json"])
	if authorized:
		headers.append("Authorization: Bearer " + token)
	var err := request.request(API + path, headers, method, body)
	if err != OK:
		request.queue_free()
		return {"ok": false, "code": 0}
	var result: Array = await request.request_completed
	request.queue_free()
	var code: int = result[1]
	var response_body: PackedByteArray = result[3]
	var payload: Variant = JSON.parse_string(response_body.get_string_from_utf8())
	return {"ok": result[0] == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300, "code": code, "data": payload}

func _login() -> void:
	if busy or not token.is_empty():
		return
	if email.text.strip_edges().is_empty() or password.text.is_empty():
		status.text = "Enter your existing cloud email and password."
		return
	busy = true
	_controls()
	status.text = "Signing in securely..."
	var body := JSON.stringify({"email": email.text.strip_edges(), "password": password.text})
	password.clear()
	var response: Dictionary = await _request("/auth/v1/token?grant_type=password", HTTPClient.METHOD_POST, body)
	body = ""
	if not response.get("ok", false):
		status.text = "Sign-in failed (HTTP %s). Check credentials and connection." % response.get("code", 0)
		busy = false
		_controls()
		return
	var data: Variant = response.get("data")
	if not data is Dictionary or not data.get("user") is Dictionary:
		status.text = "Unexpected authentication response."
		busy = false
		_controls()
		return
	token = str(data.get("access_token", ""))
	user_id = str(data["user"].get("id", ""))
	if token.is_empty() or user_id.is_empty():
		token = ""
		user_id = ""
		status.text = "No valid session returned."
		busy = false
		_controls()
		return
	await _load_character()
	busy = false
	_controls()

func _refresh() -> void:
	if busy or token.is_empty():
		return
	busy = true
	_controls()
	await _load_character()
	busy = false
	_controls()

func _load_character() -> void:
	character_snapshot.clear()
	status.text = "Fetching existing character..."
	var path := "/rest/v1/adventurers?select=username,season,state,updated_at&user_id=eq." + user_id.uri_encode() + "&limit=1"
	var result: Dictionary = await _request(path, HTTPClient.METHOD_GET, "", true)
	if not result.get("ok", false):
		var code: int = result.get("code", 0)
		if code == 401:
			_disconnect()
			status.text = "Session expired. Sign in again."
		else:
			status.text = "Could not read character (HTTP %s). Existing save not modified." % code
		return
	var rows: Variant = result.get("data")
	if not rows is Array or rows.size() != 1 or not rows[0] is Dictionary:
		status.text = "No existing character found. No new character was created."
		summary.text = "Check that you used the correct browser account."
		return
	var row: Dictionary = rows[0]
	var state: Variant = row.get("state")
	if not state is Dictionary or not state.get("xp") is Dictionary or state.get("season") != 15 or state.get("version") != 1:
		status.text = "Unsupported save format. No data changed."
		summary.text = ""
		return
	character_snapshot = {"username": str(row.get("username", "")), "equipment": state.get("equip", {}).duplicate(true) if state.get("equip") is Dictionary else {}, "state": state.duplicate(true), "revision": str(row.get("updated_at", ""))}
	var xp: Dictionary = state["xp"]
	var lines := PackedStringArray(["ADVENTURER  •  " + str(row.get("username", "")), "Coins: " + str(state.get("coins", "Unknown")), "Last cloud save: " + str(row.get("updated_at", "")), "", "SKILL EXPERIENCE"])
	var skills: Array = xp.keys()
	skills.sort()
	for skill in skills:
		lines.append(str(skill) + ": " + str(xp[skill]) + " XP")
	lines.append("")
	lines.append("EQUIPPED ITEMS")
	var equip: Variant = state.get("equip", {})
	if equip is Dictionary:
		for slot in equip:
			lines.append(str(slot) + ": " + str(equip[slot]))
	lines.append("")
	var log: Variant = state.get("log", [])
	if log is Array:
		lines.append("Adventure log entries: " + str(log.size()))
	var inventory: Variant = state.get("inventory", {})
	if inventory is Dictionary or inventory is Array:
		lines.append("Inventory entries: " + str(inventory.size()))
	summary.text = "\n".join(lines)
	status.text = "Cloud character loaded successfully • Read-only • Refresh to see browser updates."

func _disconnect() -> void:
	token = ""
	user_id = ""
	character_snapshot.clear()
	password.clear()
	summary.text = "No character loaded."
	status.text = "Disconnected locally. Your browser session and character are unchanged."
	_controls()

func _open_world() -> void:
	if busy:
		return
	var world := preload("res://landscape.tscn").instantiate()
	world.set("character_snapshot", character_snapshot.duplicate(true))
	add_child(world)
	world.connect("refresh_requested", Callable(self,"_refresh_world").bind(world))
	hide()
	world.tree_exited.connect(func(): show())

func _open_journal() -> void:
	if busy:
		return
	var journal: Control = JOURNAL.new()
	add_child(journal)
	journal.call("open_snapshot",character_snapshot,"Overview")

func _refresh_world(world: Node) -> void:
	if busy or token.is_empty():
		return
	await _refresh()
	if is_instance_valid(world):
		world.call("apply_snapshot",character_snapshot.duplicate(true))

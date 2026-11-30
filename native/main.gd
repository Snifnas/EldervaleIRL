extends Control
# P1 authenticated preview. Shared save transport is owner-bound and production PATCH is disabled.
const API = "https://tdnyfdtmmlrcbdtbtcez.supabase.co"
const PUBLIC_KEY = "sb_publishable_CxfW2exErWUHkiaiVdKtvw_pAmT_xXy"
const VAULT = preload("res://session_vault.gd")
var token: String = ""
var refresh_token: String = ""
var expires_at: float = 0.0
var remember: CheckBox
var session_notice: String = ""
var cloud_loaded: bool = false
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
const SAVE_CONTRACT=preload("res://save_contract.gd")
const COORDINATOR=preload("res://save_coordinator.gd")
const TRANSPORT=preload("res://save_transport.gd")
const DRAFT_JOURNAL=preload("res://draft_journal.gd")
var transport = null
var coordinator = null
var draft_journal = DRAFT_JOURNAL.new()
var auth_failure: String = ""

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
	note.text = "v0.10  •  Safe cloud character preview  •  Read-only progression"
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
	remember = CheckBox.new()
	remember.text = "Remember me on this Windows account"
	remember.disabled = not VAULT.supported()
	remember.toggled.connect(_remember_changed)
	stack.add_child(remember)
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
	terrain_button.text = "Explore Eldervale — native world"
	stack.add_child(terrain_button)
	terrain_button.pressed.connect(_open_world)
	var practice := Button.new()
	practice.text = "Practice progression (local copy, discarded on exit)"
	practice.pressed.connect(_open_practice)
	stack.add_child(practice)
	_controls()
	if "--native-package-smoke" in OS.get_cmdline_user_args():
		call_deferred("_package_smoke")
		return
	if VAULT.supported() and VAULT.exists():
		remember.set_pressed_no_signal(true)
		call_deferred("_restore_session")

# Explicit CI-only entry point: never restore an auth session, perform
# network requests, or modify a real adventurer when validating a package.
func _package_smoke() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not parsed is Dictionary or not parsed.get("base") is Dictionary:
		push_error("Packaged gameplay catalogue missing")
		get_tree().quit(1)
		return
	for path in ["res://assets/world/world.json","res://assets/world/world.heights.gz","res://assets/combat/manifest.json","res://assets/audio/manifest.json","res://data/gear-weapon.bin","res://data/cottage_0_0.glb.gz","res://data/art_profiles.json"]:
		if not FileAccess.file_exists(path):
			push_error("Packaged raw data missing: "+path)
			get_tree().quit(1)
			return
	var packed_atlas: Texture2D=load("res://assets/world/atlas.png") as Texture2D
	if packed_atlas==null or packed_atlas.get_width()!=2048 or packed_atlas.get_height()!=2048:
		push_error("Packaged world atlas missing or undersized")
		get_tree().quit(1)
		return
	var world: Node=preload("res://landscape.tscn").instantiate()
	var fixture: Dictionary=parsed["base"].duplicate(true)
	fixture["name"]="package_fixture"
	world.set("practice_mode",true)
	world.set("character_snapshot",{"username":"package_fixture","state":fixture,"equipment":fixture["equip"],"practice":true,"revision":"practice:0"})
	add_child(world)
	hide()
	for i in range(12): await get_tree().process_frame
	var source: Node=world.get("source_map")
	var rig: Node=world.get("modular")
	var score: Node=world.get("soundscape")
	if not is_instance_valid(source) or not source.get("valid") or not is_instance_valid(rig) or not str(rig.get("model_status")).begins_with("Modular") or not is_instance_valid(score) or score.get("playlist").size()!=49:
		push_error("Packaged offline practice world failed to initialize")
		get_tree().quit(1)
		return
	print("NATIVE_PACKAGE_SMOKE_OK")
	get_tree().quit(0)

func _controls() -> void:
	sign_in.disabled = busy or not token.is_empty() or not refresh_token.is_empty()
	email.editable = not sign_in.disabled
	password.editable = email.editable
	remember.disabled = busy or not VAULT.supported()
	refresh.disabled = busy or (token.is_empty() and refresh_token.is_empty())
	sign_out.disabled = busy or (token.is_empty() and refresh_token.is_empty()) or _pending_command()

func _pending_command() -> bool:
	return coordinator != null and coordinator.phase() in ["pending", "reconcile", "conflict", "cleanup_required", "in_flight"]

func _session_context() -> Dictionary:
	return {"owner": user_id, "token": token}

func _live_context() -> Dictionary:
	return {"owner":user_id,"token":token,"expires_at":expires_at}

func _refresh_live_session(world: Node) -> void:
	# Session renewal is serialized with the existing auth/refresh path.
	if busy or refresh_token.is_empty() or Time.get_unix_time_from_system()<expires_at-60.0: return
	busy=true
	_controls()
	var renewed: bool=await _renew_session()
	busy=false
	_controls()
	if not renewed and token.is_empty() and is_instance_valid(world): world.call("apply_snapshot",{})

func _invalidate_preview() -> void:
	cloud_loaded = false
	character_snapshot.clear()
	summary.text = ""

func _request(path: String, method: HTTPClient.Method, body: String = "", authorized: bool = false) -> Dictionary:
	# Character reads go through the owner-bound adapter. Auth endpoints only here.
	if authorized or method != HTTPClient.METHOD_POST or path not in ["/auth/v1/token?grant_type=password", "/auth/v1/token?grant_type=refresh_token"]:
		return {"ok": false, "code": 0}
	var request := HTTPRequest.new()
	request.timeout = 20.0
	request.max_redirects = 0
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
	if busy or not token.is_empty() or not refresh_token.is_empty():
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
	if not _accept_session(response.get("data")):
		status.text = auth_failure if not auth_failure.is_empty() else "Unexpected authentication response."
		busy = false
		_controls()
		return
	_persist_session()
	await _load_character()
	busy = false
	_controls()

func _accept_session(data: Variant) -> bool:
	auth_failure = ""
	if not data is Dictionary or not data.get("user") is Dictionary:
		return false
	var access: String = str(data.get("access_token",""))
	var next_refresh: String = str(data.get("refresh_token",""))
	var id: String = str(data["user"].get("id",""))
	if access.is_empty() or next_refresh.is_empty() or id.is_empty():
		return false
	if not user_id.is_empty() and user_id!=id:
		auth_failure = "Account changed during authentication. Sign in again."
		return false
	# On restart, the encrypted pending command must remain attached to its owner.
	# Another account cannot adopt, erase or overwrite it.
	var pending: Dictionary = draft_journal.load_for(id)
	if pending.get("status") == "owner_mismatch":
		auth_failure = "An unresolved local command belongs to another account. Sign in to that account to review it."
		return false
	token=access
	refresh_token=next_refresh
	user_id=id
	expires_at=Time.get_unix_time_from_system()+float(data.get("expires_in",3600))
	email.text=str(data["user"].get("email",email.text))
	return true

func _persist_session() -> void:
	session_notice=""
	if remember.button_pressed and not refresh_token.is_empty():
		if not VAULT.save_token(refresh_token):
			VAULT.erase()
			remember.set_pressed_no_signal(false)
			session_notice=" • Could not save remembered session"
	else:
		VAULT.erase()

func _remember_changed(enabled: bool) -> void:
	if not enabled:
		VAULT.erase()
		session_notice=""
	elif not refresh_token.is_empty():
		_persist_session()
		status.text="Remember me preference updated"+session_notice

func _restore_session() -> void:
	if busy: return
	busy=true
	_controls()
	status.text="Restoring remembered session..."
	refresh_token=VAULT.load_token()
	if refresh_token.is_empty():
		VAULT.erase()
		remember.set_pressed_no_signal(false)
		status.text="Saved session unavailable. Sign in again."
	elif await _renew_session():
		await _load_character()
	busy=false
	_controls()

func _renew_session() -> bool:
	if refresh_token.is_empty(): return false
	var response: Dictionary = await _request("/auth/v1/token?grant_type=refresh_token",HTTPClient.METHOD_POST,JSON.stringify({"refresh_token":refresh_token}))
	if response.get("ok",false) and _accept_session(response.get("data")):
		_persist_session()
		return true
	var code: int = int(response.get("code",0))
	if code in [400,401,403] or response.get("ok",false):
		_disconnect(true)
		status.text=auth_failure if not auth_failure.is_empty() else "Remembered session expired. Sign in again."
	else:
		status.text="Session refresh unavailable. Your save is unchanged. Retry when connected."
	return false

func _refresh() -> void:
	if busy or (token.is_empty() and refresh_token.is_empty()):
		return
	busy=true
	_invalidate_preview()
	_controls()
	if token.is_empty() or Time.get_unix_time_from_system()>expires_at-60:
		if not await _renew_session():
			busy=false
			_controls()
			return
	await _load_character()
	busy=false
	_controls()

func _load_character() -> void:
	_invalidate_preview()
	status.text = "Fetching existing character..."
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not catalog is Dictionary or not catalog.get("skills") is Array:
		status.text = "Gameplay catalogue unavailable. No data changed."
		return
	if transport == null:
		transport = TRANSPORT.new()
		add_child(transport)
		if not transport.configure(API, PUBLIC_KEY, user_id, _session_context):
			transport.queue_free()
			transport = null
			status.text = "Could not configure authenticated cloud reads."
			return
	if coordinator == null:
		coordinator = COORDINATOR.new()
		if not coordinator.configure(user_id, catalog["skills"], draft_journal, transport.read_row, transport.patch):
			coordinator = null
			status.text = "Could not configure save recovery."
			return
	var result: Dictionary = await transport.read_row()
	if int(result.get("code", 0)) == 401 and not refresh_token.is_empty():
		if await _renew_session():
			result = await transport.read_row()
		else:
			return
	if not result.get("ok", false):
		var code: int = result.get("code", 0)
		if code == 401:
			_disconnect(true)
			status.text = "Session expired. Sign in again."
		else:
			status.text = "Could not read character (HTTP %s). Existing save not modified." % code
		return
	var rows: Variant = result.get("data")
	if not rows is Array or rows.size() != 1 or not rows[0] is Dictionary:
		status.text = "No unique existing character found. No character was created."
		summary.text = "Check that you used the correct browser account."
		return
	var row: Dictionary = rows[0]
	var recovery: String = coordinator.observe(row)
	character_snapshot = coordinator.snapshot()
	if character_snapshot.is_empty():
		match recovery:
			"conflict":
				status.text = "Cloud save conflict. Progress is locked; the encrypted local command is preserved."
			"cleanup_required":
				status.text = "Cloud confirmation found, but local command cleanup failed. Retry refresh."
			"journal_locked":
				status.text = "Local command journal is locked. No cloud writes were attempted."
			"journal_owner_mismatch":
				status.text = "An unresolved command belongs to another account."
			"journal_invalid":
				status.text = "The encrypted local command cannot be verified. No cloud writes were attempted."
			_:
				status.text = "Cloud identity, revision or recovery could not be verified. No data changed."
		return
	var state: Dictionary = character_snapshot["state"]
	character_snapshot["equipment"]=preload("res://economy_commands.gd").visual(catalog,state)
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
	cloud_loaded=true
	status.text = ("A local command remains pending; no replay attempted • Read-only" if recovery == "retry_same_revision" else "Cloud character loaded successfully • Read-only")+session_notice

func _disconnect(expired: bool = false) -> void:
	if not expired and _pending_command():
		status.text = "Resolve the pending command before disconnecting. Its encrypted draft is preserved."
		return
	VAULT.erase()
	remember.set_pressed_no_signal(false)
	refresh_token=""
	expires_at=0.0
	cloud_loaded=false
	session_notice=""
	token = ""
	user_id = ""
	coordinator = null
	if transport != null:
		transport.queue_free()
		transport = null
	character_snapshot.clear()
	password.clear()
	summary.text = "No character loaded."
	status.text = "Disconnected locally. Your browser session and character are unchanged."
	_controls()

func _open_practice() -> void:
	if busy:
		return
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not parsed is Dictionary or not parsed.get("base") is Dictionary:
		status.text="Practice catalogue unavailable."
		return
	var copy: Dictionary=character_snapshot.duplicate(true) if cloud_loaded else {}
	if copy.is_empty():
		var fixture: Dictionary=parsed["base"].duplicate(true)
		fixture["name"]="practice_adventurer"
		fixture["discoveredQuests"]={}
		fixture["worldUnlocks"]={}
		copy={"username":fixture["name"],"state":fixture,"equipment":fixture["equip"].duplicate(true)}
	copy["revision"]="practice:0"
	copy["practice"]=true
	var world := preload("res://landscape.tscn").instantiate()
	world.set("practice_mode",true)
	world.set("character_snapshot",copy)
	add_child(world)
	hide()
	world.tree_exited.connect(func(): show())

func _open_world() -> void:
	if busy:
		return
	var world := preload("res://landscape.tscn").instantiate()
	world.set("character_snapshot", character_snapshot.duplicate(true))
	world.set("position_owner",user_id)
	if cloud_loaded and not token.is_empty(): world.set("live_context",Callable(self,"_live_context"))
	add_child(world)
	world.connect("refresh_requested", Callable(self,"_refresh_world").bind(world))
	world.connect("live_session_refresh_requested",Callable(self,"_refresh_live_session").bind(world))
	hide()
	world.tree_exited.connect(func(): show())

func _open_journal() -> void:
	if busy:
		return
	var journal: Control = JOURNAL.new()
	add_child(journal)
	journal.call("open_snapshot",character_snapshot,"Overview")

func _refresh_world(world: Node) -> void:
	if busy or (token.is_empty() and refresh_token.is_empty()):
		return
	await _refresh()
	if is_instance_valid(world):
		if cloud_loaded:
			world.call("apply_snapshot",character_snapshot.duplicate(true))
		else:
			world.call("apply_snapshot",{})

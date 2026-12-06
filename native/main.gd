extends Control
# Authenticated preview or explicitly selected Windows cloud play.
const API = "https://tdnyfdtmmlrcbdtbtcez.supabase.co"
const PUBLIC_KEY = "sb_publishable_CxfW2exErWUHkiaiVdKtvw_pAmT_xXy"
const VAULT = preload("res://session_vault.gd")
const RELEASE=preload("res://release_info.gd")
const UI=preload("res://interface_style.gd")
var release_info: Dictionary={}
var update_button: Button
var update_status: Label
var update_link: Button
var update_run: int=0
var checking_update: bool=false
var launch_busy: bool=false
var launcher_shell: Control
var title_music: AudioStreamPlayer
var loading_panel: Control
var loading_text: Label
var loading_progress: ProgressBar
var terrain_button: Button
var practice_button: Button
var journal_button: Button
var clear_saved: Button
var preview_only: bool=false
var cloud_play: CheckBox
var retry_save: Button
var discard_save: Button
var last_save_us: int=0
var cloud_preference_owner: String=""
var launcher_account_actions: HFlowContainer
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
const LEVEL_UP=preload("res://level_up_director.gd")
var level_up_director=LEVEL_UP.new()
var level_up_toast: Control
var launcher_level_voice: AudioStreamPlayer
const LEVEL_AUDIO=preload("res://level_up_audio.gd")
const SAVE_CONTRACT=preload("res://save_contract.gd")
const COORDINATOR=preload("res://save_coordinator.gd")
const TRANSPORT=preload("res://save_transport.gd")
const DRAFT_JOURNAL=preload("res://draft_journal.gd")
var transport = null
var coordinator = null
var draft_journal = DRAFT_JOURNAL.new()
var auth_failure: String = ""

func _ready() -> void:
	theme=UI.THEME
	var celebration_layer:=CanvasLayer.new()
	celebration_layer.layer=8
	add_child(celebration_layer)
	level_up_toast=preload("res://level_up_notification.gd").new()
	celebration_layer.add_child(level_up_toast)
	level_up_director.levels_earned.connect(_on_launcher_level_up)
	level_up_toast.connect("batch_started",_on_launcher_fanfare)
	release_info=RELEASE.read()
	preview_only="--native-package-smoke" in OS.get_cmdline_user_args() or "--native-launcher-fixture" in OS.get_cmdline_user_args()
	title_music=preload("res://title_music.gd").new()
	add_child(title_music)
	title_music.call("configure",not preview_only and DisplayServer.get_name()!="headless")
	launcher_level_voice=AudioStreamPlayer.new()
	add_child(launcher_level_voice)
	launcher_level_voice.finished.connect(func(): title_music.call("set_level_duck",1.0))
	LEVEL_AUDIO.warm()
	var bg:=ColorRect.new()
	bg.color=Color("#111d23")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var backdrop:=TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/launcher/clean_landscape.png"):
		backdrop.texture=load("res://assets/launcher/clean_landscape.png") as Texture2D
	else:
		backdrop.texture=load("res://assets/launcher/title_fallback.svg") as Texture2D
	backdrop.modulate=Color(0.90,0.90,0.90,1.0)
	add_child(backdrop)
	var margins:=MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margins.add_theme_constant_override("margin_"+side,24)
	add_child(margins)
	launcher_shell=margins
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	margins.add_child(scroll)
	var center_shell:=CenterContainer.new()
	center_shell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	center_shell.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(center_shell)
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size.x=350
	stack.add_theme_constant_override("separation",8)
	center_shell.add_child(stack)
	var logo:=TextureRect.new()
	logo.custom_minimum_size=Vector2(410,120)
	logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture=load("res://assets/launcher/wordmark.svg") as Texture2D
	logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(logo)
	var columns:=VBoxContainer.new()
	columns.custom_minimum_size.x=350
	columns.add_theme_constant_override("separation",8)
	stack.add_child(columns)
	var login: VBoxContainer=UI.card(columns,Color("#b69a61"),true)
	login.custom_minimum_size.x=320
	UI.heading(login,"Adventurer login")
	email=LineEdit.new()
	email.placeholder_text="Email address"
	email.custom_minimum_size.y=40
	email.focus_mode=Control.FOCUS_ALL
	email.mouse_filter=Control.MOUSE_FILTER_STOP
	login.add_child(email)
	password=LineEdit.new()
	password.secret=true
	password.placeholder_text="Password"
	password.custom_minimum_size.y=40
	password.focus_mode=Control.FOCUS_ALL
	password.mouse_filter=Control.MOUSE_FILTER_STOP
	login.add_child(password)
	email.focus_next=email.get_path_to(password)
	password.focus_previous=password.get_path_to(email)
	sign_in=Button.new()
	sign_in.text="Sign in"
	UI.primary(sign_in)
	sign_in.custom_minimum_size.y=40
	login.add_child(sign_in)
	sign_in.pressed.connect(_login)
	password.text_submitted.connect(func(_value: String): _login())
	email.text_submitted.connect(func(_value: String): password.grab_focus())
	remember=CheckBox.new()
	remember.text="Remember this Windows account"
	remember.disabled=not VAULT.supported()
	remember.tooltip_text="Stores only the encrypted refresh token using Windows DPAPI. Never saves the password."
	remember.toggled.connect(_remember_changed)
	login.add_child(remember)
	var account_actions:=HFlowContainer.new()
	launcher_account_actions=account_actions
	login.add_child(account_actions)
	refresh=Button.new()
	refresh.text="Retry / refresh"
	account_actions.add_child(refresh)
	refresh.pressed.connect(_refresh)
	sign_out=Button.new()
	sign_out.text="Sign out / use another account"
	account_actions.add_child(sign_out)
	sign_out.pressed.connect(_disconnect)
	clear_saved=Button.new()
	clear_saved.text="Forget saved session"
	login.add_child(clear_saved)
	clear_saved.pressed.connect(_forget_saved)
	status=UI.label(login,"Sign in to load your existing character.",14,UI.TEXT)
	var adventure: VBoxContainer=UI.card(columns,UI.GOLD,true)
	UI.section(adventure,"CONTINUE YOUR ADVENTURE")
	summary=RichTextLabel.new()
	summary.bbcode_enabled=false
	summary.selection_enabled=true
	summary.custom_minimum_size.y=76
	summary.fit_content=true
	summary.scroll_active=false
	summary.size_flags_vertical=Control.SIZE_EXPAND_FILL
	summary.add_theme_font_size_override("normal_font_size",15)
	summary.text="No character loaded. Explore as a guest or sign in."
	adventure.add_child(summary)
	cloud_play=CheckBox.new()
	cloud_play.text="Save progress to my account"
	cloud_play.tooltip_text="Uses your existing account and revision-checked saves. Do not play the same character on two clients simultaneously. Windows encrypted recovery required."
	cloud_play.toggled.connect(func(_value: bool): _controls())
	adventure.add_child(cloud_play)
	retry_save=Button.new()
	retry_save.text="Retry pending cloud save"
	adventure.add_child(retry_save)
	retry_save.pressed.connect(_retry_cloud_save)
	discard_save=Button.new()
	discard_save.text="Review cloud conflict"
	adventure.add_child(discard_save)
	discard_save.pressed.connect(_review_cloud_conflict)
	terrain_button=Button.new()
	terrain_button.text="Enter Eldervale"
	UI.primary(terrain_button)
	terrain_button.custom_minimum_size.y=44
	adventure.add_child(terrain_button)
	terrain_button.pressed.connect(_open_world)
	practice_button=Button.new()
	practice_button.text="Enter practice world"
	adventure.add_child(practice_button)
	practice_button.pressed.connect(_open_practice)
	journal_button=Button.new()
	journal_button.text="Adventurer journal"
	adventure.add_child(journal_button)
	journal_button.pressed.connect(_open_journal)
	var music_toggle:=CheckButton.new()
	music_toggle.text="Title music"
	music_toggle.tooltip_text="Uses your existing master and music volume. Does not change in-game soundtrack settings."
	music_toggle.set_pressed_no_signal(bool(title_music.get("enabled")))
	music_toggle.toggled.connect(func(value: bool): title_music.call("set_enabled",value))
	stack.add_child(music_toggle)
	var settings_button:=Button.new()
	settings_button.text="Build information & updates"
	stack.add_child(settings_button)
	var version_card: VBoxContainer=UI.card(stack)
	version_card.get_parent().hide()
	settings_button.pressed.connect(func(): version_card.get_parent().visible=not version_card.get_parent().visible)
	UI.section(version_card,"Version & installation")
	update_status=UI.label(version_card,"Updates are checked only when requested. No automatic executable downloads.",13,UI.MUTED)
	var update_actions:=HFlowContainer.new()
	version_card.add_child(update_actions)
	update_button=Button.new()
	update_button.text="Check validated previews"
	update_actions.add_child(update_button)
	update_button.pressed.connect(_check_updates)
	update_link=Button.new()
	update_link.text="Open build downloads"
	update_actions.add_child(update_link)
	update_link.pressed.connect(func(): OS.shell_open(RELEASE.run_url(update_run)))
	loading_panel=PanelContainer.new()
	loading_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_panel.add_theme_stylebox_override("panel",UI.surface(Color("#17130e"),UI.GOLD,0.0))
	add_child(loading_panel)
	var loading_stage:=Control.new()
	loading_panel.add_child(loading_stage)
	var cartography:=TextureRect.new()
	cartography.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cartography.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cartography.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cartography.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cartography.texture=backdrop.texture
	cartography.modulate=Color(0.86,0.86,0.86,1.0)
	loading_stage.add_child(cartography)
	var shade:=ColorRect.new()
	shade.color=Color(0.04,0.035,0.025,0.12)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	loading_stage.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	center.offset_top=-126
	center.offset_bottom=-18
	loading_stage.add_child(center)
	var top_logo:=TextureRect.new()
	top_logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top_logo.offset_left=-245
	top_logo.offset_right=245
	top_logo.offset_top=24
	top_logo.offset_bottom=180
	top_logo.texture=logo.texture
	top_logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	top_logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	loading_stage.add_child(top_logo)
	var frame:=PanelContainer.new()
	frame.custom_minimum_size.x=520
	frame.add_theme_stylebox_override("panel",UI.surface(Color("#231a10"),Color("#bd9d60"),10.0))
	center.add_child(frame)
	var loading:=VBoxContainer.new()
	loading.add_theme_constant_override("separation",12)
	frame.add_child(loading)
	loading_text=UI.label(loading,"Preparing local world resources…",14,UI.TEXT)
	loading_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	loading_progress=UI.meter(loading,0,100,UI.GOLD)
	loading_progress.custom_minimum_size.y=14
	loading_panel.hide()
	_controls()
	if "--native-package-smoke" in OS.get_cmdline_user_args():
		call_deferred("_package_smoke")
		return
	title_music.call("enter_title")
	if not preview_only and VAULT.supported() and VAULT.exists():
		remember.set_pressed_no_signal(true)
		call_deferred("_restore_session")
	else:
		email.call_deferred("grab_focus")

func _forget_saved() -> void:
	if busy or launch_busy or _pending_command(): return
	if not VAULT.erase():
		status.text="Could not remove the encrypted session file. Close other Eldervale instances and retry."
		return
	remember.set_pressed_no_signal(false)
	session_notice=""
	if token.is_empty():
		refresh_token=""
		expires_at=0.0
		status.text="Saved session forgotten. Sign in again."
	else: status.text="Remembered session removed. Current connection remains active."
	_controls()

func _update_request(url: String) -> Variant:
	# Fixed public repository URLs only; no auth, account headers or redirects.
	var request:=HTTPRequest.new()
	request.timeout=10.0
	request.max_redirects=0
	request.body_size_limit=1048576
	add_child(request)
	if request.request(url,PackedStringArray(["Accept: application/vnd.github+json","User-Agent: Eldervale-Native-Preview"]))!=OK:
		request.queue_free()
		return null
	var response: Array=await request.request_completed
	request.queue_free()
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200: return null
	return JSON.parse_string(response[3].get_string_from_utf8())

func _check_updates() -> void:
	if checking_update or launch_busy or preview_only: return
	checking_update=true
	update_button.disabled=true
	update_run=0
	update_status.text="Checking successful validation runs…"
	var runs: Variant=await _update_request(RELEASE.API)
	if runs==null:
		update_status.text="GitHub update metadata unavailable. Your current installation is unchanged."
		checking_update=false
		update_button.disabled=false
		return
	var found: Dictionary={}
	for candidate in RELEASE.candidates(runs):
		var artifacts: Variant=await _update_request(RELEASE.artifact_api(candidate["id"]))
		if RELEASE.available(artifacts):
			found=candidate
			break
	if found.is_empty():
		update_status.text="No downloadable validated preview found. Check the build page; the current installation is unchanged."
	else:
		update_run=found["id"]
		update_status.text=RELEASE.status(release_info,found)+"  ·  "+str(found["source"]).left(12)
	checking_update=false
	update_button.disabled=false

# Explicit CI-only entry point: never restore an auth session, perform
# network requests, or modify a real adventurer when validating a package.
func _package_smoke() -> void:
	var parsed: Variant=preload("res://scholar_catalog.gd").load_catalog()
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
	if not RELEASE.valid_sha(release_info.get("source")) or RELEASE.positive_id(release_info.get("run_id"))<=0 or release_info.get("channel")!="native-preview":
		push_error("Packaged version identity missing")
		get_tree().quit(1)
		return
	var field: Node3D=score.get("ambient_field")
	if not is_instance_valid(field) or field.get("voices").size()!=6 or field.get("wildlife_clips").get("birds",[]).size()<5 or field.get("wildlife_clips").get("owl",[]).is_empty() or field.get("wildlife_clips").get("insects",[]).is_empty():
		push_error("Packaged I1 ambience or recorded wildlife missing")
		get_tree().quit(1)
		return
	var peaceful_count: int=0
	for track in score.get("playlist"):
		if track.get("kind") in ["boss","combat"]: continue
		if track.get("arrangement")!="i2" or int(track.get("channels",0))!=2 or float(track.get("duration",0))<240.0 or not ResourceLoader.exists("res://assets/audio/"+str(track.get("file",""))):
			push_error("Packaged I2 ambient track missing: "+str(track.get("id","")))
			get_tree().quit(1)
			return
		peaceful_count+=1
	if peaceful_count!=34:
		push_error("Packaged I2 score coverage missing")
		get_tree().quit(1)
		return
	print("NATIVE_PACKAGE_SMOKE_OK")
	get_tree().quit(0)

func _controls() -> void:
	sign_in.disabled = busy or launch_busy or not token.is_empty() or not refresh_token.is_empty()
	email.editable = not sign_in.disabled
	password.editable = email.editable
	password.placeholder_text="Password" if password.editable else "Sign out to enter new credentials"
	var authenticated: bool=not token.is_empty() or not refresh_token.is_empty()
	email.visible=not authenticated
	password.visible=not authenticated
	sign_in.visible=not authenticated
	remember.visible=not authenticated
	launcher_account_actions.visible=authenticated
	clear_saved.visible=authenticated or VAULT.exists()
	summary.visible=cloud_loaded
	cloud_play.visible=cloud_loaded
	journal_button.visible=cloud_loaded
	remember.disabled = busy or launch_busy or not VAULT.supported()
	refresh.disabled = busy or launch_busy or (token.is_empty() and refresh_token.is_empty())
	sign_out.disabled = busy or launch_busy or (token.is_empty() and refresh_token.is_empty()) or _pending_command()
	cloud_play.disabled=busy or launch_busy or not cloud_loaded or not VAULT.supported() or _pending_command()
	retry_save.visible=_pending_command() and coordinator.phase() in ["pending","reconcile","cleanup_required"]
	retry_save.disabled=busy or launch_busy
	discard_save.visible=coordinator!=null and coordinator.phase()=="conflict"
	discard_save.disabled=busy or launch_busy
	terrain_button.disabled=busy or launch_busy or _pending_command()
	practice_button.disabled=busy or launch_busy
	journal_button.disabled=busy or launch_busy or not cloud_loaded
	clear_saved.disabled=busy or launch_busy or _pending_command() or (not VAULT.exists() and refresh_token.is_empty())
	terrain_button.text=("Enter Eldervale · cloud play" if cloud_play.button_pressed else "Enter Eldervale · preview") if cloud_loaded else "Explore as guest"
	practice_button.text="Practice with character copy" if cloud_loaded else "Enter practice world"

func _pending_command() -> bool:
	return coordinator != null and coordinator.phase() in ["pending", "reconcile", "conflict", "cleanup_required", "in_flight"]

func _session_context() -> Dictionary:
	return {"owner": user_id, "token": token}

func _live_context() -> Dictionary:
	return {"owner":user_id,"token":token,"expires_at":expires_at,"api":API,"public_key":PUBLIC_KEY}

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
	request.body_size_limit=262144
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
	if busy or launch_busy or preview_only or not token.is_empty() or not refresh_token.is_empty():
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
		status.text="Session refresh unavailable. Retry, or use Sign out / use another account to enter your password. Your save is unchanged."
	return false

func _refresh() -> void:
	if busy or launch_busy or preview_only or (token.is_empty() and refresh_token.is_empty()):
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
	var catalog: Variant = preload("res://scholar_catalog.gd").load_catalog()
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
	var inventory: Variant=state.get("inventory",{})
	summary.text = "%s\n%d gp · %d quest points\n%d skills · %d inventory entries" % [str(row.get("username","Adventurer")),int(state.get("coins",0)),int(state.get("qp",0)),xp.size(),inventory.size() if inventory is Dictionary or inventory is Array else 0]
	cloud_loaded=true
	if cloud_preference_owner!=user_id:
		cloud_preference_owner=user_id
		cloud_play.set_pressed_no_signal(VAULT.supported() and not preview_only)
	status.text = ("A local save is pending. Recover it before continuing." if recovery == "retry_same_revision" else "Cloud character loaded successfully")+session_notice

func _disconnect(expired: bool = false) -> void:
	_stop_launcher_level_audio()
	if is_instance_valid(level_up_toast): level_up_toast.call("cancel")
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
	cloud_preference_owner=""
	cloud_play.set_pressed_no_signal(false)
	coordinator = null
	if transport != null:
		transport.queue_free()
		transport = null
	character_snapshot.clear()
	password.clear()
	summary.text = "No character loaded."
	status.text = "Disconnected locally. Your browser session and character are unchanged."
	_controls()
	email.call_deferred("grab_focus")

func _open_practice() -> void:
	if busy or launch_busy:
		return
	var parsed: Variant=preload("res://scholar_catalog.gd").load_catalog()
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
	await _launch(copy,true)

func _open_world() -> void:
	if busy or launch_busy: return
	if _pending_command(): return
	var data: Dictionary=character_snapshot.duplicate(true)
	if cloud_play.button_pressed and cloud_loaded:
		if preview_only or not VAULT.supported() or transport==null or coordinator==null or coordinator.phase()!="confirmed" or not transport.enable_cloud_play(user_id):
			status.text="Cloud play unavailable. Resolve account/save recovery first."
			return
		data["cloud_play"]=true
	await _launch(data,false)

func _play_launcher_wonder() -> void:
	if preview_only or DisplayServer.get_name()=="headless" or not is_instance_valid(launcher_level_voice) or launcher_level_voice.playing: return
	var settings:=ConfigFile.new()
	settings.load("user://audio.cfg")
	var intensity: String=str(settings.get_value("audio","intensity","full"))
	var master: float=clampf(float(settings.get_value("audio","master",0.8)),0.0,1.0)
	var rewards: float=clampf(float(settings.get_value("audio","rewards",0.6)),0.0,1.0)
	if master<=0.001 or rewards<=0.001 or intensity=="off": return
	launcher_level_voice.stream=preload("res://wonder_chime.gd").stream()
	launcher_level_voice.volume_db=preload("res://audio_policy.gd").gain(master*rewards*0.50*(0.5 if intensity=="quiet" else 1.0))
	launcher_level_voice.play()

func _stop_launcher_level_audio() -> void:
	if is_instance_valid(launcher_level_voice): launcher_level_voice.stop()
	if is_instance_valid(title_music): title_music.call("set_level_duck",1.0)

func _on_launcher_level_up(events: Array[Dictionary]) -> void:
	if not is_instance_valid(level_up_toast): return
	var cfg:=ConfigFile.new()
	cfg.load("user://graphics.cfg")
	level_up_toast.call("enqueue",events,bool(cfg.get_value("graphics","reduce",false)))

func _on_launcher_fanfare(events: Array[Dictionary]) -> void:
	if preview_only or DisplayServer.get_name()=="headless" or not is_instance_valid(launcher_level_voice) or launcher_level_voice.playing: return
	var settings:=ConfigFile.new()
	settings.load("user://audio.cfg")
	var intensity: String=str(settings.get_value("audio","intensity","full"))
	var master: float=clampf(float(settings.get_value("audio","master",0.8)),0.0,1.0)
	var rewards: float=clampf(float(settings.get_value("audio","rewards",0.6)),0.0,1.0)
	if master<=0.001 or rewards<=0.001 or intensity=="off": return
	var clip: AudioStreamWAV=LEVEL_AUDIO.stream(LEVEL_AUDIO.tier(events))
	if clip==null: return
	launcher_level_voice.stream=clip
	launcher_level_voice.volume_db=preload("res://audio_policy.gd").gain(master*rewards*0.82*(0.5 if intensity=="quiet" else 1.0))
	title_music.call("set_level_duck",LEVEL_AUDIO.duck(true,intensity,master,rewards))
	launcher_level_voice.play()

func _launch(data: Dictionary,practice: bool) -> void:
	if launch_busy or busy: return
	_stop_launcher_level_audio()
	if is_instance_valid(level_up_toast): level_up_toast.call("cancel")
	launch_busy=true
	_controls()
	launcher_shell.hide()
	loading_panel.show()
	loading_progress.value=18
	loading_text.text="Preparing character, terrain and local audio…"
	# Render the real loading stage before synchronous scene construction.
	await get_tree().process_frame
	await get_tree().process_frame
	# Keep title playback alive while the world is constructed.
	var world: Node=preload("res://landscape.tscn").instantiate()
	world.set("defer_initial_music",true)
	world.set("practice_mode",practice)
	world.set("character_snapshot",data)
	if not practice:
		world.set("position_owner",user_id if cloud_loaded else "")
		if data.get("cloud_play",false): world.set("cloud_commit",Callable(self,"_save_world_candidate"))
		if cloud_loaded and not token.is_empty(): world.set("live_context",Callable(self,"_live_context"))
	add_child(world)
	if not practice:
		world.connect("refresh_requested",Callable(self,"_refresh_world").bind(world))
		world.connect("live_session_refresh_requested",Callable(self,"_refresh_live_session").bind(world))
	loading_progress.value=88
	loading_text.text="Preparing the first view…"
	await get_tree().process_frame
	if not is_instance_valid(world) or world.get("player")==null:
		if is_instance_valid(world): world.queue_free()
		loading_panel.hide()
		launcher_shell.show()
		launch_busy=false
		status.text="Could not initialize the world. Your character is unchanged."
		title_music.call("enter_title")
		_controls()
		return
	loading_progress.value=100
	# The world score remains gated until the title fade has completed.
	await title_music.call("leave_title")
	if not is_instance_valid(world):
		loading_panel.hide()
		launcher_shell.show()
		launch_busy=false
		title_music.call("enter_title")
		_controls()
		return
	world.call("start_initial_music")
	loading_panel.hide()
	hide()
	launch_busy=false
	world.tree_exited.connect(func():
		if is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(launcher_shell) and is_instance_valid(sign_in):
			if is_instance_valid(transport): transport.disable_cloud_play()
			launcher_shell.show()
			show()
			title_music.call("enter_title")
			_controls())

func _open_journal() -> void:
	if busy or launch_busy or not cloud_loaded:
		return
	var journal: Control = JOURNAL.new()
	var event_book=preload("res://world_event_book.gd").new()
	event_book.configure(user_id,false)
	journal.set("event_book",event_book)
	journal.set("grimoire_context",Callable(self,"_live_context"))
	journal.set("grimoire_owner",user_id)
	add_child(journal)
	var data: Dictionary=character_snapshot.duplicate(true)
	var writable: bool=not preview_only and cloud_play.button_pressed and VAULT.supported() and coordinator!=null and coordinator.phase()=="confirmed" and is_instance_valid(transport)
	if writable: writable=transport.enable_cloud_play(user_id)
	data["cloud_play"]=writable
	journal.call("open_snapshot",data,"Overview")
	if writable:
		journal.connect("command_requested",func(command: Dictionary): _launcher_journal_command(journal,command))
		journal.tree_exited.connect(func():
			if is_instance_valid(transport) and not busy: transport.disable_cloud_play())

func _launcher_journal_command(journal: Control,command: Dictionary) -> void:
	if not is_instance_valid(journal) or busy or not cloud_play.button_pressed: return
	var tab: String=str(command.get("_tab","Overview"))
	var quest: String=str(command.get("_quest",""))
	var revision: String=str(character_snapshot.get("revision",""))
	if command.get("_revision")!=revision:
		var data: Dictionary=character_snapshot.duplicate(true)
		data["cloud_play"]=true
		journal.call("open_snapshot",data,tab,quest)
		journal.call("show_command_result","Character changed. Reopen the journal and try again.")
		return
	var c: Variant=preload("res://scholar_catalog.gd").load_catalog()
	if not c is Dictionary:
		var data: Dictionary=character_snapshot.duplicate(true)
		data["cloud_play"]=true
		journal.call("open_snapshot",data,tab,quest)
		journal.call("show_command_result","Gameplay catalogue unavailable. No progress changed.")
		return
	var unix: int=int(Time.get_unix_time_from_system())
	var result: Dictionary=preload("res://progress_commands.gd").apply(c,character_snapshot["state"],command,Time.get_datetime_string_from_unix_time(unix)+".000Z",unix,randf(),randf())
	if not result.get("ok",false):
		var data: Dictionary=character_snapshot.duplicate(true)
		data["cloud_play"]=true
		journal.call("open_snapshot",data,tab,quest)
		journal.call("show_command_result","Not recorded: "+str(result.get("reason","unavailable")).replace("_"," "))
		return
	var previous_snapshot: Dictionary=character_snapshot.duplicate(true)
	var saved: Dictionary=await _save_world_candidate(result["state"],revision)
	var confirmed: Dictionary=saved.get("snapshot",{})
	if preload("res://save_contract.gd").same_json(result["state"],confirmed.get("state",{})):
		level_up_director.accept(previous_snapshot,confirmed,c.get("skills",[]),str(saved.get("status","")),str(command.get("kind","journal")),c)
		if command.get("kind")=="habit" and command.get("id")==preload("res://sublime_habit.gd").ID and preload("res://level_up_director.gd").transitions(previous_snapshot.get("state",{}),confirmed.get("state",{}),c.get("skills",[])).is_empty():
			_play_launcher_wonder()
	if not is_instance_valid(journal): return
	if confirmed.is_empty():
		var data: Dictionary=character_snapshot.duplicate(true)
		data["cloud_play"]=false
		journal.call("open_snapshot",data,tab,quest)
		journal.call("show_command_result","Save not confirmed. Close the journal and recover the pending save.")
	else:
		journal.call("open_snapshot",confirmed,tab,quest)
		journal.call("show_command_result","Cloud progress saved.")

func _save_stamp() -> String:
	var us: int=maxi(int(Time.get_unix_time_from_system()*1000000.0),last_save_us+1)
	last_save_us=us
	return Time.get_datetime_string_from_unix_time(floori(float(us)/1000000.0))+".%06dZ" % (us%1000000)

func _save_world_candidate(candidate: Dictionary,revision: String) -> Dictionary:
	if busy or coordinator==null or transport==null or not cloud_play.button_pressed or not cloud_loaded or coordinator.phase()!="confirmed": return {"status":"blocked"}
	var before: Dictionary=coordinator.snapshot()
	if before.is_empty() or before["revision"]!=revision: return {"status":"stale_snapshot"}
	busy=true
	_controls()
	# Persist the candidate before network I/O; no speculative state is exposed.
	if not coordinator.stage(candidate):
		busy=false
		_controls()
		return {"status":"durable_stage_failed"}
	if token.is_empty() or Time.get_unix_time_from_system()>expires_at-60:
		if not await _renew_session():
			busy=false
			_controls()
			return {"status":"auth_unavailable"}
	if coordinator==null:
		busy=false
		_controls()
		return {"status":"auth_unavailable"}
	var result: String=await coordinator.flush(_save_stamp())
	busy=false
	var confirmed: Dictionary=coordinator.snapshot() if result in ["confirmed","already_applied"] else {}
	if not confirmed.is_empty():
		var c: Variant=preload("res://scholar_catalog.gd").load_catalog()
		confirmed["equipment"]=preload("res://economy_commands.gd").visual(c,confirmed["state"])
		character_snapshot=confirmed.duplicate(true)
		confirmed["cloud_play"]=true
		status.text="Cloud saved"
	else:
		status.text="Save not confirmed: "+result+". Your encrypted draft is retained when staged."
	_controls()
	return {"status":result,"snapshot":confirmed}

func _retry_cloud_save() -> void:
	if busy or coordinator==null or transport==null or not VAULT.supported(): return
	busy=true
	_controls()
	if token.is_empty() or Time.get_unix_time_from_system()>expires_at-60:
		if not await _renew_session():
			busy=false
			_controls()
			return
	if coordinator!=null and transport!=null and not preview_only and transport.enable_cloud_play(user_id):
		var result: String=await coordinator.flush(_save_stamp())
		transport.disable_cloud_play()
		await _load_character()
		status.text="Save recovery: "+result
	busy=false
	_controls()

func _review_cloud_conflict() -> void:
	if busy or coordinator==null or coordinator.phase()!="conflict": return
	var dialog:=ConfirmationDialog.new()
	dialog.title="Cloud save conflict"
	dialog.dialog_text="The server contains a different revision. Keep the current cloud state and discard this device's pending change? Cancel to retain the encrypted draft."
	add_child(dialog)
	dialog.confirmed.connect(func():
		if busy or coordinator==null: return
		busy=true
		var result: String=await coordinator.discard_conflict(str(coordinator.pending_info().get("id","")))
		await _load_character()
		status.text="Conflict recovery: "+result
		busy=false
		_controls()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(430,190))

func _refresh_world(world: Node) -> void:
	if busy or (token.is_empty() and refresh_token.is_empty()):
		return
	await _refresh()
	if is_instance_valid(world):
		if cloud_loaded:
			var data: Dictionary=character_snapshot.duplicate(true)
			var writer: Callable=world.get("cloud_commit")
			data["cloud_play"]=writer.is_valid() and coordinator.phase()=="confirmed"
			world.call("apply_snapshot",data)
		else:
			world.call("apply_snapshot",{})

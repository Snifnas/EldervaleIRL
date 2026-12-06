extends PanelContainer
# WR2 — private, on-demand writing desk. No progression commands.
signal closed
const STORE = preload("res://writing_grimoire_store.gd")
const DRAFT = preload("res://draft_journal.gd")
const VAULT = preload("res://session_vault.gd")
var store
var titles: Array[String] = []
var current: String = ""
var revision: int = 0
var confirmed: String = ""
var ready_to_edit: bool = false
var writable: bool = false
var blocked: bool = false
var picker: OptionButton
var page: TextEdit
var status: Label
var provenance: Label
var counter: Label
var save_button: Button
var original_button: Button
var close_button: Button
var discard_button: Button
var autosave: Timer
var pdf_dialog: FileDialog
var original_exists: bool = false
var loading: bool = false
var pending_journal
var pending_id: String = ""
var pending_text: String = ""
var pending_revision: int = 0
var export_title: String = ""
var import_dialog: FileDialog
var import_button: Button
var handwriting: SystemFont

func configure(provider: Callable, owner: String, allowed: Array[String], initial: String, can_write: bool) -> void:
	titles = allowed.duplicate()
	writable = can_write and VAULT.supported()
	store = STORE.new()
	add_child(store)
	var session: Variant = provider.call() if provider.is_valid() else {}
	if session is Dictionary:
		store.configure(str(session.get("api", "")), str(session.get("public_key", "")), owner, provider)
	_build()
	if titles.is_empty():
		status.text = "Discover a writing quest to begin your collection."
		return
	var index: int = maxi(0, titles.find(initial))
	picker.select(index)
	_open(index)

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var leather := StyleBoxFlat.new()
	leather.bg_color = Color("#302018")
	leather.border_color = Color("#a1814b")
	leather.set_border_width_all(2)
	leather.set_corner_radius_all(10)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: leather.set_content_margin(side, 20)
	add_theme_stylebox_override("panel", leather)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	add_child(stack)
	var heading := Label.new()
	heading.text = "THE WRITER'S GRIMOIRE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	stack.add_child(heading)
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 8)
	stack.add_child(spread)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.6
	spread.add_child(left)
	var index_label := Label.new()
	index_label.text = "Contents"
	index_label.add_theme_font_size_override("font_size", 19)
	left.add_child(index_label)
	picker = OptionButton.new()
	picker.fit_to_longest_item = false
	for title in titles: picker.add_item(title)
	left.add_child(picker)
	picker.item_selected.connect(_open)
	provenance = Label.new()
	provenance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(provenance)
	original_button = Button.new()
	original_button.text = "Export original PDF"
	original_button.disabled = true
	left.add_child(original_button)
	original_button.pressed.connect(_choose_pdf)
	import_button = Button.new()
	import_button.text = "Import exact text (.txt)"
	left.add_child(import_button)
	import_button.pressed.connect(func(): import_dialog.popup_centered_ratio(0.65))
	var typeface := CheckButton.new()
	typeface.text = "Handwritten type"
	typeface.button_pressed = true
	left.add_child(typeface)
	typeface.toggled.connect(_typeface)
	var instructions := Label.new()
	instructions.text = "Write your own words. Edits are saved privately when confirmed. Original PDFs are never replaced. For older PDFs, export the original and paste its exact text here if automatic extraction is unavailable."
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(instructions)
	page = TextEdit.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = 1.4
	page.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	page.editable = false
	page.placeholder_text = "Your words belong here..."
	var parchment := StyleBoxFlat.new()
	parchment.bg_color = Color("#efdfb7")
	parchment.border_color = Color("#c2a676")
	parchment.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: parchment.set_content_margin(side, 22)
	page.add_theme_stylebox_override("normal", parchment)
	page.add_theme_stylebox_override("read_only", parchment)
	page.add_theme_color_override("font_color", Color("#37271d"))
	page.add_theme_color_override("font_readonly_color", Color("#37271d"))
	page.add_theme_color_override("caret_color", Color("#37271d"))
	page.add_theme_color_override("font_selected_color", Color("#ffffff"))
	page.add_theme_color_override("selection_color", Color("#71634e"))
	page.add_theme_font_size_override("font_size", 22)
	handwriting = SystemFont.new()
	handwriting.font_names = PackedStringArray(["Segoe Print", "Bradley Hand", "Comic Sans MS"])
	_typeface(true)
	spread.add_child(page)
	page.text_changed.connect(_changed)
	counter = Label.new()
	stack.add_child(counter)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(status)
	var actions := HBoxContainer.new()
	stack.add_child(actions)
	save_button = Button.new()
	save_button.text = "Save now"
	actions.add_child(save_button)
	save_button.pressed.connect(_save)
	discard_button = Button.new()
	discard_button.text = "Discard unsaved edits"
	actions.add_child(discard_button)
	discard_button.pressed.connect(_discard)
	close_button = Button.new()
	close_button.text = "Close book"
	actions.add_child(close_button)
	close_button.pressed.connect(request_close)
	autosave = Timer.new()
	autosave.one_shot = true
	autosave.wait_time = 1.6
	add_child(autosave)
	autosave.timeout.connect(_save)
	pdf_dialog = FileDialog.new()
	pdf_dialog.title = "Export your private original"
	pdf_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	pdf_dialog.access = FileDialog.ACCESS_FILESYSTEM
	pdf_dialog.add_filter("*.pdf", "PDF manuscript")
	add_child(pdf_dialog)
	pdf_dialog.file_selected.connect(_export_pdf)
	import_dialog = FileDialog.new()
	import_dialog.title = "Import your original text"
	import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	import_dialog.add_filter("*.txt", "UTF-8 text")
	add_child(import_dialog)
	import_dialog.file_selected.connect(_import_text)
	_controls()

func _typeface(enabled: bool) -> void:
	if not is_instance_valid(page): return
	if enabled: page.add_theme_font_override("font", handwriting)
	else: page.remove_theme_font_override("font")

func _dirty() -> bool:
	return is_instance_valid(page) and page.text != confirmed

func _controls() -> void:
	var busy: bool = loading or store.busy
	picker.disabled = busy or _dirty() or titles.is_empty()
	page.editable = ready_to_edit and writable and not blocked and not busy and pending_id.is_empty()
	save_button.disabled = busy or not ready_to_edit or not writable or blocked or not _dirty() or not STORE.valid_body(page.text)
	discard_button.disabled = busy or (not _dirty() and pending_id.is_empty())
	close_button.disabled = busy
	original_button.disabled = busy or not original_exists
	import_button.disabled = not page.editable or not page.text.is_empty()
	counter.text = "%d words%s · %d / %d bytes" % [STORE.word_count(page.text), " / 100 target" if current == STORE.TITLES[0] else "", page.text.to_utf8_buffer().size(), STORE.MAX_TEXT]

func _open(index: int) -> void:
	if index < 0 or index >= titles.size() or store.busy or loading or _dirty(): return
	autosave.stop()
	current = titles[index]
	ready_to_edit = false
	blocked = false
	loading = true
	original_exists = false
	pending_id = ""
	pending_text = ""
	pending_revision = 0
	pending_journal = DRAFT.new("user://writing-" + store.account_owner.sha256_text() + "-" + STORE.key_for(current).sha256_text() + ".dpapi.json")
	revision = 0
	confirmed = ""
	page.text = ""
	provenance.text = "Checking the original manuscript…"
	status.text = "Loading private entry…"
	_controls()
	var info: Dictionary = await store.legacy_info(current)
	if not is_inside_tree(): return
	if info.get("ok", false):
		original_exists = info.get("exists", false)
		if original_exists:
			provenance.text = "Original PDF · " + str(info.get("uploaded_at", "")).left(10)
		else: provenance.text = "No original PDF attached."
	else: provenance.text = "Original PDF status unavailable."
	var entry: Dictionary = await store.load_entry(current)
	if not is_inside_tree(): return
	loading = false
	if entry.get("ok", false):
		if entry.get("exists", false):
			var row: Dictionary = entry["row"]
			confirmed = row["body"]
			revision = int(row["revision"])
			status.text = "Saved revision %d · %s" % [revision, str(row.get("updated_at", "")).left(10)]
		else:
			status.text = "No editable text yet. Existing original PDFs can be exported."
		ready_to_edit = true
	else:
		status.text = "Editable storage unavailable. Original PDF remains intact."
	page.text = confirmed
	if writable: _recover_draft(entry.get("ok", false))
	else: status.text += " · Read only"
	_controls()

func _recover_draft(server_known: bool) -> void:
	var local: Dictionary = pending_journal.load_for(store.account_owner)
	if local.get("status") == "absent": return
	if local.get("status") != "ready":
		blocked = true
		status.text = "Encrypted draft could not be verified. Original files preserved."
		return
	var draft: Dictionary = local["draft"]
	if draft.get("quest_key") != STORE.key_for(current) or not draft.get("body") is String or not STORE.valid_body(draft["body"]) or not draft.get("base_revision") is int and not draft.get("base_revision") is float or int(draft.get("base_revision", -1)) < 0:
		blocked = true
		status.text = "Encrypted draft has an unexpected format. Original files preserved."
		return
	pending_id = draft["id"]
	pending_text = draft["body"]
	pending_revision = int(draft["base_revision"])
	if server_known and revision == pending_revision + 1 and confirmed == pending_text:
		if _clear_pending(): status.text = "Previously saved revision recovered."
		else:
			blocked = true
			status.text = "Previously saved revision confirmed; local cleanup pending."
		return
	page.text = pending_text
	blocked = not server_known or revision != pending_revision
	status.text = "Recovered an encrypted draft. Save now to retry." if not blocked else "Recovered encrypted draft; server state could not be reconciled. Copy your text or reopen later."

func _clear_pending() -> bool:
	if pending_id.is_empty(): return true
	if not pending_journal.clear(store.account_owner, pending_id): return false
	pending_id = ""
	pending_text = ""
	pending_revision = 0
	return true

func _changed() -> void:
	if not ready_to_edit: return
	if not STORE.valid_body(page.text):
		autosave.stop()
		status.text = "Text exceeds the private entry limit."
	elif _dirty() and writable and not blocked:
		status.text = "Unsaved edits"
		autosave.start()
	_controls()

func _save() -> void:
	if not ready_to_edit or not writable or blocked or store.busy or loading or not _dirty() or not STORE.valid_body(page.text): return
	autosave.stop()
	var candidate: String = page.text
	if pending_id.is_empty():
		var id: String = Crypto.new().generate_random_bytes(16).hex_encode()
		var draft: Dictionary = {"owner": store.account_owner, "id": id, "quest_key": STORE.key_for(current), "base_revision": revision, "body": candidate}
		if id.length() != 32 or not pending_journal.save(draft):
			status.text = "Could not stage an encrypted draft. Your unsaved text remains here."
			_controls()
			return
		pending_id = id
		pending_text = candidate
		pending_revision = revision
	if pending_text != candidate or pending_revision != revision:
		blocked = true
		status.text = "Draft no longer matches the loaded revision. Reopen to reconcile."
		_controls()
		return
	loading = true
	status.text = "Saving…"
	_controls()
	var result: Dictionary = await store.save_entry(current, candidate, revision)
	if not is_inside_tree(): return
	if not result.get("ok", false):
		# A lost acknowledgement must not cause another revision or overwrite.
		result = await store.load_entry(current)
		if not is_inside_tree(): return
	loading = false
	if result.get("exists", false) and result["row"].get("body") == candidate and int(result["row"].get("revision", 0)) == revision + 1:
		confirmed = candidate
		revision += 1
		if _clear_pending(): status.text = "Saved revision %d" % revision
		else:
			blocked = true
			status.text = "Saved revision %d; local cleanup pending." % revision
	else:
		var remote_revision: int = int(result.get("row", {}).get("revision", 0))
		blocked = result.get("ok", false) and remote_revision != revision
		status.text = "Not confirmed. Encrypted draft preserved. " + ("Reopen to reconcile; no automatic overwrite." if blocked else "Use Save now to retry.")
	_controls()

func _discard() -> void:
	if store.busy or loading: return
	autosave.stop()
	if not _clear_pending():
		status.text = "Could not clear the encrypted draft. No data removed."
		return
	page.text = confirmed
	if blocked:
		ready_to_edit = false
		status.text = "Unsaved draft discarded. Reopen to reload current server state."
	else: status.text = "Unsaved edits discarded. Confirmed text unchanged."
	_controls()

func _import_text(path: String) -> void:
	if not page.editable or not page.text.is_empty(): return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > STORE.MAX_TEXT:
		status.text = "Choose a UTF-8 text file within the entry size limit."
		return
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	var imported: String = bytes.get_string_from_utf8()
	if imported.to_utf8_buffer() != bytes or not STORE.valid_body(imported):
		status.text = "Invalid UTF-8 text. Nothing imported."
		return
	page.text = imported
	_changed()

func _choose_pdf() -> void:
	if store.busy or loading or current.is_empty(): return
	export_title = current
	pdf_dialog.current_file = STORE.key_for(current) + ".pdf"
	pdf_dialog.popup_centered_ratio(0.65)

func _export_pdf(path: String) -> void:
	if store.busy or loading or current.is_empty() or current != export_title: return
	loading = true
	status.text = "Retrieving original PDF…"
	_controls()
	var reply: Dictionary = await store.original_pdf(current)
	if not is_inside_tree(): return
	loading = false
	if not reply.get("ok", false):
		status.text = "Could not retrieve the original PDF."
	else:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null: status.text = "Could not write the selected file."
		else:
			file.store_buffer(reply["bytes"])
			file.close()
			status.text = "Original PDF exported to your chosen location."
	_controls()

func request_close() -> void:
	if store.busy or loading:
		status.text = "A private request is in progress."
		return
	if _dirty() and (pending_id.is_empty() or pending_text != page.text):
		status.text = "Save or explicitly discard your unsaved edits before closing."
		return
	closed.emit()
	queue_free()

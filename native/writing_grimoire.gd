extends PanelContainer
# WR2 — private, on-demand writing desk. No progression commands.
signal closed
const STORE = preload("res://writing_grimoire_store.gd")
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
var pending_pdf: PackedByteArray
var handwriting: SystemFont

func configure(provider: Callable, owner: String, allowed: Array[String], initial: String, can_write: bool) -> void:
	titles = allowed.duplicate()
	writable = can_write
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
	_controls()

func _typeface(enabled: bool) -> void:
	if not is_instance_valid(page): return
	if enabled: page.add_theme_font_override("font", handwriting)
	else: page.remove_theme_font_override("font")

func _dirty() -> bool:
	return is_instance_valid(page) and page.text != confirmed

func _controls() -> void:
	var busy: bool = store.busy
	picker.disabled = busy or _dirty() or titles.is_empty()
	page.editable = ready_to_edit and writable and not blocked
	save_button.disabled = busy or not page.editable or not _dirty() or not STORE.valid_body(page.text)
	discard_button.disabled = busy or not _dirty()
	close_button.disabled = busy
	counter.text = "%d words · %d / %d bytes" % [STORE.word_count(page.text), page.text.to_utf8_buffer().size(), STORE.MAX_TEXT]

func _open(index: int) -> void:
	if index < 0 or index >= titles.size() or store.busy or _dirty(): return
	autosave.stop()
	current = titles[index]
	ready_to_edit = false
	blocked = false
	revision = 0
	confirmed = ""
	page.text = ""
	original_button.disabled = true
	provenance.text = "Checking the original manuscript…"
	status.text = "Loading private entry…"
	_controls()
	picker.disabled = true
	var info: Dictionary = await store.legacy_info(current)
	if not is_inside_tree(): return
	if info.get("ok", false):
		if info.get("exists", false):
			provenance.text = "Original PDF · " + str(info.get("uploaded_at", "")).left(10)
			original_button.disabled = false
		else: provenance.text = "No original PDF attached."
	else: provenance.text = "Original PDF status unavailable."
	var entry: Dictionary = await store.load_entry(current)
	if not is_inside_tree(): return
	if not entry.get("ok", false):
		status.text = "Editable storage unavailable. Original PDF remains intact."
		_controls()
		return
	if entry.get("exists", false):
		var row: Dictionary = entry["row"]
		confirmed = row["body"]
		revision = int(row["revision"])
		status.text = "Saved revision %d · %s" % [revision, str(row.get("updated_at", "")).left(10)]
	else:
		status.text = "No editable text yet. Existing original PDFs can be exported."
	page.text = confirmed
	ready_to_edit = true
	if not writable: status.text += " · Read only"
	_controls()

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
	if not ready_to_edit or not writable or blocked or store.busy or not _dirty() or not STORE.valid_body(page.text): return
	autosave.stop()
	var candidate: String = page.text
	status.text = "Saving…"
	picker.disabled = true
	save_button.disabled = true
	close_button.disabled = true
	discard_button.disabled = true
	original_button.disabled = true
	var result: Dictionary = await store.save_entry(current, candidate, revision)
	if not is_inside_tree(): return
	if result.get("ok", false) and result.get("exists", false):
		confirmed = candidate
		revision = int(result["row"]["revision"])
		status.text = "Saved revision %d" % revision
		if _dirty(): autosave.start()
	else:
		blocked = int(result.get("code", 0)) in [409, 400, 401, 403]
		status.text = "Not saved. Your text remains here. Copy it before closing if needed. " + ("Reopen to reconcile with the server." if blocked else "Use Save now to retry.")
	_controls()
	var info: Dictionary = await store.legacy_info(current)
	if not is_inside_tree(): return
	original_button.disabled = not info.get("exists", false)
	_controls()

func _discard() -> void:
	if store.busy: return
	autosave.stop()
	page.text = confirmed
	status.text = "Unsaved edits discarded. Confirmed text unchanged."
	_controls()

func _choose_pdf() -> void:
	if store.busy or current.is_empty(): return
	pdf_dialog.current_file = STORE.key_for(current) + ".pdf"
	pdf_dialog.popup_centered_ratio(0.65)

func _export_pdf(path: String) -> void:
	if store.busy or current.is_empty(): return
	status.text = "Retrieving original PDF…"
	close_button.disabled = true
	picker.disabled = true
	var reply: Dictionary = await store.original_pdf(current)
	if not is_inside_tree(): return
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
	if store.busy:
		status.text = "A private request is in progress."
		return
	if _dirty():
		status.text = "Save or explicitly discard your unsaved edits before closing."
		return
	closed.emit()
	queue_free()

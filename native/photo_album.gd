extends PanelContainer
# PA3: on-demand two-page album. No persistent disk cache or per-frame work.
signal closed
const STORE=preload("res://photo_album_store.gd")
var store: Node
var titles: Array[String]=[]
var writable: bool=false
var loading: bool=false
var rows: Array=[]
var offset: int=0
var index: int=0
var picker: OptionButton
var image_view: TextureRect
var status: Label
var provenance: Label
var page_label: Label
var title_edit: LineEdit
var caption_edit: TextEdit
var date_edit: LineEdit
var frame_picker: OptionButton
var favourite: CheckButton
var previous: Button
var following: Button
var older: Button
var newer: Button
var import_button: Button
var full_button: Button
var save_button: Button
var delete_button: Button
var close_button: Button
var file_dialog: FileDialog
var confirm: ConfirmationDialog
var paper: AudioStreamPlayer

func configure(provider: Callable,owner: String,allowed: Array[String],initial: String,can_write: bool) -> void:
	titles=allowed.duplicate()
	writable=can_write
	store=STORE.new()
	add_child(store)
	store.configure(owner,provider)
	_build()
	if titles.is_empty():
		status.text="Discover a photography quest to start your album."
		_controls()
		return
	picker.select(maxi(0,titles.find(initial)))
	await _load(0)

func _style(bg: String,edge: String,margin: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(bg)
	style.border_color=Color(edge)
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(side,margin)
	return style

func _button(parent: Control,label: String,action: Callable) -> Button:
	var b:=Button.new()
	b.text=label
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func _label(parent: Control,value: String) -> Label:
	var l:=Label.new()
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel",_style("#38291e","#ac8c55",16))
	var outer:=VBoxContainer.new()
	add_child(outer)
	var heading:=_label(outer,"THE PHOTOGRAPHER'S CHRONICLE")
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",24)
	picker=OptionButton.new()
	picker.fit_to_longest_item=false
	for title in titles: picker.add_item(title)
	outer.add_child(picker)
	picker.item_selected.connect(func(_i: int): _load(0))
	var spread:=HBoxContainer.new()
	spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation",6)
	outer.add_child(spread)
	var left:=PanelContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio=1.2
	left.add_theme_stylebox_override("panel",_style("#ded0aa","#aa9469",14))
	spread.add_child(left)
	var photo_page:=VBoxContainer.new()
	left.add_child(photo_page)
	image_view=TextureRect.new()
	image_view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image_view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	photo_page.add_child(image_view)
	page_label=_label(photo_page,"")
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	page_label.add_theme_color_override("font_color",Color("#483526"))
	var nav:=HBoxContainer.new()
	photo_page.add_child(nav)
	previous=_button(nav,"‹ Previous",func(): _turn(-1))
	following=_button(nav,"Next ›",func(): _turn(1))
	full_button=_button(photo_page,"Inspect full photograph",_full)
	var right:=PanelContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel",_style("#e8d9b6","#aa9469",14))
	spread.add_child(right)
	var scroll:=ScrollContainer.new()
	right.add_child(scroll)
	var details:=VBoxContainer.new()
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(details)
	provenance=_label(details,"")
	provenance.add_theme_color_override("font_color",Color("#483526"))
	title_edit=LineEdit.new()
	title_edit.placeholder_text="Photograph title"
	title_edit.max_length=120
	details.add_child(title_edit)
	caption_edit=TextEdit.new()
	caption_edit.custom_minimum_size.y=95
	caption_edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	caption_edit.placeholder_text="Your reflection"
	details.add_child(caption_edit)
	date_edit=LineEdit.new()
	date_edit.placeholder_text="Photo date · YYYY-MM-DD"
	date_edit.max_length=10
	details.add_child(date_edit)
	favourite=CheckButton.new()
	favourite.text="Favourite"
	favourite.add_theme_color_override("font_color",Color("#483526"))
	details.add_child(favourite)
	frame_picker=OptionButton.new()
	frame_picker.add_item("Not in exhibition")
	for slot in range(1,5): frame_picker.add_item("Frame "+str(slot))
	details.add_child(frame_picker)
	save_button=_button(details,"Save photo details",_save)
	delete_button=_button(details,"Delete photograph",func(): confirm.popup_centered())
	status=_label(outer,"")
	var actions:=HBoxContainer.new()
	outer.add_child(actions)
	import_button=_button(actions,"Import photograph",func(): file_dialog.popup_centered_ratio(0.7))
	newer=_button(actions,"Newer pages",func(): _load(maxi(0,offset-20)))
	older=_button(actions,"Older pages",func(): _load(offset+20))
	close_button=_button(actions,"Close album",request_close)
	file_dialog=FileDialog.new()
	file_dialog.title="Choose your photograph"
	file_dialog.access=FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.add_filter("*.jpg, *.jpeg, *.png, *.webp","Photographs")
	add_child(file_dialog)
	file_dialog.file_selected.connect(_import)
	confirm=ConfirmationDialog.new()
	confirm.title="Remove photograph?"
	confirm.dialog_text="This removes the private photograph from the album. Quest progress will not change."
	add_child(confirm)
	confirm.confirmed.connect(_delete)
	paper=AudioStreamPlayer.new()
	add_child(paper)
	_controls()

func _row() -> Dictionary:
	return rows[index] if index>=0 and index<rows.size() else {}

func _quest() -> String:
	return titles[picker.selected] if picker.selected>=0 and picker.selected<titles.size() else ""

func _controls() -> void:
	var has: bool=not _row().is_empty()
	var busy: bool=loading or store.busy
	picker.disabled=busy or titles.is_empty()
	previous.disabled=busy or index<=0 or not has
	following.disabled=busy or index>=rows.size()-1 or not has
	older.disabled=busy or rows.size()<20
	newer.disabled=busy or offset<=0
	full_button.disabled=busy or not has
	import_button.disabled=busy or not writable or _quest().is_empty()
	save_button.disabled=busy or not writable or not has
	delete_button.disabled=save_button.disabled
	title_edit.editable=not save_button.disabled
	caption_edit.editable=title_edit.editable
	date_edit.editable=title_edit.editable
	favourite.disabled=save_button.disabled
	frame_picker.disabled=save_button.disabled
	close_button.disabled=busy

func _load(start: int) -> void:
	if loading or store.busy or _quest().is_empty(): return
	loading=true
	image_view.texture=null
	status.text="Loading private photographs…"
	_controls()
	var r: Dictionary=await store.list_entries(_quest(),start)
	if not is_inside_tree(): return
	loading=false
	if not r.get("ok",false):
		rows=[]
		_show_fields()
		status.text="Album unavailable. Close and reopen to retry."
		_controls()
		return
	rows=r["rows"]
	offset=start
	index=0
	await _show(true)

func _show_fields() -> void:
	var row: Dictionary=_row()
	title_edit.text=str(row.get("title",""))
	caption_edit.text=str(row.get("caption",""))
	date_edit.text=str(row["photographed_on"]) if row.get("photographed_on") is String else ""
	favourite.button_pressed=bool(row.get("favourite",false))
	frame_picker.select(clampi(int(row.get("frame_slot",0)) if row.get("frame_slot")!=null else 0,0,4))
	provenance.text=_quest()+("\nAdded "+str(row.get("created_at","")).left(10) if not row.is_empty() else "\nA blank page awaits your photograph.")
	page_label.text="Photograph "+str(offset+index+1) if not row.is_empty() else "Empty album"
	image_view.texture=null

func _show(animate: bool) -> void:
	_show_fields()
	var row: Dictionary=_row()
	if row.is_empty():
		status.text="No photographs on this page."
		_controls()
		return
	loading=true
	status.text="Loading photograph…"
	_controls()
	var image: Image=await store.fetch_image(row,"thumb")
	if not is_inside_tree(): return
	loading=false
	if image!=null:
		image_view.texture=ImageTexture.create_from_image(image)
		status.text="Private photograph · select Inspect for full resolution."
		if animate: _turn_effect()
	else: status.text="Image unavailable. Metadata preserved."
	_controls()

func _turn(step: int) -> void:
	if loading or store.busy or index+step<0 or index+step>=rows.size(): return
	index+=step
	await _show(true)

func _turn_effect() -> void:
	if DisplayServer.get_name()=="headless": return
	var cfg:=ConfigFile.new()
	cfg.load("user://graphics.cfg")
	if not bool(cfg.get_value("graphics","reduce",false)):
		image_view.modulate.a=0.15
		create_tween().tween_property(image_view,"modulate:a",1.0,0.28)
	var audio:=ConfigFile.new()
	audio.load("user://audio.cfg")
	var volume: float=clampf(float(audio.get_value("audio","master",0.8))*float(audio.get_value("audio","steps",0.65)),0,1)
	if volume<=0.001: return
	var samples:=PackedByteArray()
	samples.resize(3200*2)
	for i in range(3200):
		var phase: float=float(i)/3200.0
		var envelope: float=sin(PI*phase)*0.065
		var noise: float=sin(float(i*1297%8191)*0.77)*envelope
		samples.encode_s16(i*2,roundi(noise*32767.0))
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=16000
	sound.data=samples
	paper.stream=sound
	paper.volume_db=linear_to_db(volume)
	paper.play()

func _full() -> void:
	if full_button.disabled: return
	loading=true
	_controls()
	var image: Image=await store.fetch_image(_row(),"full")
	if not is_inside_tree(): return
	loading=false
	if image!=null: image_view.texture=ImageTexture.create_from_image(image)
	status.text="Full photograph" if image!=null else "Full photograph unavailable."
	_controls()

func _import(path: String) -> void:
	if import_button.disabled: return
	loading=true
	status.text="Preparing and uploading your photograph…"
	_controls()
	var r: Dictionary=await store.import_file(_quest(),path)
	if not is_inside_tree(): return
	loading=false
	if r.get("ok",false): await _load(0)
	if is_inside_tree():
		status.text=str(r.get("message","Import failed."))
		_controls()

func _save() -> void:
	if save_button.disabled: return
	if caption_edit.text.length()>2000:
		status.text="Reflection must be 2000 characters or fewer."
		return
	var date: String=date_edit.text.strip_edges()
	var date_pattern:=RegEx.new()
	date_pattern.compile("^\\d{4}-\\d{2}-\\d{2}$")
	if not date.is_empty() and date_pattern.search(date)==null:
		status.text="Enter a date as YYYY-MM-DD or leave it blank."
		return
	loading=true
	_controls()
	var changes: Dictionary={"title":title_edit.text,"caption":caption_edit.text,"photographed_on":null if date.is_empty() else date,"favourite":favourite.button_pressed,"frame_slot":null if frame_picker.selected==0 else frame_picker.selected}
	var ok: bool=await store.update_entry(_row(),changes)
	if not is_inside_tree(): return
	loading=false
	if ok: await _load(offset)
	if is_inside_tree():
		status.text="Details saved." if ok else "Save not confirmed. Reopen before editing again; a frame may already be occupied."
		_controls()

func _delete() -> void:
	if delete_button.disabled: return
	loading=true
	_controls()
	var r: Dictionary=await store.delete_entry(_row())
	if not is_inside_tree(): return
	loading=false
	if r.get("ok",false): await _load(0)
	if is_inside_tree():
		status.text=("Photograph removed." if r.get("cleanup",false) else "Entry removed; private image cleanup needs retry.") if r.get("ok",false) else "Deletion not confirmed."
		_controls()

func request_close() -> void:
	if loading or store.busy:
		status.text="A private request is in progress."
		return
	closed.emit()
	queue_free()

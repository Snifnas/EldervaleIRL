extends VBoxContainer
const ENGINE=preload("res://world_event_calendar.gd")
const UI=preload("res://interface_style.gd")
var book
var allowed_regions: Array=[]
var rows: VBoxContainer
var message: Label
var last_signature: String=""
var timer: Timer

func configure(notes,regions: Array) -> void:
	book=notes
	allowed_regions=regions.duplicate()

func _ready() -> void:
	UI.section(self,"Living Frontier · World calendar")
	var intro:=Label.new()
	intro.text="UTC schedules · Alderwick pilot. The Roadward Visit has a physical trader near the general store when active. Roadside Whispers introduces permanent investigations; the Lantern Gathering brings seasonal decorations and a permanent tradition. Distant Lights introduces a rare sighting and a permanent investigation."
	intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(intro)
	message=Label.new()
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(message)
	var refresh:=Button.new()
	refresh.text="Refresh calendar"
	add_child(refresh)
	refresh.pressed.connect(func(): _refresh(true))
	rows=VBoxContainer.new()
	rows.add_theme_constant_override("separation",6)
	add_child(rows)
	timer=Timer.new()
	timer.wait_time=60.0
	add_child(timer)
	timer.timeout.connect(func(): _refresh(false))
	visibility_changed.connect(_visibility)
	_visibility()

func _visibility() -> void:
	if not is_instance_valid(timer): return
	if is_visible_in_tree():
		_refresh(true)
		timer.start()
	else:
		timer.stop()

func _refresh(force: bool) -> void:
	if not is_visible_in_tree() or book==null: return
	var now: int=int(Time.get_unix_time_from_system())
	var entries: Array=ENGINE.calendar(now,allowed_regions)
	var signature: String=JSON.stringify(entries)+JSON.stringify(book.records)+book.status
	if not force and signature==last_signature: return
	last_signature=signature
	message.text=book.status
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if now<ENGINE.EPOCH or now>=ENGINE.END:
		UI.label(rows,"Calendar unavailable: device clock is outside the supported range.",14,UI.MUTED)
		return
	for phase in ["Active","Upcoming","Ended"]:
		var group: Array=[]
		for row in entries:
			if row["phase"]==phase and (phase!="Ended" or book.records.has(row["key"])): group.append(row)
		UI.section(rows,"Active notices" if phase=="Active" else "Next 14 days" if phase=="Upcoming" else "Recent noted occurrences")
		if group.is_empty(): UI.label(rows,"No entries.",14,UI.MUTED)
		for row in group:
			var card: VBoxContainer=UI.card(rows,UI.GOLD if phase=="Active" else UI.MUTED)
			UI.label(card,str(row["name"])+" · "+str(row["kind"]),17,UI.GOLD)
			UI.label(card,ENGINE.utc(row["start"])+"  –  "+ENGINE.utc(row["end"]),13,UI.MUTED)
			var note:=Label.new()
			note.text=str(row["rumor"])
			note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			card.add_child(note)
			var key: String=row["key"]
			var followed: bool=book.records.get(key)=="following"
			if book.records.has(key): UI.label(card,"Following" if followed else "Noted",13,UI.MUTED)
			if phase!="Ended" and book.writable:
				var button:=Button.new()
				button.text="Stop following" if followed else "Follow notice"
				card.add_child(button)
				button.pressed.connect(func():
					book.mark(key,not followed,int(Time.get_unix_time_from_system()))
					_refresh(true))

extends Node3D
# VP1. Account-scoped local archive. Never changes quest progress or rewards.
const RULES=preload("res://game_rules.gd")
const HOME=preload("res://home_rules.gd")
const QUESTS=["The Dusty Groove","The Velvet Current","The Midnight Session","Master of Resonance","The Lost Transmission","The Sound of a Small World","The Midnight Concert","The Four-Note Curse"]
const MAX_BYTES=25*1024*1024
const MAX_TRACKS=12
var approach: Vector2
var voice: AudioStreamPlayer
var platter: Node3D
var soundscape: Node
var resume_world: bool=false
var account: String=""
var eligible: Array[String]=[]
var current: String=""
var quest_picker: OptionButton
var tracks: ItemList
var status: Label
var clock: Label
var progress: ProgressBar
var rows: Array[Dictionary]=[]
var ui_clock: float=0.0

static func completed(c: Dictionary,s: Dictionary) -> Array[String]:
	var result: Array[String]=[]
	if str(s.get("name","")).strip_edges().is_empty() or not HOME.state(c,s)["claimed"]: return result
	for q in QUESTS:
		var definition: Dictionary=RULES.quest(c,q,str(s.get("name","")))
		if not definition.get("steps",[]).is_empty() and RULES.done(c,s,q): result.append(q)
	return result

static func folder(owner: String,quest: String) -> String:
	return "user://cottage-records/"+owner.strip_edges().to_lower().sha256_text()+"/"+quest.sha256_text()

static func safe_title(path: String) -> String:
	var name: String=path.get_file().get_basename().strip_edges()
	for ch in ["/","\\",":","*","?","\"","<",">","|","\n","\r","\t"]:
		name=name.replace(ch,"_")
	name=name.left(80).strip_edges().trim_suffix(".")
	return "Untitled recording" if name.is_empty() else name

static func recordings(owner: String,quest: String) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	if owner.is_empty() or quest not in QUESTS: return result
	var dir: String=folder(owner,quest)
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)): return result
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".mp3") or file.length()<70 or file.substr(64,2)!="--": continue
		var title: String=file.substr(66).get_basename()
		result.append({"title":title,"path":dir+"/"+file,"digest":file.left(64)})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["title"]).naturalnocasecmp_to(str(b["title"]))<0)
	return result

static func import_mp3(owner: String,allowed: Array[String],quest: String,path: String) -> String:
	if owner.is_empty() or quest not in allowed or quest not in QUESTS: return "Complete this quest before importing."
	if path.get_extension().to_lower()!="mp3": return "Choose an MP3 file."
	var source:=FileAccess.open(path,FileAccess.READ)
	if source==null or source.get_length()<1 or source.get_length()>MAX_BYTES: return "File unavailable or larger than 25 MB."
	var bytes: PackedByteArray=source.get_buffer(source.get_length())
	source.close()
	var audio:=AudioStreamMP3.load_from_buffer(bytes)
	if audio==null or audio.get_length()<=0.0: return "This file is not a playable MP3."
	var hash_ctx:=HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(bytes)
	var digest: String=hash_ctx.finish().hex_encode()
	var existing: Array[Dictionary]=recordings(owner,quest)
	for row in existing:
		if row["digest"]==digest: return "This recording is already in your collection."
	if existing.size()>=MAX_TRACKS: return "This quest already has 12 recordings."
	var dir: String=folder(owner,quest)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))!=OK: return "Could not create your record collection."
	var destination: String=dir+"/"+digest+"--"+safe_title(path)+".mp3"
	var tmp: String=destination+".part"
	var out:=FileAccess.open(tmp,FileAccess.WRITE)
	if out==null: return "Could not save your recording."
	out.store_buffer(bytes)
	var err: Error=out.get_error()
	out.close()
	if err!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(destination))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return "Could not save your recording."
	return "Recording added."

static func site(plan: Dictionary) -> Dictionary:
	var half:=Vector2(float(plan.get("w",0))*0.5,float(plan.get("d",0))*0.5)
	# Prefer a ground-floor end-wall site near the cottage entrance.
	for side in [1.0,-1.0]:
		for along in [2.0,1.5,-2.0,-1.5,2.5,-2.5,3.0,-3.0,4.0,-4.0]:
			var p:=Vector2(float(along),float(side)*(half.y-0.55))
			var a:=p-Vector2(0,float(side)*0.95)
			var size:=Vector2(0.86,0.60)
			if _clear_site(plan,p,a,size,half):
				return {"position":p,"approach":a,"rotation":PI if side>0.0 else 0.0,"size":size}
	for side in [-1.0,1.0]:
		for along in [-2.0,-1.0,0.0,0.5,1.0,2.0,3.0]:
			var p:=Vector2(float(side)*(half.x-0.55),float(along))
			var a:=p-Vector2(float(side)*0.95,0)
			var size:=Vector2(0.60,0.86)
			if _clear_site(plan,p,a,size,half):
				return {"position":p,"approach":a,"rotation":-float(side)*PI/2.0,"size":size}
	return {}

static func _clear_site(plan: Dictionary,p: Vector2,a: Vector2,size: Vector2,half: Vector2) -> bool:
	if absf(p.x)+size.x*0.5>half.x-0.1 or absf(p.y)+size.y*0.5>half.y-0.1: return false
	if absf(a.x)>half.x-0.38 or absf(a.y)>half.y-0.38: return false
	if p.distance_to(Vector2(-4.25,4.78))<1.5 or a.distance_to(Vector2(-4.25,3.98))<0.8: return false
	for b in plan.get("blocks",[]):
		var center:=Vector2(float(b["x"]),float(b["z"]))
		var extent:=Vector2(float(b["w"]),float(b["d"]))*0.5
		var d: Vector2=(center-p).abs()
		var d2: Vector2=(center-a).abs()
		if (d.x<extent.x+size.x*0.5+0.12 and d.y<extent.y+size.y*0.5+0.12) or (d2.x<extent.x+0.25 and d2.y<extent.y+0.25): return false
	for spot in plan.get("spots",[]):
		var point:=Vector2(float(spot["x"]),float(spot["z"]))
		if p.distance_to(point)<1.4 or a.distance_to(point)<0.7: return false
	for door in plan.get("doors",[]):
		if p.distance_to(Vector2(float(door["x"]),float(door["z"])))<1.5: return false
	var spawn: Dictionary=plan.get("spawn",{})
	return p.distance_to(Vector2(float(spawn.get("x",0)),float(spawn.get("z",0))))>=1.5

func _mat(color: String,metal: float=0.0,rough: float=0.65) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=metal
	m.roughness=rough
	return m

func _box(parent: Node3D,p: Vector3,size: Vector3,m: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=m
	parent.add_child(node)
	node.position=p
	return node

func _disc(parent: Node3D,p: Vector3,r: float,h: float,m: Material) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=48
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=m
	parent.add_child(node)
	node.position=p
	return node

func build(placement: Dictionary) -> void:
	name="CottageRecordPlayer"
	approach=placement["approach"]
	var p: Vector2=placement["position"]
	position=Vector3(p.x,0,p.y)
	rotation.y=float(placement["rotation"])
	var timber:=_mat("#583a27")
	var edging:=_mat("#93643d")
	var brass:=_mat("#ba9858",0.7,0.3)
	var black:=_mat("#17191c",0.1,0.37)
	var groove:=_mat("#343236",0.05,0.45)
	var paper:=_mat("#a77742")
	_box(self,Vector3(0,0.46,0),Vector3(0.82,0.09,0.55),timber)
	_box(self,Vector3(0,0.77,0),Vector3(0.86,0.09,0.60),edging)
	for x in [-0.35,0.35]:
		for z in [-0.23,0.23]:
			_box(self,Vector3(float(x),0.38,float(z)),Vector3(0.055,0.76,0.055),timber)
	_box(self,Vector3(0,0.87,0),Vector3(0.76,0.12,0.48),timber)
	_box(self,Vector3(0,0.94,0),Vector3(0.72,0.025,0.45),black)
	_disc(self,Vector3(-0.09,0.968,0),0.196,0.027,brass)
	platter=Node3D.new()
	add_child(platter)
	platter.position=Vector3(-0.09,0.989,0)
	_disc(platter,Vector3.ZERO,0.183,0.012,black)
	for i in range(10):
		var ring:=TorusMesh.new()
		ring.inner_radius=0.079+float(i)*0.009
		ring.outer_radius=ring.inner_radius+0.0015
		ring.rings=40
		ring.ring_segments=5
		var detail:=MeshInstance3D.new()
		detail.mesh=ring
		detail.material_override=groove
		platter.add_child(detail)
		detail.position.y=0.0065
	_disc(platter,Vector3(0,0.008,0),0.059,0.002,paper)
	_box(platter,Vector3(0.020,0.010,0),Vector3(0.028,0.001,0.012),black)
	_disc(self,Vector3(-0.09,1.004,0),0.006,0.020,brass)
	_disc(self,Vector3(0.25,0.976,-0.13),0.043,0.045,brass)
	var arm:=_box(self,Vector3(0.15,1.014,-0.065),Vector3(0.23,0.018,0.018),brass)
	arm.rotation.y=-0.49
	_box(self,Vector3(0.05,1.006,-0.012),Vector3(0.048,0.025,0.032),black)
	_disc(self,Vector3(0.25,0.957,0.15),0.023,0.018,brass)
	voice=AudioStreamPlayer.new()
	add_child(voice)
	voice.finished.connect(stop)

func configure(c: Dictionary,s: Dictionary,audio: Node) -> void:
	var owner: String=str(s.get("name","")).strip_edges().to_lower()
	if account!=owner: stop()
	account=owner
	eligible=completed(c,s)
	soundscape=audio
	if is_instance_valid(audio):
		var buses: Dictionary=audio.get("sound_buses")
		voice.bus=str(buses.get("music","Master"))

func stop() -> void:
	if is_instance_valid(voice):
		voice.stop()
		voice.stream_paused=false
		voice.stream=null
	current=""
	if resume_world and is_instance_valid(soundscape) and soundscape.is_inside_tree():
		soundscape.call("resume_score")
	resume_world=false

func play(row: Dictionary) -> void:
	var f:=FileAccess.open(str(row["path"]),FileAccess.READ)
	if f==null or f.get_length()>MAX_BYTES: return
	var stream:=AudioStreamMP3.load_from_buffer(f.get_buffer(f.get_length()))
	f.close()
	if stream==null or stream.get_length()<=0.0:
		_message("This recording could not be played.")
		return
	if is_instance_valid(soundscape) and not bool(soundscape.get("score_paused")):
		soundscape.call("pause_score")
		resume_world=true
	voice.stop()
	voice.stream=stream
	voice.stream_paused=false
	voice.play()
	current=str(row["path"])
	_message("Now playing: "+str(row["title"]))

func _exit_tree() -> void:
	stop()

func _process(dt: float) -> void:
	if is_instance_valid(voice) and voice.playing and not voice.stream_paused:
		platter.rotate_y(-dt*TAU*33.333/60.0)
	ui_clock+=dt
	if ui_clock<0.2 or not is_instance_valid(clock): return
	ui_clock=0.0
	if voice.stream!=null and voice.playing:
		var sec: int=int(voice.get_playback_position())
		var total: int=int(voice.stream.get_length())
		clock.text=("%02d:%02d / %02d:%02d" % [floori(float(sec)/60.0),sec%60,floori(float(total)/60.0),total%60])+(" · Paused" if voice.stream_paused else "")
		progress.max_value=maxf(1.0,voice.stream.get_length())
		progress.value=voice.get_playback_position()
	else:
		clock.text="Ready to play"
		progress.value=0.0

func _message(message: String) -> void:
	if is_instance_valid(status): status.text=message

func _quest() -> String:
	return quest_picker.get_item_text(quest_picker.selected) if quest_picker.selected>=0 else ""

func _refresh() -> void:
	tracks.clear()
	rows=recordings(account,_quest())
	for row in rows: tracks.add_item(str(row["title"]))
	if rows.size()>0: tracks.select(0)
	_message("No recordings yet. Import your finished MP3." if rows.is_empty() else "%d recording(s)" % rows.size())

func _selected() -> Dictionary:
	var selection: PackedInt32Array=tracks.get_selected_items()
	return rows[selection[0]] if not selection.is_empty() and selection[0]<rows.size() else {}

func populate(stack: VBoxContainer,close: Callable) -> void:
	var heading:=Label.new()
	heading.text="The Resonance Collection"
	heading.add_theme_font_size_override("font_size",24)
	stack.add_child(heading)
	var info:=Label.new()
	info.text="Your finished music, pressed into a personal record collection. Completed quests are unlocked automatically. MP3s are stored on this device."
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(info)
	quest_picker=OptionButton.new()
	for quest in eligible: quest_picker.add_item(quest)
	stack.add_child(quest_picker)
	tracks=ItemList.new()
	tracks.custom_minimum_size=Vector2(0,150)
	tracks.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stack.add_child(tracks)
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(status)
	clock=Label.new()
	stack.add_child(clock)
	progress=ProgressBar.new()
	progress.show_percentage=false
	stack.add_child(progress)
	var controls:=HBoxContainer.new()
	stack.add_child(controls)
	var add:=Button.new()
	add.text="Import MP3"
	add.disabled=eligible.is_empty()
	controls.add_child(add)
	var play_button:=Button.new()
	play_button.text="Play"
	controls.add_child(play_button)
	var pause:=Button.new()
	pause.text="Pause / resume"
	controls.add_child(pause)
	var stop_button:=Button.new()
	stop_button.text="Stop"
	controls.add_child(stop_button)
	var remove:=Button.new()
	remove.text="Remove"
	controls.add_child(remove)
	var exit:=Button.new()
	exit.text="Close"
	stack.add_child(exit)
	exit.pressed.connect(close)
	quest_picker.item_selected.connect(func(_index: int): _refresh())
	play_button.pressed.connect(func():
		var row: Dictionary=_selected()
		if not row.is_empty(): play(row))
	tracks.item_activated.connect(func(index: int):
		if index>=0 and index<rows.size(): play(rows[index]))
	pause.pressed.connect(func():
		if voice.playing: voice.stream_paused=not voice.stream_paused)
	stop_button.pressed.connect(func():
		stop()
		_message("Record stopped."))
	add.pressed.connect(func():
		var quest: String=_quest()
		if quest not in eligible: return
		var picker:=FileDialog.new()
		picker.file_mode=FileDialog.FILE_MODE_OPEN_FILES
		picker.access=FileDialog.ACCESS_FILESYSTEM
		picker.filters=PackedStringArray(["*.mp3 ; MP3 audio"])
		picker.use_native_dialog=true
		stack.add_child(picker)
		picker.files_selected.connect(func(files: PackedStringArray):
			var messages:=PackedStringArray()
			for path in files: messages.append(import_mp3(account,eligible,quest,path))
			_refresh()
			_message(" ".join(messages))
			picker.queue_free())
		picker.canceled.connect(picker.queue_free)
		picker.popup_centered_ratio(0.7))
	remove.pressed.connect(func():
		var row: Dictionary=_selected()
		if row.is_empty(): return
		var confirm:=ConfirmationDialog.new()
		confirm.dialog_text="Remove "+str(row["title"])+" from your local collection? The original MP3 is unchanged."
		stack.add_child(confirm)
		confirm.confirmed.connect(func():
			if current==row["path"]: stop()
			var err: Error=DirAccess.remove_absolute(ProjectSettings.globalize_path(str(row["path"])))
			_refresh()
			_message("Recording removed." if err==OK else "Could not remove recording.")
			confirm.queue_free())
		confirm.canceled.connect(confirm.queue_free)
		confirm.popup_centered())
	if eligible.is_empty():
		_message("Finish a music production quest at the Resonance Hall to unlock records.")
		quest_picker.disabled=true
	else: _refresh()

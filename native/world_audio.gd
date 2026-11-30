extends Node
signal track_changed(title: String)
const ROOT="res://assets/audio/"
const SETTINGS="user://audio.cfg"
var music: AudioStreamPlayer
var steps: AudioStreamPlayer
var playlist: Array[Dictionary]=[]
var index: int=-1
var music_volume: float=0.45
var step_volume: float=0.65
var track_title: String="No soundtrack loaded"
var walk_distance: float=0.0
var step_counter: int=0
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(SETTINGS)==OK:
		music_volume=clampf(float(cfg.get_value("audio","music",0.45)),0,1)
		step_volume=clampf(float(cfg.get_value("audio","steps",0.65)),0,1)
	rng.randomize()
	music=AudioStreamPlayer.new()
	steps=AudioStreamPlayer.new()
	add_child(music)
	add_child(steps)
	music.finished.connect(next_track)
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if parsed is Dictionary:
		for item in parsed.get("tracks",[]):
			if item is Dictionary and ResourceLoader.exists(ROOT+str(item.get("file",""))):
				playlist.append(item)
	_apply_levels()

func _apply_levels() -> void:
	music.volume_db=linear_to_db(maxf(music_volume,0.0001))
	steps.volume_db=linear_to_db(maxf(step_volume*0.55,0.0001))

func start_music() -> void:
	if not playlist.is_empty():
		index=rng.randi_range(0,playlist.size()-1)-1
		next_track()

func next_track() -> void:
	if playlist.is_empty(): return
	index=(index+1)%playlist.size()
	var item: Dictionary=playlist[index]
	music.stream=load(ROOT+str(item["file"])) as AudioStream
	if music.stream!=null:
		music.play()
		track_title=str(item.get("title","Eldervale"))
		track_changed.emit(track_title)

func set_level(setting: String,value: float) -> void:
	if setting=="music_volume": music_volume=clampf(value,0,1)
	elif setting=="step_volume": step_volume=clampf(value,0,1)
	else: return
	_apply_levels()
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","music",music_volume)
	cfg.set_value("audio","steps",step_volume)
	cfg.save(SETTINGS)

func move_step(distance: float,speed: float,on_path: bool) -> void:
	if speed<0.15:
		walk_distance=0
		return
	walk_distance+=distance
	var stride: float=0.86 if speed>3.7 else 0.62
	if walk_distance<stride: return
	walk_distance=fmod(walk_distance,stride)
	if step_volume<=0.001: return
	step_counter=(step_counter+1)%4
	var path: String=ROOT+("dirt" if on_path else "grass")+str(step_counter)+".wav"
	if not ResourceLoader.exists(path): return
	steps.stream=load(path) as AudioStream
	steps.pitch_scale=rng.randf_range(0.91,1.10)
	steps.play()

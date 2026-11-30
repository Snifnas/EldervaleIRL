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
var step_counter: int=0
var step_voices: Array[AudioStreamPlayer]=[]
var step_samples: Dictionary={}
var voice_index: int=0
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
	step_voices.append(steps)
	for i in range(2):
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		step_voices.append(voice)
	for surface in ["grass","dirt","wood"]:
		var clips: Array[AudioStream]=[]
		for i in range(4):
			var path: String=ROOT+str(surface)+str(i)+".wav"
			if ResourceLoader.exists(path): clips.append(load(path) as AudioStream)
		step_samples[surface]=clips
	music.finished.connect(next_track)
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if parsed is Dictionary:
		for item in parsed.get("tracks",[]):
			if item is Dictionary and ResourceLoader.exists(ROOT+str(item.get("file",""))):
				playlist.append(item)
	_apply_levels()

func _apply_levels() -> void:
	music.volume_db=linear_to_db(maxf(music_volume,0.0001))
	for voice in step_voices:
		voice.volume_db=linear_to_db(maxf(step_volume*0.55,0.0001))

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

func play_contact(surface: String, speed: float) -> void:
	if step_volume<=0.001 or speed<0.15: return
	var clips: Array=step_samples.get(surface,[])
	if clips.is_empty(): clips=step_samples.get("dirt",[])
	if clips.is_empty(): return
	step_counter=(step_counter+1)%clips.size()
	var voice: AudioStreamPlayer=step_voices[voice_index]
	voice_index=(voice_index+1)%step_voices.size()
	voice.stream=clips[step_counter]
	voice.pitch_scale=rng.randf_range(0.94,1.06)
	voice.volume_db=linear_to_db(maxf(step_volume*(0.62 if speed>3.7 else 0.49),0.0001))
	voice.play()

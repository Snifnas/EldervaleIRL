extends Node
signal track_changed(title: String)
const ROOT="res://assets/audio/"
const SETTINGS="user://audio.cfg"
var music: AudioStreamPlayer
var fading_music: AudioStreamPlayer
var music_fade: Tween
var recent: Array[String]=[]
var context: Dictionary={"tags":["home","day"],"combat":false,"boss":false,"gate":"alderwick"}
var music_context_key: String=""
var steps: AudioStreamPlayer
var playlist: Array[Dictionary]=[]
var index: int=-1
var music_volume: float=0.45
var step_volume: float=0.65
var combat_volume: float=0.60
var reward_volume: float=0.60
var combat_voices: Array[AudioStreamPlayer3D]=[]
var combat_samples: Dictionary={}
var reward_samples: Dictionary={}
var reward_voice: AudioStreamPlayer
var combat_voice_index: int=0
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
		combat_volume=clampf(float(cfg.get_value("audio","combat",0.60)),0,1)
		reward_volume=clampf(float(cfg.get_value("audio","rewards",0.60)),0,1)
	rng.randomize()
	music=AudioStreamPlayer.new()
	steps=AudioStreamPlayer.new()
	add_child(music)
	fading_music=AudioStreamPlayer.new()
	add_child(fading_music)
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
	for i in range(8):
		var voice:=AudioStreamPlayer3D.new()
		voice.unit_size=8.0
		voice.max_distance=28.0
		add_child(voice)
		combat_voices.append(voice)
	reward_voice=AudioStreamPlayer.new()
	add_child(reward_voice)
	music.finished.connect(_track_ended.bind(music))
	fading_music.finished.connect(_track_ended.bind(fading_music))
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if parsed is Dictionary:
		combat_samples=parsed.get("combat",{})
		reward_samples=parsed.get("rewards",{})
		for item in parsed.get("tracks",[]):
			if item is Dictionary and ResourceLoader.exists(ROOT+str(item.get("file",""))):
				playlist.append(item)
	_apply_levels()

func _apply_levels() -> void:
	if is_instance_valid(music_fade) and music_fade.is_running():
		music_fade.kill()
		fading_music.stop()
	music.volume_db=linear_to_db(maxf(music_volume,0.0001))
	for voice in step_voices:
		voice.volume_db=linear_to_db(maxf(step_volume*0.55,0.0001))

func _track_ended(voice: AudioStreamPlayer) -> void:
	if voice==music and (not is_instance_valid(music_fade) or not music_fade.is_running()): next_track()

func start_music() -> void:
	music_context_key="world"
	if not playlist.is_empty(): next_track()

static func candidates(list: Array,ctx: Dictionary,history: Array) -> Array:
	var pool: Array=[]
	for track in list:
		var kind: String=track.get("kind","world")
		if ctx.get("combat",false):
			if ctx.get("boss",false):
				if kind=="boss" and track.get("gate")==ctx.get("gate"): pool.append(track)
			elif kind=="combat": pool.append(track)
		elif kind=="world": pool.append(track)
	if pool.is_empty() and ctx.get("combat",false):
		for track in list:
			if track.get("kind","world")=="world": pool.append(track)
	var eligible: Array=pool.filter(func(t: Dictionary): return t["id"] not in history)
	if eligible.is_empty() and not history.is_empty():
		eligible=pool.filter(func(t: Dictionary): return t["id"]!=history[0])
	if eligible.is_empty(): eligible=pool
	return eligible

func set_context(gate: String,day_mode: String,rain: bool,inside: bool,tavern: bool,combat: bool,boss: bool) -> void:
	var tags: Array=[gate,"night" if day_mode=="night" else "day"]
	if day_mode=="dawn": tags.append("morning")
	if day_mode=="dusk": tags.append("evening")
	if rain: tags.append("rain")
	if inside: tags.append("home")
	if tavern: tags.append("tavern")
	if gate in ["briarwood","verdant","amber"]: tags.append("forest")
	if gate in ["barleyfield","amber"]: tags.append("fields")
	if gate in ["eastmere","tide","mossfen"]: tags.append("water")
	if gate in ["greywatch","crown"]: tags.append("ruins")
	if gate=="alderwick": tags.append("home")
	var next_key: String=("boss:"+gate if boss else "combat") if combat else "world"
	context={"tags":tags,"combat":combat,"boss":boss,"gate":gate}
	if music_context_key!=next_key:
		music_context_key=next_key
		next_track()

func next_track() -> void:
	if playlist.is_empty(): return
	var options: Array=candidates(playlist,context,recent)
	if options.is_empty(): return
	var total: float=0
	var weights: Array=[]
	for track in options:
		var weight: float=1.0
		for tag in track.get("tags",[]):
			if tag in context["tags"]: weight+=4
		total+=weight
		weights.append(total)
	var pick: float=rng.randf()*total
	var item: Dictionary=options[-1]
	for i in range(options.size()):
		if pick<=weights[i]: item=options[i];break
	var stream: AudioStream=load(ROOT+str(item["file"])) as AudioStream
	if stream==null: return
	if is_instance_valid(music_fade) and music_fade.is_running(): music_fade.kill()
	var outgoing: AudioStreamPlayer=music
	var incoming: AudioStreamPlayer=fading_music
	incoming.stop()
	incoming.stream=stream
	incoming.volume_db=-60.0
	incoming.play()
	music=incoming
	fading_music=outgoing
	var target: float=linear_to_db(maxf(music_volume,0.0001))
	music_fade=create_tween().set_parallel(true)
	music_fade.tween_property(incoming,"volume_db",target,0.7)
	music_fade.tween_property(outgoing,"volume_db",-60.0,0.7)
	music_fade.chain().tween_callback(outgoing.stop)
	recent.push_front(item["id"])
	if recent.size()>5: recent.resize(5)
	track_title=str(item.get("title","Eldervale"))
	track_changed.emit(track_title)

func set_level(setting: String,value: float) -> void:
	if setting=="music_volume": music_volume=clampf(value,0,1)
	elif setting=="step_volume": step_volume=clampf(value,0,1)
	elif setting=="combat_volume": combat_volume=clampf(value,0,1)
	elif setting=="reward_volume": reward_volume=clampf(value,0,1)
	else: return
	_apply_levels()
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","music",music_volume)
	cfg.set_value("audio","steps",step_volume)
	cfg.set_value("audio","combat",combat_volume)
	cfg.set_value("audio","rewards",reward_volume)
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

func play_combat(kind: String,position: Vector3,gain: float=1.0) -> void:
	if combat_volume<=0.001 or combat_voices.is_empty(): return
	var files: Array=combat_samples.get(kind,[])
	if files.is_empty(): return
	var voice: AudioStreamPlayer3D=combat_voices[combat_voice_index]
	combat_voice_index=(combat_voice_index+1)%combat_voices.size()
	voice.stop()
	voice.global_position=position
	voice.stream=load(ROOT+str(files[rng.randi_range(0,files.size()-1)])) as AudioStream
	voice.pitch_scale=rng.randf_range(0.94,1.06)
	voice.volume_db=linear_to_db(maxf(0.0001,combat_volume*gain*0.68))
	if voice.stream!=null: voice.play()

func play_reward(kind: String) -> void:
	if reward_volume<=0.001 or not reward_samples.has(kind): return
	reward_voice.stop()
	reward_voice.stream=load(ROOT+str(reward_samples[kind])) as AudioStream
	reward_voice.volume_db=linear_to_db(maxf(0.0001,reward_volume*0.75))
	if reward_voice.stream!=null: reward_voice.play()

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
var score_owner: String=""
var score_ephemeral: bool=true
var discovered: Dictionary={}
var favorites: Array[String]=[]
var personal_playlist: Array[String]=[]
var score_mode: String="dynamic"
var playback_mode: String="world"
var current_id: String=""
var score_paused: bool=false
var score_repeat: bool=false
var score_shuffle: bool=true
var score_combat: bool=true
var boost: String=""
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
	if voice!=music or (is_instance_valid(music_fade) and music_fade.is_running()): return
	if playback_mode=="manual" and not score_repeat: playback_mode="world"
	next_track()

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
		elif kind=="world" or (kind in ["rare","story"] and ctx.get("discovered",{}).has(track["id"])): pool.append(track)
	if pool.is_empty() and ctx.get("combat",false):
		for track in list:
			if track.get("kind","world")=="world": pool.append(track)
	var eligible: Array=pool.filter(func(t: Dictionary): return t["id"] not in history)
	if eligible.is_empty() and not history.is_empty():
		eligible=pool.filter(func(t: Dictionary): return t["id"]!=history[0])
	if eligible.is_empty(): eligible=pool
	return eligible

func set_context(gate: String,day_mode: String,rain: bool,inside: bool,tavern: bool,combat: bool,boss: bool,cave: bool=false) -> void:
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
	var actual_combat: bool=combat and score_combat and score_mode!="peaceful" and playback_mode=="world"
	var next_key: String=("boss:"+gate if boss else "combat") if actual_combat else "world"
	var hour: int=Time.get_datetime_dict_from_system()["hour"]
	context={"tags":tags,"combat":actual_combat,"boss":boss,"gate":gate,"hour":hour,"rain":rain,"tavern":tavern,"cave":cave,"discovered":discovered}
	discover_event({})
	if music_context_key!=next_key:
		music_context_key=next_key
		if playback_mode=="world": next_track()

func next_track() -> void:
	if playlist.is_empty() or score_paused or score_mode=="ambient": return
	var options: Array=candidates(playlist,context,recent)
	if score_repeat and playback_mode!="world" and not current_id.is_empty() and eligible(current_id):
		options=[track_by_id(current_id)]
	elif playback_mode=="playlist":
		options=[]
		for id in personal_playlist:
			if eligible(id): options.append(track_by_id(id))
		if not score_shuffle and not options.is_empty():
			var idx: int=personal_playlist.find(current_id)
			for i in range(1,personal_playlist.size()+1):
				var id: String=personal_playlist[(idx+i)%personal_playlist.size()]
				if eligible(id): options=[track_by_id(id)];break
		else:
			var unseen: Array=options.filter(func(t: Dictionary): return t["id"] not in recent)
			if not unseen.is_empty(): options=unseen
	elif playback_mode=="focus":
		options=options.filter(func(t: Dictionary): return t.get("kind") not in ["boss","combat"] and "focus" in t.get("tags",[]))
	elif playback_mode=="world" and not context.get("combat",false) and not boost.is_empty() and eligible(boost):
		options=[track_by_id(boost)]
		boost=""
	if options.is_empty(): return
	var total: float=0
	var weights: Array=[]
	for track in options:
		var weight: float=1.0
		for tag in track.get("tags",[]):
			if tag in context["tags"]: weight+=4
		if track.get("kind")=="rare": weight*=0.4
		total+=weight
		weights.append(total)
	var pick: float=rng.randf()*total
	var item: Dictionary=options[-1]
	for i in range(options.size()):
		if pick<=weights[i]: item=options[i];break
	_play_item(item)

func _play_item(item: Dictionary) -> void:
	if item.is_empty() or score_mode=="ambient" or score_paused: return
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
	current_id=item["id"]
	recent.erase(current_id)
	recent.push_front(current_id)
	if recent.size()>8: recent.resize(8)
	if not discovered.has(current_id):
		discovered[current_id]=Time.get_datetime_string_from_system()
		_save_score()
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

func _score_path() -> String:
	return "user://score-"+score_owner.sha256_text()+".cfg"

func track_by_id(id: String) -> Dictionary:
	for item in playlist:
		if item["id"]==id: return item
	return {}

func eligible(id: String) -> bool:
	var t: Dictionary=track_by_id(id)
	return not t.is_empty() and (discovered.has(id) or (t.get("unlock")==null and t.get("kind")!="boss"))

func _clean_ids(v: Variant) -> Array[String]:
	var ids: Array[String]=[]
	if v is Array:
		for id in v:
			if id is String and not track_by_id(id).is_empty() and id not in ids: ids.append(id)
	return ids

func configure_score(owner: String,practice: bool) -> void:
	score_owner=owner
	score_ephemeral=practice or owner.is_empty()
	discovered={}
	favorites=[]
	personal_playlist=[]
	score_mode="dynamic"
	playback_mode="world"
	score_paused=false
	score_repeat=false
	score_shuffle=true
	score_combat=true
	boost=""
	var cfg:=ConfigFile.new()
	if not owner.is_empty() and cfg.load(_score_path())==OK:
		var records: Variant=cfg.get_value("score","discovered",{})
		if records is Dictionary:
			for id in records:
				if not track_by_id(str(id)).is_empty() and records[id] is String: discovered[id]=records[id]
		favorites=_clean_ids(cfg.get_value("score","favorites",[]))
		personal_playlist=_clean_ids(cfg.get_value("score","playlist",[]))
		score_mode=str(cfg.get_value("score","mode","dynamic"))
		if score_mode not in ["dynamic","peaceful","continuous","ambient"]: score_mode="dynamic"
		score_repeat=bool(cfg.get_value("score","repeat",false))
		score_shuffle=bool(cfg.get_value("score","shuffle",true))
		score_combat=bool(cfg.get_value("score","combat",true))

func _save_score() -> void:
	if score_ephemeral or score_owner.is_empty(): return
	var cfg:=ConfigFile.new()
	cfg.set_value("score","discovered",discovered)
	cfg.set_value("score","favorites",favorites)
	cfg.set_value("score","playlist",personal_playlist)
	cfg.set_value("score","mode",score_mode)
	cfg.set_value("score","repeat",score_repeat)
	cfg.set_value("score","shuffle",score_shuffle)
	cfg.set_value("score","combat",score_combat)
	cfg.save(_score_path())

static func unlock_condition(rule: Variant,c: Dictionary,event: Dictionary) -> bool:
	match rule:
		"morning": return int(c.get("hour",-1))>=5 and int(c.get("hour",-1))<9
		"rain": return bool(c.get("rain",false))
		"midnight": return int(c.get("hour",-1))==0
		"cave": return bool(c.get("cave",false))
		"tavern": return bool(c.get("tavern",false))
		"travel": return not str(c.get("gate","")).is_empty() and c.get("gate")!="alderwick"
		"quest","unlock","legend","major": return bool(event.get(rule,false))
	return false

func discover_event(event: Dictionary) -> void:
	var changed: bool=false
	for item in playlist:
		var id: String=item["id"]
		if not discovered.has(id) and (item.get("unlock")!="rain" or score_ephemeral) and unlock_condition(item.get("unlock"),context,event):
			discovered[id]=Time.get_datetime_string_from_system()
			boost=id
			changed=true
	if changed: _save_score()

func toggle_score_list(kind: String,id: String) -> void:
	if not eligible(id): return
	var list: Array[String]=favorites if kind=="favorites" else personal_playlist
	if id in list: list.erase(id)
	else: list.append(id)
	_save_score()

func set_score_option(key: String,value: Variant) -> void:
	match key:
		"mode":
			if value not in ["dynamic","peaceful","continuous","ambient"]: return
			score_mode=value
			if score_mode=="ambient": _stop_score()
			elif not score_paused and not music.playing: next_track()
		"repeat": score_repeat=bool(value)
		"shuffle": score_shuffle=bool(value)
		"combat": score_combat=bool(value)
		_: return
	_save_score()

func _stop_score() -> void:
	if is_instance_valid(music_fade): music_fade.kill()
	music.stop()
	fading_music.stop()
	current_id=""
	track_title="Ambience only" if score_mode=="ambient" else "Paused"
	track_changed.emit(track_title)

func pause_score() -> void:
	score_paused=true
	if is_instance_valid(music_fade): music_fade.kill()
	fading_music.stop()
	music.stream_paused=true

func resume_score() -> void:
	score_paused=false
	if music.playing:
		music.stream_paused=false
		music.volume_db=linear_to_db(maxf(music_volume,0.0001))
	else: next_track()

func select_playback(mode: String) -> void:
	if mode not in ["world","focus","playlist"]: return
	playback_mode=mode
	score_paused=false
	if mode!="world": context["combat"]=false
	next_track()

func play_id(id: String) -> void:
	if not eligible(id): return
	playback_mode="manual"
	score_paused=false
	_play_item(track_by_id(id))

extends Node
signal track_changed(title: String)
const ROOT="res://assets/audio/"
const SETTINGS="user://audio.cfg"
const POLICY=preload("res://audio_policy.gd")
const LEVEL_AUDIO=preload("res://level_up_audio.gd")
var level_voice: AudioStreamPlayer
var level_spatial: Array[AudioStreamPlayer3D]=[]
var level_spatial_index: int=0
var level_deferred: String=""
var level_serial: int=0
const FIELD=preload("res://ambient_field.gd")
const PROJECTOR_AUDIO=preload("res://archive_projector_audio.gd")
var projector_voice: AudioStreamPlayer3D
var projector_target: float=0.0
var projector_gain: float=0.0
var ambient_volume: float=0.55
var wildlife_volume: float=0.35
var last_steps: Dictionary={}
var step_bags: Dictionary={}
var wildlife_filter: AudioEffectLowPassFilter
var master_volume: float=0.8
var score_silence: bool=true
var reward_intensity: String="full"
var silence_remaining: float=0.0
var music_duck: float=1.0
var reward_priority: int=0
var reward_kind: String=""
var ambient_field: Node3D
var sound_buses: Dictionary={}
var room_fx: AudioEffectReverb
var room_filter: AudioEffectLowPassFilter
var room_target: Dictionary=POLICY.room_profile("")
var current_wet: float=0.0
var current_cutoff: float=20000.0
var environment_clock: float=1.0
var score_context_clock: float=1.0
var last_score_context: String=""
var audio_cue_serial: int=0
var effect_cache: Dictionary={}
var cue_times: Dictionary={}
var reward_serial: int=0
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
		ambient_volume=clampf(float(cfg.get_value("audio","ambience",0.55)),0,1)
		wildlife_volume=clampf(float(cfg.get_value("audio","wildlife",0.35)),0,1)
		master_volume=clampf(float(cfg.get_value("audio","master",0.8)),0,1)
		reward_intensity=str(cfg.get_value("audio","intensity","full"))
		if reward_intensity not in ["full","quiet","off"]: reward_intensity="full"
	_create_buses()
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
	for surface in ["grass","dirt","wood","stone","snow","mud","gravel","water"]:
		var clips: Array[AudioStream]=[]
		for i in range(12):
			var recorded: String=ROOT+"foley/"+surface+"-"+str(i)+".ogg"
			if ResourceLoader.exists(recorded): clips.append(load(recorded) as AudioStream)
		for i in range(8):
			var path: String=ROOT+str(surface)+str(i)+".wav"
			if clips.size()<8 and ResourceLoader.exists(path): clips.append(load(path) as AudioStream)
		step_samples[surface]=clips
	for i in range(8):
		var voice:=AudioStreamPlayer3D.new()
		voice.unit_size=8.0
		voice.max_distance=28.0
		add_child(voice)
		combat_voices.append(voice)
	reward_voice=AudioStreamPlayer.new()
	add_child(reward_voice)
	level_voice=AudioStreamPlayer.new()
	add_child(level_voice)
	level_voice.bus=sound_buses["reward"]
	for i in range(4):
		var celebration_voice:=AudioStreamPlayer3D.new()
		celebration_voice.bus=sound_buses["reward"]
		celebration_voice.unit_size=4.0
		celebration_voice.max_distance=18.0
		add_child(celebration_voice)
		level_spatial.append(celebration_voice)
	LEVEL_AUDIO.warm()
	music.bus=sound_buses["music"]
	fading_music.bus=sound_buses["music"]
	reward_voice.bus=sound_buses["reward"]
	for voice in step_voices: voice.bus=sound_buses["steps"]
	for voice in combat_voices: voice.bus=sound_buses["combat"]
	reward_voice.finished.connect(func(): reward_priority=0; reward_kind="")
	music.finished.connect(_track_ended.bind(music))
	fading_music.finished.connect(_track_ended.bind(fading_music))
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if parsed is Dictionary:
		combat_samples=parsed.get("combat",{})
		reward_samples=parsed.get("rewards",{})
		ambient_field=FIELD.new()
		add_child(ambient_field)
		ambient_field.call("configure",parsed.get("ambience",{}),sound_buses["ambience"],sound_buses["wildlife"])
		for item in parsed.get("tracks",[]):
			if item is Dictionary and ResourceLoader.exists(ROOT+str(item.get("file",""))):
				playlist.append(item)
	_apply_levels()

func _create_buses() -> void:
	# Session-specific buses avoid modifying project/global mixer settings.
	# Reverse removal on exit leaves other scenes' audio untouched.
	for kind in ["music","reward","world","ambience","wildlife","steps","combat"]:
		var id: String="Eldervale_"+str(get_instance_id())+"_"+kind
		AudioServer.add_bus()
		var idx: int=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,id)
		AudioServer.set_bus_send(idx,sound_buses["world"] if kind in ["steps","combat"] else "Master")
		sound_buses[kind]=id
		if kind=="world":
			room_fx=AudioEffectReverb.new()
			room_fx.dry=1.0
			room_fx.wet=0.0
			room_fx.room_size=0.25
			AudioServer.add_bus_effect(idx,room_fx)
		if kind=="ambience":
			room_filter=AudioEffectLowPassFilter.new()
			room_filter.cutoff_hz=20000.0
			AudioServer.add_bus_effect(idx,room_filter)
		if kind=="wildlife":
			wildlife_filter=AudioEffectLowPassFilter.new()
			wildlife_filter.cutoff_hz=4600.0
			AudioServer.add_bus_effect(idx,wildlife_filter)

func _exit_tree() -> void:
	for kind in ["combat","steps","wildlife","ambience","world","reward","music"]:
		if not sound_buses.has(kind): continue
		var idx: int=AudioServer.get_bus_index(sound_buses[kind])
		if idx>=0: AudioServer.remove_bus(idx)
	sound_buses.clear()

func _bus_gain(kind: String,value: float) -> void:
	if not sound_buses.has(kind): return
	var idx: int=AudioServer.get_bus_index(sound_buses[kind])
	if idx>=0:
		AudioServer.set_bus_mute(idx,value<=0.0)
		AudioServer.set_bus_volume_db(idx,POLICY.gain(value))

func _apply_levels() -> void:
	# Volume sliders never kill crossfades or restart playback.
	_bus_gain("music",master_volume*music_volume*music_duck)
	_bus_gain("reward",master_volume*reward_volume*(0.50 if reward_intensity=="quiet" else 0.0 if reward_intensity=="off" else 1.0))
	_bus_gain("world",master_volume)
	_bus_gain("ambience",master_volume*ambient_volume)
	_bus_gain("wildlife",master_volume*wildlife_volume)
	if is_instance_valid(ambient_field): ambient_field.set("wildlife_volume",wildlife_volume*master_volume)
	_bus_gain("steps",step_volume)
	_bus_gain("combat",combat_volume)

func _process(dt: float) -> void:
	if is_instance_valid(projector_voice):
		projector_gain=lerpf(projector_gain,projector_target,POLICY.smooth(dt,0.25))
		if projector_gain>0.001:
			if not projector_voice.playing: projector_voice.play()
			projector_voice.volume_db=POLICY.gain(projector_gain)
		elif projector_voice.playing:
			projector_voice.stop()
			projector_voice.volume_db=-100.0
	score_context_clock+=dt
	var duck_target: float=0.34 if reward_voice!=null and reward_voice.playing and reward_priority>=3 and reward_volume>0.001 and master_volume>0.001 and reward_intensity=="full" else 0.72 if reward_voice!=null and reward_voice.playing and reward_priority>=3 and reward_volume>0.001 and master_volume>0.001 and reward_intensity=="quiet" else 1.0
	var level_active: bool=is_instance_valid(level_voice) and level_voice.playing
	duck_target=minf(duck_target,LEVEL_AUDIO.duck(level_active,reward_intensity,master_volume,reward_volume))
	if not level_active and not level_deferred.is_empty():
		var deferred: String=level_deferred
		level_deferred=""
		play_reward(deferred)
	var old: float=music_duck
	music_duck=lerpf(music_duck,duck_target,POLICY.smooth(dt,0.10 if duck_target<old else 0.75))
	if absf(music_duck-old)>0.0001: _bus_gain("music",master_volume*music_volume*music_duck)
	if room_fx!=null:
		current_wet=lerpf(current_wet,float(room_target["wet"]),POLICY.smooth(dt,0.55))
		room_fx.wet=current_wet
		room_fx.room_size=lerpf(room_fx.room_size,float(room_target["size"]),POLICY.smooth(dt,0.55))
	if room_filter!=null:
		current_cutoff=lerpf(current_cutoff,float(room_target["cutoff"]),POLICY.smooth(dt,0.55))
		room_filter.cutoff_hz=current_cutoff
	if wildlife_filter!=null: wildlife_filter.cutoff_hz=minf(4600.0,current_cutoff)
	if silence_remaining>0.0 and not score_paused and score_mode!="ambient":
		silence_remaining=maxf(0.0,silence_remaining-dt)
		if silence_remaining==0.0: next_track()

func archive_projector_sample(anchor: Vector3,listener: Vector3) -> void:
	if not anchor.is_finite():
		projector_target=0.0
		return
	if not is_instance_valid(projector_voice):
		projector_voice=AudioStreamPlayer3D.new()
		projector_voice.stream=PROJECTOR_AUDIO.stream()
		projector_voice.bus=str(sound_buses.get("ambience","Master"))
		projector_voice.unit_size=2.2
		projector_voice.max_distance=11.0
		projector_voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		projector_voice.volume_db=-100.0
		add_child(projector_voice)
	projector_voice.global_position=anchor
	projector_target=0.20*(1.0-smoothstep(3.0,10.0,listener.distance_to(anchor)))

func transition_room(kind: String) -> void:
	stop_level_spatial()
	projector_target=0.0
	projector_gain=0.0
	if is_instance_valid(projector_voice):
		projector_voice.stop()
		projector_voice.volume_db=-100.0
	room_target=POLICY.room_profile(kind)
	environment_clock=1.0
	last_score_context=""
	for voice in step_voices:
		if is_instance_valid(voice): voice.stop()
	last_steps.clear()
	if is_instance_valid(ambient_field): ambient_field.call("transition",kind)

func update_environment(dt: float,gate: String,daylight: float,rain: float,wind: float,kind: String,position: Vector3,river: Vector3,fountain: Variant,anchors: PackedVector3Array=PackedVector3Array(),fires: PackedVector3Array=PackedVector3Array(),regional_mix: Vector3=Vector3.ONE) -> void:
	environment_clock+=dt
	if environment_clock<0.20: return
	environment_clock=0.0
	room_target=POLICY.room_profile(kind)
	if is_instance_valid(ambient_field): ambient_field.call("sample",gate,daylight,rain,wind,kind,position,river,fountain,1.0,anchors,fires,regional_mix)

func _track_ended(voice: AudioStreamPlayer) -> void:
	if voice!=music: return
	if is_instance_valid(music_fade) and music_fade.is_running(): music_fade.kill()
	fading_music.stop()
	if playback_mode=="manual" and not score_repeat: playback_mode="world"
	if playback_mode=="world" and score_mode=="dynamic" and score_silence and not context.get("combat",false):
		silence_remaining=rng.randf_range(30.0,150.0)
		track_title="Natural silence · world ambience"
		track_changed.emit(track_title)
		return
	next_track()

var initial_music_held: bool=false

func start_music() -> void:
	initial_music_held=false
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

func set_context(gate: String,day_mode: String,rain: bool,inside: bool,tavern: bool,combat: bool,boss: bool,cave: bool=false,festival: bool=false) -> void:
	var signature: String="%s:%s:%s:%s:%s:%s:%s:%s:%s:%s:%s:%s" % [gate,day_mode,rain,inside,tavern,combat,boss,cave,score_mode,score_combat,playback_mode,festival]
	if signature==last_score_context and score_context_clock<1.0: return
	last_score_context=signature
	score_context_clock=0.0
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
	var actual_combat: bool=combat and score_combat and score_mode not in ["peaceful","ambient"] and playback_mode=="world"
	var festival_score: bool=festival and not actual_combat and playback_mode=="world" and score_mode=="dynamic"
	var next_key: String=("boss:"+gate if boss else "combat") if actual_combat else "festival" if festival_score else "world"
	var hour: int=Time.get_datetime_dict_from_system()["hour"]
	context={"tags":tags,"combat":actual_combat,"boss":boss,"gate":gate,"hour":hour,"rain":rain,"tavern":tavern,"cave":cave,"discovered":discovered,"festival":festival_score}
	discover_event({})
	if music_context_key!=next_key:
		music_context_key=next_key
		if playback_mode=="world": next_track()

static func arrangement_weight(track: Dictionary,previous: Dictionary) -> float:
	var family: String=str(track.get("family",""))
	if family.is_empty() or family=="combat" or previous.is_empty(): return 1.0
	var factor: float=0.28 if family==str(previous.get("family","")) else 1.0
	if str(track.get("form",""))==str(previous.get("form","")): factor*=0.72
	return factor

func next_track() -> void:
	if initial_music_held: return
	if playlist.is_empty() or score_paused or score_mode=="ambient": return
	silence_remaining=0.0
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
	elif playback_mode=="world" and context.get("festival",false):
		options=preload("res://lantern_festival.gd").playlist(options,recent)
	if options.is_empty(): return
	var total: float=0
	var weights: Array=[]
	for track in options:
		var weight: float=1.0
		for tag in track.get("tags",[]):
			if tag in context["tags"]: weight+=4
		if track.get("kind")=="rare": weight*=0.4
		if playback_mode in ["world","focus"] and not context.get("combat",false): weight*=arrangement_weight(track,track_by_id(current_id))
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
	incoming.stream_paused=false
	incoming.stream=stream
	incoming.volume_db=-100.0
	outgoing.stream_paused=false
	incoming.play()
	music=incoming
	fading_music=outgoing
	# Equal-power transition in linear amplitude, independent of bus sliders.
	var start_gain: float=db_to_linear(outgoing.volume_db) if outgoing.playing else 0.0
	var duration: float=0.85 if context.get("combat",false) else 4.0
	music_fade=create_tween()
	music_fade.tween_method(func(t: float):
		incoming.volume_db=POLICY.gain(sin(t*PI*0.5))
		outgoing.volume_db=POLICY.gain(start_gain*cos(t*PI*0.5)),0.0,1.0,duration)
	music_fade.tween_callback(outgoing.stop)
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
	elif setting=="ambient_volume": ambient_volume=clampf(value,0,1)
	elif setting=="wildlife_volume": wildlife_volume=clampf(value,0,1)
	elif setting=="master_volume": master_volume=clampf(value,0,1)
	else: return
	if reward_volume<=0.001 or master_volume<=0.001: stop_level_up()
	_apply_levels()
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","music",music_volume)
	cfg.set_value("audio","steps",step_volume)
	cfg.set_value("audio","combat",combat_volume)
	cfg.set_value("audio","rewards",reward_volume)
	cfg.set_value("audio","ambience",ambient_volume)
	cfg.set_value("audio","wildlife",wildlife_volume)
	cfg.set_value("audio","master",master_volume)
	cfg.set_value("audio","intensity",reward_intensity)
	cfg.save(SETTINGS)

func play_contact(surface: String, speed: float, wetness: float=0.0,weight: float=0.0) -> void:
	if step_volume<=0.001 or speed<0.15: return
	var clips: Array=step_samples.get(surface,[])
	if clips.is_empty():
		surface="dirt"
		clips=step_samples.get(surface,[])
	if clips.is_empty(): return
	var bag: Array=step_bags.get(surface,[])
	if bag.is_empty():
		for i in range(clips.size()): bag.append(i)
		for i in range(bag.size()-1,0,-1):
			var j: int=rng.randi_range(0,i)
			var old_index: int=bag[i]
			bag[i]=bag[j]
			bag[j]=old_index
		if bag.size()>1 and bag[-1]==last_steps.get(surface,-1):
			var first: int=bag[0]
			bag[0]=bag[-1]
			bag[-1]=first
	step_counter=int(bag.pop_back())
	step_bags[surface]=bag
	last_steps[surface]=step_counter
	var voice: AudioStreamPlayer=step_voices[voice_index]
	voice_index=(voice_index+1)%step_voices.size()
	voice.stream=clips[step_counter]
	voice.pitch_scale=rng.randf_range(0.94,1.06)*(1.0-0.045*clampf(weight,0.0,1.0))
	voice.volume_db=POLICY.gain(POLICY.footstep_gain(speed,wetness,weight))
	voice.play()

func _sample(file: String) -> AudioStream:
	if not effect_cache.has(file):
		if not ResourceLoader.exists(ROOT+file): return null
		effect_cache[file]=load(ROOT+file) as AudioStream
	return effect_cache[file]

func play_combat(kind: String,position: Vector3,gain: float=1.0,event_key: String="") -> void:
	if combat_volume<=0.001 or combat_voices.is_empty(): return
	var files: Array=combat_samples.get(kind,[])
	if files.is_empty() or not position.is_finite(): return
	var now: int=Time.get_ticks_msec()
	if not event_key.is_empty():
		if cue_times.has(event_key) and now-int(cue_times[event_key])<1000: return
		if cue_times.size()>=128: cue_times.erase(cue_times.keys()[0])
		cue_times[event_key]=now
	var voice: AudioStreamPlayer3D=combat_voices[combat_voice_index]
	for candidate in combat_voices:
		if not candidate.playing:
			voice=candidate
			break
	combat_voice_index=(combat_voice_index+1)%combat_voices.size()
	voice.stop()
	voice.global_position=position
	voice.stream=_sample(str(files[rng.randi_range(0,files.size()-1)]))
	voice.pitch_scale=rng.randf_range(0.94,1.06)
	voice.volume_db=POLICY.gain(gain*0.68)
	if voice.stream!=null:
		audio_cue_serial+=1
		voice.play()

func play_level_up(events: Array[Dictionary]) -> void:
	if events.is_empty() or reward_volume<=0.001 or master_volume<=0.001 or reward_intensity=="off" or not is_instance_valid(level_voice): return
	var tier: String=LEVEL_AUDIO.tier(events)
	if level_voice.playing: level_voice.stop()
	_start_level_fanfare(tier)

func _start_level_fanfare(tier: String) -> void:
	if reward_volume<=0.001 or master_volume<=0.001 or reward_intensity=="off" or not is_instance_valid(level_voice): return
	var clip: AudioStreamWAV=LEVEL_AUDIO.stream(tier)
	if clip==null: return
	if reward_voice.playing:
		level_deferred=LEVEL_AUDIO.deferred_reward(level_deferred,reward_kind,POLICY.REWARD_PRIORITY)
		reward_voice.stop()
		reward_priority=0
		reward_kind=""
	level_voice.stream=clip
	level_voice.volume_db=POLICY.gain(0.82)
	level_serial+=1
	level_voice.play()

func play_level_spatial(kind: String,position: Vector3,inside: bool,index: int) -> void:
	if reward_volume<=0.001 or master_volume<=0.001 or reward_intensity!="full" or not position.is_finite() or level_spatial.is_empty(): return
	var clip: AudioStreamWAV=LEVEL_AUDIO.stream("glimmer" if inside else kind)
	if clip==null: return
	var voice: AudioStreamPlayer3D=level_spatial[level_spatial_index]
	for candidate in level_spatial:
		if not candidate.playing:
			voice=candidate
			break
	level_spatial_index=(level_spatial_index+1)%level_spatial.size()
	voice.stop()
	voice.global_position=position
	voice.stream=clip
	voice.pitch_scale=1.0+float(index%3)*0.065
	voice.volume_db=POLICY.gain(0.23 if inside else (0.36 if kind=="burst" else 0.27))
	voice.play()

func stop_level_spatial() -> void:
	for voice in level_spatial: voice.stop()

func stop_level_up() -> void:
	stop_level_spatial()
	if is_instance_valid(level_voice): level_voice.stop()
	level_deferred=""

func play_reward(kind: String) -> void:
	if reward_volume<=0.001 or master_volume<=0.001 or reward_intensity=="off" or (kind not in ["sublime","wonder"] and not reward_samples.has(kind)): return
	if is_instance_valid(level_voice) and level_voice.playing:
		level_deferred=LEVEL_AUDIO.deferred_reward(level_deferred,kind,POLICY.REWARD_PRIORITY)
		return
	var priority: int=int(POLICY.REWARD_PRIORITY.get(kind,1))
	if reward_voice.playing and priority<=reward_priority: return
	var stream: AudioStream
	match kind:
		"sublime": stream=preload("res://sublime_fanfare.gd").stream()
		"wonder": stream=preload("res://wonder_chime.gd").stream()
		_: stream=_sample(str(reward_samples[kind]))
	if stream==null: return
	reward_voice.stop()
	reward_priority=priority
	reward_kind=kind
	reward_serial+=1
	reward_voice.stream=stream
	reward_voice.volume_db=POLICY.gain(0.50 if kind=="wonder" else 0.72)
	reward_voice.play()

func set_reward_intensity(value: String) -> void:
	if value not in ["full","quiet","off"]: return
	reward_intensity=value
	if value=="quiet": stop_level_spatial()
	if value=="off":
		stop_level_up()
		reward_voice.stop()
		reward_priority=0
		reward_kind=""
	set_level("reward_volume",reward_volume)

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
	score_silence=true
	silence_remaining=0.0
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
		score_silence=bool(cfg.get_value("score","silence",true))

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
	cfg.set_value("score","silence",score_silence)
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
			last_score_context=""
			if score_mode=="ambient": _stop_score()
			elif not score_paused and (not music.playing or (score_mode=="peaceful" and context.get("combat",false))):
				if score_mode=="peaceful":
					context["combat"]=false
					music_context_key="world"
				next_track()
		"repeat": score_repeat=bool(value)
		"shuffle": score_shuffle=bool(value)
		"combat":
			score_combat=bool(value)
			last_score_context=""
		"silence":
			score_silence=bool(value)
			if not score_silence and silence_remaining>0.0: next_track()
		_: return
	_save_score()

func _stop_score() -> void:
	if is_instance_valid(music_fade): music_fade.kill()
	music.stop()
	fading_music.stop()
	silence_remaining=0.0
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
		music.volume_db=0.0
	elif silence_remaining<=0.0: next_track()

func select_playback(mode: String) -> void:
	if mode not in ["world","focus","playlist"]: return
	playback_mode=mode
	score_paused=false
	last_score_context=""
	if mode!="world": context["combat"]=false
	next_track()

func play_id(id: String) -> void:
	if not eligible(id): return
	playback_mode="manual"
	score_paused=false
	_play_item(track_by_id(id))

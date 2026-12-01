extends AudioStreamPlayer
# Separate, local-only title score. Never touches the world mixer or score ledger.
const TRACK="res://assets/audio/home.mp3"
const PREFS="user://title_audio.cfg"
const POLICY=preload("res://audio_policy.gd")
var enabled: bool=true
var allow_playback: bool=false
var on_title: bool=false
var fade: Tween
var base_gain: float=0.0
var level_duck: float=1.0
var level_duck_target: float=1.0

static func title_gain(master: float,music: float) -> float:
	if not is_finite(master) or not is_finite(music): return 0.0
	return clampf(master,0.0,1.0)*clampf(music,0.0,1.0)*0.75

func configure(allow_audio: bool) -> void:
	allow_playback=allow_audio
	if allow_playback:
		var cfg:=ConfigFile.new()
		if cfg.load(PREFS)==OK: enabled=bool(cfg.get_value("title","enabled",true))
	bus="Master"

func set_level_duck(value: float) -> void:
	level_duck_target=clampf(value,0.0,1.0)

func _set_base(value: float) -> void:
	base_gain=value
	volume_db=POLICY.gain(base_gain*level_duck)

func _process(delta: float) -> void:
	if absf(level_duck-level_duck_target)<0.0001: return
	level_duck=lerpf(level_duck,level_duck_target,POLICY.smooth(delta,0.10 if level_duck_target<level_duck else 0.75))
	_set_base(base_gain)

func _cancel_fade() -> void:
	if is_instance_valid(fade): fade.kill()
	fade=null

func _volume() -> float:
	var cfg:=ConfigFile.new()
	cfg.load("user://audio.cfg")
	return title_gain(float(cfg.get_value("audio","master",0.8)),float(cfg.get_value("audio","music",0.45)))

func enter_title() -> void:
	on_title=true
	if not allow_playback or not enabled or playing: return
	var gain: float=_volume()
	if gain<=0.0: return
	if stream==null:
		if not ResourceLoader.exists(TRACK): return
		var original: AudioStreamMP3=load(TRACK) as AudioStreamMP3
		if original==null: return
		var local_stream: AudioStreamMP3=original.duplicate() as AudioStreamMP3
		local_stream.loop=true
		local_stream.loop_offset=0.0
		stream=local_stream
	_cancel_fade()
	_set_base(0.0)
	play()
	fade=create_tween()
	fade.tween_method(func(t: float): _set_base(t*gain),0.0,1.0,1.2)

func set_enabled(value: bool) -> void:
	enabled=value
	if allow_playback:
		var cfg:=ConfigFile.new()
		cfg.set_value("title","enabled",enabled)
		cfg.save(PREFS)
	if enabled and on_title: enter_title()
	elif not enabled:
		_cancel_fade()
		stop()

func leave_title() -> void:
	on_title=false
	_cancel_fade()
	if playing:
		var initial: float=base_gain
		fade=create_tween()
		fade.tween_method(func(t: float): _set_base(initial*(1.0-t)),0.0,1.0,0.55)
		await fade.finished
	stop()

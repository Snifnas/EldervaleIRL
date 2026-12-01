extends Node3D
const POLICY=preload("res://audio_policy.gd")
const ROOT="res://assets/audio/"
const KINDS=["wind","rain","river","fountain","birds","crickets","hearth","cave"]
var voices: Dictionary={}
var levels: Dictionary={}
var targets: Dictionary={}
var room_kind: String=""
var bus_name: String=""
var loaded: bool=false

func configure(files: Dictionary,bus: String) -> void:
	bus_name=bus
	for kind in KINDS:
		var file: String=str(files.get(kind,""))
		if file.is_empty() or not ResourceLoader.exists(ROOT+file): continue
		var asset: AudioStreamWAV=load(ROOT+file) as AudioStreamWAV
		if asset==null: continue
		var stream: AudioStreamWAV=asset.duplicate() as AudioStreamWAV
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		var voice: Node
		if kind in ["river","fountain","birds","crickets"]:
			var spatial:=AudioStreamPlayer3D.new()
			spatial.unit_size=8.0 if kind in ["river","fountain"] else 12.0
			spatial.max_distance=38.0
			spatial.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			voice=spatial
		else: voice=AudioStreamPlayer.new()
		voice.set("stream",stream)
		voice.set("bus",bus)
		voice.set("volume_db",-100.0)
		add_child(voice)
		voices[kind]=voice
		levels[kind]=0.0
		targets[kind]=0.0
	loaded=not voices.is_empty()

func sample(gate: String,daylight: float,rain: float,wind: float,kind: String,listener: Vector3,river: Vector3,fountain: Variant,volume: float) -> void:
	room_kind=kind
	var mix: Dictionary=POLICY.ambience(gate,daylight,rain,wind,kind)
	var outside: float=mix["water"]
	for cue in KINDS:
		targets[cue]=float(mix.get(cue,0.0))*volume*0.56
	targets["river"]=outside*volume*0.52*(1.0-smoothstep(3.0,28.0,listener.distance_to(river)))
	targets["fountain"]=outside*volume*0.42*(1.0-smoothstep(2.0,19.0,listener.distance_to(fountain))) if fountain is Vector3 else 0.0
	# Source position changes only on the 5 Hz environment sample.
	if voices.has("river"): voices["river"].global_position=river
	if voices.has("fountain") and fountain is Vector3: voices["fountain"].global_position=fountain
	for cue in ["birds","crickets"]:
		if voices.has(cue):
			var anchor:=Vector3(floorf(listener.x/12.0)*12.0+6.0,listener.y+2.8,floorf(listener.z/12.0)*12.0+6.0)
			var wanted: Vector3=anchor+Vector3(3.5,0,0) if cue=="birds" else anchor-Vector3(2.0,2.0,1.0)
			var previous: Vector3=voices[cue].global_position
			voices[cue].global_position=previous.lerp(wanted,0.30) if voices[cue].playing else wanted

func _process(dt: float) -> void:
	var weight: float=POLICY.smooth(dt,0.65)
	for kind in voices:
		var voice: Node=voices[kind]
		var current: float=lerpf(float(levels[kind]),float(targets[kind]),weight)
		levels[kind]=current
		if current>0.001:
			if not voice.get("playing"): voice.call("play")
			voice.set("volume_db",POLICY.gain(current))
		elif voice.get("playing"):
			voice.call("stop")
			voice.set("volume_db",-100.0)

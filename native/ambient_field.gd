extends Node3D
const POLICY=preload("res://audio_policy.gd")
const ROOT="res://assets/audio/"
const KINDS=["wind","rain","river","fountain","hearth","cave"]
const WILDLIFE=["birds","owl","insects"]
var voices: Dictionary={}
var levels: Dictionary={}
var targets: Dictionary={}
var room_kind: String=""
var hearth_anchor:=Vector3.INF
var bus_name: String=""
var loaded: bool=false
var animal: AudioStreamPlayer3D
var wildlife_clips: Dictionary={}
var activity: Dictionary={}
var anchors:=PackedVector3Array()
var listener_position:=Vector3.ZERO
var wildlife_clock: float=12.0
var last_file: String=""
var active_kind: String=""
var animal_gain: float=0.0
var wildlife_volume: float=1.0
var rng:=RandomNumberGenerator.new()

func configure(files: Dictionary,bus: String,animal_bus: String="Master") -> void:
	rng.randomize()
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
		if kind in ["river","fountain","hearth"]:
			var spatial:=AudioStreamPlayer3D.new()
			spatial.unit_size=2.8 if kind=="hearth" else 1.8 if kind=="fountain" else 8.0
			spatial.max_distance=12.0 if kind=="hearth" else 10.0 if kind=="fountain" else 38.0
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
	# The previous synthetic chirp and cricket loops are deliberately never loaded.
	for kind in WILDLIFE:
		var clips: Array[Dictionary]=[]
		for i in range(12):
			var file: String="wildlife/"+kind+"-"+str(i)+".ogg"
			if not ResourceLoader.exists(ROOT+file): continue
			var stream: AudioStreamOggVorbis=load(ROOT+file) as AudioStreamOggVorbis
			if stream==null: continue
			stream=stream.duplicate() as AudioStreamOggVorbis
			stream.loop=false
			clips.append({"file":file,"stream":stream})
		wildlife_clips[kind]=clips
	animal=AudioStreamPlayer3D.new()
	animal.unit_size=7.0
	animal.max_distance=38.0
	animal.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	animal.attenuation_filter_cutoff_hz=4500.0
	animal.attenuation_filter_db=-12.0
	animal.bus=animal_bus
	animal.volume_db=-100.0
	add_child(animal)
	loaded=not voices.is_empty()

func sample(gate: String,daylight: float,rain: float,wind: float,kind: String,listener: Vector3,river: Vector3,fountain: Variant,volume: float,tree_points: PackedVector3Array=PackedVector3Array(),fires: PackedVector3Array=PackedVector3Array(),regional_mix: Vector3=Vector3.ONE) -> void:
	if room_kind!=kind: transition(kind)
	room_kind=kind
	var mix: Dictionary=POLICY.ambience(gate,daylight,rain,wind,kind)
	if kind.is_empty():
		mix["wind"]=float(mix["wind"])*clampf(regional_mix.x,0.0,1.3)
		mix["birds"]=float(mix["birds"])*clampf(regional_mix.y,0.0,1.0)
		mix["crickets"]=float(mix["crickets"])*clampf(regional_mix.z,0.0,1.0)
	var outside: float=mix["water"]
	for cue in KINDS:
		targets[cue]=float(mix.get(cue,0.0))*volume*0.56
	targets["river"]=(outside if kind.is_empty() else 0.0)*volume*0.52*(1.0-smoothstep(3.0,28.0,listener.distance_to(river)))
	targets["fountain"]=outside*volume*0.12*(1.0-smoothstep(1.2,8.0,listener.distance_to(fountain))) if fountain is Vector3 and kind.is_empty() else 0.0
	var fire: Vector3=POLICY.nearest_hearth(listener,fires,hearth_anchor)
	if fire.is_finite() and not kind.is_empty() and voices.has("hearth"):
		targets["hearth"]=0.24*volume*(1.0-smoothstep(4.0,10.0,listener.distance_to(fire)))
		if fire!=hearth_anchor:
			_silence("hearth")
			hearth_anchor=fire
			voices["hearth"].global_position=fire
	else:
		targets["hearth"]=0.0
	# Source position changes only on the 5 Hz environment sample.
	if voices.has("river"): voices["river"].global_position=river
	if voices.has("fountain") and fountain is Vector3: voices["fountain"].global_position=fountain
	listener_position=listener
	anchors=tree_points
	var quiet: float=0.0 if not kind.is_empty() or rain>0.65 else 1.0-clampf(wind,0.0,1.0)*0.60
	activity={"birds":float(mix["birds"])*quiet,"owl":(1.0-smoothstep(0.1,0.4,daylight))*quiet*(0.62 if gate in ["briarwood","verdant","amber"] else 0.25)*clampf(regional_mix.y,0.0,1.0),"insects":float(mix["crickets"])*quiet*0.55}
	for cue in WILDLIFE: targets[cue]=activity[cue]

func _silence(kind: String) -> void:
	if not voices.has(kind): return
	voices[kind].set("volume_db",-100.0)
	voices[kind].call("stop")
	levels[kind]=0.0

func transition(kind: String) -> void:
	room_kind=kind
	hearth_anchor=Vector3.INF
	for cue in KINDS: targets[cue]=0.0
	for cue in ["river","fountain","hearth","cave"]: _silence(cue)
	if is_instance_valid(animal):
		animal.stop()
		animal.volume_db=-100.0
	animal_gain=0.0
	active_kind=""
	anchors.clear()
	activity.clear()
	wildlife_clock=8.0

func _start_wildlife() -> void:
	if not room_kind.is_empty(): return
	if not is_instance_valid(animal) or animal.playing or anchors.is_empty() or wildlife_volume<=0.001: return
	var options: Array[String]=[]
	for kind in WILDLIFE:
		if float(activity.get(kind,0.0))>0.12 and not wildlife_clips.get(kind,[]).is_empty(): options.append(kind)
	if options.is_empty(): return
	var cue: String=options[rng.randi_range(0,options.size()-1)]
	var clips: Array=wildlife_clips[cue]
	var choice: Array=clips.filter(func(clip: Dictionary): return clip["file"]!=last_file)
	if choice.is_empty(): choice=clips
	var item: Dictionary=choice[rng.randi_range(0,choice.size()-1)]
	var point: Vector3=anchors[rng.randi_range(0,anchors.size()-1)]
	if cue=="insects": point.y-=2.7
	animal.global_position=point
	last_file=item["file"]
	active_kind=cue
	animal.stream=item["stream"]
	animal.pitch_scale=rng.randf_range(0.97,1.03)
	animal_gain=0.0
	animal.volume_db=-100.0
	animal.play()
	wildlife_clock=animal.stream.get_length()/animal.pitch_scale+POLICY.wildlife_interval(cue,float(activity[cue]),rng.randf())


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

	if not is_instance_valid(animal): return
	if animal.playing:
		var level: float=float(activity.get(active_kind,0.0))
		var goal: float=0.32*level if wildlife_volume>0.001 and animal.global_position.distance_to(listener_position)<38.0 else 0.0
		animal_gain=lerpf(animal_gain,goal,POLICY.smooth(dt,0.35))
		animal.volume_db=POLICY.gain(animal_gain)
		if goal<=0.001 and animal_gain<0.003: animal.stop()
	wildlife_clock=maxf(0.0,wildlife_clock-dt)
	if wildlife_clock<=0.0 and not animal.playing:
		wildlife_clock=8.0
		_start_wildlife()

extends Node
# Foot strikes are derived from sampled animated foot-bone trajectories, not a
# stride timer. The playback cursor is the single source of phase truth.
signal contact(position: Vector3, speed: float, foot: String)
const SAMPLES: int=120
var rig: Skeleton3D
var animation: AnimationPlayer
var phases: Dictionary={}
var feet: Dictionary={}
var previous_clip: StringName=&""
var previous_position: float=0.0
var active_speed: float=0.0
var motion_source: Node

func bind_rig(skeleton: Skeleton3D, player: AnimationPlayer, clips: Dictionary) -> void:
	rig=skeleton
	animation=player
	motion_source=null
	phases.clear()
	feet.clear()
	reset()
	if rig==null or animation==null: return
	for side in ["left","right"]:
		var names: Array=["foot_l","Foot.L","LeftFoot","Left_Foot"] if side=="left" else ["foot_r","Foot.R","RightFoot","Right_Foot"]
		for name in names:
			var idx: int=rig.find_bone(name)
			if idx>=0:
				feet[side]=idx
				break
	if feet.size()!=2: return
	var old_clip: StringName=animation.current_animation
	var old_position: float=animation.current_animation_position if not old_clip.is_empty() else 0.0
	var old_speed: float=animation.speed_scale
	for mode in ["walk","run"]:
		var clip: StringName=clips.get(mode,&"")
		if clip.is_empty(): continue
		var anim: Animation=animation.get_animation(clip)
		if anim==null or anim.length<=0.1: continue
		var tracks: Dictionary={"left":[],"right":[]}
		animation.play(clip,0.0)
		for i in range(SAMPLES):
			animation.seek(anim.length*float(i)/SAMPLES,true)
			rig.force_update_all_bone_transforms()
			for side in feet:
				var pos: Vector3=rig.to_global(rig.get_bone_global_pose(int(feet[side])).origin)
				tracks[side].append(pos.y)
		var events: Array[Dictionary]=[]
		for side in feet:
			var fraction: float=landing_phase(tracks[side])
			if fraction>=0.0:
				events.append({"foot":side,"time":fraction*anim.length})
		if events.size()==2:
			events.sort_custom(func(a: Dictionary,b: Dictionary): return float(a["time"])<float(b["time"]))
			phases[clip]=events
	if not old_clip.is_empty():
		animation.play(old_clip,0.0)
		animation.seek(old_position,true)
	animation.speed_scale=old_speed
	process_priority=60

static func landing_phase(values: Array) -> float:
	if values.size()<8: return -1.0
	var lo: float=INF
	var hi: float=-INF
	for value in values:
		lo=minf(lo,float(value))
		hi=maxf(hi,float(value))
	if hi-lo<0.004: return -1.0
	# Descending crossing into the lowest 18% of the foot swing;
	# unlike a minimum, this identifies landing before the stance plateau.
	var threshold: float=lo+(hi-lo)*0.18
	var best: float=-1.0
	var best_score: float=-INF
	for i in range(values.size()):
		var prev: float=float(values[posmod(i-1,values.size())])
		var now: float=float(values[i])
		if prev<=threshold or now>threshold: continue
		var low_count: int=0
		for k in range(1,7):
			if float(values[(i+k)%values.size()])<=lo+(hi-lo)*0.30:
				low_count+=1
		var score: float=float(low_count)+(prev-now)/(hi-lo)
		if score>best_score:
			best_score=score
			best=fposmod(float(i-1)+(prev-threshold)/maxf(prev-now,0.000001),float(values.size()))/float(values.size())
	return best

static func crossed(previous: float,current: float,event_time: float) -> bool:
	if is_equal_approx(previous,current): return false
	if current>previous: return event_time>previous and event_time<=current
	return event_time>previous or event_time<=current

func reset() -> void:
	previous_clip=&""
	previous_position=0.0
	active_speed=0.0

func _process(_delta: float) -> void:
	if not is_instance_valid(animation) or not is_instance_valid(rig) or active_speed<0.15:
		previous_clip=&""
		return
	var cursor: Dictionary=motion_source.call("motion_cursor") if is_instance_valid(motion_source) else {}
	var clip: StringName=cursor["clip"] if not cursor.is_empty() else animation.current_animation
	if not phases.has(clip):
		previous_clip=&""
		return
	var now: float=float(cursor["position"]) if not cursor.is_empty() else animation.current_animation_position
	if clip!=previous_clip:
		previous_clip=clip
		previous_position=now
		return
	for event in phases[clip]:
		if crossed(previous_position,now,float(event["time"])):
			var side: String=str(event["foot"])
			var position: Vector3=rig.to_global(rig.get_bone_global_pose(int(feet[side])).origin)
			contact.emit(position,active_speed,side)
	previous_position=now

extends RefCounted
const CUES=preload("res://level_up_audio.gd")
const POLICY=preload("res://audio_policy.gd")

static func run() -> String:
	var events: Array[Dictionary]=[{"tier":"normal"},{"tier":"elite"},{"tier":"major"}]
	if CUES.tier(events)!="elite": return "LV4 tier selection"
	events.append({"tier":"mastery"})
	if CUES.tier(events)!="mastery": return "LV4 mastery selection"
	var lengths: Dictionary={"normal":2.55,"milestone":2.95,"major":3.18,"elite":3.38,"mastery":4.15,"launch":0.55,"burst":0.82,"glimmer":0.70}
	for kind in lengths:
		var clip: AudioStreamWAV=CUES.stream(kind)
		if clip==null or clip.mix_rate!=24000 or absf(clip.get_length()-float(lengths[kind]))>0.02 or clip.loop_mode!=AudioStreamWAV.LOOP_DISABLED: return "LV4 missing or invalid clip: "+kind
		var data: PackedByteArray=clip.data
		if data.is_empty() or clip.format!=AudioStreamWAV.FORMAT_16_BITS: return "LV4 requires 16-bit PCM cue: "+kind
		var peak: int=0
		for i in range(0,data.size()-1,16):
			peak=maxi(peak,absi(data.decode_s16(i)))
		if peak<2000 or peak>30000: return "LV4 clipping or silent clip: "+kind
	if CUES.duck(true,"full",0.8,0.6)!=0.40 or CUES.duck(true,"quiet",0.8,0.6)!=0.72 or CUES.duck(true,"off",0.8,0.6)!=1.0 or CUES.duck(true,"full",0.0,0.6)!=1.0 or CUES.duck(false,"full",0.8,0.6)!=1.0: return "LV4 duck policy"
	if CUES.deferred_reward("","level",POLICY.REWARD_PRIORITY)!="" or CUES.deferred_reward("","quest",POLICY.REWARD_PRIORITY)!="quest" or CUES.deferred_reward("quest","boss",POLICY.REWARD_PRIORITY)!="boss" or CUES.deferred_reward("boss","daily",POLICY.REWARD_PRIORITY)!="boss": return "LV4 reward arbitration"
	return ""

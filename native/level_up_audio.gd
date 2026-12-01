extends RefCounted
# Original, committed WAV assets, reproducible by native/tools/level-up-audio.mjs.
const ROOT="res://assets/audio/level-up/"
const TIERS=["normal","milestone","major","elite","mastery"]
const SPATIAL=["launch","burst","glimmer"]
static var _cache: Dictionary={}

static func tier(events: Array[Dictionary]) -> String:
	var highest: int=0
	for event in events:
		highest=maxi(highest,TIERS.find(str(event.get("tier","normal"))))
	return TIERS[highest]

static func stream(kind: String) -> AudioStreamWAV:
	if kind not in TIERS and kind not in SPATIAL: return null
	if not _cache.has(kind):
		var path: String=ROOT+kind+".wav"
		if not ResourceLoader.exists(path): return null
		var clip: AudioStreamWAV=load(path) as AudioStreamWAV
		if clip==null: return null
		_cache[kind]=clip
	return _cache[kind] as AudioStreamWAV

static func warm() -> void:
	for kind in TIERS+SPATIAL: stream(kind)

static func duck(active: bool,intensity: String,master: float,rewards: float) -> float:
	if not active or master<=0.001 or rewards<=0.001 or intensity=="off": return 1.0
	return 0.72 if intensity=="quiet" else 0.40

static func deferred_reward(existing: String,incoming: String,priorities: Dictionary) -> String:
	# Common completion cues are already represented by the fanfare.
	if incoming=="level" or int(priorities.get(incoming,0))<6: return existing
	return incoming if int(priorities.get(incoming,0))>int(priorities.get(existing,0)) else existing

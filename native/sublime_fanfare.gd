extends RefCounted
# Original restrained bell / soft pad cadence, synthesized once and cached.
const RATE=24000
static var _clip: AudioStreamWAV

static func stream() -> AudioStreamWAV:
	if _clip!=null: return _clip
	var notes: Array=[[0.0,261.626],[0.20,329.628],[0.40,392.0],[0.66,523.251],[0.92,587.33],[1.10,659.255]]
	var samples:=PackedByteArray()
	var count: int=int(RATE*2.85)
	samples.resize(count*2)
	for i in range(count):
		var t: float=float(i)/RATE
		var sample: float=0.0
		for note in notes:
			var age: float=t-float(note[0])
			if age<0.0 or age>1.55: continue
			var envelope: float=minf(1.0,age/0.025)*exp(-age*2.65)*minf(1.0,(1.55-age)/0.28)
			var hz: float=note[1]
			sample+=envelope*(sin(TAU*hz*age)+0.19*sin(TAU*hz*2.01*age)+0.06*sin(TAU*hz*3.97*age))*0.105
		samples.encode_s16(i*2,roundi(clampf(sample,-0.75,0.75)*32767.0))
	_clip=AudioStreamWAV.new()
	_clip.format=AudioStreamWAV.FORMAT_16_BITS
	_clip.mix_rate=RATE
	_clip.stereo=false
	_clip.data=samples
	return _clip

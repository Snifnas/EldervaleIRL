extends RefCounted
# Original short, soft bell pair. Lazy generation, mono, cached for reuse.
const RATE=24000
static var _clip: AudioStreamWAV
static func stream() -> AudioStreamWAV:
	if _clip!=null: return _clip
	var count: int=int(RATE*1.15)
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		var t: float=float(i)/RATE
		var value: float=0.0
		for note in [[0.0,523.251],[0.18,783.991]]:
			var age: float=t-float(note[0])
			if age<0.0: continue
			var hz: float=note[1]
			var env: float=minf(1.0,age/0.04)*exp(-age*4.2)*clampf((1.15-t)/0.22,0.0,1.0)
			value+=env*(sin(TAU*hz*age)+0.13*sin(TAU*hz*2.013*age))*0.16
		bytes.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
	_clip=AudioStreamWAV.new()
	_clip.format=AudioStreamWAV.FORMAT_16_BITS
	_clip.mix_rate=RATE
	_clip.stereo=false
	_clip.data=bytes
	return _clip

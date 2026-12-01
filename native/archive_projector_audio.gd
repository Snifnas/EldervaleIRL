extends RefCounted
const RATE: int=22050
const SECONDS: int=4
static var cached: AudioStreamWAV

static func stream() -> AudioStreamWAV:
	if cached!=null: return cached
	var count: int=RATE*SECONDS
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	# Integer frequencies and periodic noise components guarantee a seamless boundary.
	# Very soft low motor rumble and shutter flutter, deliberately no high chirps.
	for i in range(count):
		var t: float=float(i)/float(RATE)
		var pulse: float=pow(0.5+0.5*cos(TAU*24.0*t),8.0)
		var texture: float=0.0
		for j in range(8):
			var freq: float=73.0+float(j)*37.0
			texture+=sin(TAU*freq*t+float(j*j)*0.43)
		texture*=0.125
		var value: float=0.11*sin(TAU*48.0*t)+0.035*sin(TAU*96.0*t)+0.08*texture*(0.30+0.70*pulse)+0.018*pulse*sin(TAU*312.0*t)
		bytes.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=RATE
	audio.stereo=false
	audio.data=bytes
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_begin=0
	audio.loop_end=count
	cached=audio
	return cached

extends RefCounted
# Small periodic volume shared by the sky and local atmospheric effects.
# Original deterministic noise: no downloaded assets or asynchronous creation.
const EDGE: int=32
static var cached: ImageTexture3D

static func _lattice(p: Vector3i,period: int,seed: int) -> float:
	var x: int=posmod(p.x,period)
	var y: int=posmod(p.y,period)
	var z: int=posmod(p.z,period)
	var h: int=posmod(x*73856093 ^ y*19349663 ^ z*83492791 ^ seed*2654435761,2147483647)
	h=posmod(h*48271,2147483647)
	return float(h)/2147483647.0

static func periodic_noise(p: Vector3,period: int,seed: int) -> float:
	var q:=p*float(period)
	var cell:=Vector3i(q.floor())
	var f: Vector3=q-q.floor()
	f=f*f*(Vector3.ONE*3.0-f*2.0)
	var a: float=lerpf(_lattice(cell,period,seed),_lattice(cell+Vector3i(1,0,0),period,seed),f.x)
	var b: float=lerpf(_lattice(cell+Vector3i(0,1,0),period,seed),_lattice(cell+Vector3i(1,1,0),period,seed),f.x)
	var c: float=lerpf(_lattice(cell+Vector3i(0,0,1),period,seed),_lattice(cell+Vector3i(1,0,1),period,seed),f.x)
	var d: float=lerpf(_lattice(cell+Vector3i(0,1,1),period,seed),_lattice(cell+Vector3i(1,1,1),period,seed),f.x)
	return lerpf(lerpf(a,b,f.y),lerpf(c,d,f.y),f.z)

static func texture() -> ImageTexture3D:
	if cached!=null: return cached
	var images: Array[Image]=[]
	for z in range(EDGE):
		var bytes:=PackedByteArray()
		bytes.resize(EDGE*EDGE*4)
		for y in range(EDGE):
			for x in range(EDGE):
				var p:=Vector3(x,y,z)/float(EDGE)
				var broad: float=periodic_noise(p,4,11)*0.63+periodic_noise(p,8,7)*0.26+periodic_noise(p,16,5)*0.11
				var detail: float=periodic_noise(p,8,23)*0.64+periodic_noise(p,16,29)*0.36
				var warp: float=periodic_noise(p,4,47)
				var off: int=(y*EDGE+x)*4
				bytes[off]=roundi(broad*255)
				bytes[off+1]=roundi(detail*255)
				bytes[off+2]=roundi(warp*255)
				bytes[off+3]=255
		images.append(Image.create_from_data(EDGE,EDGE,false,Image.FORMAT_RGBA8,bytes))
	var tex:=ImageTexture3D.new()
	if tex.create(Image.FORMAT_RGBA8,EDGE,EDGE,EDGE,false,images)!=OK: return null
	cached=tex
	return cached

static func smoke_budget(quality: String) -> int:
	match quality:
		"high": return 2
		"ultra": return 3
		"cinematic": return 4
	return 0

static func mist_density(kind: String,gold: float,day: float,quality: String,inside: bool) -> float:
	if inside or quality not in ["high","ultra","cinematic"]: return 0.0
	match kind:
		"fog": return 0.031
		"rain","snow": return 0.009
		"cloudy": return 0.003+gold*0.006
		"clear": return gold*0.008*smoothstep(0.10,0.42,day)
	return 0.0

extends RefCounted
## AE3: reserved western terrain, deliberately not a gameplay surface.
## Every chunk uses the same global lattice and triangulation. No full annex
## height buffer, no scene nodes until the existing streaming queue requests one.
const STEP: float = 0.4375
const MIN_X: float = -191.625
const MAX_X: float = -98.0
const MIN_Z: float = -98.0
const MAX_Z: float = 98.0
const NX: int = 214
const NZ: int = 448
const LANDING := Vector2(-110.0,32.5)
const PAD_Y: float = 1.8
const CHUNK: float = 16.0
var legacy: RefCounted
var ready: bool = false
# Bounded per-world exact lattice memoization (96,535 doubles + validity bytes).
var height_cache:=PackedFloat64Array()
var height_valid:=PackedByteArray()
var cache_hits: int=0
var cache_misses: int=0

func configure(field: RefCounted, definition: Dictionary) -> bool:
	legacy = field
	ready = false
	height_cache.clear()
	height_valid.clear()
	cache_hits=0
	cache_misses=0
	if legacy == null or not legacy.get("ready"): return false
	if not is_equal_approx(float(legacy.get("edge")),98.0) or not is_equal_approx(float(legacy.get("step")),STEP): return false
	if definition.get("state") != "reserved" or definition.get("layer") != "surface": return false
	var terrain: Dictionary = definition.get("terrain",{})
	if terrain.get("revision") != 1 or terrain.get("bounds") != [MIN_X,MIN_Z,MAX_X,MAX_Z] or terrain.get("step") != STEP: return false
	if terrain.get("landing") != [LANDING.x,LANDING.y] or terrain.get("landingHeight") != PAD_Y: return false
	height_cache.resize((NX+1)*(NZ+1))
	height_valid.resize(height_cache.size())
	height_valid.fill(0)
	ready = true
	return true

func contains(p: Vector2) -> bool:
	return ready and p.is_finite() and p.x >= MIN_X and p.x <= MAX_X and p.y >= MIN_Z and p.y <= MAX_Z

static func creek_x(z: float) -> float:
	return -157.0 + 5.0*sin(z*0.043) + 2.0*sin(z*0.091)

static func creek_weight(p: Vector2) -> float:
	var d: float = (p.x-creek_x(p.y))/4.5
	return exp(-d*d)

static func hill(p: Vector2, c: Vector2, extent: Vector2, amplitude: float) -> float:
	var d: Vector2 = (p-c)/extent
	return amplitude*exp(-d.length_squared())

func sample_vertex(p: Vector2) -> float:
	# Continue the existing west edge at its exact refined height. Blend
	# to the new land over 12m without touching any legacy vertex.
	var seam_distance: float = MAX_X-p.x
	if seam_distance <= 0.0: return float(legacy.call("height",MAX_X,p.y))
	var rise: float = 1.7 + 0.7*sin(p.y*0.038+p.x*0.029) + 0.32*cos(p.x*0.14-p.y*0.083)
	rise += hill(p,Vector2(-178,-65),Vector2(24,30),7.2)
	rise += hill(p,Vector2(-174,65),Vector2(26,27),5.8)
	rise += hill(p,Vector2(-130,-40),Vector2(22,28),3.7)
	rise -= hill(p,Vector2(-134,48),Vector2(21,25),1.0)
	rise -= 2.15*creek_weight(p)
	rise += 0.055*sin(p.x*0.9+p.y*0.6)*cos(p.y*0.8)
	# Future Rookgate landing: level central 4m radius, smoothly blended apron.
	var pad: float = 1.0-smoothstep(4.0,10.0,p.distance_to(LANDING))
	rise = lerpf(rise,PAD_Y,pad)
	var blend: float = smoothstep(0.0,12.0,seam_distance)
	# Keep the landing exactly level including its eastern edge.
	blend = maxf(blend,pad)
	if blend >= 1.0: return rise
	return lerpf(float(legacy.call("height",MAX_X,p.y)),rise,blend)

func point(i: int,j: int) -> Vector2:
	return Vector2(MIN_X+float(i)*STEP,MIN_Z+float(j)*STEP)

func grid_height(i: int,j: int) -> float:
	var x: int=clampi(i,0,NX)
	var z: int=clampi(j,0,NZ)
	if height_valid.is_empty(): return sample_vertex(point(x,z))
	var index: int=z*(NX+1)+x
	if height_valid[index]!=0:
		cache_hits+=1
		return height_cache[index]
	var value: float=sample_vertex(point(x,z))
	height_cache[index]=value
	height_valid[index]=1
	cache_misses+=1
	return value

func height(p: Vector2) -> float:
	if not contains(p): return NAN
	var u: float = (p.x-MIN_X)/STEP
	var v: float = (p.y-MIN_Z)/STEP
	var i: int = clampi(floori(u),0,NX-1)
	var j: int = clampi(floori(v),0,NZ-1)
	var fx: float = u-i
	var fz: float = v-j
	var a: float = grid_height(i,j)
	var b: float = grid_height(i+1,j)
	var c: float = grid_height(i,j+1)
	var d: float = grid_height(i+1,j+1)
	return a+(b-a)*fx+(d-b)*fz if fx>=fz else a+(c-a)*fz+(d-c)*fx

func normal_at(i: int,j: int) -> Vector3:
	var p: Vector2 = point(i,j)
	if i == NX: return legacy.call("normal_at",MAX_X,p.y)
	var left: int = maxi(0,i-1)
	var right: int = mini(NX,i+1)
	var low: int = maxi(0,j-1)
	var high: int = mini(NZ,j+1)
	var dx: float = (grid_height(right,j)-grid_height(left,j))/(float(right-left)*STEP)
	var dz: float = (grid_height(i,high)-grid_height(i,low))/(float(high-low)*STEP)
	return Vector3(-dx,1.0,-dz).normalized()

# Prospective geometric eligibility only. Gate and collision authorization
# deliberately remains in source_world; nothing here unlocks a player route.
func candidate_walkable(p: Vector2) -> bool:
	if not contains(p) or p.x < MIN_X+STEP or p.x > MAX_X-STEP or absf(p.y)>MAX_Z-STEP: return false
	var i: int = clampi(floori((p.x-MIN_X)/STEP),0,NX-1)
	var j: int = clampi(floori((p.y-MIN_Z)/STEP),0,NZ-1)
	var a: float = grid_height(i,j)
	var b: float = grid_height(i+1,j)
	var c: float = grid_height(i,j+1)
	var d: float = grid_height(i+1,j+1)
	var g1: float = Vector2(b-a,d-b).length()/STEP
	var g2: float = Vector2(d-c,c-a).length()/STEP
	return maxf(g1,g2) <= 0.35

static func first_quad(bound: float,origin: float,count: int) -> int:
	# Assign a quad to the 16m cell containing its centre. No cut vertices,
	# duplicate triangles or independently rounded chunk boundaries.
	return clampi(ceili((bound-origin)/STEP-0.5),0,count)

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not ready: return out
	for z in range(floori(MIN_Z/CHUNK),ceili(MAX_Z/CHUNK)):
		for x in range(floori(MIN_X/CHUNK),ceili(MAX_X/CHUNK)):
			var i0: int = first_quad(x*CHUNK,MIN_X,NX)
			var i1: int = first_quad((x+1)*CHUNK,MIN_X,NX)
			var j0: int = first_quad(z*CHUNK,MIN_Z,NZ)
			var j1: int = first_quad((z+1)*CHUNK,MIN_Z,NZ)
			if i1<=i0 or j1<=j0: continue
			out.append({"key":"ae3_west_%d_%d"%[x,z],"x":x,"z":z,"kind":"ground","annex":true,"i0":i0,"i1":i1,"j0":j0,"j1":j1,"triangles":2*(i1-i0)*(j1-j0)})
	return out

func mesh_arrays(record: Dictionary) -> Array:
	var i0: int = record.i0
	var i1: int = record.i1
	var j0: int = record.j0
	var j1: int = record.j1
	var width: int = i1-i0+1
	var count: int = width*(j1-j0+1)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(count)
	normals.resize(count)
	colors.resize(count)
	uv.resize(count)
	uv2.resize(count)
	indices.resize(int(record.triangles)*3)
	# One sample per vertex plus a one-vertex halo, shared for finite differences.
	# No persistent chunk height cache or per-quad temporary allocations.
	var halo_i: int = maxi(0,i0-1)
	var halo_j: int = maxi(0,j0-1)
	var halo_right: int = mini(NX,i1+1)
	var halo_top: int = mini(NZ,j1+1)
	var halo_width: int = halo_right-halo_i+1
	var samples := PackedFloat32Array()
	samples.resize(halo_width*(halo_top-halo_j+1))
	for j in range(halo_j,halo_top+1):
		for i in range(halo_i,halo_right+1):
			samples[(j-halo_j)*halo_width+i-halo_i] = grid_height(i,j)
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var k: int = (j-j0)*width+i-i0
			var p: Vector2 = point(i,j)
			var h: int = (j-halo_j)*halo_width+i-halo_i
			vertices[k] = Vector3(p.x,samples[h],p.y)
			if i==NX:
				normals[k] = legacy.call("normal_at",MAX_X,p.y)
			else:
				var left: int = maxi(0,i-1)-i
				var right: int = mini(NX,i+1)-i
				var low: int = maxi(0,j-1)-j
				var high: int = mini(NZ,j+1)-j
				var dx: float = (samples[h+right]-samples[h+left])/(float(right-left)*STEP)
				var dz: float = (samples[h+high*halo_width]-samples[h+low*halo_width])/(float(high-low)*STEP)
				normals[k] = Vector3(-dx,1.0,-dz).normalized()
			var tint: float = 0.5+0.5*sin(p.x*0.16+p.y*0.11)*cos(p.y*0.13)
			colors[k] = Color("#78865b").lerp(Color("#9a9c70"),tint).lerp(Color("#796d56"),creek_weight(p)*0.45)
			uv[k] = p*0.35
			uv2[k] = Vector2(0.0,1.0)
	var offset: int = 0
	for j in range(j1-j0):
		for i in range(i1-i0):
			var a: int = j*width+i
			var b: int = a+1
			var c: int = a+width
			var d: int = c+1
			# Godot clockwise winding, SW–NE diagonal matches height().
			indices[offset] = a
			indices[offset+1] = b
			indices[offset+2] = d
			indices[offset+3] = a
			indices[offset+4] = d
			indices[offset+5] = c
			offset += 6
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

extends RefCounted
# Only vertical, explicitly tagged architectural glass participates.
const GLASS_LAYER: int=128
const WORLD_MASK: int=1048575
const RANGE: float=8.0

static func is_pane(id: float,n: Vector3) -> bool:
	return is_equal_approx(id,14.0) and absf(n.y)<0.30

# Preserve opaque geometry, normals, vertex colours and semantic UVs.
# Glass gets a compact mesh and dedicated reflection layer.
static func partition(arrays: Array) -> Dictionary:
	var p: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var opaque:=PackedInt32Array()
	var gp:=PackedVector3Array()
	var gn:=PackedVector3Array()
	var gc:=PackedColorArray()
	var guv:=PackedVector2Array()
	var gt:=PackedVector2Array()
	var grouped: Dictionary={}
	for i in range(0,p.size(),3):
		if not is_pane(tags[i].x,n[i]):
			opaque.append(i)
			opaque.append(i+1)
			opaque.append(i+2)
			continue
		for j in range(i,i+3):
			gp.append(p[j])
			gn.append(n[j])
			gc.append(c[j])
			guv.append(uv[j])
			gt.append(tags[j])
		var centre: Vector3=(p[i]+p[i+1]+p[i+2])/3.0
		var normal: Vector3=Vector3(n[i].x,0,n[i].z).normalized()
		var key: String=str(centre.snapped(Vector3.ONE*0.5))+":"+str(normal.snapped(Vector3.ONE*0.5))
		if not grouped.has(key): grouped[key]={"point":centre,"normal":normal}
	if gp.is_empty(): return {}
	var glass: Array=[]
	glass.resize(Mesh.ARRAY_MAX)
	glass[Mesh.ARRAY_VERTEX]=gp
	glass[Mesh.ARRAY_NORMAL]=gn
	glass[Mesh.ARRAY_COLOR]=gc
	glass[Mesh.ARRAY_TEX_UV]=guv
	glass[Mesh.ARRAY_TEX_UV2]=gt
	return {"opaque":opaque,"glass":glass,"samples":grouped.values()}

static func nearest(samples: Array,player: Vector3) -> Dictionary:
	var best: Dictionary={}
	var distance: float=RANGE*RANGE
	for sample in samples:
		var point: Vector3=sample["point"]
		var dist: float=player.distance_squared_to(point)
		if dist>=distance: continue
		distance=dist
		best=sample
	return best

static func probe_position(sample: Dictionary,player: Vector3) -> Vector3:
	var point: Vector3=sample["point"]
	var normal: Vector3=sample["normal"]
	if (player-point).dot(normal)<0.0: normal=-normal
	return point+normal*0.45

static func make_probe() -> ReflectionProbe:
	var probe:=ReflectionProbe.new()
	probe.name="NearbyWindowReflection"
	probe.size=Vector3(12,6,12)
	probe.blend_distance=1.5
	probe.max_distance=28.0
	probe.intensity=0.88
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.enable_shadows=false
	probe.reflection_mask=GLASS_LAYER
	probe.cull_mask=WORLD_MASK & ~GLASS_LAYER
	return probe

# A bounded off-axis mirror frustum: camera is the reflected eye, aimed
# perpendicular to the pane. Its near plane clips the building behind the glass.
static func planar_view(sample: Dictionary,eye: Vector3) -> Dictionary:
	var point: Vector3=sample["point"]
	var normal: Vector3=sample["normal"]
	var distance: float=(eye-point).dot(normal)
	if distance<0.0:
		normal=-normal
		distance=-distance
	if distance<0.25: return {}
	var mirrored: Vector3=eye-normal*2.0*distance
	var right: Vector3=normal.cross(Vector3.UP).normalized()
	var basis:=Basis(right,Vector3.UP,-normal)
	var near: float=distance+0.10
	var scale: float=near/distance
	var offset: Vector2=Vector2((point-mirrored).dot(right),point.y-mirrored.y)*scale
	return {"point":point,"normal":normal,"right":right,"transform":Transform3D(basis,mirrored),"near":near,"height":3.0*scale,"offset":offset}

static func visible_nearest(samples: Array,player: Vector3,eye: Camera3D) -> Dictionary:
	var best: Dictionary={}
	var distance: float=RANGE*RANGE
	for sample in samples:
		var point: Vector3=sample["point"]
		var dist: float=player.distance_squared_to(point)
		if dist>=distance or not eye.is_position_in_frustum(point): continue
		var normal: Vector3=sample["normal"]
		if absf((eye.global_position-point).normalized().dot(normal))<0.22: continue
		distance=dist
		best=sample
	return best

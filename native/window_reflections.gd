extends RefCounted
# Only vertical, explicitly tagged architectural glass participates.
const GLASS_LAYER: int=128
const TILE_SIZE:=Vector2(192,96)

static func is_pane(id: float,n: Vector3) -> bool:
	return is_equal_approx(id,14.0) and absf(n.y)<0.30

# Preserve opaque geometry, normals, vertex colours and semantic UVs.
# Glass gets a compact mesh and dedicated reflection layer.
static func partition(arrays: Array,tiles: Dictionary) -> Dictionary:
	var p: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var opaque:=PackedInt32Array()
	var gp:=PackedVector3Array()
	var gn:=PackedVector3Array()
	var gc:=PackedColorArray()
	var guv:=PackedVector2Array()
	var gt:=PackedVector2Array()
	for i in range(0,p.size(),3):
		if not is_pane(tags[i].x,n[i]):
			opaque.append(i)
			opaque.append(i+1)
			opaque.append(i+2)
			continue
		# The shared diagonal keeps both triangles on the same street view.
		var a: Vector3=p[i]
		var b: Vector3=p[i+1]
		var d: Vector3=p[i+2]
		var ab: float=a.distance_squared_to(b)
		var bd: float=b.distance_squared_to(d)
		var da: float=d.distance_squared_to(a)
		var centre: Vector3=(a+b)*0.5
		if bd>ab and bd>=da: centre=(b+d)*0.5
		elif da>ab: centre=(d+a)*0.5
		var normal: Vector3=n[i]
		var side: int=(0 if normal.x>0 else 1) if absf(normal.x)>absf(normal.z) else (2 if normal.z>0 else 3)
		var key: String="%d,%d,%d" % [floori(centre.x/4),floori(centre.z/4),side]
		var cell: Array=tiles.get(key,[-1,-1])
		var tile:=Vector2(cell[0],cell[1])*TILE_SIZE
		for j in range(i,i+3):
			gp.append(p[j])
			gn.append(n[j])
			gc.append(c[j])
			guv.append(tile)
			gt.append(tags[j])
	if gp.is_empty(): return {}
	var glass: Array=[]
	glass.resize(Mesh.ARRAY_MAX)
	glass[Mesh.ARRAY_VERTEX]=gp
	glass[Mesh.ARRAY_NORMAL]=gn
	glass[Mesh.ARRAY_COLOR]=gc
	glass[Mesh.ARRAY_TEX_UV]=guv
	glass[Mesh.ARRAY_TEX_UV2]=gt
	return {"opaque":opaque,"glass":glass}

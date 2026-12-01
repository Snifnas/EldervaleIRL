extends RefCounted
# Only vertical, explicitly tagged architectural glass participates.
const GLASS_LAYER: int=128
const TILE_SIZE:=Vector2(192,96)

static func is_pane(id: float,n: Vector3) -> bool:
	return is_equal_approx(id,14.0) and absf(n.y)<0.30

# Exported panes are thin boxes. The broad faces carry the optical image;
# narrow vertical rim triangles remain geometry but use a dark glass edge.
# Altitude relative to longest edge is stable for triangulated rectangles.
static func optical_face(a: Vector3,b: Vector3,c: Vector3) -> bool:
	var longest: float=maxf(a.distance_to(b),maxf(b.distance_to(c),c.distance_to(a)))
	if longest<0.0001: return false
	var altitude: float=(b-a).cross(c-a).length()/longest
	return altitude>=0.045

static func atlas_key(a: Vector3,b: Vector3,c: Vector3,normal: Vector3) -> String:
	# Runtime order is A,C,B after the Three -> Godot winding conversion.
	# Restore bake order before longest-edge ties (Python max keeps first).
	var ac: float=a.distance_squared_to(c)
	var cb: float=c.distance_squared_to(b)
	var ba: float=b.distance_squared_to(a)
	var centre: Vector3=(a+c)*0.5
	if cb>ac and cb>=ba: centre=(c+b)*0.5
	elif ba>ac and ba>cb: centre=(b+a)*0.5
	var side: int=(0 if normal.x>0 else 1) if absf(normal.x)>absf(normal.z) else (2 if normal.z>0 else 3)
	return "%d,%d,%d" % [floori(centre.x/4),floori(centre.z/4),side]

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
	var samples: Dictionary={}
	for i in range(0,p.size(),3):
		if not is_pane(tags[i].x,n[i]):
			opaque.append(i)
			opaque.append(i+1)
			opaque.append(i+2)
			continue
		var a: Vector3=p[i]
		var b: Vector3=p[i+1]
		var d: Vector3=p[i+2]
		var key: String=atlas_key(a,b,d,n[i])
		var cell: Array=tiles.get(key,[-1,-1])
		var tile:=Vector2(cell[0],cell[1])*TILE_SIZE
		var face: float=1.0 if optical_face(a,b,d) else 0.0
		var centre_y: float=(minf(a.y,minf(b.y,d.y))+maxf(a.y,maxf(b.y,d.y)))*0.5
		if face>0.5:
			var normal: Vector3=n[i].normalized()
			var point: Vector3=(a+b+d)/3.0
			var area: float=(b-a).cross(d-a).length()*0.5
			# Deduplicate local coplanar samples without merging opposite
			# faces. Retain the largest representative per 0.5 m cell.
			var sample_key: String=str(normal.snapped(Vector3.ONE*0.02))+":"+str(roundi(normal.dot(point)*100.0))+":"+str(point.snapped(Vector3.ONE*0.5))
			if not samples.has(sample_key) or area>float(samples[sample_key]["area"]):
				samples[sample_key]={"point":point,"normal":normal,"area":area}
		for j in range(i,i+3):
			gp.append(p[j])
			gn.append(n[j])
			gc.append(c[j])
			guv.append(tile)
			# Glass-only UV2: room centre height and optical face flag.
			gt.append(Vector2(centre_y,face))
	if gp.is_empty(): return {}
	var glass: Array=[]
	glass.resize(Mesh.ARRAY_MAX)
	glass[Mesh.ARRAY_VERTEX]=gp
	glass[Mesh.ARRAY_NORMAL]=gn
	glass[Mesh.ARRAY_COLOR]=gc
	glass[Mesh.ARRAY_TEX_UV]=guv
	glass[Mesh.ARRAY_TEX_UV2]=gt
	return {"opaque":opaque,"glass":glass,"samples":samples.values()}

extends RefCounted

static func run() -> String:
	var glass=preload("res://window_reflections.gd")
	var a:=Vector3(-0.2,0,-0.1)
	var b:=Vector3(0.8,1,-0.1)
	var c:=Vector3(0.8,0,-0.1)
	if not glass.optical_face(a,b,c): return "R1.2 broad pane rejected"
	if glass.optical_face(Vector3.ZERO,Vector3(0.02,1,0),Vector3(0.02,0,0)): return "R1.2 thin edge classified as optical face"
	if glass.optical_face(a,a,a): return "R1.2 degenerate face classified as optical"
	# Two triangles of one quad must select the same tile even across X=0.
	var d:=Vector3(-0.2,1,-0.1)
	var key: String=glass.atlas_key(a,b,c,Vector3.BACK)
	if key!="0,-1,2" or key!=glass.atlas_key(a,d,b,Vector3.BACK): return "R1.2 shared diagonal tile selection invalid"
	var points:=PackedVector3Array([a,b,c,a,d,b,Vector3.ZERO,Vector3(0.02,1,0),Vector3(0.02,0,0),a,b,c])
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var tags:=PackedVector2Array()
	for i in range(points.size()):
		normals.append(Vector3.BACK)
		colors.append(Color.WHITE)
		tags.append(Vector2(14.0 if i<9 else 11.0,0.0))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV2]=tags
	var tiles: Dictionary={key:[0,0]}
	var split: Dictionary=glass.partition(arrays,tiles)
	if split.is_empty() or split["opaque"]!=PackedInt32Array([9,10,11]): return "R1.2 opaque geometry partition changed"
	var pane: Array=split["glass"]
	if pane[Mesh.ARRAY_VERTEX]!=points.slice(0,9): return "R1.2 pane geometry moved"
	var flags: PackedVector2Array=pane[Mesh.ARRAY_TEX_UV2]
	for i in range(9):
		if flags[i]!=Vector2(0.5,1 if i<6 else 0): return "R1.2 optical face flag invalid"
	var uv: PackedVector2Array=pane[Mesh.ARRAY_TEX_UV]
	for i in range(6):
		if uv[i]!=Vector2.ZERO: return "R1.2 atlas coordinates changed"
	return ""

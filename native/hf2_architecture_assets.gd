extends RefCounted
const FITTED_LODS=preload("res://fitted_mesh_lods.gd")
# Exact selected artist components. Flatten imported transforms, then fit only
# the approved object; never display an entire asset-pack staging scene.
const ROOT="res://assets/hf2_components/"
const STONE_ROOT="res://assets/hf2_stone/"
const SPECIAL_ROOT="res://assets/hf2_special/"
const AE7B_ROOT="res://assets/ae7b_architecture/"
const COLLECT=preload("res://hf1_ground_models.gd")
static var approved: Dictionary={}
static var checked: bool=false
static var cache: Dictionary={}
static var opening_cache: Dictionary={}
const GRID: int=96
static func _manifest() -> void:
	if checked: return
	checked=true
	for bank in [ROOT,STONE_ROOT,SPECIAL_ROOT,AE7B_ROOT]:
		if not FileAccess.file_exists(bank+"manifest.json"): continue
		var m: Variant=JSON.parse_string(FileAccess.get_file_as_string(bank+"manifest.json"))
		if not m is Dictionary or m.get("schema",0)!=1: continue
		if bank in [SPECIAL_ROOT,AE7B_ROOT] and m.get("license","")!="mixed-CC": continue
		if bank not in [SPECIAL_ROOT,AE7B_ROOT] and m.get("license","")!="CC0-1.0": continue
		if bank==AE7B_ROOT and m.get("state","")!="selected-source-bank": continue
		for row in m.get("models",[]):
			var id: String=str(row.get("id",row.get("name","")))
			if id.is_empty() or str(row.get("sha256","")).length()!=64: continue
			if bank in [SPECIAL_ROOT,AE7B_ROOT] and row.get("license","") not in ["CC-BY-4.0","CC-BY-SA-4.0"]: continue
			if bank==AE7B_ROOT and (id!="stone_hall_kit" or not row.get("source_bank_only",false)): continue
			approved[id]=bank
static func source(id: String,part: String="") -> ArrayMesh:
	_manifest()
	var key: String=id+":"+part
	if cache.has(key): return cache[key] as ArrayMesh
	if not approved.has(id): return null
	if id=="stone_hall_kit" and part not in ["Plane002_01 - Default_0","Plane004_02 - Default_0","Plane003_03 - Default_0","Plane010_08 - Default_0"]: return null
	var path: String=str(approved[id])+id+".glb"
	if not ResourceLoader.exists(path): return null
	var packed: PackedScene=load(path) as PackedScene
	if packed==null: return null
	var node: Node3D=packed.instantiate() as Node3D
	if node==null: return null
	var mesh:=ArrayMesh.new()
	if part.is_empty():
		COLLECT._collect(node,node.transform,mesh)
	else:
		var selected: Node3D=node.get_node_or_null(NodePath(part)) as Node3D
		if selected==null: selected=node.find_child(part,true,false) as Node3D
		if selected!=null: COLLECT._collect(selected,Transform3D.IDENTITY,mesh)
	node.free()
	if mesh.get_surface_count()==0: return null
	var bounds: AABB=mesh.get_aabb()
	if not bounds.position.is_finite() or not bounds.size.is_finite() or maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))<=0.001: return null
	var textured: bool=false
	for i in range(mesh.get_surface_count()):
		var mat: StandardMaterial3D=mesh.surface_get_material(i) as StandardMaterial3D
		if mat==null: return null
		if mat.albedo_texture!=null: textured=true
	if not textured: return null
	cache[key]=mesh
	return mesh

static func fitted(mesh: ArrayMesh,target: AABB,angle: float=0.0,uniform: bool=false) -> MeshInstance3D:
	if mesh==null: return null
	var turn:=Basis(Vector3.UP,angle)
	var bounds: AABB=Transform3D(turn,Vector3.ZERO)*mesh.get_aabb()
	if not bounds.size.is_finite() or not target.size.is_finite(): return null
	# Wall/floor/roof modules are dimension-adjustable. Preserve individual
	# door and detail proportions when uniform is requested.
	var factors:=Vector3(target.size.x/maxf(bounds.size.x,0.001),target.size.y/maxf(bounds.size.y,0.001),target.size.z/maxf(bounds.size.z,0.001))
	for axis in range(3):
		if bounds.size[axis]<=0.001: factors[axis]=1.0
	if uniform:
		var factor: float=INF
		for axis in range(3):
			if bounds.size[axis]>0.001: factor=minf(factor,factors[axis])
		if not is_finite(factor): return null
		factors=Vector3.ONE*factor
	if minf(factors.x,minf(factors.y,factors.z))<=0.0 or maxf(factors.x,maxf(factors.y,factors.z))>100.0: return null
	var basis: Basis=turn.scaled(factors)
	var shift: Vector3=target.get_center()-basis*mesh.get_aabb().get_center()
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(basis,shift)
	node.set_meta("hf2_artist_authored",true)
	return node

static func _inside(p: Vector2,a: Vector2,b: Vector2,c: Vector2) -> bool:
	var ab: float=(b-a).cross(p-a)
	var bc: float=(c-b).cross(p-b)
	var ca: float=(a-c).cross(p-c)
	return (ab>=-0.00001 and bc>=-0.00001 and ca>=-0.00001) or (ab<=0.00001 and bc<=0.00001 and ca<=0.00001)

# A normalized aperture map from the actual mesh triangles, not a guessed
# rectangle drawn over an opaque wall. Rasterize the four outer wall planes,
# then flood-fill holes; report only substantial interior holes.
static func openings(id: String) -> Array:
	if opening_cache.has(id): return opening_cache[id]
	var mesh: ArrayMesh=source(id)
	if mesh==null: return []
	var box: AABB=mesh.get_aabb()
	var faces: PackedVector3Array=mesh.get_faces()
	var result: Array=[]
	for side in range(4):
		var axis: int=2 if side%2==0 else 0
		var u: int=0 if axis==2 else 2
		var positive: bool=side in [0,1]
		var wall: float=box.end[axis] if positive else box.position[axis]
		var tolerance: float=maxf(0.06,box.size[axis]*0.095)
		var occupancy:=PackedByteArray()
		occupancy.resize(GRID*GRID)
		for j in range(0,faces.size(),3):
			var a: Vector3=faces[j]
			var b: Vector3=faces[j+1]
			var c: Vector3=faces[j+2]
			if maxf(absf(a[axis]-wall),maxf(absf(b[axis]-wall),absf(c[axis]-wall)))>tolerance: continue
			var pa:=Vector2((a[u]-box.position[u])/box.size[u],(a.y-box.position.y)/box.size.y)
			var pb:=Vector2((b[u]-box.position[u])/box.size[u],(b.y-box.position.y)/box.size.y)
			var pc:=Vector2((c[u]-box.position[u])/box.size[u],(c.y-box.position.y)/box.size.y)
			if absf((pb-pa).cross(pc-pa))<0.0000001: continue
			var lo: Vector2=pa.min(pb).min(pc)*GRID
			var hi: Vector2=pa.max(pb).max(pc)*GRID
			for y in range(clampi(floori(lo.y),0,GRID-1),clampi(ceili(hi.y),0,GRID-1)+1):
				for x in range(clampi(floori(lo.x),0,GRID-1),clampi(ceili(hi.x),0,GRID-1)+1):
					if _inside(Vector2((x+0.5)/GRID,(y+0.5)/GRID),pa,pb,pc): occupancy[y*GRID+x]=1
		if occupancy.count(1)<GRID*GRID*0.35: continue
		for start in range(GRID*GRID):
			if occupancy[start]!=0: continue
			var stack: Array[int]=[start]
			occupancy[start]=2
			var lo:=Vector2i(GRID,GRID)
			var hi:=Vector2i(-1,-1)
			var count: int=0
			while not stack.is_empty():
				var n: int=stack.pop_back()
				var q:=Vector2i(n%GRID,n/GRID)
				lo=lo.min(q);hi=hi.max(q);count+=1
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var p: Vector2i=q+d
					if p.x<0 or p.x>=GRID or p.y<0 or p.y>=GRID: continue
					var k: int=p.y*GRID+p.x
					if occupancy[k]==0:
						occupancy[k]=2
						stack.append(k)
			var sz: Vector2i=hi-lo+Vector2i.ONE
			if lo.x<=1 or hi.x>=GRID-2 or hi.y>=GRID-2 or sz.x<6 or sz.y<7: continue
			if float(count)/float(sz.x*sz.y)<0.70: continue
			var rect:=Rect2(Vector2(lo)/GRID,Vector2(sz)/GRID)
			result.append({"side":side,"rect":rect,"door":lo.y<=2 and sz.y>=GRID*0.40})
	opening_cache[id]=result
	return result

# Recenter the imported front entrance by a monotone remap of its authored
# vertices. Door width is preserved; only the neighboring wall bays change.
static func recenter_x(value: float,left: float,right: float) -> float:
	var half: float=(right-left)*0.5
	var new_left: float=0.5-half
	var new_right: float=0.5+half
	if value<left: return value*new_left/left
	if value>right: return new_right+(value-right)*(1.0-new_right)/(1.0-right)
	return value-left+new_left

static func recentered(mesh: ArrayMesh,reference: AABB,left: float,right: float) -> ArrayMesh:
	if mesh==null or left<=0.01 or right>=0.99: return null
	var surfaces: Array=mesh.get("_surfaces")
	var dest:=ArrayMesh.new()
	var side_width: float=(1.0-(right-left))*0.5
	var max_scale: float=maxf(1.0,maxf(side_width/left,side_width/(1.0-right)))
	for i in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(i)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
		for j in range(points.size()):
			var x: float=(points[j].x-reference.position.x)/reference.size.x
			var slope: float=1.0
			if x<left: slope=(0.5-(right-left)*0.5)/left
			elif x>right: slope=(0.5-(right-left)*0.5)/(1.0-right)
			points[j].x=reference.position.x+recenter_x(x,left,right)*reference.size.x
			if normals.size()==points.size():
				normals[j].x/=slope
				normals[j]=normals[j].normalized()
			if tangents.size()==points.size()*4:
				var v:=Vector3(tangents[j*4]*slope,tangents[j*4+1],tangents[j*4+2]).normalized()
				tangents[j*4]=v.x
				tangents[j*4+1]=v.y
				tangents[j*4+2]=v.z
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		if not tangents.is_empty(): arrays[Mesh.ARRAY_TANGENT]=tangents
		dest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],FITTED_LODS.transformed(surfaces[i],max_scale))
		dest.surface_set_material(dest.get_surface_count()-1,mesh.surface_get_material(i))
	return dest

# Place related original components with one shared transformation, preserving
# the relationship between the authored beams, roof, wall and aperture edges.
static func relative(mesh: ArrayMesh,reference: AABB,target: AABB) -> MeshInstance3D:
	if mesh==null or minf(reference.size.x,minf(reference.size.y,reference.size.z))<=0.001: return null
	var factor: Vector3=target.size/reference.size
	var basis: Basis=Basis.IDENTITY.scaled(factor)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(basis,target.position-basis*reference.position)
	node.set_meta("hf2_artist_authored",true)
	return node

# Select the existing upper chimney shaft triangles, excluding the hearth and
# mantel at the base. This is a crop of the artist mesh, not a generated chimney.
static func upper_crop(mesh: ArrayMesh,fraction: float) -> ArrayMesh:
	if mesh==null: return null
	var threshold: float=mesh.get_aabb().position.y+mesh.get_aabb().size.y*fraction
	var result:=ArrayMesh.new()
	for i in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			indices.resize(vertices.size())
			for j in range(vertices.size()): indices[j]=j
		var kept:=PackedInt32Array()
		for j in range(0,indices.size(),3):
			if vertices[indices[j]].y>=threshold and vertices[indices[j+1]].y>=threshold and vertices[indices[j+2]].y>=threshold:
				kept.append(indices[j]);kept.append(indices[j+1]);kept.append(indices[j+2])
		if kept.is_empty(): continue
		# Compact unused source vertices so AABB matches visible triangles.
		var remap: Dictionary={}
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		for j in kept:
			if normals.size()==vertices.size(): st.set_normal(normals[j])
			if uvs.size()==vertices.size(): st.set_uv(uvs[j])
			st.add_vertex(vertices[j])
		st.index()
		if not uvs.is_empty(): st.generate_tangents()
		st.commit(result)
		result.surface_set_material(result.get_surface_count()-1,mesh.surface_get_material(i))
	return result if result.get_surface_count()>0 else null

# Select the actual inspected object names, honoring ancestor transforms.
# This excludes the artist's terrain, staging and unrelated objects.
static func parts(id: String,names: Array,rotation: Basis=Basis.IDENTITY) -> ArrayMesh:
	_manifest()
	var key: String=id+":"+str(names)+":"+str(rotation)
	if cache.has(key): return cache[key] as ArrayMesh
	if not approved.has(id): return null
	var packed: PackedScene=load(str(approved[id])+id+".glb") as PackedScene
	if packed==null: return null
	var node: Node3D=packed.instantiate() as Node3D
	if node==null: return null
	var mesh:=ArrayMesh.new()
	for part_name in names:
		var selected: Node3D=node.find_child(str(part_name),true,false) as Node3D
		if selected==null:
			node.free()
			return null
		var xf: Transform3D=COLLECT._scene_transform(selected)
		COLLECT._collect(selected,Transform3D(rotation,Vector3.ZERO)*xf,mesh)
	node.free()
	if mesh.get_surface_count()==0: return null
	if not mesh.get_aabb().size.is_finite(): return null
	cache[key]=mesh
	return mesh

# Clip existing artist triangles, retaining interpolated source normals/UVs.
# No substitute wall mesh is generated. This makes real apertures in the
# authored shaft and trims an authored dome or chimney at an exact plane.
static func _clip_polygon(poly: Array,n: Vector3,k: float,inside: bool) -> Array:
	var result: Array=[]
	if poly.is_empty(): return result
	for i in range(poly.size()):
		var p: Dictionary=poly[i]
		var q: Dictionary=poly[(i+1)%poly.size()]
		var dp: float=n.dot(p["p"])-k
		var dq: float=n.dot(q["p"])-k
		var keep_p: bool=dp<=0.000001 if inside else dp>=-0.000001
		var keep_q: bool=dq<=0.000001 if inside else dq>=-0.000001
		if keep_p: result.append(p)
		if keep_p!=keep_q and absf(dp-dq)>0.0000001:
			var t: float=clampf(dp/(dp-dq),0.0,1.0)
			result.append({"p":(p["p"] as Vector3).lerp(q["p"],t),"n":(p["n"] as Vector3).lerp(q["n"],t).normalized(),"uv":(p["uv"] as Vector2).lerp(q["uv"],t)})
	return result

static func _emit(st: SurfaceTool,poly: Array) -> int:
	if poly.size()<3: return 0
	var count: int=0
	for i in range(1,poly.size()-1):
		var a: Vector3=poly[0]["p"]
		var b: Vector3=poly[i]["p"]
		var c: Vector3=poly[i+1]["p"]
		if (b-a).cross(c-a).length_squared()<0.00000000001: continue
		for j in [0,i,i+1]:
			var v: Dictionary=poly[j]
			st.set_normal(v["n"])
			st.set_uv(v["uv"])
			st.add_vertex(v["p"])
		count+=1
	return count

static func clipped(mesh: ArrayMesh,planes: Array,subtract: bool) -> ArrayMesh:
	if mesh==null: return null
	var dest:=ArrayMesh.new()
	for i in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(i)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			indices.resize(points.size())
			for j in range(points.size()): indices[j]=j
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count: int=0
		for j in range(0,indices.size(),3):
			var poly: Array=[]
			for x in [indices[j],indices[j+1],indices[j+2]]:
				poly.append({"p":points[x],"n":norms[x],"uv":uv[x] if uv.size()==points.size() else Vector2.ZERO})
			for plane in planes:
				if poly.size()<3: break
				var n: Vector3=plane[0]
				var k: float=float(plane[1])
				if subtract: count+=_emit(st,_clip_polygon(poly,n,k,false))
				poly=_clip_polygon(poly,n,k,true)
			if not subtract: count+=_emit(st,poly)
		if count==0: continue
		st.index()
		if not uv.is_empty(): st.generate_tangents()
		st.commit(dest)
		dest.surface_set_material(dest.get_surface_count()-1,mesh.surface_get_material(i))
	return dest if dest.get_surface_count()>0 else null

static func window_cut(mesh: ArrayMesh,center: Vector3,turn: Basis,half: Vector3) -> ArrayMesh:
	var planes: Array=[]
	for axis in range(3):
		for sign_value in [-1.0,1.0]:
			var n: Vector3=turn[axis]*float(sign_value)
			planes.append([n,n.dot(center)+half[axis]])
	return clipped(mesh,planes,true)

static func clear_ray(mesh: ArrayMesh,from: Vector3,to: Vector3) -> bool:
	var faces: PackedVector3Array=mesh.get_faces()
	for i in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(from,to,faces[i],faces[i+1],faces[i+2])!=null: return false
	return true

static func upper_section(mesh: ArrayMesh,fraction: float) -> ArrayMesh:
	if mesh==null: return null
	var box: AABB=mesh.get_aabb()
	return clipped(mesh,[[Vector3.DOWN,-(box.position.y+box.size.y*fraction)]],false)

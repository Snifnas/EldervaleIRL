extends RefCounted
# Small, authored decorative meshes; no collision or interaction changes.
# Placement is derived from the visible imported furniture surface, not a
# guessed table height. Existing authored props have priority.
const HD=preload("res://architecture_hd.gd")
const MAX_PROPS: int=8
const MAX_CANDIDATES: int=32
const MAX_TRIANGLES: int=180000
static var pottery_cache: Dictionary={}
static var finish_cache: Dictionary={}

static func style(kind: String) -> Dictionary:
	if kind in ["forge","workshop","brick","salvage","laboratory"]:
		return {"trim":"#594b3d","cloth":"#72675a","pot":"#81735a","desk":"tools","wall":false}
	if kind in ["library","tower","arcane","maproom","detective","post","museum","observatory","music","musicroom"]:
		return {"trim":"#60422b","cloth":"#46595d","pot":"#79878a","desk":"writing","wall":true}
	if kind in ["inn","kitchen","market","provisioner"]:
		return {"trim":"#785231","cloth":"#86564a","pot":"#b58d67","desk":"meal","wall":true}
	if kind in ["home","player-home","infirmary","clothier","herbal"]:
		return {"trim":"#896341","cloth":"#697d61","pot":"#b2a183","desk":"writing","wall":true}
	return {"trim":"#6c5948","cloth":"#776c56","pot":"#968878","desk":"writing","wall":false}

static func window_energy(day: float,cloud: float) -> float:
	return lerpf(0.035,1.20,clampf(day,0.0,1.0))*lerpf(1.0,0.65,clampf(cloud,0.0,1.0))

static func window_color(day: float,cloud: float) -> Color:
	return Color("#a6bfe4").lerp(Color("#f1dfbf"),clampf(day,0.0,1.0)*(1.0-clampf(cloud,0.0,1.0)*0.5))

static func material(id: String,tint: Color,rough: float) -> Material:
	var key: String=id+":"+tint.to_html()+":"+str(rough)
	if finish_cache.has(key): return finish_cache[key]
	var m: Material=HD.surface_material(id,tint,rough) if not id.is_empty() else null
	if m==null:
		var fallback:=StandardMaterial3D.new()
		fallback.albedo_color=tint
		fallback.roughness=rough
		m=fallback
	if finish_cache.size()>=64: finish_cache.erase(finish_cache.keys()[0])
	finish_cache[key]=m
	return m

static func box(parent: Node3D,center: Vector3,size_value: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size_value
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=center
	return node

static func lathe(kind: String) -> ArrayMesh:
	if pottery_cache.has(kind): return pottery_cache[kind]
	# Radius/height profiles include the rim, inner cavity and base. Smooth
	# rotational normals follow the profile, so the vessel is genuinely hollow.
	var profile: Array[Vector2]=[]
	if kind=="cup":
		profile=[Vector2(0.001,0),Vector2(0.032,0),Vector2(0.038,0.008),Vector2(0.043,0.054),Vector2(0.048,0.091),Vector2(0.047,0.098),Vector2(0.041,0.098),Vector2(0.038,0.086),Vector2(0.030,0.015),Vector2(0.001,0.013)]
	elif kind=="bowl":
		profile=[Vector2(0.001,0),Vector2(0.036,0),Vector2(0.048,0.007),Vector2(0.078,0.028),Vector2(0.092,0.054),Vector2(0.091,0.060),Vector2(0.085,0.061),Vector2(0.074,0.030),Vector2(0.035,0.010),Vector2(0.001,0.010)]
	else:
		profile=[Vector2(0.001,0),Vector2(0.051,0),Vector2(0.063,0.009),Vector2(0.067,0.045),Vector2(0.053,0.082),Vector2(0.029,0.108),Vector2(0.026,0.151),Vector2(0.034,0.158),Vector2(0.033,0.166),Vector2(0.027,0.166),Vector2(0.020,0.149),Vector2(0.021,0.112),Vector2(0.043,0.071),Vector2(0.053,0.020),Vector2(0.001,0.012)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(profile.size()-1):
		for i in range(32):
			for pair in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var p: Vector2=profile[pair.y]
				var delta: Vector2=profile[mini(pair.y+1,profile.size()-1)]-profile[maxi(pair.y-1,0)]
				var angle: float=TAU*float(pair.x)/32.0
				var radial:=Vector3(cos(angle),0,sin(angle))
				var normal: Vector3=(radial*delta.y-Vector3.UP*delta.x).normalized()
				st.set_normal(normal)
				st.set_uv(Vector2(float(pair.x)/32.0,float(pair.y)/float(profile.size()-1)))
				st.add_vertex(radial*p.x+Vector3.UP*p.y)
	var result: ArrayMesh=st.commit()
	pottery_cache[kind]=result
	return result

static func ceramic(parent: Node3D,kind: String,p: Vector3,tint: Color) -> void:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=lathe(kind)
	var glaze:=StandardMaterial3D.new()
	glaze.albedo_color=tint
	glaze.roughness=0.36
	glaze.metallic_specular=0.42
	mesh.material_override=glaze
	parent.add_child(mesh)
	mesh.position=p

static func book(parent: Node3D,p: Vector3,tint: Color,angle: float) -> void:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=p
	node.rotation.y=angle
	var leather: Material=material("leather",tint,0.76)
	var paper: Material=material("",Color("#d4c6a9"),0.88)
	var brass: Material=material("",Color("#9e8451"),0.61)
	box(node,Vector3(0,0.020,0),Vector3(0.135,0.028,0.19),paper)
	for y in [0.004,0.037]: box(node,Vector3(0,float(y),0),Vector3(0.148,0.008,0.203),leather)
	box(node,Vector3(-0.071,0.021,0),Vector3(0.014,0.043,0.203),leather)
	for z in [-0.058,0.058]: box(node,Vector3(-0.075,0.022,float(z)),Vector3(0.008,0.039,0.008),brass)

static func top_at(p: Vector2,a: Vector3,b: Vector3,c: Vector3) -> float:
	var u:=Vector2(b.x-a.x,b.z-a.z)
	var v:=Vector2(c.x-a.x,c.z-a.z)
	var q:=p-Vector2(a.x,a.z)
	var det: float=u.cross(v)
	if absf(det)<0.0000001: return -INF
	var s: float=q.cross(v)/det
	var t: float=u.cross(q)/det
	if s< -0.0001 or t< -0.0001 or s+t>1.0001: return -INF
	return a.y+s*(b.y-a.y)+t*(c.y-a.y)

static func samples(p: Vector2,r: float=0.12) -> Array[Vector2]:
	return [p,p+Vector2(r,r),p+Vector2(-r,r),p+Vector2(r,-r),p+Vector2(-r,-r)]

static func supported(heights: Array) -> bool:
	if heights.size()!=5: return false
	var y: float=float(heights[0])
	if not is_finite(y) or y<0.58 or y>1.20: return false
	for h in heights:
		if not is_finite(float(h)) or absf(float(h)-y)>0.012: return false
	return true

static func _candidates(plan: Dictionary) -> Array:
	var result: Array=[]
	var count: int=0
	for row in plan.get("items",[]):
		var kind: String=str(row.get("kind",""))
		if kind not in ["table","desk","workbench"]: continue
		var w: float=float(row.get("w",0))
		var d: float=float(row.get("d",0))
		if minf(w,d)<0.42 or maxf(w,d)<0.55: continue
		for fraction in [-0.21,0.21]:
			var center:=Vector2(float(row["x"]),float(row["z"]))
			center+=Vector2(w*float(fraction),0) if w>=d else Vector2(0,d*float(fraction))
			var footprint:=Rect2(Vector2(float(row["x"])-w*0.5,float(row["z"])-d*0.5),Vector2(w,d))
			var safe: bool=true
			for point in samples(center):
				if not footprint.has_point(point): safe=false
			if not safe: continue
			result.append({"item":count,"kind":kind,"points":samples(center),"heights":[-INF,-INF,-INF,-INF,-INF]})
			if result.size()>=MAX_CANDIDATES: return result
		count+=1
	return result

static func decorate(room: Node3D,roots: Array,plan: Dictionary,kind: String) -> Node3D:
	var result:=Node3D.new()
	result.name="AAA10RoomDetails"
	result.set_meta("props",0)
	room.add_child(result)
	var candidates: Array=_candidates(plan)
	if candidates.is_empty(): return result
	var inverse: Transform3D=room.global_transform.affine_inverse()
	var total: int=0
	for root in roots:
		if not is_instance_valid(root): continue
		for node in root.find_children("*","MeshInstance3D",true,false):
			var mesh: MeshInstance3D=node as MeshInstance3D
			if not mesh.is_visible_in_tree() or mesh.mesh==null: continue
			var pose: Transform3D=inverse*mesh.global_transform
			var bounds: AABB=pose*mesh.get_aabb()
			if bounds.end.y<0.56 or bounds.position.y>1.8: continue
			var relevant: Array=[]
			for candidate in candidates:
				var point: Vector2=candidate["points"][0]
				if point.x+0.12>=bounds.position.x and point.x-0.12<=bounds.end.x and point.y+0.12>=bounds.position.z and point.y-0.12<=bounds.end.z: relevant.append(candidate)
			if relevant.is_empty(): continue
			var faces: PackedVector3Array=mesh.mesh.get_faces()
			total+=int(faces.size()/3)
			# Fail closed on very large imports; never decorate using a partial scan.
			if total>MAX_TRIANGLES: return result
			for i in range(0,faces.size()-2,3):
				var a: Vector3=pose*faces[i]
				var b: Vector3=pose*faces[i+1]
				var c: Vector3=pose*faces[i+2]
				if maxf(a.y,maxf(b.y,c.y))<0.56: continue
				var min_x: float=minf(a.x,minf(b.x,c.x))
				var max_x: float=maxf(a.x,maxf(b.x,c.x))
				var min_z: float=minf(a.z,minf(b.z,c.z))
				var max_z: float=maxf(a.z,maxf(b.z,c.z))
				for candidate in relevant:
					var center: Vector2=candidate["points"][0]
					if center.x+0.12<min_x or center.x-0.12>max_x or center.y+0.12<min_z or center.y-0.12>max_z: continue
					for j in range(5):
						var point: Vector2=candidate["points"][j]
						var height: float=top_at(point,a,b,c)
						candidate["heights"][j]=maxf(float(candidate["heights"][j]),height)
	var used: Dictionary={}
	var look: Dictionary=style(kind)
	for candidate in candidates:
		if used.has(candidate["item"]) or not supported(candidate["heights"]): continue
		var point: Vector2=candidate["points"][0]
		var y: float=float(candidate["heights"][0])+0.003
		var pos:=Vector3(point.x,y,point.y)
		match str(candidate["kind"]):
			"desk":
				book(result,pos,Color(look["cloth"]),0.12)
			"workbench":
				var mat: Material=material("iron",Color("#64605a"),0.70)
				box(result,pos+Vector3(0,0.009,0),Vector3(0.12,0.018,0.048),mat)
				box(result,pos+Vector3(0.034,0.028,0),Vector3(0.032,0.022,0.14),material("timber",Color("#795232"),0.80))
			_:
				ceramic(result,"bowl" if look["desk"]=="meal" else "cup",pos,Color(look["pot"]))
		used[candidate["item"]]=true
		if used.size()>=MAX_PROPS: break
	result.set_meta("props",used.size())
	return result

static func skirting(room: Node3D,imported: Node3D,plan: Dictionary,kind: String) -> int:
	var look: Dictionary=style(kind)
	if not look["wall"]: return 0
	var count: int=0
	var half:=Vector2(float(plan["w"]),float(plan["d"]))*0.5
	var wood: Material=material("timber",Color(look["trim"]),0.83)
	for wall in imported.find_children("*","Node3D",true,false):
		var name: String=str(wall.name).to_lower().replace("_","-")
		if name not in ["wall-north","wall-south","wall-east","wall-west"]: continue
		var along_x: bool=name in ["wall-north","wall-south"]
		var sign_value: float=-1.0 if name in ["wall-north","wall-west"] else 1.0
		var length: float=half.x if along_x else half.y
		var edge: float=(half.y if along_x else half.x)-0.115
		# Omit middle strip on every side: protects unknown door openings.
		for side in [-1.0,1.0]:
			var span: float=length-0.92
			if span<0.5: continue
			var center: float=float(side)*(0.92+span*0.5)
			var pos:=Vector3(center,0.075,sign_value*edge) if along_x else Vector3(sign_value*edge,0.075,center)
			var size_value:=Vector3(span,0.13,0.045) if along_x else Vector3(0.045,0.13,span)
			var trim: MeshInstance3D=box(wall,Vector3.ZERO,size_value,wood)
			trim.name="AAA10Skirting"
			trim.global_transform=Transform3D(room.global_transform.basis.orthonormalized(),room.to_global(pos))
			count+=1
	return count

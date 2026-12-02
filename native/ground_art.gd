extends RefCounted
# I4 visual layer: no collision or gameplay changes.
const BOTANY=preload("res://region_botany.gd")
const HF_GROUND=preload("res://hf1_ground_models.gd")
const HF1=preload("res://hf1_trees.gd")
var authored_grass=HF1.new()
const FIELD_RES: int=512
const MAX_DETAILS: int=96
const MAX_ROOT_TREES: int=12
const KINDS=["gravel","leaves","moss","grass","twigs","shale"]
const WOODLAND=["briarwood","amber","verdant","mossfen","frostpine"]
const ROCKY=["greywatch","crown","tide","brickwright"]
const SETTLED=["alderwick","barleyfield","market","brickwright"]
var world: Node3D
var field: ImageTexture
var field_image: Image
var land_material: ShaderMaterial
var terrain_maps: Array[TextureLayered]=[]
var terrain_maps_attempted: bool=false
var terrain_staging: Array[TextureLayered]=[]
var terrain_step_ms: int=-1000
var plant_material: ShaderMaterial
var rigid_material: ShaderMaterial
var meshes: Dictionary={}
var ready: bool=false
var quality: String="high"
var uniform_signature: Array=[]
var focus_cell:=Vector2i(999,999)
var build_ms: float=0.0
var decorative_exclusions: Dictionary={}
const EXCLUSION_STEP: float=4.0
static var cached_field: ImageTexture
static var cached_image: Image
static var cached_key: String=""

static func hash_point(x: int,z: int,salt: int) -> int:
	return posmod((x*73856093)^(z*19349663)^(salt*83492791),2147483647)

static func fraction(x: int,z: int,salt: int) -> float:
	return float(hash_point(x,z,salt)%10007)/10007.0

static func road_strength(distance: float) -> float:
	return 1.0-smoothstep(-0.19,0.42,distance)

static func density_factor(p: Vector2,region: String) -> float:
	var patch: float=0.5+0.5*sin(p.x*0.31+p.y*0.19)*cos(p.y*0.37-p.x*0.11)
	var factor: float=1.18 if region in WOODLAND else 0.72 if region in ROCKY else 0.96
	return clampf(factor*lerpf(0.65,1.35,patch),0.50,1.60)

func open(source: Node3D,biome: Texture2D,bundle: Dictionary) -> void:
	world=source
	_build_exclusions()
	var began: int=Time.get_ticks_msec()
	var edge: float=float(world.get("edge"))
	var data: Dictionary=world.get("data")
	var key: String=str(data.get("sourceRevision",""))+":"+str(data.get("exportVersion",0))+":"+str(edge)+":"+str(data.get("scale",0))
	if cached_image!=null and cached_field!=null and cached_key==key and not str(data.get("sourceRevision","")).is_empty():
		field_image=cached_image
		field=cached_field
	else:
		field_image=Image.create_empty(FIELD_RES,FIELD_RES,false,Image.FORMAT_RGBA8)
		var width: float=float(world.get("river_width"))
		var scale_factor: float=float(world.get("scale_factor"))
		var links: Array=world.get("data").get("groundLinks",[]).filter(func(link: Dictionary): return bool(link.get("cobble",0)))
		for z in range(FIELD_RES):
			for x in range(FIELD_RES):
				var p:=Vector2((float(x)+0.5)/FIELD_RES*2.0-1.0,(float(z)+0.5)/FIELD_RES*2.0-1.0)*edge
				var distance: float=float(world.call("road_distance",p.x,p.y))
				var region: String=world.call("gate",p)
				var main_road: bool=absf(p.x)<2.05*scale_factor or absf(p.y+1.5*scale_factor)<1.55*scale_factor
				var paved: float=1.0 if region in ["market","greywatch","brickwright"] or (region=="alderwick" and main_road) else 0.0
				for link in links:
					if p.x<float(link["minX"]) or p.x>float(link["maxX"]) or p.y<float(link["minZ"]) or p.y>float(link["maxZ"]): continue
					var a:=Vector2(float(link["ax"]),float(link["az"]))
					var b:=Vector2(float(link["bx"]),float(link["bz"]))
					var d: float=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-float(link["width"])
					paved=maxf(paved,road_strength(d))
				var bank_distance: float=absf(p.x-float(world.call("river_x",p.y)))-width
				var bank: float=1.0-smoothstep(0.25,2.4,bank_distance)
				if world.call("bridge",p): bank=0.0
				var damp: float=0.82 if region=="mossfen" else 0.48 if region in WOODLAND else 0.18
				damp=maxf(damp,bank*0.93)
				field_image.set_pixel(x,z,Color(clampf(distance/4.0+0.5,0.0,1.0),paved,bank,damp))
		field=ImageTexture.create_from_image(field_image)
		cached_key=key
		cached_image=field_image
		cached_field=field
	land_material=ShaderMaterial.new()
	land_material.shader=preload("res://ground_surface.gdshader")
	land_material.set_shader_parameter("land_field",field)
	land_material.set_shader_parameter("edge",edge)
	land_material.set_shader_parameter("has_biome_field",biome!=null)
	if biome!=null: land_material.set_shader_parameter("biome_field",biome)
	land_material.set_shader_parameter("has_photos",not bundle.is_empty())
	if not bundle.is_empty():
		land_material.set_shader_parameter("photo_albedo",bundle["textures"][0])
		land_material.set_shader_parameter("photo_normal",bundle["textures"][1])
		land_material.set_shader_parameter("photo_surface",bundle["textures"][2])
	land_material.set_shader_parameter("has_aaa",false)
	plant_material=ShaderMaterial.new()
	plant_material.shader=preload("res://region_detail.gdshader")
	plant_material.set_shader_parameter("plant",true)
	rigid_material=plant_material.duplicate() as ShaderMaterial
	rigid_material.set_shader_parameter("plant",false)
	ready=true
	build_ms=float(Time.get_ticks_msec()-began)

func set_premium_maps(enabled: bool,immediate: bool=false,can_load: bool=true) -> void:
	if not enabled:
		if not terrain_maps.is_empty():
			land_material.set_shader_parameter("has_aaa",false)
			for key in ["aaa_albedo","aaa_normal","aaa_surface"]: land_material.set_shader_parameter(key,null)
		terrain_maps.clear()
		terrain_staging.clear()
		terrain_maps_attempted=false
		return
	if terrain_maps_attempted or not can_load: return
	var now: int=Time.get_ticks_msec()
	if not immediate and now-terrain_step_ms<180: return
	terrain_step_ms=now
	var prefix: String="res://assets/terrain_aaa/"
	if terrain_staging.is_empty():
		if not FileAccess.file_exists(prefix+"manifest.json"):
			terrain_maps_attempted=true
			return
		var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(prefix+"manifest.json"))
		if not manifest is Dictionary or manifest.get("layers",[])!=["rock_wall_05","forest_sand_01","brown_mud_rocks_01","cobblestone_floor_07"] or int(manifest.get("resolution",0))!=2048:
			terrain_maps_attempted=true
			return
	var names: Array=["albedo.png","normal.png","surface.png"]
	var stop: int=3 if immediate else mini(3,terrain_staging.size()+1)
	while terrain_staging.size()<stop:
		var file: String=prefix+str(names[terrain_staging.size()])
		var texture: TextureLayered=ResourceLoader.load(file,"",ResourceLoader.CACHE_MODE_IGNORE) as TextureLayered if ResourceLoader.exists(file) else null
		if texture==null or texture.get_layers()!=4 or texture.get_width()!=2048 or texture.get_height()!=2048 or not texture.has_mipmaps():
			terrain_maps_attempted=true
			terrain_staging.clear()
			return
		terrain_staging.append(texture)
	if terrain_staging.size()!=3: return
	terrain_maps.assign(terrain_staging)
	terrain_staging.clear()
	terrain_maps_attempted=true
	land_material.set_shader_parameter("aaa_albedo",terrain_maps[0])
	land_material.set_shader_parameter("aaa_normal",terrain_maps[1])
	land_material.set_shader_parameter("aaa_surface",terrain_maps[2])
	land_material.set_shader_parameter("has_aaa",true)

func field_at(p: Vector2) -> Color:
	var edge: float=float(world.get("edge"))
	var uv: Vector2=(p/edge+Vector2.ONE)*0.5
	var x: int=clampi(floori(uv.x*FIELD_RES),0,FIELD_RES-1)
	var z: int=clampi(floori(uv.y*FIELD_RES),0,FIELD_RES-1)
	return field_image.get_pixel(x,z)

func grass_height(p: Vector2) -> float:
	var region: String=world.call("gate",p)
	var height: float=density_factor(p,region)
	var distance: float=(field_at(p).r-0.5)*4.0
	return clampf(height*lerpf(0.62,1.0,smoothstep(0.0,1.6,distance)),0.48,1.60)

func _build_exclusions() -> void:
	decorative_exclusions.clear()
	var data: Dictionary=world.get("data")
	for key in ["mapObjects","rooms","questSites","people","curiosities","fountains","artisanSites","hubStructures","frontierLandmarks"]:
		for row in data.get(key,[]):
			if not row.has("x") or not row.has("z") or (key=="questSites" and not row.get("placed",true)): continue
			var p:=Vector2(float(row["x"]),float(row["z"]))
			if key=="artisanSites" and row.get("pre",false): p*=float(world.get("scale_factor"))
			var radius: float=float(row.get("r",0.0))
			var margin: float=0.65 if key in ["questSites","people","curiosities"] else 0.30
			var half:=Vector2(maxf(radius,float(row.get("w",0.0))*0.5),maxf(radius,float(row.get("d",0.0))*0.5))+Vector2.ONE*margin
			var lo:=Vector2i(((p-half)/EXCLUSION_STEP).floor())
			var hi:=Vector2i(((p+half)/EXCLUSION_STEP).floor())
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var cell:=Vector2i(x,z)
					if not decorative_exclusions.has(cell): decorative_exclusions[cell]=[]
					decorative_exclusions[cell].append(Rect2(p-half,half*2.0))

func _clear_decor(p: Vector2) -> bool:
	var cell:=Vector2i((p/EXCLUSION_STEP).floor())
	for area in decorative_exclusions.get(cell,[]):
		if area.has_point(p): return false
	return true

func safe(p: Vector2,kind: String,root: bool=false) -> bool:
	var edge: float=float(world.get("play_edge"))
	if maxf(absf(p.x),absf(p.y))>edge-0.7 or world.call("bridge",p): return false
	var bank: float=absf(p.x-float(world.call("river_x",p.y)))-float(world.get("river_width"))
	if bank<0.7: return false
	var terrain: RefCounted=world.get("terrain_geometry")
	var mask: PackedFloat32Array=terrain.get("foundation_mask")
	var size: int=terrain.get("size")
	var spacing: float=terrain.get("step")
	var bound: float=terrain.get("edge")
	var index:=Vector2i(((p+Vector2.ONE*bound)/spacing).round())
	if index.x<0 or index.y<0 or index.x>=size or index.y>=size: return false
	if not root and mask[index.y*size+index.x]<0.84:
		# Elevation protection is not a blanket ban on small visual accents.
		var region: String=world.call("gate",p)
		if region not in SETTLED or kind not in ["gravel","grass","leaves","shale"]: return false
		if not _clear_decor(p): return false
	var road: float=float(world.call("road_distance",p.x,p.y))
	if road<(0.08 if kind=="gravel" else 0.55): return false
	for offset in [Vector2.ZERO,Vector2(0.23,0),Vector2(-0.23,0),Vector2(0,0.23),Vector2(0,-0.23)]:
		if world.call("blocked",p+offset): return false
	var normal: Vector3=terrain.call("normal_at",p.x,p.y)
	return normal.y>=0.87

func plan(cell: Vector2i) -> Array:
	var result: Array=[]
	var size: float=float(world.get("chunk_size"))
	# Finer candidate sampling in the town centre; same hard output cap.
	var resolution: int=22 if Vector2(cell).length()<3.8 else 18
	for z in range(resolution):
		for x in range(resolution):
			var gx: int=cell.x*32+x
			var gz: int=cell.y*32+z
			var p: Vector2=Vector2(cell)*size+Vector2(float(x)+0.18+0.64*fraction(gx,gz,3),float(z)+0.18+0.64*fraction(gx,gz,7))*size/float(resolution)
			var region: String=world.call("gate",p)
			var road: float=float(world.call("road_distance",p.x,p.y))
			var near_bank: bool=field_at(p).b>0.26
			var roll: float=fraction(gx,gz,11)
			var kind: String
			if road<0.8 or near_bank: kind="gravel"
			elif region in WOODLAND: kind="leaves" if roll<0.32 else "moss" if roll<0.51 else "twigs" if roll<0.67 else "grass"
			elif region in ROCKY: kind="shale" if roll<0.44 else "gravel" if roll<0.75 else "grass"
			else: kind="grass" if roll<0.52 else "gravel" if roll<0.74 else "leaves" if roll<0.88 else "twigs"
			var chance: float=clampf(density_factor(p,region)*0.39,0.17,0.66)
			if road<0.8: chance*=0.85
			if region in SETTLED: chance*=0.80
			if region in WOODLAND:
				# Small correlated litter and moss clearings, not a uniform scatter.
				var woodland_patch: float=0.5+0.5*sin(p.x*0.78+p.y*0.29)*cos(p.y*0.69-p.x*0.22)
				chance*=lerpf(0.75,1.50,woodland_patch)
			if fraction(gx,gz,17)>chance or not safe(p,kind): continue
			result.append({"kind":kind,"point":p,"scale":lerpf(0.70,1.22,fraction(gx,gz,23)),"yaw":fraction(gx,gz,29)*TAU,"rank":hash_point(gx,gz,31),"region":region})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["rank"])<int(b["rank"]))
	var center: Vector2=(Vector2(cell)+Vector2.ONE*0.5)*size
	var limit: int=MAX_DETAILS if world.call("gate",center) in WOODLAND else 72
	if result.size()>limit: result.resize(limit)
	return result

func _grass_mesh() -> ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(27):
		var angle: float=float(i)*2.399
		var d:=Vector3(cos(angle),0,sin(angle))
		var base: Vector3=d*(0.025+float(i%7)*0.021)
		var height: float=0.045+float(i%9)*0.024+(0.095 if i%5==0 else 0.0)
		var tip: Vector3=base+d*(0.055+float(i%3)*0.017)+Vector3.UP*height
		var col: Color=Color("#567840").lerp(Color("#91a561"),float(i%5)/4.0)
		BOTANY.leaf(s,base,tip,0.013+float(i%3)*0.003,col,0.024)
	return s.commit()

func _stone_patch(shale: bool) -> ArrayMesh:
	# Several embedded, asymmetric stones per instanced patch. Their low
	# silhouettes are decorative, not new obstacles on walkable paths.
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=219773 if shale else 79371
	for k in range(6 if shale else 11):
		var angle: float=float(k)*2.399963
		var radial: float=0.04+sqrt(float(k))*0.065
		var center:=Vector3(cos(angle)*radial,-0.025,sin(angle)*radial)
		var radius: float=rng.randf_range(0.055,0.15) if shale else rng.randf_range(0.028,0.075)
		var rise: float=radius*rng.randf_range(0.60,1.10)
		var stretch: float=rng.randf_range(0.75,1.55)
		var rings: Array=[]
		for j in range(4):
			var ring: Array[Vector3]=[]
			var factor: float=[0.78,1.0,0.73,0.30][j]
			for i in range(7):
				var t: float=TAU*float(i)/7.0+angle+float(j)*0.13
				var irregular: float=rng.randf_range(0.87,1.12)
				ring.append(center+Vector3(cos(t)*radius*factor*irregular*stretch,rise*float(j)/3.0+rng.randf_range(-0.009,0.009),sin(t)*radius*factor*irregular))
			rings.append(ring)
		var col: Color=Color("#817e73").lerp(Color("#b3aa95"),rng.randf())
		for j in range(3):
			for i in range(7):
				var next: int=(i+1)%7
				BOTANY.quad(s,rings[j][i],rings[j][next],rings[j+1][next],rings[j+1][i],col.lightened(float(j)*0.035))
		for i in range(1,6): BOTANY.tri(s,rings[3][0],rings[3][i],rings[3][i+1],col.lightened(0.12))
	return s.commit()

func mesh_for(kind: String) -> ArrayMesh:
	if meshes.has(kind): return meshes[kind]
	var mesh: ArrayMesh
	match kind:
		"grass": mesh=_grass_mesh()
		"leaves": mesh=BOTANY.make("autumn",Color("#987047"),1)
		"moss": mesh=BOTANY.make("moss",Color("#607e48"),1)
		"twigs": mesh=BOTANY.make("driftwood",Color("#78634a"),1)
		"shale": mesh=_stone_patch(true)
		_: mesh=_stone_patch(false)
	var approved: ArrayMesh=null
	if kind=="grass" and authored_grass.eligible("grass:0:near"):
		approved=authored_grass.fit("grass:0:near",[mesh],true)
	else:
		var id: String=str({"gravel":"boulder","shale":"boulder","moss":"moss","twigs":"bark_debris","leaves":"leaf"}.get(kind,""))
		if not id.is_empty(): approved=HF_GROUND.fit(id,mesh.get_aabb())
		if approved==null and kind=="twigs": approved=HF_GROUND.fit("log",mesh.get_aabb())
	if approved!=null:
		meshes[kind]=approved
		return approved
	mesh.surface_set_material(0,plant_material if kind=="grass" else rigid_material)
	meshes[kind]=mesh
	return mesh

func _basis(point: Vector2,yaw: float,kind: String,scale: float) -> Basis:
	var up: Vector3=world.get("terrain_geometry").call("normal_at",point.x,point.y)
	var x: Vector3=(Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
	var z: Vector3=x.cross(up).normalized()
	var basis:=Basis(x,up,z).rotated(up,yaw)
	var vertical: float=0.38 if kind=="gravel" or kind=="shale" else 0.45 if kind=="moss" else 0.50 if kind=="twigs" else 1.0
	if kind=="grass": vertical*=grass_height(point)
	return basis.scaled_local(Vector3(scale,scale*vertical,scale))

func populate(parent: Node3D,cell: Vector2i) -> Node3D:
	var holder:=Node3D.new()
	holder.name="I4GroundDetails"
	holder.set_meta("cell",cell)
	parent.add_child(holder)
	var groups: Dictionary={}
	for row in plan(cell):
		var kind: String=row["kind"]
		if not groups.has(kind): groups[kind]=[]
		groups[kind].append(row)
	for kind in groups:
		var rows: Array=groups[kind]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh_for(kind)
		mm.instance_count=rows.size()
		# The dummy rendering server does not retain MultiMesh transforms.
		# Keep the exact submitted values only in headless validation, not in play.
		var headless: bool=DisplayServer.get_name()=="headless"
		var submitted: Array[Transform3D]=[]
		for i in range(rows.size()):
			var r: Dictionary=rows[i]
			var p: Vector2=r["point"]
			var y: float=float(world.call("height",p.x,p.y))
			var placement:=Transform3D(_basis(p,float(r["yaw"]),kind,float(r["scale"])),Vector3(p.x,y+0.007,p.y))
			mm.set_instance_transform(i,placement)
			if headless: submitted.append(placement)
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=0.35
		node.set_meta("kind",kind)
		if headless: node.set_meta("headless_submitted_transforms",submitted)
		holder.add_child(node)
	quality_detail(holder,cell)
	return holder

func quality_detail(holder: Node3D,cell: Vector2i) -> void:
	var distance: int=maxi(absi(cell.x-focus_cell.x),absi(cell.y-focus_cell.y))
	holder.visible=quality!="classic" and distance<=(1 if quality=="balanced" or quality=="high" else 2)
	for node in holder.get_children():
		var mm: MultiMesh=node.multimesh
		var count: int=ceili(float(mm.instance_count)*(0.55 if quality=="balanced" else 1.0))
		if mm.visible_instance_count!=count: mm.visible_instance_count=count
		var casts: bool=distance==0 and quality in ["ultra","cinematic"] and str(node.get_meta("kind"))!="grass"
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _authored_roots(parent: Node3D,trees: Array,mesh: ArrayMesh) -> void:
	var placements: Array[Transform3D]=[]
	for tree in trees:
		if placements.size()>=MAX_ROOT_TREES: break
		var p: Vector2=tree["point"]
		if world.call("bridge",p) or float(world.call("road_distance",p.x,p.y))<1.10: continue
		var river_gap: float=absf(p.x-float(world.call("river_x",p.y)))-float(world.get("river_width"))
		if river_gap<1.2: continue
		var sx: int=roundi(p.x*100.0)
		var sz: int=roundi(p.y*100.0)
		if fraction(sx,sz,19)>0.42: continue
		var scale_value: float=clampf(float(tree["scale"]),0.6,1.5)
		var yaw: float=fraction(sx,sz,41)*TAU
		var direction:=Vector2(cos(yaw),sin(yaw))
		var q: Vector2=p+direction*0.32*scale_value
		var okay: bool=true
		for i in range(8):
			var angle: float=float(i)*TAU/8.0
			var sample: Vector2=q+Vector2(cos(angle),sin(angle))*0.48*scale_value
			if float(world.call("road_distance",sample.x,sample.y))<0.90 or world.call("bridge",sample) or absf(sample.x-float(world.call("river_x",sample.y)))-float(world.get("river_width"))<0.7 or not safe(sample,"twigs",true):
				okay=false
				break
		if not okay: continue
		var y: float=float(world.call("height",q.x,q.y))
		placements.append(Transform3D(_basis(q,yaw,"roots",scale_value),Vector3(q.x,y-0.01,q.y)))
	if placements.is_empty(): return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=placements.size()
	for i in range(placements.size()): mm.set_instance_transform(i,placements[i])
	var node:=MultiMeshInstance3D.new()
	node.name="HF1AuthoredRoots"
	node.multimesh=mm
	node.set_meta("i4_roots",true)
	node.set_meta("trees",placements.size())
	node.set_meta("artist_authored",true)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func build_roots(parent: Node3D,trees: Array) -> void:
	var authored: ArrayMesh=HF_GROUND.fit("root",AABB(Vector3(-0.45,0,-0.45),Vector3(0.9,0.22,0.9)))
	if authored!=null:
		_authored_roots(parent,trees,authored)
		return
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var used: int=0
	var segments: int=0
	for tree in trees:
		if used>=MAX_ROOT_TREES: break
		var p: Vector2=tree["point"]
		if world.call("bridge",p) or float(world.call("road_distance",p.x,p.y))<1.10: continue
		var river_gap: float=absf(p.x-float(world.call("river_x",p.y)))-float(world.get("river_width"))
		if river_gap<1.2: continue
		var tree_scale: float=clampf(float(tree["scale"]),0.6,1.5)
		var seed_x: int=roundi(p.x*100.0)
		var seed_z: int=roundi(p.y*100.0)
		if fraction(seed_x,seed_z,19)>0.42: continue
		var added: bool=false
		for branch in range(4):
			var angle: float=float(branch)*TAU/4.0+fraction(seed_x,seed_z,branch+41)*0.9
			var direction:=Vector2(cos(angle),sin(angle))
			var crosswise:=Vector2(-direction.y,direction.x)
			var length: float=lerpf(0.42,0.83,fraction(seed_x,seed_z,branch+51))*tree_scale
			var line: Array[Vector3]=[]
			var okay: bool=true
			for i in range(5):
				var t: float=float(i)/4.0
				var q: Vector2=p+direction*(0.12+length*t)+crosswise*sin(t*PI)*0.11
				if float(world.call("road_distance",q.x,q.y))<0.90 or world.call("bridge",q) or absf(q.x-float(world.call("river_x",q.y)))-float(world.get("river_width"))<0.7 or (i>1 and not safe(q,"twigs",true)):
					okay=false
					break
				var y: float=float(world.call("height",q.x,q.y))
				line.append(Vector3(q.x,y+lerpf(0.065,-0.015,t),q.y))
			if not okay: continue
			for i in range(4):
				var a: float=lerpf(0.075,0.012,float(i)/4.0)*tree_scale
				var b: float=lerpf(0.075,0.012,float(i+1)/4.0)*tree_scale
				BOTANY.tube(s,line[i],line[i+1],a,b,Color("#66513b").lightened(float(i)*0.035),7)
				segments+=1
			added=true
		if added: used+=1
	if segments==0: return
	var mesh: ArrayMesh=s.commit()
	mesh.surface_set_material(0,rigid_material)
	var node:=MeshInstance3D.new()
	node.visible=quality!="classic"
	node.name="I4ExposedRoots"
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("i4_roots",true)
	node.set_meta("trees",used)
	node.set_meta("segments",segments)
	parent.add_child(node)

func presentation(p: Vector3,profile: String,wind: Vector2,reduce: bool,wet: float,snow: float) -> bool:
	var cell:=Vector2i(floori(p.x/float(world.get("chunk_size"))),floori(p.z/float(world.get("chunk_size"))))
	var changed: bool=quality!=profile or cell!=focus_cell
	quality=profile
	focus_cell=cell
	var sig: Array=[profile,wind.snapped(Vector2.ONE*0.02),reduce,roundi(wet*100.0),roundi(snow*100.0)]
	if sig!=uniform_signature:
		uniform_signature=sig
		land_material.set_shader_parameter("quality",0.0 if profile=="classic" else 0.55 if profile=="balanced" else 0.92 if profile=="high" else 1.0)
		land_material.set_shader_parameter("relief",0.0 if profile=="classic" else 0.55 if profile=="balanced" else 0.92)
		land_material.set_shader_parameter("parallax",0.062 if profile in ["ultra","cinematic"] else 0.027 if profile=="high" else 0.0)
		land_material.set_shader_parameter("wetness",wet)
		land_material.set_shader_parameter("snow_cover",snow)
		plant_material.set_shader_parameter("wind",wind)
		plant_material.set_shader_parameter("motion",0.0 if reduce else 1.0)
		authored_grass.climate(wind,reduce,wet,snow)
		for mat in [plant_material,rigid_material]:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("snow",snow)
	return changed

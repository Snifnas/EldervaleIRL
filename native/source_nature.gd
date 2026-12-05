extends Node3D
# Browser-authored geometry templates and exact deterministic instance transforms.
const ROOT="res://assets/world/"
var templates: Dictionary={}
var meshes: Dictionary={}
var cells: Dictionary={}
var live: Dictionary={}
var wildlife_by_cell: Dictionary={}
var ground_offset: Callable
var grass_height_query: Callable
var root_builder: Callable
var pending: Array[Vector2i]=[]
var managed_streaming: bool=false
var native_archive_exclusion: bool=false
var native_wayfarer_exclusion: bool=false
const WAYFARER_SITE=preload("res://wayfarer_site.gd")
const ARCHIVE_SITE=preload("res://lantern_archive_site.gd")
var uniform_clock: float=0.0
var focus:=Vector2i(999,999)
var last_lod_pos:=Vector3.INF
var last_quality: String=""
var lod_updates: int=0
var last_uniform_pos:=Vector3.INF
var last_uniform_wind:=Vector2(INF,INF)
var last_uniform_wet: float=-1.0
var last_uniform_snow: float=-1.0
var last_uniform_quality: String=""
var last_uniform_reduce: bool=false
var uniforms_dirty: bool=true
var texture_cache: Dictionary={}
var regional_field: Texture2D
var regional_edge: float=98.0
const PBR=preload("res://pbr_library.gd")
const AAA3=preload("res://aaa3_trees.gd")
const AAA9=preload("res://aaa9_lighting.gd")
const AAA13=preload("res://aaa13_budget.gd")
const AAA14=preload("res://aaa14_polish.gd")
const HF1=preload("res://hf1_trees.gd")
const HF_GROUND=preload("res://hf1_ground_models.gd")
const SEASON=preload("res://seasonal_foliage.gd")
var season_state:=Vector4(0,1,0,0)
var season_date: String=""
var season_preview: String=""
var season_next_check: int=0
const BOTANY=preload("res://region_botany.gd")
var seasonal_trees: Dictionary={}
var litter_mesh: ArrayMesh
var litter_material: StandardMaterial3D
var litter_last_wet: float=-1.0
var falling_leaves: CPUParticles3D
var leaf_fx_next: int=0
var leaf_fx_anchor:=Vector3.INF
# The HF1 scope is the natural layer; manufactured objects are handled by HF4.
const HF1_NATURAL=["oak","pine","birch","willow","tree","bush","shrub","rock","grass","fern","reed","flowers","pebbles","mushrooms","log","stump","woodpile","planter","hay","crop","clover","litter","twig","straw","shell","microstone","moss","shavings","cone","root","feather"]
var hf1_missing: Dictionary={}
var hf1_seen: Dictionary={}
var hf1_species_seen: Dictionary={}
var hf1=HF1.new()
var hf1_active: int=0
var hf1_active_plants: int=0
var last_artist_enabled: bool=true
var last_lod_ms: int=-1000
var bark_cache: Dictionary={}

func _json(file: String) -> Variant:
	var bytes:=FileAccess.get_file_as_bytes(ROOT+file).decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP)
	return JSON.parse_string(bytes.get_string_from_utf8())

var civic_exclusion: Callable
var annex_plan: RefCounted
var annex_cells: Dictionary={}

func install_annex(plan: RefCounted) -> void:
	annex_plan=plan
	annex_cells.clear()
	for cell in plan.call("cells_for_stream"):
		annex_cells[cell]=true

func open(keys: Array) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--season-date="):
			var date: String=arg.trim_prefix("--season-date=")
			if SEASON.valid_date(date): season_preview=date
	_refresh_season(true)
	var parsed: Variant=_json("nature_templates.json.gz")
	if not parsed is Dictionary:
		push_error("Missing native vegetation templates")
		return
	templates=parsed
	for key in keys:
		var pieces: PackedStringArray=str(key).split("_")
		cells[Vector2i(int(pieces[0]),int(pieces[1]))]=str(key)

func stream_at(cell: Vector2i,immediate: bool=false) -> void:
	if focus==cell and not immediate: return
	focus=cell
	last_lod_pos=Vector3.INF
	pending.clear()
	for k in live.keys():
		if maxi(absi(k.x-cell.x),absi(k.y-cell.y))>2:
			live[k].hide()
			live[k].queue_free()
			live.erase(k)
			wildlife_by_cell.erase(k)
			seasonal_trees.erase(k)
	for r in range(3):
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				if maxi(absi(x),absi(z))!=r: continue
				var k:=cell+Vector2i(x,z)
				if (not cells.has(k) and not annex_cells.has(k)) or live.has(k): continue
				if immediate and r==0 and cells.has(k): _load_cell(k)
				else: pending.append(k)

func _process(delta: float) -> void:
	uniform_clock+=delta
	if not managed_streaming: stream_one()

func stream_one() -> void:
	if not pending.is_empty(): _load_cell(pending.pop_front())

func set_regional_field(texture: Texture2D,edge: float) -> void:
	regional_field=texture
	regional_edge=edge
	for parts in meshes.values():
		for mesh in parts:
			var mat: ShaderMaterial=mesh.surface_get_material(0)
			mat.set_shader_parameter("regional_field",regional_field)
			mat.set_shader_parameter("regional_edge",regional_edge)
			mat.set_shader_parameter("has_regional_field",regional_field!=null)

func _template(key: String) -> Array:
	if meshes.has(key): return meshes[key]
	if key.begins_with("aaa3:"): return _hero_template(key)
	var result: Array=[]
	for d in templates.get(key,[]):
		var pos: Array=d["position"]
		var norm: Array=d["normal"]
		var uv: Array=d["uv"]
		var vertices:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var uvs:=PackedVector2Array()
		var count: int=pos.size()/3
		vertices.resize(count)
		normals.resize(count)
		uvs.resize(count)
		for i in range(count):
			var src: int=i
			if i%3==1: src=i+1
			elif i%3==2: src=i-1
			vertices[i]=Vector3(pos[src*3],pos[src*3+1],pos[src*3+2])
			normals[i]=Vector3(norm[src*3],norm[src*3+1],norm[src*3+2])
			uvs[i]=Vector2(uv[src*2],uv[src*2+1])
		var woody: bool=AAA14.woody_part(key,result.is_empty(),d["color"],float(d.get("alpha",0)))
		if woody: normals=AAA14.smooth_wood(vertices,normals)
		var arrays: Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=uvs
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://source_nature.gdshader")
		if regional_field!=null:
			mat.set_shader_parameter("regional_field",regional_field)
			mat.set_shader_parameter("regional_edge",regional_edge)
			mat.set_shader_parameter("has_regional_field",true)
		var c: Array=d["color"]
		# Original Three.js material colours are already linear.
		mat.set_shader_parameter("tint",Vector4(c[0],c[1],c[2],1.0))
		var texture: String=str(d.get("texture",""))
		if not texture.is_empty():
			if not texture_cache.has(texture):
				var path: String=ROOT+texture
				if ResourceLoader.exists(path):
					var imported: Texture2D=load(path) as Texture2D
					if imported!=null: texture_cache[texture]=imported
			if texture_cache.has(texture):
				mat.set_shader_parameter("tex",texture_cache[texture])
				mat.set_shader_parameter("textured",true)
		mat.set_shader_parameter("alpha_cut",float(d.get("alpha",0)))
		var crown: bool=not woody and key.get_slice(":",0) in ["oak","pine","birch","willow","tree"]
		mat.set_shader_parameter("foliage",crown or float(d.get("alpha",0))>0.0 or key.begins_with("grass") or key.begins_with("fern") or key.begins_with("flowers"))
		mat.set_shader_parameter("wind",0.30 if key.begins_with("grass") or key.begins_with("fern") or key.begins_with("reed") or key.begins_with("flowers") else 0.004 if crown or float(d.get("alpha",0))>0 else 0.0)
		var material_kind: int=1 if woody else 2 if key.begins_with("rock") or key.begins_with("pebbles") else 0
		mat.set_shader_parameter("material_kind",material_kind)
		var photos: Dictionary=PBR.get_bundle()
		if material_kind>0 and not photos.is_empty():
			mat.set_shader_parameter("photo_albedo",photos["textures"][0])
			mat.set_shader_parameter("photo_surface",photos["textures"][2])
			mat.set_shader_parameter("photo_layer",float(photos["names"]["timber" if material_kind==1 else "rock"]))
			mat.set_shader_parameter("has_photos",true)
		mesh.surface_set_material(0,mat)
		result.append(mesh)
	meshes[key]=result
	uniforms_dirty=true
	return result

func _hero_template(key: String) -> Array:
	var original: String=key.trim_prefix("aaa3:")
	var originals: Array=_template(original)
	var generated: Array=AAA3.geometry(original)
	if originals.size()!=2 or generated.size()!=2: return originals
	# Geometry cached independently; duplicate the mesh resource so every
	# nature system owns its own mutable shader uniform state.
	var parts: Array=[]
	for i in range(2):
		var mesh: ArrayMesh=generated[i].duplicate() as ArrayMesh
		var mat: ShaderMaterial=originals[i].surface_get_material(0).duplicate() as ShaderMaterial
		mat.set_shader_parameter("hero_tree",true)
		mat.set_shader_parameter("hero_leaf",i==1)
		mat.set_shader_parameter("textured",false)
		mat.set_shader_parameter("alpha_cut",0.0)
		mat.set_shader_parameter("foliage",i==1)
		mat.set_shader_parameter("wind",0.009)
		if i==0:
			var species: String=original.get_slice(":",0)
			var textures: Array=_bark(species)
			if textures.size()==3:
				mat.set_shader_parameter("bark_color",textures[0])
				mat.set_shader_parameter("bark_normal",textures[1])
				mat.set_shader_parameter("bark_surface",textures[2])
				mat.set_shader_parameter("has_bark",true)
		mesh.surface_set_material(0,mat)
		parts.append(mesh)
	meshes[key]=parts
	uniforms_dirty=true
	return parts

func _bark(species: String) -> Array:
	if bark_cache.has(species): return bark_cache[species]
	var root: String="res://assets/forest/"+species+"/"
	var result: Array=[]
	for file in ["albedo.png","normal.png","surface.png"]:
		if not ResourceLoader.exists(root+file):
			bark_cache[species]=[]
			return []
		var tex: Texture2D=load(root+file) as Texture2D
		if tex==null:
			bark_cache[species]=[]
			return []
		result.append(tex)
	bark_cache[species]=result
	return result

func _selected_tree(key: String,p: Dictionary,point: Vector3) -> String:
	var kind: String=key.get_slice(":",0)
	if kind!="oak" and kind!="tree": return kind
	var world: Node=get_parent()
	if not is_instance_valid(world) or not world.has_method("gate"): return "oak"
	var region: String=str(world.call("gate",Vector2(point.x,point.z)))
	var rank: int=point_rank(p)%100
	if region in ["eastmere","mossfen","tide"] and rank<42: return "willow"
	if region in ["frostpine","crown","briarwood","amber"] and rank<36: return "birch"
	return "oak"

func _load_cell(cell: Vector2i) -> void:
	if live.has(cell): return
	if not cells.has(cell):
		if annex_cells.has(cell): _load_annex_cell(cell)
		return
	var parsed: Variant=_json("nature_"+str(cells[cell])+".json.gz")
	if not parsed is Array:
		push_error("Missing nature cell "+str(cell))
		return
	var holder:=Node3D.new()
	add_child(holder)
	live[cell]=holder
	var groups: Dictionary={}
	var anchors:=PackedVector3Array()
	var trees: Array=[]
	var deciduous: Array=[]
	for p in parsed:
		var key: String=str(p["key"])
		var point: Vector3=grounded_origin(p["matrix"])
		if native_archive_exclusion and ARCHIVE_SITE.exclude_nature(Vector2(point.x,point.z)): continue
		if native_wayfarer_exclusion and WAYFARER_SITE.exclude_nature(Vector2(point.x,point.z)): continue
		if civic_exclusion.is_valid() and key.get_slice(":",0) in ["grass","flowers"] and civic_exclusion.call(key.get_slice(":",0),Vector2(point.x,point.z)): continue
		p["_terrain_origin"]=point
		if key.get_slice(":",0) in ["oak","pine","birch","willow","tree"]:
			anchors.append(point+Vector3.UP*3.0)
			var a: Array=p["matrix"]
			if str(p.get("kind",""))!="sapling": trees.append({"point":Vector2(point.x,point.z),"scale":Vector3(a[4],a[5],a[6]).length()})
		if key.begins_with("grass") and grass_height_query.is_valid():
			p["_height_factor"]=float(grass_height_query.call(Vector2(point.x,point.z)))
		var selected: String=_selected_tree(key,p,point)
		if selected in ["oak","birch","willow","tree"]: deciduous.append(p)
		var group_key: String=key+"|"+selected
		if not groups.has(group_key): groups[group_key]=[]
		groups[group_key].append(p)
	wildlife_by_cell[cell]=anchors
	seasonal_trees[cell]=deciduous
	for group_key in groups:
		var key: String=str(group_key).get_slice("|",0)
		var species: String=str(group_key).get_slice("|",1)
		var instances: Array=groups[group_key]
		var near_root:=Node3D.new()
		holder.add_child(near_root)
		var kind: String=key.get_slice(":",0)
		# Use the same instance buffer for both LODs. Sort only grass so low
		# presets can reduce the visible count without directional bald patches.
		if kind=="grass":
			instances.sort_custom(func(a: Dictionary,b: Dictionary): return point_rank(a)<point_rank(b))
		var far_key: String=str(instances[0].get("far",""))
		var has_far: bool=not far_key.is_empty() and compatible_templates(templates.get(key,[]),templates.get(far_key,[]))
		near_root.set_meta("kind",kind)
		near_root.set_meta("near_key",key)
		near_root.set_meta("far_key",far_key if has_far else "")
		near_root.set_meta("using_far",false)
		_build_batch(near_root,key,instances,species)
	if root_builder.is_valid(): root_builder.call(holder,trees)
	# The old west edge and annex share cell -7. Append, never replace,
	# the exact original legacy instances and root/season state.
	if annex_cells.has(cell): _load_annex_cell(cell,holder)
	last_lod_pos=Vector3.INF

func _load_annex_cell(cell: Vector2i,existing: Node3D=null) -> void:
	if annex_plan==null or not annex_plan.get("ready"): return
	var holder: Node3D=existing
	if holder==null:
		holder=Node3D.new()
		holder.name="AE8_ArtistLandscape_"+str(cell.x)+"_"+str(cell.y)
		add_child(holder)
		live[cell]=holder
	if holder.has_meta("ae8_artist_cell"): return
	holder.set_meta("ae8_artist_cell",true)
	var groups: Dictionary={}
	var anchors: PackedVector3Array=wildlife_by_cell.get(cell,PackedVector3Array())
	var deciduous: Array=seasonal_trees.get(cell,[])
	for row in annex_plan.call("rows_for",cell):
		var key: String=str(row.kind)
		if not groups.has(key): groups[key]=[]
		groups[key].append(row)
		if row["class"]=="tree":
			var xf: Transform3D=row.transform
			anchors.append(xf.origin+Vector3.UP*3.0)
			if key!="pine":
				# Same legacy seasonal litter/particle data contract.
				var a: Array=[xf.basis.x.x,xf.basis.x.y,xf.basis.x.z,0,xf.basis.y.x,xf.basis.y.y,xf.basis.y.z,0,xf.basis.z.x,xf.basis.z.y,xf.basis.z.z,0,xf.origin.x,xf.origin.y,xf.origin.z,1]
				var asset: Dictionary=annex_plan.get("assets")[key]
				var crown_y: float=float(asset.bounds.size.y)*xf.basis.y.length()*0.72
				deciduous.append({"matrix":a,"_terrain_origin":xf.origin,"_annex":true,"_crown_height":crown_y})
	wildlife_by_cell[cell]=anchors
	seasonal_trees[cell]=deciduous
	for key in groups:
		var asset: Dictionary=annex_plan.get("assets")[key]
		var instances: Array=groups[key]
		if key=="grass":
			instances.sort_custom(func(a: Dictionary,b: Dictionary): return _annex_rank(a.point)<_annex_rank(b.point))
		var group:=Node3D.new()
		holder.add_child(group)
		group.set_meta("kind",key)
		group.set_meta("near_key",asset.key)
		group.set_meta("artist_direct",true)
		group.set_meta("artist_far",asset.far)
		group.set_meta("artist_near",asset.near)
		group.set_meta("hf1_species",key)
		group.set_meta("hf1_source","annex_approved")
		group.set_meta("ae8_cover",asset["class"]=="cover")
		group.set_meta("ae8_artist_group",true)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=asset.far
		mm.instance_count=instances.size()
		for i in range(instances.size()): mm.set_instance_transform(i,instances[i].transform)
		var batch:=MultiMeshInstance3D.new()
		batch.name="HF1Authored"
		batch.multimesh=mm
		batch.extra_cull_margin=0.8
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(batch)
		hf1_seen[key]=true
		if asset["class"]=="tree": hf1_species_seen[key]=true
	uniforms_dirty=true
	last_lod_pos=Vector3.INF

static func _annex_rank(p: Vector2) -> int:
	return posmod(roundi(p.x*1000.0)*73856093 ^ roundi(p.y*1000.0)*19349663,2147483647)

func wildlife_anchors(listener: Vector3) -> PackedVector3Array:
	var result:=PackedVector3Array()
	for anchors in wildlife_by_cell.values():
		for point in anchors:
			var distance: float=listener.distance_squared_to(point)
			if distance>=81.0 and distance<=1024.0: result.append(point)
	return result

func grounded_origin(matrix: Array) -> Vector3:
	var x: float=float(matrix[12])
	var z: float=float(matrix[14])
	var y: float=float(matrix[13])
	if ground_offset.is_valid(): y+=float(ground_offset.call(x,z))
	return Vector3(x,y,z)

static func point_rank(point: Dictionary) -> int:
	var matrix: Array=point["matrix"]
	return posmod(roundi(float(matrix[12])*1000.0)*73856093 ^ roundi(float(matrix[14])*1000.0)*19349663,2147483647)

static func visible_count(count: int,kind: String,quality: String) -> int:
	if kind!="grass": return count
	var density: float=0.52 if quality=="classic" else 0.78 if quality=="balanced" else 1.0
	return mini(count,maxi(0,ceili(count*density)))

static func compatible_templates(near: Array,far: Array) -> bool:
	if near.is_empty() or near.size()!=far.size(): return false
	for i in range(near.size()):
		if near[i].get("color")!=far[i].get("color") or near[i].get("texture")!=far[i].get("texture") or near[i].get("alpha")!=far[i].get("alpha"): return false
	return true

static func far_distance(kind: String,quality: String) -> float:
	var premium: bool=quality in ["ultra","cinematic"]
	if kind=="grass": return 18.0 if premium else 12.0 if quality=="high" else 8.0
	return 32.0 if premium else 24.0 if quality=="high" else 16.0

func _build_batch(parent: Node3D,key: String,instances: Array,species: String="") -> void:
	var defs: Array=_template(key)
	var kind: String=key.get_slice(":",0)
	if species.is_empty(): species=kind
	# Install the artist batch at cell construction. No legacy meshes are
	# instantiated for a supported and successfully fitted family.
	var scan: ArrayMesh=HF_GROUND.fit_template(key,defs)
	if scan==null and kind=="reed" and not defs.is_empty():
		var reed_bounds: AABB=defs[0].get_aabb()
		for part in defs: reed_bounds=reed_bounds.merge(part.get_aabb())
		scan=HF_GROUND.fit("cattail",reed_bounds)
	if not defs.is_empty() and (species in ["oak","birch","willow"] or kind=="shavings"):
		var bounds: AABB=defs[0].get_aabb()
		for part in defs: bounds=bounds.merge(part.get_aabb())
		var id: String="bark_debris" if kind=="shavings" else species
		scan=HF_GROUND.fit(id,bounds)
	if key.begins_with("pine:") and not defs.is_empty():
		var bounds: AABB=defs[0].get_aabb()
		for part in defs: bounds=bounds.merge(part.get_aabb())
		var original_pine: ArrayMesh=HF_GROUND.fit("pine_original",bounds)
		if original_pine!=null: scan=original_pine
	if scan!=null or hf1.eligible(key):
		var far: ArrayMesh=scan if scan!=null else hf1.fit(key,defs,true)
		var near: ArrayMesh=scan if scan!=null else hf1.fit(key,defs,false)
		if far!=null and near!=null:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=far
			mm.instance_count=instances.size()
			for i in range(instances.size()):
				var p: Dictionary=instances[i]
				var a: Array=p["matrix"]
				var basis:=Basis(Vector3(a[0],a[1],a[2]),Vector3(a[4],a[5],a[6]),Vector3(a[8],a[9],a[10]))
				if p.has("_height_factor"): basis.y*=float(p["_height_factor"])
				var origin: Vector3=p["_terrain_origin"] if p.has("_terrain_origin") else grounded_origin(a)
				mm.set_instance_transform(i,Transform3D(basis,origin))
			var node:=MultiMeshInstance3D.new()
			node.name="HF1Authored"
			node.multimesh=mm
			node.extra_cull_margin=0.8
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			parent.set_meta("artist_direct",true)
			parent.set_meta("hf1_species",species)
			parent.set_meta("hf1_source","scan" if scan!=null else "bank")
			if kind in HF1_NATURAL:
				hf1_seen[kind]=true
				if species in ["oak","birch","willow","pine"]: hf1_species_seen[species]=true
			parent.set_meta("artist_far",far)
			parent.set_meta("artist_near",near)
			uniforms_dirty=true
			return
	# Missing HF1 content is never displayed as a generated object.
	if kind in HF1_NATURAL:
		parent.set_meta("hf1_missing",true)
		if not hf1_missing.has(kind):
			hf1_missing[kind]=true
			push_warning("HF1 missing authored nature model: "+kind)
		return
	for part in range(defs.size()):
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=defs[part]
		mm.instance_count=instances.size()
		for i in range(instances.size()):
			var p: Dictionary=instances[i]
			var a: Array=p["matrix"]
			var basis:=Basis(Vector3(a[0],a[1],a[2]),Vector3(a[4],a[5],a[6]),Vector3(a[8],a[9],a[10]))
			if p.has("_height_factor"): basis.y*=float(p["_height_factor"])
			var origin: Vector3=p["_terrain_origin"] if p.has("_terrain_origin") else grounded_origin(a)
			mm.set_instance_transform(i,Transform3D(basis,origin))
			var c: Array=p["colors"][part]
			mm.set_instance_color(i,Color(c[0],c[1],c[2]))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.extra_cull_margin=0.8
		node.set_meta("canopy",key.begins_with("oak") or key.begins_with("pine") or key.begins_with("rock"))
		node.set_meta("near_shadow",key.begins_with("bush") or key.begins_with("fern") or key.begins_with("grass"))
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(node.get_meta("canopy")) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

func presentation(p: Vector3,reduce: bool,quality: String,wind: Vector2=Vector2(0.35,0.12),wet: float=0.0,snow: float=0.0,artist_enabled: bool=true) -> void:
	_refresh_season()
	_update_leaf_fx(p,quality,wind,reduce)
	if is_instance_valid(litter_material) and absf(wet-litter_last_wet)>0.025:
		litter_last_wet=wet
		litter_material.albedo_color=Color.WHITE.darkened(wet*0.20)
		litter_material.roughness=lerpf(0.93,0.65,wet)
	# Avoid repeating hundreds of identical uniform writes while stationary.
	var immediate: bool=uniforms_dirty or not last_uniform_pos.is_finite() or last_uniform_quality!=quality or last_uniform_reduce!=reduce
	var moving: bool=last_uniform_pos.distance_to(p)>0.10 or last_uniform_wind.distance_to(wind)>0.018 or absf(last_uniform_wet-wet)>0.015 or absf(last_uniform_snow-snow)>0.015
	if immediate or (uniform_clock>=0.10 and moving):
		uniform_clock=0.0
		for key in meshes:
			for mesh in meshes[key]:
				var mat: ShaderMaterial=mesh.surface_get_material(0)
				mat.set_shader_parameter("player_position",p)
				mat.set_shader_parameter("motion_scale",0.0 if reduce else 1.0)
				mat.set_shader_parameter("wind_vector",wind)
				mat.set_shader_parameter("wetness",wet)
				mat.set_shader_parameter("snow_cover",snow)
				mat.set_shader_parameter("detail_strength",0.0 if quality=="classic" else 0.55 if quality=="balanced" else 1.0)
		hf1.climate(wind,reduce,wet,snow)
		uniforms_dirty=false
		last_uniform_pos=p
		last_uniform_wind=wind
		last_uniform_wet=wet
		last_uniform_snow=snow
		last_uniform_quality=quality
		last_uniform_reduce=reduce
	if last_artist_enabled!=artist_enabled:
		last_lod_pos=Vector3.INF
		last_lod_ms=-1000
		last_artist_enabled=artist_enabled
	if last_lod_pos.is_finite() and last_lod_pos.distance_to(p)<2.0 and last_quality==quality: return
	var now: int=Time.get_ticks_msec()
	if last_quality==quality and now-last_lod_ms<120: return
	last_lod_ms=now
	last_lod_pos=p
	last_quality=quality
	lod_updates+=1
	var radius: int=1 if quality=="classic" else 2
	var new_templates: int=0
	var deferred_templates: bool=false
	var cover_near_remaining: int=4096 if quality in ["ultra","cinematic"] else 1024 if quality=="high" else 192
	hf1_active=0
	hf1_active_plants=0
	var ordered: Array=live.keys()
	var origin:=Vector2(p.x,p.z)
	ordered.sort_custom(func(a: Vector2i,b: Vector2i): return (Vector2(a)+Vector2(0.5,0.5)).distance_squared_to(origin/16.0)<(Vector2(b)+Vector2(0.5,0.5)).distance_squared_to(origin/16.0))
	for cell in ordered:
		var distance: int=maxi(absi(cell.x-focus.x),absi(cell.y-focus.y))
		live[cell].visible=distance<=radius
		if distance>radius: continue
		if season_state.w>0.0 and quality!="classic" and distance<=1 and not live[cell].has_meta("season_litter_built"):
			_build_season_litter(live[cell],seasonal_trees.get(cell,[]))
		var cell_center:=Vector2((cell.x+0.5)*16.0,(cell.y+0.5)*16.0)
		var meters: float=cell_center.distance_to(Vector2(p.x,p.z))
		for group in live[cell].get_children():
			if str(group.get_meta("kind",""))=="seasonal_litter":
				_update_litter(group,quality,distance)
				continue
			if bool(group.get_meta("i4_roots",false)):
				group.visible=quality!="classic" and distance<=1
				group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if distance==0 and quality in ["ultra","cinematic"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if bool(group.get_meta("hf1_missing",false)): continue
			var kind: String=str(group.get_meta("kind",""))
			if bool(group.get_meta("artist_direct",false)):
				var authored: MultiMeshInstance3D=group.get_node("HF1Authored") as MultiMeshInstance3D
				var mm: MultiMesh=authored.multimesh
				var plant: bool=bool(group.get_meta("ae8_cover",HF1.plant(HF1.variant(str(group.get_meta("near_key"))))))
				var near_mesh: ArrayMesh=group.get_meta("artist_near")
				var far_mesh: ArrayMesh=group.get_meta("artist_far")
				var near_distance: float=(24.0 if plant else 42.0) if quality in ["ultra","cinematic"] else (18.0 if plant else 32.0) if quality=="high" else (12.0 if plant else 24.0)
				var use_near: bool=quality!="classic" and meters<near_distance
				if plant and near_mesh!=far_mesh:
					use_near=use_near and mm.instance_count<=cover_near_remaining
					if use_near: cover_near_remaining-=mm.instance_count
				var selected: ArrayMesh=near_mesh if use_near else far_mesh
				if mm.mesh!=selected: mm.mesh=selected
				mm.visible_instance_count=visible_count(mm.instance_count,kind,quality)
				authored.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not plant and distance<=1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if plant: hf1_active_plants+=mm.visible_instance_count
				else: hf1_active+=mm.visible_instance_count
				continue
			var threshold: float=far_distance(kind,quality)
			var far_key: String=str(group.get_meta("far_key",""))
			var was_far: bool=bool(group.get_meta("using_far",false))
			var near_key: String=str(group.get_meta("near_key"))
			var current: String=str(group.get_meta("current_lod",near_key))
			var count: int=0
			if group.get_child_count()>0:
				var first: MultiMeshInstance3D=group.get_child(0) as MultiMeshInstance3D
				if first!=null and first.multimesh!=null: count=first.multimesh.instance_count
			# HF1 objects were handled above. Only HF4 manufactured scenery uses
			# the original template path while that separate stage is in migration.
			var hero: bool=false
			var use_far: bool=not far_key.is_empty() and distance>0 and meters>threshold+(2.0 if not was_far else -2.0)
			var lod_key: String=far_key if use_far else near_key
			if lod_key!=current and hero and not AAA3.is_cached(near_key) and new_templates>=1:
				deferred_templates=true
				lod_key=current
			if lod_key!=current:
				if hero and not AAA3.is_cached(near_key): new_templates+=1
				var defs: Array=_template(lod_key)
				if defs.size()==group.get_child_count():
					for i in range(defs.size()):
						var batch: MultiMeshInstance3D=group.get_child(i) as MultiMeshInstance3D
						batch.multimesh.mesh=defs[i]
					group.set_meta("using_far",use_far)
					group.set_meta("current_lod",lod_key)
			for node in group.get_children():
				node.visible=true
				var mm: MultiMesh=node.multimesh
				var visible: int=visible_count(mm.instance_count,kind,quality)
				if mm.visible_instance_count!=visible: mm.visible_instance_count=visible
				var casts: bool=AAA9.tree_shadow(quality,distance,bool(node.get_meta("canopy",false)),hero,bool(node.get_meta("near_shadow",false)))
				var setting: int=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if node.cast_shadow!=setting: node.cast_shadow=setting
	if deferred_templates: last_lod_pos=Vector3.INF

func set_season_preview(date: String) -> bool:
	if not date.is_empty() and not SEASON.valid_date(date): return false
	season_preview=date
	_refresh_season(true)
	return true

func _refresh_season(force: bool=false) -> void:
	var now: int=Time.get_ticks_msec()
	if not force and now<season_next_check: return
	season_next_check=now+60000
	var date: String=SEASON.live_date() if season_preview.is_empty() else season_preview
	if date==season_date and not force: return
	season_date=date
	var next: Vector4=SEASON.sample_date(date)
	if next==season_state and not force: return
	season_state=next
	RenderingServer.global_shader_parameter_set("tree_season_state",season_state)
	last_lod_pos=Vector3.INF
	leaf_fx_next=0

# Extra ground litter uses existing authored regional botanical leaves, not
# altered tree meshes. One small batch per streamed oak cell, never per leaf.
func _build_season_litter(holder: Node3D,oaks: Array) -> void:
	if holder.has_meta("season_litter_built"): return
	holder.set_meta("season_litter_built",true)
	if oaks.is_empty() or not is_instance_valid(get_parent()) or not get_parent().has_method("height"): return
	if litter_mesh==null:
		litter_mesh=BOTANY.make("autumn",Color("#987047"),0)
		litter_material=StandardMaterial3D.new()
		litter_material.vertex_color_use_as_albedo=true
		litter_material.cull_mode=BaseMaterial3D.CULL_DISABLED
		litter_material.roughness=0.93
		litter_mesh.surface_set_material(0,litter_material)
	var patches: Array=[]
	for point in oaks:
		var a: Array=point["matrix"]
		var seed_value: int=point_rank(point)
		var scale_value: float=clampf(Vector3(a[0],a[1],a[2]).length(),0.55,3.0)
		for j in range(3):
			var angle: float=float(posmod(seed_value+j*911,6283))*0.001
			var radius: float=scale_value*(0.30+0.27*float(j))
			var x: float=float(a[12])+cos(angle)*radius
			var z: float=float(a[14])+sin(angle)*radius
			if get_parent().has_method("river_x") and absf(x-float(get_parent().call("river_x",z)))<float(get_parent().get("river_width"))+0.12: continue
			var y: float
			if point.get("_annex",false):
				if annex_plan==null or not annex_plan.call("litter_allowed",Vector2(x,z)): continue
				y=float(annex_plan.get("land").call("height",Vector2(x,z)))
			else: y=float(get_parent().call("height",x,z))
			var tree_origin: Vector3=point.get("_terrain_origin",grounded_origin(a))
			if not is_finite(y) or absf(y-tree_origin.y)>0.65: continue
			patches.append({"rank":posmod(seed_value+j*83492791,2147483647),"transform":Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*clampf(scale_value*0.65,0.65,1.6)),Vector3(x,y+0.018,z))})
	if patches.is_empty(): return
	patches.sort_custom(func(a: Dictionary,b: Dictionary):return int(a["rank"])<int(b["rank"]))
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=litter_mesh
	mm.instance_count=patches.size()
	for i in range(patches.size()): mm.set_instance_transform(i,patches[i]["transform"])
	mm.visible_instance_count=0
	var group:=Node3D.new()
	group.set_meta("kind","seasonal_litter")
	holder.add_child(group)
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(node)
	_update_litter(group,last_quality if not last_quality.is_empty() else "balanced",2)

func _update_litter(group: Node3D,quality: String,distance: int) -> void:
	var node: MultiMeshInstance3D=group.get_child(0) as MultiMeshInstance3D
	var fraction: float=season_state.w*(0.0 if quality=="classic" or distance>1 else 0.55 if quality=="balanced" else 1.0)
	var count: int=roundi(float(node.multimesh.instance_count)*fraction)
	if node.multimesh.visible_instance_count!=count: node.multimesh.visible_instance_count=count
	group.visible=count>0

# A single bounded local emitter. Select an actual nearby deciduous crown,
# not a camera-attached confetti field. Never simulate distant individual leaves.
func _update_leaf_fx(p: Vector3,quality: String,wind: Vector2,reduce: bool) -> void:
	var active: bool=not reduce and quality in ["high","ultra","cinematic"] and season_state.x>0.5 and season_state.y>0.06 and season_state.y<0.92
	if not active:
		_stop_leaf_fx()
		return
	var now: int=Time.get_ticks_msec()
	if now<leaf_fx_next: return
	leaf_fx_next=now+750
	var best:=Vector3.INF
	var best_distance: float=9.0
	for cell in seasonal_trees:
		if maxi(absi(cell.x-focus.x),absi(cell.y-focus.y))>1: continue
		for point in seasonal_trees[cell]:
			var a: Array=point["matrix"]
			var distance: float=Vector2(float(a[12])-p.x,float(a[14])-p.z).length()
			if distance>=best_distance: continue
			best_distance=distance
			var tree_origin: Vector3=point.get("_terrain_origin",grounded_origin(a))
			best=tree_origin+Vector3.UP*float(point._crown_height) if point.has("_crown_height") else tree_origin+Vector3(a[4],a[5],a[6])*2.55
	if not best.is_finite():
		_stop_leaf_fx()
		return
	if not is_instance_valid(falling_leaves):
		var leaf:=SurfaceTool.new()
		leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
		BOTANY.leaf(leaf,Vector3.ZERO,Vector3(0.085,0.008,0),0.025,Color("#bf8a43"),0.014)
		var mesh: ArrayMesh=leaf.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=0.92
		mesh.surface_set_material(0,mat)
		falling_leaves=CPUParticles3D.new()
		falling_leaves.emitting=false
		falling_leaves.amount=18
		falling_leaves.lifetime=3.0
		falling_leaves.local_coords=false
		falling_leaves.mesh=mesh
		falling_leaves.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		falling_leaves.emission_box_extents=Vector3(0.65,0.22,0.65)
		falling_leaves.direction=Vector3(0,-1,0)
		falling_leaves.spread=35.0
		falling_leaves.initial_velocity_min=0.10
		falling_leaves.initial_velocity_max=0.28
		falling_leaves.angular_velocity_min=-80.0
		falling_leaves.angular_velocity_max=80.0
		falling_leaves.scale_amount_min=0.75
		falling_leaves.scale_amount_max=1.35
		falling_leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(falling_leaves)
	if best!=leaf_fx_anchor:
		leaf_fx_anchor=best
		falling_leaves.global_position=best
	falling_leaves.gravity=Vector3(wind.x*0.24,-0.48,wind.y*0.24)
	if not falling_leaves.emitting: falling_leaves.emitting=true

func _stop_leaf_fx() -> void:
	if is_instance_valid(falling_leaves) and falling_leaves.emitting: falling_leaves.emitting=false
	leaf_fx_anchor=Vector3.INF

func set_season_outdoor_active(active: bool) -> void:
	if not active: _stop_leaf_fx()
	else: leaf_fx_next=0

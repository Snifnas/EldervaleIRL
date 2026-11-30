extends Node3D
# Browser-authored geometry templates and exact deterministic instance transforms.
const ROOT="res://assets/world/"
var templates: Dictionary={}
var meshes: Dictionary={}
var cells: Dictionary={}
var live: Dictionary={}
var pending: Array[Vector2i]=[]
var focus:=Vector2i(999,999)

func _json(file: String) -> Variant:
	var bytes:=FileAccess.get_file_as_bytes(ROOT+file).decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP)
	return JSON.parse_string(bytes.get_string_from_utf8())

func open(keys: Array) -> void:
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
	pending.clear()
	for k in live.keys():
		if maxi(absi(k.x-cell.x),absi(k.y-cell.y))>2:
			live[k].queue_free()
			live.erase(k)
	for r in range(3):
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				if maxi(absi(x),absi(z))!=r: continue
				var k:=cell+Vector2i(x,z)
				if not cells.has(k) or live.has(k): continue
				if immediate and r==0: _load_cell(k)
				else: pending.append(k)

func _process(_delta: float) -> void:
	if not pending.is_empty():
		_load_cell(pending.pop_front())

func _template(key: String) -> Array:
	if meshes.has(key): return meshes[key]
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
		var arrays: Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=uvs
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://source_nature.gdshader")
		var c: Array=d["color"]
		# Original Three.js material colours are already linear.
		mat.set_shader_parameter("tint",Vector4(c[0],c[1],c[2],1.0))
		var texture: String=str(d.get("texture",""))
		if not texture.is_empty():
			var image:=Image.load_from_file(ROOT+texture)
			if image!=null and not image.is_empty():
				image.generate_mipmaps()
				mat.set_shader_parameter("tex",ImageTexture.create_from_image(image))
				mat.set_shader_parameter("textured",true)
		mat.set_shader_parameter("alpha_cut",float(d.get("alpha",0)))
		mat.set_shader_parameter("foliage",float(d.get("alpha",0))>0.0 or key.begins_with("grass") or key.begins_with("fern") or key.begins_with("flowers"))
		mat.set_shader_parameter("wind",0.30 if key.begins_with("grass") or key.begins_with("fern") or key.begins_with("reed") or key.begins_with("flowers") else 0.006 if float(d.get("alpha",0))>0 else 0.0)
		mesh.surface_set_material(0,mat)
		result.append(mesh)
	meshes[key]=result
	return result

func _load_cell(cell: Vector2i) -> void:
	if live.has(cell) or not cells.has(cell): return
	var parsed: Variant=_json("nature_"+str(cells[cell])+".json.gz")
	if not parsed is Array:
		push_error("Missing nature cell "+str(cell))
		return
	var holder:=Node3D.new()
	add_child(holder)
	live[cell]=holder
	var groups: Dictionary={}
	for p in parsed:
		var key: String=str(p["key"])
		if not groups.has(key): groups[key]=[]
		groups[key].append(p)
	for key in groups:
		var instances: Array=groups[key]
		var defs: Array=_template(key)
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
				mm.set_instance_transform(i,Transform3D(basis,Vector3(a[12],a[13],a[14])))
				var c: Array=p["colors"][part]
				mm.set_instance_color(i,Color(c[0],c[1],c[2]))
			var node:=MultiMeshInstance3D.new()
			node.multimesh=mm
			node.set_meta("canopy",key.begins_with("oak") or key.begins_with("pine") or key.begins_with("rock"))
			node.set_meta("near_shadow",key.begins_with("bush") or key.begins_with("fern") or key.begins_with("grass"))
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(node.get_meta("canopy")) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(node)

func presentation(p: Vector3,reduce: bool,quality: String,wind: Vector2=Vector2(0.35,0.12),wet: float=0.0) -> void:
	for key in meshes:
		for mesh in meshes[key]:
			var mat: ShaderMaterial=mesh.surface_get_material(0)
			mat.set_shader_parameter("player_position",p)
			mat.set_shader_parameter("motion_scale",0.0 if reduce else 1.0)
			mat.set_shader_parameter("wind_vector",wind)
			mat.set_shader_parameter("wetness",wet)
	var radius: int=1 if quality=="classic" else 2
	for cell in live:
		var distance: int=maxi(absi(cell.x-focus.x),absi(cell.y-focus.y))
		live[cell].visible=distance<=radius
		for node in live[cell].get_children():
			var casts: bool=bool(node.get_meta("canopy",false)) or (distance==0 and quality in ["ultra","cinematic"] and bool(node.get_meta("near_shadow",false)))
			var setting: int=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if node.cast_shadow!=setting: node.cast_shadow=setting

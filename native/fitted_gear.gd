extends RefCounted
# Port v48/v67 fittedSurface: retain mesh topology, skeletal joint weights,
# normals, UVs and index buffers; bounded front plate relief and material colour.
static var cache: Dictionary={}
static func classify(item: Dictionary,slot: String,name: String) -> String:
	if name.is_empty(): return ""
	var d: String=str(item.get("design",""))
	var lower: String=name.to_lower()
	var metal: bool="platelegs" in lower or "metal" in lower or "armour" in lower or "armor" in lower or item.get("set")=="sentinel"
	if slot=="body":
		if d=="brigandine": return "brigandine"
		if "platebody" in lower or "chestplate" in lower: return "plate"
		if d in ["apron","robe","coat","archivist"]: return d
		if item.get("relic65",false): return "coat"
	if slot=="legs" and (metal or item.get("relic65",false)): return "metal" if metal else "cloth"
	if slot=="feet":
		var metal_boot: bool=lower in ["bronze boots","iron boots","steel boots","black boots","mithril boots","adamant boots","rune boots","dragon boots"] or item.get("set")=="sentinel"
		if metal_boot or item.get("relic65",false): return "metal" if metal_boot else "glove"
	if slot=="hands" and ("glove" in lower or "gauntlet" in lower): return "glove"
	return ""

static func color_at(p: Vector3,base: Color,accent: Color,kind: String,relic: bool) -> Color:
	var c: Color=base
	var dark: Color=base*0.56
	var light: Color=base.lerp(Color("#eee4d0"),0.19)
	var body: bool=kind in ["plate","brigandine"]
	if body:
		var edge: bool=absf(p.x)>0.16 or p.y<0.98 or p.y>1.49
		var seam: float=minf(absf(p.y-1.10),minf(absf(p.y-1.18),absf(p.y-1.26)))
		if edge: c=c.lerp(dark,0.28)
		elif p.z>-0.02 and seam<0.012: c=c.lerp(dark,0.44)
		else: c=c.lerp(light,0.25+maxf(0,1-absf(p.x)*6)*0.18)
	elif kind=="apron":
		var front: bool=p.z>0.025 and absf(p.x)<0.14 and p.y<1.38
		if not front: c=c.lerp(Color("#574a3b"),0.57)
		elif p.y<1.01: c=c.lerp(dark,0.12)
	elif kind in ["robe","coat"]:
		var trim: bool=absf(p.x)<0.026 and p.z>0.045
		c=c.lerp(Color("#bda67b") if trim else dark,0.43 if trim else 0.11)
	elif kind=="archivist":
		# Tailored charcoal coat, burgundy waistcoat, pale collar and brass trim.
		var front: bool=p.z>0.02
		var lapel: float=0.052+clampf((p.y-1.10)*0.20,0.0,0.06)
		if front and absf(p.x)<lapel and p.y>1.02 and p.y<1.46:
			c=accent.lerp(Color("#47242e"),0.25)
			if p.y>1.39 and absf(p.x)<0.035: c=Color("#ded0b5")
			elif absf(p.x)<0.013: c=c.darkened(0.20)
		elif front and absf(absf(p.x)-lapel)<0.018 and p.y>1.14: c=Color("#5e4d4d")
		else: c=base.lerp(Color("#252329"),0.28)
	elif kind=="archivist_sleeve":
		c=base.lerp(Color("#26252a"),0.3)
	elif kind=="glove": c=c.lerp(dark,0.14)
	elif kind=="metal": c=c.lerp(light,0.13+absf(sin(p.y*18))*0.10)
	if relic:
		var band: float=absf(sin(p.y*31+p.x*5))
		c*=1.0+0.04*sin(p.x*110+p.y*90)
		if (body or kind in ["robe","coat","apron"]) and p.z>-0.015:
			var line: bool=absf(absf(p.x)-(0.055+0.02*sin(p.y*11)))<0.009
			if line or p.y<0.99 or p.y>1.41: c=c.lerp(accent,0.70)
			elif absf(p.x)>0.145 and band<0.20: c=c.lerp(accent,0.35)
		elif band<0.13: c=c.lerp(accent,0.45)
	c.a=1.0
	return c

static func construction(kind: String) -> int:
	match kind:
		"brigandine": return 1
		"metal","plate": return 2
		"glove","coat","leather": return 3
		"robe","archivist": return 4
	return 0

static func armour_relief(p: Vector3,kind: String) -> float:
	# Bounded geometric relief on existing skin-weighted plate vertices.
	# Suppress neck, shoulder openings, waist and side seams to prevent gaps.
	if kind not in ["plate","brigandine"]: return 0.0
	var front: float=smoothstep(0.03,0.105,p.z)
	var sides: float=1.0-smoothstep(0.13,0.18,absf(p.x))
	var vertical: float=smoothstep(0.98,1.09,p.y)*(1.0-smoothstep(1.36,1.46,p.y))
	var ridge: float=pow(1.0-smoothstep(0.008,0.045,absf(p.x)),2.0)
	return front*sides*vertical*(0.002+ridge*0.004)

static func rest_channel(values: PackedVector3Array) -> PackedFloat32Array:
	var result:=PackedFloat32Array()
	result.resize(values.size()*3)
	for j in range(values.size()):
		result[j*3]=values[j].x
		result[j*3+1]=values[j].y
		result[j*3+2]=values[j].z
	return result

static func apply(node: MeshInstance3D,kind: String,item: Dictionary,base: Color,item_name: String="") -> bool:
	var original: ArrayMesh=node.mesh as ArrayMesh
	if original==null or original.get_blend_shape_count()>0: return false
	var grade: float=float(preload("res://source_gear.gd").finish_profile(item_name,"sword")["grade"])
	var key: String=str(original.get_instance_id())+":"+kind+":"+base.to_html()+":"+str(item.get("accent",""))+":"+str(item.get("relic65",false))+":"+str(grade)
	if cache.has(key):
		node.mesh=cache[key]
		return true
	var result:=ArrayMesh.new()
	var fitted: int=0
	for i in range(original.get_surface_count()):
		var arrays: Array=original.surface_get_arrays(i)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array: return false
		var format: int=original.surface_get_format(i)
		var flags: int=0
		for shift in [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT,Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]:
			flags|=format & (Mesh.ARRAY_FORMAT_CUSTOM_MASK<<shift)
		if (format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)!=0: flags|=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var mat: Material=node.get_active_material(i)
		var title: String=str(mat.resource_name).to_lower() if mat!=null else ""
		var skin: bool="skin" in title or "regular_male" in title
		var keep: bool=("belt" in title) or (skin and kind!="glove") or (kind=="glove" and not skin)
		if not keep:
			var pos: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var rest_normals: Variant=arrays[Mesh.ARRAY_NORMAL]
			var rest_available: bool=arrays[Mesh.ARRAY_CUSTOM0]==null and arrays[Mesh.ARRAY_CUSTOM1]==null and rest_normals is PackedVector3Array and rest_normals.size()==pos.size()
			if rest_available:
				arrays[Mesh.ARRAY_CUSTOM0]=rest_channel(pos)
				arrays[Mesh.ARRAY_CUSTOM1]=rest_channel(rest_normals)
				flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
				flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
			var colors:=PackedColorArray()
			colors.resize(pos.size())
			var accent: Color=Color.from_string(str(item.get("accent","#d1b582")),Color("#d1b582"))
			for j in range(pos.size()):
				colors[j]=color_at(pos[j],base,accent,kind,bool(item.get("relic65",false)))
				# Identical positions get identical displacement even at UV seams.
				pos[j].z+=armour_relief(pos[j],kind)
			arrays[Mesh.ARRAY_VERTEX]=pos
			arrays[Mesh.ARRAY_COLOR]=colors
			var replacement:=ShaderMaterial.new()
			replacement.shader=preload("res://fitted_gear.gdshader")
			replacement.set_shader_parameter("metal",kind in ["metal","plate","brigandine"])
			replacement.set_shader_parameter("construction",construction(kind))
			replacement.set_shader_parameter("metal_grade",grade)
			replacement.set_shader_parameter("accent",accent)
			replacement.set_shader_parameter("has_rest",rest_available)
			var photos: Dictionary=preload("res://pbr_library.gd").get_bundle()
			if not photos.is_empty():
				var material_id: String="iron" if kind in ["metal","plate","brigandine"] else "leather" if kind=="glove" or kind=="coat" else "linen"
				var texture_arrays: Array=photos["textures"]
				replacement.set_shader_parameter("photo_albedo",texture_arrays[0])
				replacement.set_shader_parameter("photo_surface",texture_arrays[2])
				replacement.set_shader_parameter("photo_layer",float(photos["names"][material_id]))
				replacement.set_shader_parameter("has_photos",true)
			mat=replacement
			fitted+=1
		result.add_surface_from_arrays(original.surface_get_primitive_type(i),arrays,[],{},flags)
		result.surface_set_material(i,mat)
	if fitted==0: return false
	node.mesh=result
	if cache.size()>=128: cache.erase(cache.keys()[0])
	cache[key]=result
	return true

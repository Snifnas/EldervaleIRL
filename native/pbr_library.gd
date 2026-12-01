extends RefCounted
# Build-time assets only. Old or incomplete checkouts use the previous shader fallback.
const ROOT="res://assets/pbr/"
const MAPS=["albedo.png","normal.png","surface.png"]
static var bundle: Dictionary={}
static var attempted: bool=false

static func get_bundle() -> Dictionary:
	if attempted: return bundle
	attempted=true
	if not FileAccess.file_exists(ROOT+"manifest.json"): return {}
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not parsed is Dictionary or int(parsed.get("schema",0))!=1: return {}
	var entries: Array=parsed.get("materials",[])
	var ids: Array=parsed.get("surface_layers",[])
	var resolution: int=int(parsed.get("resolution",0))
	if entries.size()!=16 or ids.size()!=26 or resolution not in [1024,2048]: return {}
	var names: Dictionary={}
	for i in range(entries.size()):
		if not entries[i] is Dictionary or int(entries[i].get("layer",-1))!=i: return {}
		var id: String=str(entries[i].get("id",""))
		if id.is_empty() or names.has(id): return {}
		names[id]=i
	var layers:=PackedFloat32Array()
	var scales:=PackedFloat32Array()
	for id in ids:
		var layer: int=int(id)
		if layer<-1 or layer>=entries.size(): return {}
		layers.append(float(layer))
		var meters: float=float(entries[layer].get("repeat_m",1.0)) if layer>=0 else 1.0
		if not is_finite(meters) or meters<0.1 or meters>20.0: return {}
		scales.append(1.0/meters)
	var textures: Array[TextureLayered]=[]
	for file in MAPS:
		var path: String=ROOT+file
		if not ResourceLoader.exists(path): return {}
		var texture: TextureLayered=load(path) as TextureLayered
		if texture==null or texture.get_layers()!=entries.size() or texture.get_width()!=resolution or texture.get_height()!=resolution or not texture.has_mipmaps(): return {}
		textures.append(texture)
	bundle={"manifest":parsed,"textures":textures,"layers":layers,"scales":scales,"names":names}
	return bundle

static func apply(material: ShaderMaterial) -> bool:
	var data: Dictionary=get_bundle()
	if data.is_empty():
		material.set_shader_parameter("has_photos",false)
		return false
	var textures: Array=data["textures"]
	material.set_shader_parameter("photo_albedo",textures[0])
	material.set_shader_parameter("photo_normal",textures[1])
	material.set_shader_parameter("photo_surface",textures[2])
	material.set_shader_parameter("photo_layers",data["layers"])
	material.set_shader_parameter("photo_scales",data["scales"])
	material.set_shader_parameter("has_photos",true)
	return true

# For authored glTF/Blender meshes with proper UVs and tangent data. Shared arrays
# remain resident once; individual materials only store a layer index and tint.
static func material_for(id: String,tint: Color=Color.WHITE,repeat_uv: Vector2=Vector2.ONE) -> Material:
	var data: Dictionary=get_bundle()
	if data.is_empty() or not data["names"].has(id):
		var fallback:=StandardMaterial3D.new()
		fallback.albedo_color=tint
		fallback.roughness=0.82
		return fallback
	var material:=ShaderMaterial.new()
	material.shader=preload("res://pbr_authored.gdshader")
	var textures: Array=data["textures"]
	material.set_shader_parameter("photo_albedo",textures[0])
	material.set_shader_parameter("photo_normal",textures[1])
	material.set_shader_parameter("photo_surface",textures[2])
	material.set_shader_parameter("layer",float(data["names"][id]))
	material.set_shader_parameter("tint",tint)
	material.set_shader_parameter("repeat_uv",repeat_uv)
	return material

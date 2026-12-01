extends RefCounted
# Per-species artistic envelope. Combat math continues to use the original
# definition.size, speed and radius. This never changes combat stats or saves.
const PROFILE_PATH="res://data/creature_profiles.json"
static var profiles: Dictionary={}
static var normals: Dictionary={}
static var material_cache: Dictionary={}
const FLYING_ASSETS=["ghost","golem","golem2","dragon2","gargoyle","wasp","shark"]
const WALK_OVERRIDE={
	"wolf":"Walk","deer":"Walk","fox":"Walk","demon":"Walk",
	"knight":"HumanArmature|HumanArmature|Walking","wizard":"Walk",
	"ranger":"Walk","warrior":"Walk","mushroom2":"Walk",
	"blue-demon":"Walk","plant":"Walk","fish":"Walk",
	"field-merchant":"walk","field-scarecrow":"Walk"
}
const IDLE_OVERRIDE={"wolf":"Idle","fox":"Idle","deer":"Idle"}
const ATTACK_OVERRIDE={"wizard":"Staff_Attack","warrior":"Sword_Attack","wasp":"Sting"}
static func read_profiles() -> Dictionary:
	if profiles.is_empty():
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
		if parsed is Dictionary: profiles=parsed
	return profiles

static func profile(def: Dictionary) -> Dictionary:
	var p: Dictionary=read_profiles().get(str(def.get("id","")),{"height":1.65,"span":1.5,"speed":0.83,"stride":1.0,"finish":"hide","tint":"#a8a99d","accent":"#d3c5a5","locomotion":"walk","clearance":0.0})
	return p.duplicate(true)

static func envelope(p: Dictionary,bounds: Vector3,rare: bool=false) -> float:
	var bonus: float=1.055 if rare else 1.0
	var max_height: float=minf(float(p["height"])*bonus,2.48)
	var max_span: float=minf(float(p["span"])*bonus,3.20)
	return minf(max_height/maxf(bounds.y,0.001),max_span/maxf(maxf(bounds.x,bounds.z),0.001))

static func role_name(asset: String,role: String,provided: String) -> String:
	match role:
		"walk": return WALK_OVERRIDE.get(asset,provided)
		"idle": return IDLE_OVERRIDE.get(asset,provided)
		"attack": return ATTACK_OVERRIDE.get(asset,provided)
		_: return provided

static func material_kind(name: String,fallback: String) -> String:
	var n: String=name.to_lower()
	if "eye" in n or "nose" in n or n=="black" or "tooth" in n or "teeth" in n or "tusk" in n or "claw" in n or "cream" in n or "rubber" in n: return "protected"
	if "core" in n or "glow" in n or "emiss" in n or "crystal" in n: return "crystal"
	if "fur" in n or "hair" in n: return "fur"
	if "bone" in n or "skull" in n: return "bone"
	if "stone" in n or "rock" in n: return "stone"
	if "bark" in n or "wood" in n: return "wood"
	if "leaf" in n or "moss" in n or "plant" in n: return "plant"
	if "metal" in n or "iron" in n or "steel" in n or "armor" in n or "armour" in n or "gold" in n: return "metal"
	if "cloth" in n or "leather" in n or "fabric" in n: return "cloth"
	if "skin" in n or "belly" in n: return "hide"
	return fallback

# A subtle tangent-space micro-normal, shared across species of the same
# surface family. Only fills missing authored normals; source textures survive.
static func _height(kind: String,u: float,v: float) -> float:
	match kind:
		"fur": return sin(u*TAU*23.0+sin(v*TAU*3.0)*0.45)*0.55+sin(u*TAU*37.0+v*TAU*5.0)*0.24
		"wood": return sin(u*TAU*12.0+sin(v*TAU*2.0)*0.8)*0.54+sin(u*TAU*23.0+v*TAU)*0.25
		"cloth": return sin(u*TAU*20.0)*sin(v*TAU*20.0)*0.42
		"scale","chitin":
			var q: Vector2=Vector2(u*16.0,v*12.0)
			q.x+=fmod(floor(q.y),2.0)*0.5
			var x: float=sin(q.x*PI)
			var y: float=sin(q.y*PI)
			return absf(x*y)*0.62
		"metal": return sin(u*TAU*27.0+v*TAU*2.0)*0.15+sin(v*TAU*7.0)*0.07
		_: return sin(u*TAU*9.0+sin(v*TAU*5.0))*0.26+sin(v*TAU*13.0+u*TAU*7.0)*0.22+cos((u-v)*TAU*19.0)*0.12

static func micro_normal(kind: String) -> Texture2D:
	if normals.has(kind): return normals[kind]
	var family: String="scale" if kind=="chitin" else kind if kind in ["fur","wood","cloth","scale","metal"] else "organic"
	if normals.has(family): return normals[family]
	var path: String="res://assets/creature_detail/"+family+".png"
	if ResourceLoader.exists(path):
		var baked: Texture2D=load(path) as Texture2D
		if baked!=null:
			normals[family]=baked
			return baked
	var size: int=64
	var image:=Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
	var e: float=1.0/size
	for y in range(size):
		for x in range(size):
			var u: float=float(x)/size
			var v: float=float(y)/size
			var dx: float=_height(kind,u+e,v)-_height(kind,u-e,v)
			var dy: float=_height(kind,u,v+e)-_height(kind,u,v-e)
			var n:=Vector3(-dx,-dy,2.4).normalized()
			image.set_pixel(x,y,Color(n.x*0.5+0.5,n.y*0.5+0.5,n.z*0.5+0.5,1.0))
	image.generate_mipmaps(true)
	var texture:=ImageTexture.create_from_image(image)
	normals[family]=texture
	return texture

static func finish(source: StandardMaterial3D,p: Dictionary,def: Dictionary,rare: bool,asset: String) -> StandardMaterial3D:
	var id: String=str(def.get("id",""))
	var tint:=Color(str(p["tint"]))
	var accent:=Color(str(p["accent"]))
	if def.has("legend"):
		tint=Color(str(def.get("color",p["tint"])))
		accent=Color(str(def.get("glow",p["accent"])))
	var cache_key: String=str(source.get_instance_id())+"|"+id+"|"+str(rare)+"|"+tint.to_html()+"|"+accent.to_html()
	if material_cache.has(cache_key): return material_cache[cache_key]
	var m: StandardMaterial3D=source.duplicate() as StandardMaterial3D
	var kind: String=material_kind(source.resource_name,str(p["finish"]))
	var is_boss: bool=bool(def.get("boss",false))
	var original: Color=m.albedo_color
	var textured: bool=m.albedo_texture!=null
	# Keep eyes, tusks, claws, original alpha, and skin/texture landmarks.
	if kind!="protected":
		var weight: float=0.23 if textured else 0.32
		if is_boss: weight+=0.12
		if rare: weight+=0.06
		if asset.begins_with("field-") and textured: weight*=0.72
		var hue: Color=tint.lerp(accent,0.22 if rare else 0.0)
		if kind=="crystal": hue=accent
		if textured:
			m.albedo_color=Color(original.r*lerpf(1.0,hue.r,weight),original.g*lerpf(1.0,hue.g,weight),original.b*lerpf(1.0,hue.b,weight),original.a)
		else:
			var shaded: Color=original.lerp(hue,weight*0.72)
			shaded.a=original.a
			m.albedo_color=shaded
		if m.roughness_texture==null:
			match kind:
				"fur","wood","bone","cloth","moss": m.roughness=maxf(m.roughness,0.78)
				"stone","fungus","plant": m.roughness=maxf(m.roughness,0.70)
				"scale","chitin": m.roughness=clampf(m.roughness,0.42,0.76)
				"metal": m.roughness=clampf(m.roughness,0.30,0.66)
				"crystal": m.roughness=clampf(m.roughness,0.20,0.50)
		# Do not make a whole atlas metallic. Only explicitly named surfaces.
		if material_kind(source.resource_name,"")=="metal" and m.metallic_texture==null: m.metallic=maxf(m.metallic,0.45)
		if kind not in ["spirit","crystal"] and not m.normal_enabled and m.normal_texture==null and m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.normal_texture=micro_normal(kind)
			m.normal_enabled=true
			m.normal_scale=0.20 if kind in ["fur","cloth","metal"] else 0.32
		if material_kind(source.resource_name,"")=="crystal":
			if m.emission_texture==null:
				m.emission_enabled=true
				m.emission=accent
				m.emission_energy_multiplier=0.27 if is_boss else 0.12
	if material_cache.size()>=256: material_cache.erase(material_cache.keys()[0])
	material_cache[cache_key]=m
	return m

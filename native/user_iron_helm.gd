extends RefCounted
# Optional appearance-only override for the existing Iron full helm identity.
# Only the legacy segmented rig is supported; caller owns rest-frame binding
# and first-person visibility. No new animation or account state.
const ITEM="Iron full helm"
const SOURCE_SHA="5bc1791400ca66f17ae56fc017f89487cecc43029f7ecd5da92242902f425ce2"
const MANIFEST="res://data/user-iron-helm.json"
const ASSET="res://assets/generated/equipment/iron-full-helm.glb"
const MAX_TRIANGLES=30000
# Wearer feedback: second close-fit pass: tighten the approved shell without scaling its parent or skeleton.
const FIT_SCALE=Vector3(0.86,0.93,0.90)
const FIT_LIFT=Vector3(0,0.004,0)

static func fitted_attachment(center: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(FIT_SCALE),center+FIT_LIFT)

static func approved(raw: Variant) -> bool:
	if not raw is Dictionary: return false
	if raw.get("schema")!=1 or raw.get("status")!="approved" or raw.get("item")!=ITEM: return false
	if raw.get("rig")!="legacy-modular" or raw.get("source_sha256")!=SOURCE_SHA: return false
	var digest: String=str(raw.get("asset_sha256",""))
	if digest.length()!=64 or not digest.is_valid_hex_number(false): return false
	var triangles: Variant=raw.get("triangles")
	return (triangles is int or triangles is float) and float(triangles)==floor(float(triangles)) and triangles>0 and triangles<=MAX_TRIANGLES

static func fit_bounds(bounds: AABB, face: AABB) -> bool:
	if not bounds.position.is_finite() or not bounds.size.is_finite() or not face.size.is_finite(): return false
	# Derivative must already be authored in metres, +Z front, centered at
	# the hidden face's rest center. Never normalize raw imported geometry.
	if bounds.size.x<0.17 or bounds.size.x>0.34 or bounds.size.y<0.20 or bounds.size.y>0.36 or bounds.size.z<0.17 or bounds.size.z>0.36: return false
	if bounds.get_center().length()>0.09: return false
	if face.size.y<0.08 or face.size.y>0.40: return false
	# The legacy face surface includes shoulders and neck; fit the measured skull envelope, not the shoulder-width AABB.
	if face.size.x>0.40:
		return absf(face.size.x-0.4873314)<0.02 and absf(face.size.y-0.2952837)<0.02 and absf(face.size.z-0.2463152)<0.02 and bounds.size.x>=0.205 and bounds.size.y>=0.26 and bounds.size.z>=0.23
	return bounds.size.x>=face.size.x and bounds.size.y>=face.size.y and bounds.size.z>=face.size.z

static func build(item: String, face: AABB, dye: String="") -> Node3D:
	if item!=ITEM or not FileAccess.file_exists(MANIFEST): return null
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not approved(raw) or not ResourceLoader.exists(ASSET): return null
	var packed:=load(ASSET) as PackedScene
	if packed==null: return null
	var root:=packed.instantiate() as Node3D
	if root==null: return null
	var meshes: Array[Node]=root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D: meshes.push_front(root)
	if meshes.size()!=1 or not root.find_children("*","Skeleton3D",true,false).is_empty():
		root.free()
		return null
	var part:=meshes[0] as MeshInstance3D
	var mesh:=part.mesh as ArrayMesh
	if mesh==null or part.skin!=null or mesh.get_surface_count()<1 or mesh.get_surface_count()>4:
		root.free()
		return null
	var triangles: int=0
	for s in range(mesh.get_surface_count()):
		var count: int=mesh.surface_get_array_index_len(s)
		if count==0: count=mesh.surface_get_array_len(s)
		var material: Material=part.get_active_material(s)
		if mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES or count<=0 or count%3!=0 or not material is StandardMaterial3D:
			root.free()
			return null
		triangles+=int(count/3)
	# Root-to-mesh transforms must be baked by the author, not guessed at runtime.
	var chain: Transform3D=part.transform
	var ancestor: Node=part.get_parent()
	while ancestor is Node3D:
		chain=(ancestor as Node3D).transform*chain
		ancestor=ancestor.get_parent()
	if not chain.is_equal_approx(Transform3D.IDENTITY) or triangles!=int(raw["triangles"]) or triangles>MAX_TRIANGLES or not fit_bounds(mesh.get_aabb(),face):
		root.free()
		return null
	# The source shell is entirely metal. Duplicate per instance; keep all PBR maps.
	if not dye.is_empty():
		var tint: Color=Color.from_string(dye,Color.WHITE).lerp(Color.WHITE,0.35)
		for s in range(mesh.get_surface_count()):
			var material: StandardMaterial3D=part.get_active_material(s).duplicate() as StandardMaterial3D
			material.albedo_color*=tint
			part.set_surface_override_material(s,material)
	root.name="UserIronFullHelm"
	return root

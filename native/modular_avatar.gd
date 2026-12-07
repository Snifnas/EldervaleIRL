extends Node3D
# A single precompiled, uncompressed rig avoids the browser-only meshopt imports.
# All attachments also work with the old knight while the converted rig is unavailable.
const MASTER = "res://assets/generated/avatar.glb"
const TRIPO_PLAYER = "res://assets/generated/tripo-player-rig.glb"
# Only explicit player callers opt in; NPC and remote actor art stays independent.
var prefer_tripo_player: bool=false
var using_tripo_player: bool=false
const LEGACY = preload("res://assets/adventurer.glb")
const PALETTE = preload("res://equipment_palette.gd")
const ART = "res://assets/art/"
const SOURCE_GEAR=preload("res://source_gear.gd")
const FITTED=preload("res://fitted_gear.gd")
const MODULAR_EQUIPMENT=preload("res://modular_equipment.gd")
const FULL_SKIN=preload("res://skin_avatar.gd")
var full_skin_active: bool=false
var custom_slots: Dictionary={}
const ACCESSORY=preload("res://accessory_fit.gd")
const EC3=preload("res://ec3_accessories.gd")
const EC4=preload("res://ec4_plate.gd")
const EC5=preload("res://ec5_gear.gd")
var ec4_parts: Array[Node3D]=[]
var ec4_binding_specs: Array=[]
var ec4_helm: bool=false
var ec3_ring_rest: bool=false
var ec3_waist: bool=false
const VOSS=preload("res://lantern_archivist.gd")
const VOSS_ART=preload("res://archivist_accessories.gd")
const MEDIA_COLLECTIBLES=preload("res://media_collectibles.gd")
const MEDIA_ART=preload("res://media_collectible_art.gd")
const GAME_ART=preload("res://frontier_cosmetic_art.gd")
const GAME_COLLECTIBLES=preload("res://game_collectibles.gd")
var frontier_buckle: Node3D
var frontier_hat: bool=false
var archivist_watch: Node3D
var fitted_eyewear: bool=false
var fitted_neck: bool=false
var fitted_slots: Dictionary={}
var rigid_binds: Array=[]
var source_index: Dictionary={}
static var cached_catalog: Dictionary={}
var source_parts: Dictionary={}
var neck_item: Node3D
var ring_item: Node3D
var ammo_item: Node3D
var model: Node3D
var target: Skeleton3D
var controller: AnimationPlayer
var clips: Dictionary = {}
var gear: Dictionary = {}
var model_status: String = "Not initialised"
var weapon: Node3D
var shield: Node3D
var helmet: Node3D
var cuirass: Node3D
var cape: MeshInstance3D
var cape_mat: ShaderMaterial
var cloth_solver: RefCounted
var cloth_reduce: bool=false
var cloth_budget: float=30.0
var pose_modifier: SkeletonModifier3D
var visual_wind:=Vector2.ZERO
const AAA11=preload("res://aaa11_motion.gd")
var locomotion_rate: float=1.0
var locomotion_mode: String="idle"
var cape_colliders_cached: Array=[]
var tool: Node3D
var leg_plates: Array[Node3D] = []
var shoulder_plates: Array[Node3D] = []
var _catalog_colors: Dictionary = {}
var _dyes: Dictionary={}
var _appearance: Dictionary={}
var _slot_colors: Dictionary={}
var _alias_colors: Dictionary={}
var pace: float = 0.0
var built: bool = false
var combat_pose: String=""
var combat_rate: float=1.0
var timed_attack: bool=false
const PC_WEAPON=preload("res://pc_weapon_pose.gd")
var first_view_active: bool=false
var first_view_transform: Transform3D=Transform3D.IDENTITY
var first_view_weight: float=0.0
var animation_lod: int=0
var npc_activity_role: String=""
var npc_activity_once: bool=false
var lod_clock: float=0.0
var lod_pose_frame: int=-1
var bone_indices: Dictionary={}
var motion_graph: Node
var graph_requested: bool=false
var graph_pose: Dictionary={}
var graph_blend: float=0.0
var graph_mode: String="idle"
const COMBAT_TIMING=preload("res://combat_timing.gd")
var skin_tint:=Color("#c89c78")
var hair_tint:=Color("#49352c")
var face_width: float=1.0
var face_depth: float=1.0
var jaw_width: float=1.0
var nose_depth: float=1.0
var hair_volume: float=1.0
var face_iris:=Color("#57422e")
var face_age: float=0.32
var face_seed: float=0.0
var face_freckles: float=0.10
var face_stubble: float=0.0
var face_anatomy:=Vector4(0.58,0.56,0.52,0.5)
var appearance_quality: String="high"
var eye_update_clock: float=0.0
var previous_blink: float=-1.0
var previous_gaze:=Vector2(INF,INF)
var gaze_current:=Vector2.ZERO
var idle_phase: float=0.0
var appearance_clock: float=0.0
var face_materials: Array[ShaderMaterial]=[]
var blink_materials: Array[ShaderMaterial]=[]

func _first(root: Node, kind: String) -> Node:
	var children := root.find_children("*",kind,true,false)
	return children[0] if not children.is_empty() else null

# Explicit full-skin entry point for the future wardrobe controller.
# Use a fresh avatar node; never swap an existing combat actor in place.
func build_skin(record: Dictionary) -> bool:
	if built or model != null or record.get("status") != "approved":
		return false
	if record.get("id") == "base-male" and record.get("nativeModel") == MASTER:
		prefer_tripo_player=false
		return build({})
	var staged: Dictionary = FULL_SKIN.stage(record)
	if staged.is_empty():
		return false
	model=staged["root"]
	target=staged["rig"]
	controller=staged["player"]
	weapon=staged["weapon"]
	shield=staged["shield"]
	full_skin_active=true
	add_child(model)
	model_status="Full skin: "+str(record.get("id",""))
	gear={}
	_configure_clips()
	built=true
	process_priority=30
	move_animation("idle",0.0)
	controller.advance(0)
	target.force_update_all_bone_transforms()
	return true

func build(data: Dictionary) -> bool:
	gear=data.duplicate(true)
	_init_appearance()
	if cached_catalog.is_empty():
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
		if parsed is Dictionary:
			cached_catalog={"items":parsed.get("items",{}),"sourceGear":parsed.get("sourceGear",{}),"dyes":parsed.get("relics",{}).get("dyes",{})}
	_catalog_colors=cached_catalog.get("items",{})
	if gear.get("head")==MEDIA_COLLECTIBLES.LENS or gear.get("cape")==MEDIA_COLLECTIBLES.MANTLE:
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(MEDIA_COLLECTIBLES.costume(),true)
	var sublime=preload("res://sublime_catalog.gd")
	if gear.get("neck")==sublime.PENDANT or gear.get("cape")==sublime.MANTLE:
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(sublime.costume(),true)
	var archive=preload("res://veiled_archive_catalog.gd")
	if gear.get("cape")==archive.MANTLE or gear.get("ring")==archive.RING:
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(archive.costume(),true)
	if bool(gear.get("_archivist",false)):
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(VOSS.costume(),true)
	if bool(gear.get("_wayfarer",false)):
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(preload("res://wayfarer_chronicler.gd").costume(),true)
	if gear.get("head")==GAME_COLLECTIBLES.HAT or gear.get("cape")==GAME_COLLECTIBLES.MANTLE:
		_catalog_colors=_catalog_colors.duplicate()
		_catalog_colors.merge(GAME_COLLECTIBLES.costume(),true)
	source_index=cached_catalog.get("sourceGear",{})
	_dyes=cached_catalog.get("dyes",{})
	for slot in gear.keys():
		var n: String=str(gear[slot])
		if n.begins_with("~65:"):
			var pieces: PackedStringArray=n.split(":",true,2)
			if pieces.size()==3 and _dyes.has(pieces[1]):
				gear[slot]=pieces[2]
				_alias_colors[pieces[2]]=_dyes[pieces[1]]
	var candidates: Array[String]=[MASTER]
	if prefer_tripo_player and ResourceLoader.exists(TRIPO_PLAYER):
		candidates.push_front(TRIPO_PLAYER)
	for path in candidates:
		var packed: PackedScene=load(path) as PackedScene if ResourceLoader.exists(path) else null
		if packed==null: continue
		model=packed.instantiate() as Node3D
		add_child(model)
		target=_first(model,"Skeleton3D") as Skeleton3D
		controller=_first(model,"AnimationPlayer") as AnimationPlayer
		var tripo: bool=path==TRIPO_PLAYER
		if target!=null and controller!=null:
			_configure_clips()
			if not tripo:
				model_status="Modular adventurer"
				_select_outfit()
			elif _valid_tripo_player_rig():
				using_tripo_player=true
				model_status="Modular Tripo player"
		if target!=null and controller!=null and clips.has("idle") and clips.has("walk") and clips.has("run") and (not tripo or using_tripo_player):
			break
		remove_child(model)
		model.queue_free()
		model=null
		target=null
		controller=null
		clips.clear()
		fitted_slots.clear()
		face_materials.clear()
		blink_materials.clear()
	if model==null:
		model=LEGACY.instantiate() as Node3D
		add_child(model)
		_fit(model,1.78,true)
		target=_first(model,"Skeleton3D") as Skeleton3D
		controller=_first(model,"AnimationPlayer") as AnimationPlayer
		model_status="Equipped fallback • converted rig unavailable"
		_configure_clips()
		if target==null:
			return false
	if using_tripo_player:
		custom_slots=MODULAR_EQUIPMENT.apply_equipped(model,target,gear)
	_build_equipment()
	built=true
	process_priority=30
	move_animation("idle",0.0)
	if controller!=null: controller.advance(0)
	if target!=null: target.force_update_all_bone_transforms()
	if bool(gear.get("_npc",false)):
		var look: Dictionary=gear.get("_look",{})
		scale=Vector3(float(look.get("width",1.0)),float(look.get("height",1.0)),float(look.get("width",1.0)))
		if controller!=null and clips.has("idle"):
			controller.seek(controller.get_animation(clips["idle"]).length*idle_phase,true)
			target.force_update_all_bone_transforms()
	_update_attachments()
	_bind_rigid_parts()
	if model_status.begins_with("Modular"):
		pose_modifier=preload("res://avatar_pose.gd").new()
		target.add_child(pose_modifier)
		pose_modifier.call("configure",self)
		# Read the modified pose while Godot exposes it; do not overwrite with the raw pose afterward.
		pose_modifier.modification_processed.connect(_apply_modified_attachments)
	return true

# A raw static GLB is never accepted as an animated player.
func _valid_tripo_player_rig() -> bool:
	for bone in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"]:
		if target.find_bone(bone)<0: return false
	for clip in ["idle","walk","run","sword","dodge","guard","hit"]:
		if not clips.has(clip): return false
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=node as MeshInstance3D
		if mesh.skin!=null and mesh.mesh!=null: return true
	return false

func _configure_clips() -> void:
	clips.clear()
	if controller==null:
		return
	for clip in controller.get_animation_list():
		var lower: String = str(clip).to_lower().replace("|","_").replace("/","_")
		for social in ["talk","sit","sittalk","drink","eat","read","counter","work","farm","repair","rest","sitenter","sitexit"]:
			if lower=="npc_"+social or lower.ends_with("_npc_"+social):
				clips["npc_"+social]=clip
				controller.get_animation(clip).loop_mode=Animation.LOOP_NONE if social in ["drink","eat","work","farm","sitenter","sitexit"] else Animation.LOOP_LINEAR
		for mode in ["idle","walk","run"]:
			var n: String = str(mode)
			var alternate: String = "walking" if n=="walk" else n
			if lower==n or lower==alternate or lower.ends_with("_"+alternate):
				clips[n]=clip
				var anim: Animation = controller.get_animation(clip)
				if anim!=null:
					anim.loop_mode=Animation.LOOP_LINEAR
		for role in ["greatsword_heavy","greatsword_special","hammer_heavy","hammer_special","polearm_heavy","polearm_special","crossbow_heavy","crossbow_special","unarmed_heavy","unarmed_special","scythe_heavy","scythe_special","sword_special","axe_heavy","axe_special","dagger_heavy","dagger_special","cast_heavy","cast_special","bow_heavy","bow_special","greatsword","hammer","polearm","crossbow","unarmed","scythe","sword","axe","dagger","heavy","cast","bow","guard","dodge","hit","ward"]:
			if lower==role or (not clips.has(role) and lower.ends_with("_"+role)):
				clips[role]=clip
				controller.get_animation(clip).loop_mode=Animation.LOOP_NONE
				break

func _metal_item(item: String) -> bool:
	var n: String = item.to_lower()
	if _catalog_colors.get(item,{}).get("design") in ["greathelm","openhelm","brigandine","kite","towershield"]: return true
	for word in ["plate","helm","iron","steel","bronze","mithril","adamant","rune","black metal","dragon","sentinel","armour","armor","greathelm"]:
		if word in n:
			return true
	return false

func _ranger_item(item: String) -> bool:
	var n: String = item.to_lower()
	if n.is_empty(): return false
	for word in ["peasant","novice","linen","apron","vest","scholar","robe","tunic","work","chef","toque"]:
		if word in n: return false
	return true

func _select_outfit() -> void:
	var body_name: String = str(gear.get("body",""))
	var legs_name: String = str(gear.get("legs",""))
	var feet_name: String = str(gear.get("feet",""))
	var head_name: String = str(gear.get("head","")).to_lower()
	var body_design: String=str(_catalog_colors.get(body_name,{}).get("design",""))
	var ranger: bool = _ranger_item(body_name) and body_design not in ["apron","robe","coat","archivist"]
	var hood: bool = "hood" in head_name or "cowl" in head_name or _catalog_colors.get(str(gear.get("head","")),{}).get("design")=="hood"
	for node in model.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var n: String = str(part.name).to_lower()
		var slot: String = ""
		var show_part: bool = true
		if n.begins_with("ev_body_"):
			slot="body"
			show_part=("ranger" in n)==ranger
		elif n.begins_with("ev_arms_"):
			slot="hands"
			show_part=("ranger" in n)==ranger
		elif n.begins_with("ev_legs_"):
			slot="legs"
			show_part=("ranger" in n)==(not legs_name.is_empty() and (_metal_item(legs_name) or _ranger_item(legs_name)))
		elif n.begins_with("ev_feet_"):
			slot="feet"
			show_part=("ranger" in n)==(not feet_name.is_empty())
		elif n.begins_with("ev_hood_"):
			slot="head"
			show_part=hood
		elif n.begins_with("ev_face_"):
			var head_design: String=str(_catalog_colors.get(str(gear.get("head","")),{}).get("design",""))
			# Enclosed helmets have their own visor. Open helmets retain the visible face.
			show_part=head_design not in ["fullhelm","greathelm"] and not ("full helm" in head_name or "greathelm" in head_name)
		elif n.begins_with("ev_hair_"):
			show_part=not hood and (head_name.is_empty() or _catalog_colors.get(str(gear.get("head","")),{}).get("design") in ["circlet","goggles","spectacles","headphones","antler"])
		elif n.begins_with("ev_pauldron_"):
			slot="body"
			show_part=body_design=="brigandine"
		part.visible=show_part
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		part.extra_cull_margin=0.35
		if show_part and not slot.is_empty():
			var item_name: String=str(gear.get(slot,""))
			var meta: Dictionary=_catalog_colors.get(item_name,{})
			# Match the sleeves to the same coat without replacing the skinned hands.
			if bool(gear.get("_archivist",false)) and slot=="hands":
				item_name=body_name
				meta=_catalog_colors.get(item_name,{})
			var kind: String="archivist_sleeve" if bool(gear.get("_archivist",false)) and slot=="hands" else FITTED.classify(meta,slot,item_name)
			if not kind.is_empty() and FITTED.apply(part,kind,meta,_item_color(item_name),item_name):
				fitted_slots[slot]=int(fitted_slots.get(slot,0))+1
			else:
				_tint(part,item_name if slot!="hands" or not item_name.is_empty() else body_name,0.75)
		if show_part or n.begins_with("ev_face_"):
			_apply_appearance(part,n,slot)
			if slot=="body" and _metal_item(body_name) and part.mesh!=null:
				# Keep skinned geometry at the neck/armholes, but cover exposed torso skin with a fitted undershirt.
				for surface in range(part.mesh.get_surface_count()):
					var material: Material=part.get_active_material(surface)
					if material is StandardMaterial3D and ("skin" in material.resource_name.to_lower() or "regular_male" in material.resource_name.to_lower()):
						var lining: StandardMaterial3D=material.duplicate() as StandardMaterial3D
						lining.albedo_texture=null
						lining.albedo_color=Color("#303940")
						lining.roughness=0.92
						lining.subsurf_scatter_enabled=false
						part.set_surface_override_material(surface,lining)

func _item_color(name: String) -> Color:
	if _alias_colors.has(name): return Color.from_string(str(_alias_colors[name]),Color.WHITE)
	if PALETTE.COLORS.has(name):
		return Color(str(PALETTE.COLORS[name]))
	var meta: Variant = _catalog_colors.get(name,{})
	if meta is Dictionary and not str(meta.get("color","")).is_empty():
		return Color.from_string(str(meta["color"]),Color.WHITE)
	if bool(gear.get("_npc",false)):
		return Color.from_string(str(gear.get("_tint","#897657")),Color("#897657"))
	var n: String = name.to_lower()
	if "iron" in n: return Color("#8f9699")
	if "steel" in n: return Color("#aeb6ba")
	if "bronze" in n: return Color("#aa784e")
	if "black" in n: return Color("#25292e")
	if "archivist" in n: return Color("#385a83")
	if "sentinel" in n: return Color("#4c545b")
	if "harvest" in n: return Color("#647b42")
	if "wayfarer" in n: return Color("#526b42")
	if "astral" in n: return Color("#655681")
	return Color.WHITE

func _tint(mesh: MeshInstance3D,name: String,strength: float) -> void:
	if mesh.mesh==null or (name.is_empty() and not bool(gear.get("_npc",false))):
		return
	var tint: Color = _item_color(name)
	if bool(gear.get("_npc",false)) and not _metal_item(name):
		var look: Dictionary=gear.get("_look",{})
		var secondary: bool="legs" in str(mesh.name).to_lower() or "feet" in str(mesh.name).to_lower()
		tint=Color.from_string(str(look.get("accent" if secondary else "primary",tint.to_html())),tint)
	if tint==Color.WHITE:
		return
	for i in range(mesh.mesh.get_surface_count()):
		var mat: Material = mesh.get_active_material(i)
		if not mat is StandardMaterial3D:
			continue
		var copy := mat.duplicate() as StandardMaterial3D
		var n: String = copy.resource_name.to_lower()
		if "skin" in n or "regular_male" in n or "eye" in n or "hair" in n:
			continue
		if _metal_item(name):
			copy.albedo_texture=null
			copy.albedo_color=tint.darkened(0.15)
			copy.metallic=0.82
			copy.roughness=0.48
		elif bool(gear.get("_npc",false)):
			copy.albedo_color=copy.albedo_color.lerp(tint,0.60)
			copy.metallic=0.0
			copy.roughness=0.82
		else:
			copy.albedo_color=copy.albedo_color.lerp(tint,strength)
		mesh.set_surface_override_material(i,copy)

func _init_appearance() -> void:
	if not bool(gear.get("_npc",false)): return
	var id: String=str(gear.get("_identity",gear.get("_tint","npc")))
	var look: Dictionary=gear.get("_look",{})
	var h: int=int(look.get("hash",preload("res://npc_appearance.gd").hash_identity(id)))
	var skins: Array=["#c89c78","#b98764","#e1b395","#916448","#d2a27d","#a67455","#e0ba98"]
	var hairs: Array=["#352a22","#674832","#8f623b","#42322b","#a18b68","#584033","#292823","#b3aba0"]
	skin_tint=Color.from_string(str(look.get("skin",skins[(h>>3)%skins.size()])),skin_tint)
	hair_tint=Color.from_string(str(look.get("hair",hairs[(h>>9)%hairs.size()])),hair_tint)
	face_iris=Color.from_string(str(look.get("iris","#57422e")),face_iris)
	face_age=float(look.get("age",0.32))
	face_seed=float(h%7919)/7919.0
	face_freckles=float((h>>13)%5)*0.08
	face_stubble=float((h>>19)%4)*0.12
	face_anatomy=Vector4(float((h>>2)%19)/18.0,float((h>>9)%17)/16.0,float((h>>16)%23)/22.0,float((h>>23)%9)/8.0)
	idle_phase=float(look.get("phase",float(h%997)/997.0))
	appearance_clock=idle_phase*9.0
	face_width=0.91+float((h>>12)%13)*0.015
	face_depth=0.94+float((h>>17)%9)*0.014
	jaw_width=0.92+float((h>>21)%9)*0.025
	nose_depth=0.92+float((h>>25)%7)*0.027
	hair_volume=0.89+float((h>>19)%9)*0.026

func _apply_appearance(part: MeshInstance3D,n: String,_slot: String="") -> void:
	if part.mesh==null: return
	var face: bool=n.begins_with("ev_face_")
	var hair: bool=n.begins_with("ev_hair_")
	if face or hair:
		var kind: int=3 if hair or "brow" in n else 2 if "eye" in n else 1
		var m:=ShaderMaterial.new()
		m.shader=preload("res://avatar_face.gdshader")
		m.set_shader_parameter("kind",kind)
		m.set_shader_parameter("skin_tint",skin_tint)
		m.set_shader_parameter("hair_tint",hair_tint)
		m.set_shader_parameter("face_shape",Vector4(face_width,face_depth,jaw_width,nose_depth))
		m.set_shader_parameter("hair_volume",hair_volume)
		m.set_shader_parameter("anatomy",face_anatomy)
		m.set_shader_parameter("eyebrows","brow" in n)
		m.set_shader_parameter("iris",face_iris)
		m.set_shader_parameter("age",face_age)
		m.set_shader_parameter("seed",face_seed)
		m.set_shader_parameter("freckles",face_freckles)
		m.set_shader_parameter("stubble",face_stubble)
		face_materials.append(m)
		if kind==2: blink_materials.append(m)
		part.material_override=m
		return
	for i in range(part.mesh.get_surface_count()):
		var mat: Material=part.get_active_material(i)
		if not mat is StandardMaterial3D: continue
		var title: String=mat.resource_name.to_lower()
		if "skin" not in title and "regular_male" not in title: continue
		var copy: StandardMaterial3D=mat.duplicate() as StandardMaterial3D
		copy.albedo_texture=null
		copy.albedo_color=skin_tint
		copy.metallic=0.0
		copy.roughness=0.61
		copy.metallic_specular=0.32
		copy.subsurf_scatter_enabled=true
		copy.subsurf_scatter_strength=0.14
		part.set_surface_override_material(i,copy)

func _fit(root: Node3D,size: float,by_height: bool=false,grip: float=0.5) -> void:
	var bounds := AABB()
	var found: bool = false
	for node in root.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var box: AABB = (root.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
	if not found:
		return
	var span: float = bounds.size.y if by_height else maxf(maxf(bounds.size.x,bounds.size.y),bounds.size.z)
	var factor: float = size/maxf(span,0.001)
	root.scale*=factor
	var center: Vector3 = bounds.get_center()
	center.y=bounds.position.y+bounds.size.y*grip
	root.position=-center*factor

func _prop(id: String,size: float,name: String,grip: float=0.5) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var path: String = ART+id+".glb"
	if not ResourceLoader.exists(path):
		root.queue_free()
		return null
	var packed := load(path) as PackedScene
	if packed==null:
		root.queue_free()
		return null
	var item := packed.instantiate() as Node3D
	root.add_child(item)
	_fit(item,size,false,grip)
	for node in item.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		if mesh.mesh==null:
			continue
		for i in range(mesh.mesh.get_surface_count()):
			var mat: Material = mesh.get_active_material(i)
			if not mat is StandardMaterial3D:
				continue
			var copy := mat.duplicate() as StandardMaterial3D
			var n: String = copy.resource_name.to_lower()
			if "blade" in n or "metal" in n or "steel" in n or "iron" in n or "armor" in id.to_lower():
				copy.albedo_color=_item_color(name).darkened(0.16)
				copy.metallic=0.88
				copy.roughness=0.42
				mesh.set_surface_override_material(i,copy)
			elif "shield" in name.to_lower() and _metal_item(name) and "wood" in n:
				copy.albedo_color=_item_color(name).darkened(0.36)
				copy.metallic=0.84
				copy.roughness=0.49
				mesh.set_surface_override_material(i,copy)
	return root

func _metal_material(item: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tint: Color = _item_color(item)
	m.albedo_color=Color("#68757d") if tint==Color.WHITE else tint.darkened(0.19)
	m.metallic=0.88
	m.roughness=0.45
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func _mesh(parent: Node3D,shape: Mesh,material: Material,at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=shape
	n.material_override=material
	parent.add_child(n)
	n.position=at
	return n

func _helmet_mesh(name: String) -> Node3D:
	# Hand-authored rounded greathelm profile, recessed visor, cheek plates and rivets.
	var root := Node3D.new()
	add_child(root)
	var metal := _metal_material(name)
	var dark := StandardMaterial3D.new()
	dark.albedo_color=Color("#111820")
	dark.roughness=0.74
	var rings: Array[Vector3] = [Vector3(0.120,-0.09,0.108),Vector3(0.130,-0.04,0.132),Vector3(0.132,0.040,0.140),Vector3(0.135,0.062,0.142),Vector3(0.128,0.118,0.134),Vector3(0.096,0.172,0.102),Vector3(0.038,0.209,0.041),Vector3(0.0,0.218,0.0)]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size()-1):
		for k in range(32):
			var a: float = TAU*float(k)/32.0
			var b: float = TAU*float(k+1)/32.0
			var mid: float = (a+b)*0.5
			# Narrow slit only on the front, leaves a structural nose bridge.
			if row==2 and cos(mid)>0.36 and absf(sin(mid))>0.10:
				continue
			var r0: Vector3 = rings[row]
			var r1: Vector3 = rings[row+1]
			var p0 := Vector3(sin(a)*r0.x,r0.y,cos(a)*r0.z)
			var p1 := Vector3(sin(b)*r0.x,r0.y,cos(b)*r0.z)
			var p2 := Vector3(sin(a)*r1.x,r1.y,cos(a)*r1.z)
			var p3 := Vector3(sin(b)*r1.x,r1.y,cos(b)*r1.z)
			for p in [p0,p2,p1,p1,p2,p3]: s.add_vertex(p)
	s.generate_normals()
	_mesh(root,s.commit(),metal,Vector3.ZERO)
	var inner := SphereMesh.new()
	inner.radius=0.119
	inner.height=0.245
	_mesh(root,inner,dark,Vector3(0,0.043,0))
	for k in range(12):
		var a: float = TAU*float(k)/12.0
		var rivet := SphereMesh.new()
		rivet.radius=0.009
		rivet.height=0.018
		rivet.radial_segments=8
		rivet.rings=4
		_mesh(root,rivet,metal,Vector3(sin(a)*0.131,-0.04,cos(a)*0.134))
	return root

func _breastplate(name: String) -> Node3D:
	# Fitted layered front and back plates around the character's actual torso.
	# Wider at ribs, narrower at waist; open shoulder holes avoid arm clipping.
	var root := Node3D.new()
	add_child(root)
	var metal := _metal_material(name)
	var trim := _metal_material(name)
	trim.albedo_color=metal.albedo_color.lightened(0.14)
	var rings: Array[Vector4] = [
		Vector4(0.175,-0.27,0.139,0.151),
		Vector4(0.186,-0.19,0.155,0.169),
		Vector4(0.203,-0.10,0.164,0.186),
		Vector4(0.218,0.035,0.178,0.189),
		Vector4(0.209,0.145,0.166,0.164),
		Vector4(0.165,0.238,0.126,0.138),
		Vector4(0.108,0.277,0.093,0.103)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size()-1):
		for k in range(40):
			var a: float = TAU*float(k)/40.0
			var b: float = TAU*float(k+1)/40.0
			var middle: float = (a+b)*0.5
			if row>=3 and absf(sin(middle))>0.88:
				continue
			var p0: Vector3 = _plate_point(rings[row],a)
			var p1: Vector3 = _plate_point(rings[row],b)
			var p2: Vector3 = _plate_point(rings[row+1],a)
			var p3: Vector3 = _plate_point(rings[row+1],b)
			for p in [p0,p2,p1,p1,p2,p3]: surface.add_vertex(p)
	surface.generate_normals()
	_mesh(root,surface.commit(),metal,Vector3.ZERO)
	# Riveted lower lames give the armour a recognisable plate silhouette.
	for layer in range(3):
		var y: float = -0.29+layer*0.056
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(32):
			var a: float = TAU*float(k)/32.0
			var b: float = TAU*float(k+1)/32.0
			var r0 := Vector4(0.183+layer*0.009,y,0.156+layer*0.007,0.175+layer*0.006)
			var r1 := Vector4(r0.x-0.007,y+0.064,r0.z-0.005,r0.w-0.005)
			var p0: Vector3 = _plate_point(r0,a)
			var p1: Vector3 = _plate_point(r0,b)
			var p2: Vector3 = _plate_point(r1,a)
			var p3: Vector3 = _plate_point(r1,b)
			for p in [p0,p2,p1,p1,p2,p3]: st.add_vertex(p)
		st.generate_normals()
		_mesh(root,st.commit(),trim if layer==0 else metal,Vector3.ZERO)
	for side in [-1,1]:
		for row in range(4):
			var rivet := SphereMesh.new()
			rivet.radius=0.012
			rivet.height=0.024
			rivet.radial_segments=8
			rivet.rings=4
			_mesh(root,rivet,trim,Vector3(float(side)*0.105,-0.23+row*0.095,0.168))
	return root

func _plate_point(ring: Vector4,angle: float) -> Vector3:
	var z: float = cos(angle)
	return Vector3(sin(angle)*ring.x,ring.y,z*(ring.z if z>=0 else ring.w))

func _pauldron(name: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var m := _metal_material(name)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(6):
		var a: float = float(row)/6.0*PI*0.65
		var b: float = float(row+1)/6.0*PI*0.65
		for k in range(22):
			var p: float = float(k)/22.0*TAU
			var q: float = float(k+1)/22.0*TAU
			var v0 := Vector3(sin(a)*cos(p)*0.13,cos(a)*0.095,sin(a)*sin(p)*0.145)
			var v1 := Vector3(sin(a)*cos(q)*0.13,cos(a)*0.095,sin(a)*sin(q)*0.145)
			var v2 := Vector3(sin(b)*cos(p)*0.13,cos(b)*0.095,sin(b)*sin(p)*0.145)
			var v3 := Vector3(sin(b)*cos(q)*0.13,cos(b)*0.095,sin(b)*sin(q)*0.145)
			for v in [v0,v2,v1,v1,v2,v3]: st.add_vertex(v)
	st.generate_normals()
	_mesh(root,st.commit(),m,Vector3.ZERO)
	return root

func _greave(name: String,upper: bool=false) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var mat := _metal_material(name)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Curved, tapered half-shell rather than an oversized cylinder.
	for j in range(3):
		var y0: float = -0.14+float(j)*0.093
		var y1: float = y0+0.093
		var r0: float = (0.082 if upper else 0.063)+float(j)*0.009
		var r1: float = r0+0.009
		for k in range(14):
			var a: float = -1.72+3.44*float(k)/14.0
			var b: float = -1.72+3.44*float(k+1)/14.0
			var p0 := Vector3(sin(a)*r0,y0,cos(a)*r0+0.018)
			var p1 := Vector3(sin(b)*r0,y0,cos(b)*r0+0.018)
			var p2 := Vector3(sin(a)*r1,y1,cos(a)*r1+0.018)
			var p3 := Vector3(sin(b)*r1,y1,cos(b)*r1+0.018)
			for p in [p0,p2,p1,p1,p2,p3]: st.add_vertex(p)
	st.generate_normals()
	_mesh(root,st.commit(),mat,Vector3.ZERO)
	return root

func _source_part(slot: String,name: String) -> Node3D:
	if name.is_empty(): return null
	var part: MeshInstance3D=EC5.build(name,str(_alias_colors.get(name,""))) if slot in ["weapon","shield","tool"] and model_status.begins_with("Modular") and source_index.has(name) else null
	if part==null: part=SOURCE_GEAR.build(name,source_index,str(_alias_colors.get(name,"")))
	if part==null: return null
	add_child(part)
	source_parts[slot]=part
	return part

func _build_equipment() -> void:
	var head: String = str(gear.get("head",""))
	var head_design: String=str(_catalog_colors.get(head,{}).get("design",""))
	if model_status.begins_with("Modular") and head_design in ["spectacles","goggles"]:
		var face: MeshInstance3D=_accessory_mesh("ev_face_superhero_male")
		if face!=null:
			helmet=MEDIA_ART.monocle(face_width,face_depth) if head==MEDIA_COLLECTIBLES.LENS else ACCESSORY.eyewear(face_width,face_depth,nose_depth,head_design=="goggles")
			add_child(helmet)
			helmet.transform=global_transform.affine_inverse()*face.global_transform
			fitted_eyewear=true
			source_parts["head"]=helmet
	if head==GAME_COLLECTIBLES.HAT and model_status.begins_with("Modular"):
		helmet=GAME_ART.hat()
		add_child(helmet)
		frontier_hat=true
		var skull: MeshInstance3D=_accessory_mesh("ev_face_superhero_male")
		if skull!=null:
			var face_box: AABB=skull.mesh.get_aabb()
			var center: Vector3=face_box.get_center()
			var y: float=face_box.end.y-0.018
			helmet.transform=global_transform.affine_inverse()*skull.global_transform*Transform3D(Basis.IDENTITY,Vector3(center.x,y,center.z))
		else: helmet.position=_bone_position(["Head","head"],Vector3(0,1.58,0))+Vector3(0,0.15,0)
		if skull==null: frontier_hat=false
	if helmet==null and head==EC3.HEAD and model_status.begins_with("Modular"):
		var skull: MeshInstance3D=_accessory_mesh("ev_face_superhero_male")
		if skull!=null:
			helmet=EC3.headphones(face_width,face_depth,_item_color(head))
			add_child(helmet)
			helmet.transform=global_transform.affine_inverse()*skull.global_transform
			fitted_eyewear=true
			source_parts["head"]=helmet
	if helmet==null and model_status.begins_with("Modular") and not EC4.profile(head,"head").is_empty():
		var face_part: MeshInstance3D=null
		for candidate in model.find_children("*","MeshInstance3D",true,false):
			if str(candidate.name).to_lower().begins_with("ev_face_superhero_male") and candidate.mesh!=null:
				face_part=candidate
				break
		if face_part!=null and _ec4_has_bone(["Head","head"]):
			var box: AABB=face_part.mesh.get_aabb()
			if box.size.y>0.08 and box.size.y<0.40:
				if not using_tripo_player and not bool(gear.get("_npc",false)):
					helmet=preload("res://user_iron_helm.gd").build(head,box,str(_alias_colors.get(head,"")))
				var supplied_helm: bool=helmet!=null
				if helmet==null: helmet=EC4.helmet(EC4.profile(head,"head"),str(_alias_colors.get(head,"")))
				else: face_part.visible=true # This supplied helm has an open lower face and real eye slits.
				add_child(helmet)
				var center: Vector3=box.get_center()
				var attachment:=preload("res://user_iron_helm.gd").fitted_attachment(center) if supplied_helm else Transform3D(Basis.IDENTITY,center)
				helmet.transform=global_transform.affine_inverse()*face_part.global_transform*attachment
				ec4_helm=true
				source_parts["head"]=helmet
	if helmet==null and head_design!="hood": helmet=_source_part("head",head)
	if helmet==null and _metal_item(head):
		helmet=_helmet_mesh(head)
	if (bool(gear.get("_archivist",false)) or bool(gear.get("_media_watch",false))) and model_status.begins_with("Modular"):
		var vest: MeshInstance3D=_accessory_mesh("ev_body_")
		if vest!=null:
			var vertices:=PackedVector3Array()
			for surface in range(vest.mesh.get_surface_count()):
				var arrays: Array=vest.mesh.surface_get_arrays(surface)
				if arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array: vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			archivist_watch=VOSS_ART.watch(vertices,_metal_item(str(gear.get("body",""))))
			add_child(archivist_watch)
			archivist_watch.transform=global_transform.affine_inverse()*vest.global_transform
	if bool(gear.get("_frontier_buckle",false)) and str(gear.get("ring",""))!=EC3.WAIST[0] and model_status.begins_with("Modular"):
		var torso: MeshInstance3D=_accessory_mesh("ev_body_")
		if torso!=null:
			var vertices:=PackedVector3Array()
			for surface in range(torso.mesh.get_surface_count()):
				var arrays: Array=torso.mesh.surface_get_arrays(surface)
				if arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array: vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			frontier_buckle=GAME_ART.buckle(vertices,_metal_item(str(gear.get("body",""))))
			add_child(frontier_buckle)
			frontier_buckle.transform=global_transform.affine_inverse()*torso.global_transform
	var body: String = str(gear.get("body",""))
	var ec4_body: bool=custom_slots.has("body") or _build_ec4_body(body)
	if _metal_item(body) and not fitted_slots.has("body") and not ec4_body:
		cuirass=_breastplate(body)
		for i in range(2):
			shoulder_plates.append(_pauldron(body))
	var legs: String = str(gear.get("legs",""))
	var ec4_legs: bool=custom_slots.has("legs") or _build_ec4_legs(legs)
	if not custom_slots.has("feet"): _build_ec4_feet(str(gear.get("feet","")))
	if _metal_item(legs) and not fitted_slots.has("legs") and not ec4_legs:
		for i in range(4):
			leg_plates.append(_greave(legs,i>=2))
	var weapon_name: String = str(gear.get("weapon",""))
	var n: String = weapon_name.to_lower()
	var design: String=str(_catalog_colors.get(weapon_name,{}).get("design",""))
	var id: String = ""
	var length: float = 0.9
	if "bow" in n or design in ["bow","longbow"]: id="Bow_Wooden"
	elif "dagger" in n: id="Dagger"; length=0.48
	elif "spear" in n: id="Spear"; length=1.45
	elif "hammer" in n or "mace" in n: id="Hammer_Small"; length=0.75
	elif "scythe" in n: id="Scythe"; length=1.25
	elif "axe" in n: id="Axe"
	elif "sword" in n or "sabre" in n or "cutlass" in n or "blade" in n or design in ["sword","scimitar","cutlass"]: id="Sword"
	elif design in ["staff","crystalstaff"] or "staff" in n: id="Spear"; length=1.45
	weapon=_source_part("weapon",weapon_name)
	if weapon==null and not id.is_empty():
		weapon=_prop(id,length,weapon_name,0.16 if id=="Sword" or id=="Dagger" else 0.35)
	var shield_name: String = str(gear.get("shield",""))
	shield=_source_part("shield",shield_name)
	if shield==null and not shield_name.is_empty():
		shield=_prop("Shield_Round" if "wooden" in shield_name.to_lower() or "round" in shield_name.to_lower() else "Shield_Heater",0.56,shield_name)
	var cape_name: String = str(gear.get("cape",""))
	if not cape_name.is_empty():
		_make_cape(cape_name)
	var tool_name: String = str(gear.get("tool",""))
	tool=_source_part("tool",tool_name)
	var neck_name: String=str(gear.get("neck",""))
	if model_status.begins_with("Modular") and not neck_name.is_empty():
		var torso: MeshInstance3D=_accessory_mesh("ev_body_")
		if torso!=null:
			var vertices:=PackedVector3Array()
			for surface in range(torso.mesh.get_surface_count()):
				var arrays: Array=torso.mesh.surface_get_arrays(surface)
				if arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			neck_item=EC3.necklace(neck_name,vertices,_item_color(neck_name),_metal_item(body)) if neck_name in EC3.NECK else ACCESSORY.necklace(vertices,_item_color(neck_name),cuirass!=null,neck_name==preload("res://sublime_catalog.gd").PENDANT)
			add_child(neck_item)
			neck_item.transform=global_transform.affine_inverse()*torso.global_transform
			fitted_neck=true
			source_parts["neck"]=neck_item
	if neck_item==null: neck_item=_source_part("neck",neck_name)
	var ring_name: String=str(gear.get("ring",""))
	if model_status.begins_with("Modular") and ring_name in EC3.WAIST:
		var waist_mesh: MeshInstance3D=_accessory_mesh("ev_body_")
		if waist_mesh!=null:
			var waist_vertices:=PackedVector3Array()
			for surface in range(waist_mesh.mesh.get_surface_count()):
				var a: Array=waist_mesh.mesh.surface_get_arrays(surface)
				if a[Mesh.ARRAY_VERTEX] is PackedVector3Array: waist_vertices.append_array(a[Mesh.ARRAY_VERTEX])
			ring_item=EC3.waist(ring_name,waist_vertices,_metal_item(body))
			add_child(ring_item)
			ring_item.transform=global_transform.affine_inverse()*waist_mesh.global_transform
			ec3_waist=true
	elif model_status.begins_with("Modular") and ring_name in EC3.RINGS:
		var first: int=target.find_bone("ring_01_r")
		var next: int=target.find_bone("ring_02_r")
		if first>=0 and next>=0:
			var root_transform: Transform3D=global_transform.affine_inverse()*target.global_transform
			var a: Vector3=(root_transform*target.get_bone_global_rest(first)).origin
			var z: Vector3=(root_transform*target.get_bone_global_rest(next)).origin
			var direction: Vector3=(z-a).normalized()
			if a.distance_to(z)>0.008:
				var outward: Vector3=Vector3(0,0,1)-direction*direction.z
				if outward.length_squared()<0.05: outward=Vector3.UP-direction*direction.y
				outward=outward.normalized()
				var basis:=Basis(direction.cross(outward).normalized(),direction,outward)
				ring_item=EC3.ring(ring_name,_item_color(ring_name),clampf(a.distance_to(z)*0.28,0.008,0.013))
				add_child(ring_item)
				ring_item.transform=Transform3D(basis,a.lerp(z,0.32))
				ec3_ring_rest=true
	if ring_item==null: ring_item=_source_part("ring",ring_name)
	ammo_item=_source_part("ammo",str(gear.get("ammo","")))
	if tool==null and not tool_name.is_empty():
		var tool_design: String=str(_catalog_colors.get(tool_name,{}).get("design",""))
		var tool_lower: String=tool_name.to_lower()
		if "quill" in tool_lower or "book" in tool_lower or "journal" in tool_lower:
			tool=_prop("Parchment" if "quill" in tool_lower else "Book1_Closed",0.19,tool_name)
		elif tool_design=="axe" or "axe" in tool_lower:
			tool=_prop("Axe",0.46,tool_name)
		elif tool_design=="hammer" or "hammer" in tool_lower:
			tool=_prop("Hammer_Small",0.38,tool_name)

# EC4 overlays are positioned in the actual skeleton's rest frame and bound
# once through the existing rigid-attachment loop; no extra per-frame work.
func _ec4_has_bone(names: Array) -> bool:
	if target==null: return false
	for name in names:
		if target.find_bone(str(name))>=0: return true
	return false

func _ec4_rest(names: Array) -> Vector3:
	for name in names:
		var i: int=target.find_bone(str(name))
		if i>=0: return (global_transform.affine_inverse()*target.global_transform*target.get_bone_global_rest(i)).origin
	return Vector3.INF

func _ec4_add(node: Node3D,at: Transform3D,bones: Array) -> void:
	add_child(node)
	node.transform=at
	ec4_parts.append(node)
	ec4_binding_specs.append({"node":node,"bones":bones})

func _ec4_segment(family: String,kind: String,bone: String,distal: String,dye: String) -> bool:
	if not _ec4_has_bone([bone]) or not _ec4_has_bone([distal]): return false
	var a: Vector3=_ec4_rest([bone])
	var b: Vector3=_ec4_rest([distal])
	var length: float=a.distance_to(b)
	if length<0.07 or length>0.48: return false
	var y: Vector3=(b-a).normalized()
	var z: Vector3=Vector3(0,0,1)-y*y.z
	if z.length_squared()<0.05: z=Vector3.UP-y*y.y
	z=z.normalized()
	var basis:=Basis(y.cross(z).normalized(),y,z)
	_ec4_add(EC4.limb(family,kind,length,dye),Transform3D(basis,a),[bone])
	return true

func _build_ec4_body(name: String) -> bool:
	var family: String=EC4.profile(name,"body")
	if family.is_empty() or not model_status.begins_with("Modular") or not _ec4_has_bone(["spine_03","spine_02"]): return false
	var torso: MeshInstance3D=_accessory_mesh("ev_body_")
	if torso==null: return false
	var bounds: AABB=torso.mesh.get_aabb()
	if bounds.size.y<0.20 or bounds.size.y>1.0: return false
	var dye: String=str(_alias_colors.get(name,""))
	var neck: Vector3=_ec4_rest(["neck_01","spine_03"])
	var hip: Vector3=_ec4_rest(["pelvis"])
	if not neck.is_finite() or not hip.is_finite() or neck.distance_to(hip)<0.20: return false
	var center: Vector3=hip.lerp(neck,0.58)
	var shell: Node3D=EC4.torso(family,dye)
	_ec4_add(shell,Transform3D(Basis.IDENTITY,center),["spine_03","spine_02"])
	for side in ["l","r"]:
		_ec4_segment(family,"Pauldron","upperarm_"+side,"lowerarm_"+side,dye)
		_ec4_segment(family,"Vambrace","lowerarm_"+side,"hand_"+side,dye)
	# Existing imported shoulder plates would overlap the authored lames.
	for n in model.find_children("*","MeshInstance3D",true,false):
		if str(n.name).to_lower().begins_with("ev_pauldron_"): n.visible=false
	return true

func _build_ec4_legs(name: String) -> bool:
	var family: String=EC4.profile(name,"legs")
	if family.is_empty() or not model_status.begins_with("Modular"): return false
	var dye: String=str(_alias_colors.get(name,""))
	var count: int=0
	for side in ["l","r"]:
		if _ec4_segment(family,"Cuisses","thigh_"+side,"calf_"+side,dye): count+=1
		if _ec4_segment(family,"Greave","calf_"+side,"foot_"+side,dye):
			count+=1
			_ec4_segment(family,"Knee","calf_"+side,"foot_"+side,dye)
	return count>0

func _build_ec4_feet(name: String) -> void:
	var family: String=EC4.profile(name,"feet")
	if family.is_empty() or not model_status.begins_with("Modular"): return
	for side in ["l","r"]:
		var at: Vector3=_ec4_rest(["foot_"+side])
		if at.is_finite():
			_ec4_add(EC4.limb(family,"Boot",0.15,str(_alias_colors.get(name,""))),Transform3D(Basis.IDENTITY,at+Vector3(0,-0.035,0.025)),["foot_"+side])

func _accessory_mesh(prefix: String) -> MeshInstance3D:
	for child in model.find_children("*","MeshInstance3D",true,false):
		var part: MeshInstance3D=child as MeshInstance3D
		if str(part.name).to_lower().begins_with(prefix) and part.visible and part.mesh!=null: return part
	return null

func _cached_bone(name: String) -> int:
	if not bone_indices.has(name): bone_indices[name]=target.find_bone(name)
	return int(bone_indices[name])

func set_animation_lod(rate: int) -> void:
	if not bool(gear.get("_npc",false)) or controller==null or animation_lod==rate: return
	if animation_lod>0 and lod_clock>0.0: controller.advance(lod_clock)
	lod_clock=0.0
	animation_lod=rate
	controller.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if rate>0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

func _bone_position(names: Array[String],fallback: Vector3) -> Vector3:
	if target==null:
		return fallback
	for name in names:
		var idx: int = _cached_bone(name)
		if idx>=0:
			return to_local(target.to_global(target.get_bone_global_pose(idx).origin))
	return fallback

# Original browser palm fit: knuckle centroid, not the wrist origin.
func _palm_point(side: String,grip: bool=false) -> Vector3:
	var index: int=target.find_bone("hand_"+side)
	if index<0: return Vector3(-0.31 if side=="l" else 0.31,0.9,0)
	var wrist: Transform3D=_bone_transform(index)
	var point: Vector3=Vector3.ZERO
	var count: int=0
	for name in ["middle_01_","index_01_","ring_01_"]:
		var joint: int=target.find_bone(name+side)
		if joint>=0:
			point+=_bone_transform(joint).origin
			count+=1
	var center: Vector3=wrist.origin.lerp(point/float(count),0.79) if count==3 else wrist.origin
	if grip: center+=wrist.basis.x.normalized()*(0.019 if side=="l" else -0.019)
	return center

func _apply_modified_attachments() -> void:
	# A final skeleton notification can arrive as an interior leaves the tree.
	if not is_inside_tree() or not is_instance_valid(target) or not target.is_inside_tree(): return
	if animation_lod>0 and lod_pose_frame!=Engine.get_process_frames(): return
	_update_attachments()
	if cloth_solver!=null: cape_colliders_cached=_cape_colliders()

func _update_attachments() -> void:
	# Full-skin kit is already bone-bound in its imported scene.
	if full_skin_active: return
	if not is_instance_valid(target): return
	var head: Vector3 = _bone_position(["Head","head"],Vector3(0,1.58,0))
	var neck: Vector3 = _bone_position(["neck_01","Neck"],Vector3(0,1.45,0))
	var hip: Vector3 = _bone_position(["pelvis","Hips","Body"],Vector3(0,0.9,0))
	var left: Vector3 = _bone_position(["hand_l","Palm.L"],Vector3(-0.31,0.9,0))
	var right: Vector3 = _bone_position(["hand_r","Palm.R"],Vector3(0.31,0.9,0))
	if helmet!=null and not fitted_eyewear and not frontier_hat and not ec4_helm:
		helmet.position=head+Vector3(0,0.063,0.012)
		if source_parts.has("head"):
			var design: String=source_index.get(str(gear.get("head","")),{}).get("design","")
			if design in ["goggles","spectacles"]: helmet.position=head+Vector3(0,0.075,0.105)
			elif design=="headphones": helmet.position=head+Vector3(0,0.075,0)
			helmet.scale=Vector3.ONE*(1.08 if design in ["fullhelm","greathelm","openhelm"] else 0.88)
	if cuirass!=null:
		cuirass.position=neck.lerp(hip,0.42)+Vector3(0,0.014,-0.010)
		var torso_axis: Vector3 = (neck-hip).normalized()
		if torso_axis.length_squared()>0.1: cuirass.quaternion=Quaternion(Vector3.UP,torso_axis)
	if shoulder_plates.size()==2:
		shoulder_plates[0].position=_bone_position(["upperarm_l","UpperArm.L"],Vector3(-0.2,1.42,0))+Vector3(-0.035,0.012,0)
		shoulder_plates[1].position=_bone_position(["upperarm_r","UpperArm.R"],Vector3(0.2,1.42,0))+Vector3(0.035,0.012,0)
	if leg_plates.size()==4:
		var knee_l: Vector3 = _bone_position(["calf_l","LowerLeg.L"],Vector3(-0.12,0.5,0))
		var ankle_l: Vector3 = _bone_position(["foot_l","Foot.L"],Vector3(-0.12,0.13,0))
		var knee_r: Vector3 = _bone_position(["calf_r","LowerLeg.R"],Vector3(0.12,0.5,0))
		var ankle_r: Vector3 = _bone_position(["foot_r","Foot.R"],Vector3(0.12,0.13,0))
		_fit_leg(leg_plates[0],knee_l,ankle_l)
		_fit_leg(leg_plates[1],knee_r,ankle_r)
		var thigh_l: Vector3 = _bone_position(["thigh_l","UpperLeg.L"],Vector3(-0.12,0.94,0))
		var thigh_r: Vector3 = _bone_position(["thigh_r","UpperLeg.R"],Vector3(0.12,0.94,0))
		_fit_leg(leg_plates[2],thigh_l,knee_l)
		_fit_leg(leg_plates[3],thigh_r,knee_r)
	if weapon!=null:
		weapon.position=right
		weapon.rotation=Vector3(-2.35,0.0,-0.16)
		if source_parts.has("weapon"):
			var design: String=source_index.get(str(gear.get("weapon","")),{}).get("design","")
			var side: String="l" if design=="longbow" else "r"
			var right_sign: float=1.0 if right.x>=left.x else -1.0
			var sign_x: float=-right_sign if side=="l" else right_sign
			weapon.position=_palm_point(side,true)
			weapon.rotation=Vector3(0,0,sign_x*0.10)
			weapon.scale.x=sign_x

	if shield!=null:
		shield.position=left+Vector3(-0.08,0.03,0.025)
		shield.rotation=Vector3(0,-0.75,0.08)
		if source_parts.has("shield"):
			var left_sign: float=-1.0 if right.x>=left.x else 1.0
			var palm: Vector3=_palm_point("l")
			shield.position=palm.lerp(_bone_position(["lowerarm_l","LowerArm.L"],palm),0.27)+Vector3(left_sign*0.035,0,0.072)
			shield.rotation=Vector3(0,left_sign*0.16,0)
			shield.scale.x=-left_sign
	if cape!=null:
		var shoulder_l: Vector3=_bone_position(["upperarm_l","UpperArm.L"],neck+Vector3(-0.2,0,0))
		var shoulder_r: Vector3=_bone_position(["upperarm_r","UpperArm.R"],neck+Vector3(0.2,0,0))
		var shoulder_center: Vector3=(shoulder_l+shoulder_r)*0.5
		cape.position=shoulder_center+Vector3(0,0.015,-0.105)
		var axis: Vector3=(neck-hip).normalized()
		if axis.length_squared()>0.1: cape.quaternion=Quaternion(Vector3.UP,axis)
		cape_mat.set_shader_parameter("pace",pace)
	if tool!=null:
		tool.position=hip+Vector3(0.20,-0.05,0.03)
		tool.rotation=Vector3(0,0,0.28)
		if source_parts.has("tool") and source_index.get(str(gear.get("tool","")),{}).get("design") in ["axe","pick","hammer","rod"]:
			tool.position=hip+Vector3(0,0.23,-0.20)
			tool.rotation=Vector3(0,0,-0.05)
	if neck_item!=null and not fitted_neck: neck_item.position=neck.lerp(hip,0.18)+Vector3(0,0,0.17)
	if ring_item!=null and not ec3_ring_rest and not ec3_waist: ring_item.position=_bone_position(["ring_01_r","hand_r"],right)
	if ammo_item!=null: ammo_item.position=neck+Vector3(-0.11,-0.18,-0.19)
	for binding in rigid_binds:
		var node: Node3D=binding["node"]
		if is_instance_valid(node): node.transform=_bone_transform(binding["bone"])*binding["offset"]

func _bone_transform(index: int) -> Transform3D:
	var t: Transform3D=global_transform.affine_inverse()*target.global_transform*target.get_bone_global_pose(index)
	return Transform3D(t.basis.orthonormalized(),t.origin)

func _bind_part(node: Node3D,bones: Array) -> void:
	if not is_instance_valid(node) or target==null: return
	for bone in bones:
		var index: int=target.find_bone(str(bone))
		if index<0: continue
		rigid_binds.append({"node":node,"bone":index,"offset":_bone_transform(index).affine_inverse()*node.transform})
		return

# New jewellery uses the original face/torso rest coordinates, not whichever
# idle animation phase happened to be active when the character was built.
func _bind_rest_part(node: Node3D,bones: Array) -> void:
	if not is_instance_valid(node) or target==null: return
	for bone in bones:
		var index: int=target.find_bone(str(bone))
		if index<0: continue
		var rest: Transform3D=global_transform.affine_inverse()*target.global_transform*target.get_bone_global_rest(index)
		var offset: Transform3D=rest.affine_inverse()*node.transform
		rigid_binds.append({"node":node,"bone":index,"offset":offset})
		node.transform=_bone_transform(index)*offset
		return

func _bind_rigid_parts() -> void:
	if target==null or not model_status.begins_with("Modular"): return
	var design: String=source_index.get(str(gear.get("weapon","")),{}).get("design","")
	var two_hand: bool=design in ["longbow","halberd","scythe","warhammer","greatsword","spear","crossbow"]
	if two_hand and design!="longbow" and is_instance_valid(weapon):
		var right_sign: float=1.0 if _palm_point("r").x>=_palm_point("l").x else -1.0
		weapon.rotation.z=right_sign*(0.78 if design=="crossbow" else 0.48)
	_bind_part(weapon,["hand_l"] if design=="longbow" else ["hand_r"])
	if two_hand and is_instance_valid(shield):
		shield.position=_bone_position(["spine_03"],Vector3(0,1.35,0))+Vector3(-0.035,-0.15,-0.31 if cape!=null else -0.22)
		shield.rotation=Vector3(0,PI,0)
		shield.scale*=0.91
		_bind_part(shield,["spine_03"])
	else: _bind_part(shield,["lowerarm_l","hand_l"])
	if fitted_eyewear or frontier_hat or ec4_helm: _bind_rest_part(helmet,["Head","head"])
	else: _bind_part(helmet,["Head","head"])
	if is_instance_valid(archivist_watch): _bind_rest_part(archivist_watch,["spine_03","spine_02"])
	if is_instance_valid(frontier_buckle): _bind_rest_part(frontier_buckle,["pelvis","spine_01"])
	if fitted_neck: _bind_rest_part(neck_item,["spine_03","neck_01"])
	else: _bind_part(neck_item,["spine_03","neck_01"])
	if ec3_waist: _bind_rest_part(ring_item,["pelvis","spine_01"])
	elif ec3_ring_rest: _bind_rest_part(ring_item,["ring_01_r"])
	else: _bind_part(ring_item,["ring_01_r","hand_r"])
	_bind_part(ammo_item,["spine_03"])
	_bind_part(tool,["spine_03"] if source_index.get(str(gear.get("tool","")),{}).get("design") in ["axe","pick","hammer","rod"] else ["pelvis"])
	_bind_part(cape,["spine_03","neck_01"])
	for spec in ec4_binding_specs: _bind_rest_part(spec["node"],spec["bones"])

func _fit_leg(node: Node3D,knee: Vector3,ankle: Vector3) -> void:
	node.position=knee.lerp(ankle,0.48)
	var axis: Vector3 = (knee-ankle).normalized()
	if axis.length_squared()>0.1:
		node.quaternion=Quaternion(Vector3.UP,axis)

func enable_motion_graph() -> void:
	if graph_requested or not model_status.begins_with("Modular") or controller==null: return
	graph_requested=true
	motion_graph=preload("res://pc_motion_graph.gd").new()
	add_child(motion_graph)
	if not bool(motion_graph.call("configure",controller,clips)):
		motion_graph.queue_free()
		motion_graph=null
		return
	motion_graph.call("begin","idle")

func motion_cursor() -> Dictionary:
	return motion_graph.call("cursor") if is_instance_valid(motion_graph) else {}

func _capture_graph_pose() -> void:
	if not is_instance_valid(target) or not is_instance_valid(motion_graph): return
	graph_pose.clear()
	for i in range(target.get_bone_count()):
		graph_pose[i]=target.get_bone_pose_rotation(i)
	graph_blend=0.12

func visual_weapon_family(type: String="sword") -> String:
	var name: String=str(gear.get("weapon",""))
	var design: String=str(source_index.get(name,_catalog_colors.get(name,{})).get("design",""))
	return PC_WEAPON.family(name,design,type)

func weapon_attack_role(type: String,action: String) -> String:
	var name: String=str(gear.get("weapon",""))
	var design: String=str(source_index.get(name,_catalog_colors.get(name,{})).get("design",""))
	return PC_WEAPON.resolve(name,design,type,action,clips)

func set_first_view(active: bool,view: Transform3D) -> void:
	first_view_active=active
	if active: first_view_transform=view
	else: first_view_weight=0.0

func play_combat(role: String,duration: float) -> bool:
	if controller==null: return false
	if not clips.has(role):
		# Older local generated avatar remains playable until CI publishes HD9.
		if role.begins_with("bow"): role="bow"
		elif role.begins_with("cast"): role="cast"
		elif role.ends_with("_heavy") or role.ends_with("_special"): role="heavy"
		elif role in ["axe","dagger"]: role="sword"
	if not clips.has(role): return false
	var clip: StringName=clips[role]
	if is_instance_valid(motion_graph) and bool(motion_graph.get("enabled")):
		_capture_graph_pose()
		motion_graph.call("stop")
	timed_attack=false
	combat_pose=role
	pace=0
	if is_instance_valid(pose_modifier):
		pose_modifier.set("active_speed",0.0)
		pose_modifier.call("reset_feet")
	controller.speed_scale=1.0
	controller.play(clip,0.0)
	controller.advance(0.0)
	controller.seek(0.0,true)
	if is_instance_valid(target): target.force_update_all_bone_transforms()
	controller.speed_scale=controller.get_animation(clip).length/maxf(0.1,duration)
	return true

# The simulation owns the time of every release. Seek the existing authored
# clip rather than scaling the whole animation to an unrelated cooldown.
func sync_attack(plan: Dictionary,elapsed: float) -> void:
	if controller==null: return
	if plan.is_empty():
		if timed_attack: cancel_combat()
		return
	var wanted: String=weapon_attack_role(str(plan.get("type","sword")),str(plan.get("action","attack")))
	if not is_attack_pose() or combat_pose!=wanted or not controller.is_playing():
		if not play_combat(wanted,float(plan.get("total",0.9))): return
	var clip: StringName=clips.get(combat_pose,&"")
	if clip==&"": return
	if controller.current_animation!=clip:
		controller.play(clip,0.0)
		controller.advance(0.0)
	timed_attack=true
	controller.speed_scale=0.0
	controller.seek(controller.get_animation(clip).length*COMBAT_TIMING.pose_phase(plan,elapsed),true)
	if is_instance_valid(target): target.force_update_all_bone_transforms()
	_update_attachments()

func is_attack_pose() -> bool:
	return PC_WEAPON.is_attack(combat_pose)

# Sample the actual equipped mesh in world space after HD3 grip correction.
# Source gear has its grip at the origin and positive Y toward the blade.
func trail_points() -> PackedVector3Array:
	if not is_instance_valid(weapon) or not weapon is MeshInstance3D: return PackedVector3Array()
	var mesh_node: MeshInstance3D=weapon as MeshInstance3D
	if mesh_node.mesh==null: return PackedVector3Array()
	if str(gear.get("weapon",""))=="Dragon scimitar" and str(mesh_node.name).begins_with("EC5_"):
		return PackedVector3Array([mesh_node.to_global(Vector3(0.012,0.22,0)),mesh_node.to_global(Vector3(0.235,0.82,0))])
	var bounds: AABB=mesh_node.mesh.get_aabb()
	var length: float=bounds.end.y
	if length<0.08 or length>3.0: return PackedVector3Array()
	var center: Vector3=bounds.get_center()
	var near:=Vector3(center.x,maxf(0.0,length*0.26),center.z)
	var far:=Vector3(center.x,length*0.96,center.z)
	return PackedVector3Array([mesh_node.to_global(near),mesh_node.to_global(far)])

func cancel_combat() -> void:
	timed_attack=false
	combat_pose=""
	pace=0.0
	locomotion_mode="idle"
	locomotion_rate=1.0
	if is_instance_valid(pose_modifier):
		pose_modifier.set("active_speed",0.0)
		pose_modifier.call("reset_feet")
	if controller!=null:
		controller.speed_scale=1.0
		if is_instance_valid(motion_graph):
			_capture_graph_pose()
			motion_graph.call("stop")
		if clips.has("idle"): controller.play(clips["idle"],0.12)

func has_npc_activity(role: String) -> bool:
	return bool(gear.get("_npc",false)) and controller!=null and clips.has("npc_"+role)

func npc_activity(role: String,once: bool=false) -> bool:
	if not has_npc_activity(role): return false
	var key: StringName=clips["npc_"+role]
	if npc_activity_role!=role or (once and not controller.is_playing()):
		npc_activity_role=role
		npc_activity_once=once
		locomotion_mode="social"
		pace=0.0
		controller.speed_scale=1.0
		controller.play(key,0.20)
		if is_instance_valid(pose_modifier): pose_modifier.set("active_speed",0.0)
	return true

func end_npc_activity() -> void:
	if npc_activity_role.is_empty(): return
	npc_activity_role=""
	npc_activity_once=false
	move_animation("idle",0.0)

func move_animation(mode: String,speed: float) -> void:
	npc_activity_role=""
	npc_activity_once=false
	if not combat_pose.is_empty():
		if timed_attack or (controller!=null and controller.is_playing()): return
		combat_pose=""
	pace=speed
	if cape_mat!=null: cape_mat.set_shader_parameter("pace",pace)
	if controller==null:
		return
	if is_instance_valid(motion_graph):
		if not bool(motion_graph.get("enabled")):
			_capture_graph_pose()
			motion_graph.call("begin",mode)
		graph_mode=mode
		locomotion_mode=mode
		locomotion_rate=AAA11.approach(locomotion_rate,AAA11.rate(speed,mode),get_process_delta_time())
		if is_instance_valid(pose_modifier): pose_modifier.set("active_speed",speed)
		return
	var clip: StringName = clips.get(mode,clips.get("idle",&""))
	if clip==&"":
		return
	if controller.current_animation!=clip or not controller.is_playing():
		var phase: float=0.0
		var preserve: bool=locomotion_mode in ["walk","run"] and mode in ["walk","run"] and controller.is_playing()
		if preserve:
			phase=fposmod(controller.current_animation_position/maxf(controller.current_animation_length,0.001),1.0)
		controller.play(clip,AAA11.blend_time(locomotion_mode,mode))
		if preserve: controller.seek(phase*controller.get_animation(clip).length,false)
		locomotion_rate=AAA11.rate(speed,mode)
	locomotion_mode=mode
	var wanted: float=AAA11.rate(speed,mode)
	locomotion_rate=AAA11.approach(locomotion_rate,wanted,get_process_delta_time())
	controller.speed_scale=locomotion_rate
	if is_instance_valid(pose_modifier): pose_modifier.set("active_speed",speed)

func _process(delta: float) -> void:
	if animation_lod>0 and controller!=null:
		lod_clock+=delta
		if lod_clock<1.0/float(animation_lod): return
		lod_pose_frame=Engine.get_process_frames()
		delta=lod_clock
		lod_clock=0.0
		controller.advance(delta)
	var ready_weight: float=0.82 if first_view_active and (combat_pose.is_empty() or combat_pose=="guard") else 0.0
	first_view_weight=lerpf(first_view_weight,ready_weight,1.0-exp(-clampf(delta,0.0,0.05)*14.0))
	if graph_blend>0.0:
		graph_blend=maxf(0.0,graph_blend-delta)
		if graph_blend==0.0: graph_pose.clear()
	if is_instance_valid(motion_graph) and bool(motion_graph.get("enabled")):
		motion_graph.call("tick",graph_mode,locomotion_rate,delta)
	if built:
		if is_visible_in_tree() and not cloth_reduce and not blink_materials.is_empty():
			appearance_clock+=delta
			eye_update_clock+=delta
			if eye_update_clock>=0.033:
				eye_update_clock=0.0
				var interval: float=3.8+idle_phase*2.9
				var t: float=fposmod(appearance_clock,interval)
				var blink: float=smoothstep(0.0,0.065,t)*(1.0-smoothstep(0.085,0.20,t))
				var step_index: float=floor(appearance_clock/2.6)
				var glance:=Vector2(sin(step_index*2.399+idle_phase*18.0)*0.0017,cos(step_index*1.73+idle_phase*12.0)*0.0008)
				if locomotion_mode!="idle": glance=Vector2.ZERO
				gaze_current=gaze_current.lerp(glance,0.42)
				if absf(previous_blink-blink)>0.007 or previous_gaze.distance_to(gaze_current)>0.0001:
					previous_blink=blink
					previous_gaze=gaze_current
					for mat in blink_materials:
						mat.set_shader_parameter("blink",blink)
						mat.set_shader_parameter("gaze",gaze_current)
		if not is_instance_valid(pose_modifier):
			_update_attachments()
			if cloth_solver!=null: cape_colliders_cached=_cape_colliders()
		if cloth_solver!=null and is_instance_valid(cape):
			var h: float=global_rotation.y
			if cloth_solver.call("advance",delta,pace,h,cloth_reduce,cloth_budget,cape_colliders_cached,visual_wind.rotated(-h)): cape.mesh=cloth_solver.call("mesh")

func set_ground_query(query: Callable) -> void:
	if is_instance_valid(pose_modifier): pose_modifier.set("floor_query",query)

func _cape_colliders() -> Array:
	var result: Array=[]
	if not is_instance_valid(cape) or not is_instance_valid(target): return result
	# Convert animated body segments into cape-local capsules. Projection is
	# toward the back, preserving the original fixed shoulder anchors.
	for row in [["neck_01","spine_01",0.17],["spine_01","pelvis",0.15],["thigh_l","calf_l",0.095],["thigh_r","calf_r",0.095]]:
		var a: int=target.find_bone(row[0])
		var b: int=target.find_bone(row[1])
		if a>=0 and b>=0:
			result.append([cape.to_local(target.to_global(target.get_bone_global_pose(a).origin)),cape.to_local(target.to_global(target.get_bone_global_pose(b).origin)),float(row[2])])
	return result

func cloth_quality(quality: String,reduce: bool,wind: Vector2=Vector2.ZERO) -> void:
	visual_wind=wind
	if appearance_quality!=quality:
		appearance_quality=quality
		var detail: float=0.0 if quality=="classic" else 0.45 if quality=="balanced" else 1.0
		for mat in face_materials: mat.set_shader_parameter("detail",detail)
	var next_reduce: bool=reduce
	if is_instance_valid(pose_modifier):
		var enabled: bool=quality!="classic"
		if bool(pose_modifier.get("corrections_enabled"))!=enabled:
			pose_modifier.set("corrections_enabled",enabled)
			pose_modifier.call("reset_feet")
	if cloth_reduce!=next_reduce:
		for mat in blink_materials:
			mat.set_shader_parameter("blink",0.0)
			mat.set_shader_parameter("gaze",Vector2.ZERO)
		previous_blink=-1.0
		previous_gaze=Vector2(INF,INF)
		gaze_current=Vector2.ZERO
		if cape_mat!=null: cape_mat.set_shader_parameter("motion_scale",0.0 if next_reduce else 1.0)
	cloth_reduce=next_reduce
	if bool(gear.get("_npc",false)) and controller!=null and locomotion_mode=="idle":
		controller.speed_scale=0.0 if reduce else 1.0
	cloth_budget=18.0 if quality=="classic" else 24.0 if quality=="balanced" else 48.0 if quality=="cinematic" else 40.0 if quality=="ultra" else 30.0

func _make_cape(name: String) -> void:
	cape=MeshInstance3D.new()
	add_child(cape)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(16):
		for col in range(16):
			var a := Vector2(float(col)/16.0,float(row)/16.0)
			var b := a+Vector2(1.0/16.0,0)
			var c := a+Vector2(0,1.0/16.0)
			var d := a+Vector2(1.0/16.0,1.0/16.0)
			for uv in [a,b,c,b,d,c]:
				s.set_uv(uv)
				var fold: float = sin(uv.x*TAU*3.0)*0.027*uv.y
				s.add_vertex(Vector3((uv.x-0.5)*lerpf(0.43,0.68,uv.y),-uv.y*0.94,lerpf(0.015,-0.13,uv.y)+fold))
	s.generate_normals()
	cape.mesh=s.commit()
	cape_mat=ShaderMaterial.new()
	cape_mat.shader=preload("res://cape.gdshader")
	var color: Color = _item_color(name)
	cape_mat.set_shader_parameter("cloth",Color("#526946") if color==Color.WHITE else color)
	cape_mat.set_shader_parameter("archive_mantle",name==MEDIA_COLLECTIBLES.MANTLE)
	cape_mat.set_shader_parameter("frontier_mantle",name==GAME_COLLECTIBLES.MANTLE)
	if name==GAME_COLLECTIBLES.MANTLE: cape_mat.set_shader_parameter("thread",Color("#b09a73"))
	var sublime_mantle: bool=name==preload("res://sublime_catalog.gd").MANTLE
	cape_mat.set_shader_parameter("sublime_mantle",sublime_mantle)
	if sublime_mantle: cape_mat.set_shader_parameter("thread",Color("#b9c9d8"))
	var veiled_mantle: bool=name==preload("res://veiled_archive_catalog.gd").MANTLE
	cape_mat.set_shader_parameter("veiled_mantle",veiled_mantle)
	if veiled_mantle: cape_mat.set_shader_parameter("thread",Color("#c6a567"))
	cape_mat.set_shader_parameter("trimmed",name.ends_with(" cape") and (name in PALETTE.COLORS and PALETTE.COLORS[name]=="#c5a14f"))
	var photos: Dictionary=preload("res://pbr_library.gd").get_bundle()
	if not photos.is_empty():
		cape_mat.set_shader_parameter("has_photos",true)
		cape_mat.set_shader_parameter("photo_surface",photos["textures"][2])
		cape_mat.set_shader_parameter("photo_layer",float(photos["names"]["linen"]))
	cape.material_override=cape_mat
	if not bool(gear.get("_npc",false)):
		var lower: String=name.to_lower()
		cloth_solver=preload("res://cape_cloth.gd").new("wool" in lower or "velvet" in lower or "mantle" in lower or "sentinel" in lower)
		cape.mesh=cloth_solver.call("mesh")
		cape_mat.set_shader_parameter("physical_cloth",true)

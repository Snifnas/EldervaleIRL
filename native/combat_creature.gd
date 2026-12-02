extends Node3D
# Original licensed skeletal models. No placeholder procedural mesh.
const ROOT="res://assets/combat/"
var model: Node3D
var fit: Node3D
var controller: AnimationPlayer
var clips: Dictionary={}
var active: String=""
var loaded: bool=false
var failure_reason: String=""
var visual_height: float=1.5
var visual_size:=Vector3.ONE
var identity: String=""
var last_serial: int=-1
var rest_heading: float=0
var manifest: Dictionary={}
const STYLE=preload("res://creature_style.gd")
static var cached_manifest: Dictionary={}
static var scenes: Dictionary={}
static var loading_paths: Dictionary={}
static var prepared_libraries: Dictionary={}
var art: Dictionary={}
var stride: float=1.0
var patrol_speed: float=0.8
var hover_height: float=0.0
var hover_motion: bool=false
var last_motion_speed: float=0.0
var motion_clock: float=0.0
var base_fit_y: float=0.0
var material_count: int=0
var contact_rig: Skeleton3D
var contact_bones: Array[int]=[]
var contact_reference: float=0.0
var contact_offset: float=0.0
var model_factor: float=1.0
var reaction_left: float=0.0
var reaction_strength: float=0.0
var reaction_sign: float=1.0
var reaction_serial: int=-1
var reaction_duration: float=0.24
const PC9=preload("res://boss_choreography.gd")
var boss_gate: String=""
var boss_serial: int=-1
var boss_clip: StringName=&""
var boss_contact: float=0.56
var boss_interrupted: bool=false
var boss_phase_seen: int=1
static var boss_libraries: Dictionary={}
var animation_lod: int=0
var animation_debt: float=0.0
const PC8=preload("res://creature_choreography.gd")
static var creature_libraries: Dictionary={}
var combat_serial: int=-1
var combat_clip: StringName=&""
var contact_fraction: float=0.52
var recoil_direction:=Vector2.ZERO
var contact_clock: float=0.0
var contact_goal: float=0.0
const FOOT_BONES={
	"wolf":["FrontLowerLeg.L_end","FrontLowerLeg.R_end","BackLowerLeg.L_end","BackLowerLeg.R_end"],
	"deer":["FrontLowerLeg.L_end","FrontLowerLeg.R_end","BackLowerLeg.L_end","BackLowerLeg.R_end"],
	"fox":["FrontLowerLeg.L_end","FrontLowerLeg.R_end","BackLowerLeg.L_end","BackLowerLeg.R_end"],
	"knight":["Foot.L_end","Foot.R_end"],
	"field-crab":["Foot_L1","Foot_L2","Foot_L3","Foot_L4","Foot_R1","Foot_R2","Foot_R3","Foot_R4"],
	"field-gargoyle":["Toes_L","Toes_R"],
	"field-horned-demon":["Toes_L","Toes_R"],
	"field-stone-golem":["Toes_L","Toes_R"],
	"dragon":["Feet.L_end","Feet.R_end"]
}

static func read_manifest() -> Dictionary:
	if cached_manifest.is_empty():
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
		if parsed is Dictionary: cached_manifest=parsed
	return cached_manifest

static func drain_prefetch() -> void:
	for id in loading_paths.keys():
		var path: String=loading_paths[id]
		var status: int=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		loading_paths.erase(id)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var scene: PackedScene=ResourceLoader.load_threaded_get(path) as PackedScene
			if scene!=null: _remember_scene(id,scene)

static func prefetch(def: Dictionary) -> bool:
	var data: Dictionary=read_manifest()
	var selected: Dictionary=data.get("coverage",{}).get(def.get("id",""),{})
	var id: String=str(selected.get("id",""))
	if id.is_empty() or scenes.has(id): return true
	var path: String=ROOT+str(data.get("models",{}).get(id,{}).get("file",""))
	if not ResourceLoader.exists(path) or DisplayServer.get_name()=="headless": return true
	if not loading_paths.has(id):
		if loading_paths.size()>=3: return false
		var error: Error=ResourceLoader.load_threaded_request(path,"PackedScene",false)
		if error!=OK: return true
		loading_paths[id]=path
		return false
	var status: int=ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	loading_paths.erase(id)
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		var scene: PackedScene=ResourceLoader.load_threaded_get(path) as PackedScene
		if scene!=null: _remember_scene(id,scene)
	return true

static func _remember_scene(id: String,scene: PackedScene) -> void:
	if scenes.size()>=18 and not scenes.has(id): scenes.erase(scenes.keys()[0])
	scenes[id]=scene

func _first(root: Node,type: String) -> Node:
	var children: Array[Node]=root.find_children("*",type,true,false)
	return children[0] if not children.is_empty() else null

func _clip(name: String) -> StringName:
	if name.is_empty(): return &""
	if controller.has_animation(StringName(name)): return StringName(name)
	var wanted: String=name.to_lower().replace(" ","_")
	for key in controller.get_animation_list():
		var lower: String=str(key).to_lower().replace(" ","_")
		if lower==wanted or lower.ends_with("/"+wanted) or lower.ends_with("_"+wanted) or lower.ends_with("|"+wanted): return key
	return &""

func _find_role(role: String) -> StringName:
	var keywords: Dictionary={"idle":["idle","stand","breath","hover"],"walk":["walk","swim","crawl","fly","run","move","gallop"],"run":["run","gallop","sprint"],"attack":["attack","slash","punch","bite","snap","cast","strike","shoot","gore","lunge"],"hit":["hit","hurt","damage","flinch","react"],"death":["death","die","dead"],"guard":["block","guard","defend"]}
	for word in keywords[role]:
		for key in controller.get_animation_list():
			if word in str(key).to_lower(): return key
	return &""

func build(def: Dictionary,rare: bool=false) -> bool:
	manifest=read_manifest()
	var selected: Variant=manifest.get("coverage",{}).get(def["id"])
	if not selected is Dictionary:
		failure_reason="No source manifest mapping"
		return false
	identity=selected["id"]
	boss_gate=str(def.get("gate","")) if bool(def.get("boss",false)) else ""
	art=STYLE.profile(def)
	stride=float(art["stride"])
	patrol_speed=float(art["speed"])
	hover_motion=str(art["locomotion"])=="hover"
	hover_height=float(art["clearance"])
	var info: Dictionary=manifest.get("models",{}).get(identity,{})
	var path: String=ROOT+str(info.get("file",""))
	if not ResourceLoader.exists(path):
		failure_reason="Missing imported GLB"
		return false
	var packed: PackedScene=scenes.get(identity) as PackedScene
	if packed==null:
		packed=load(path) as PackedScene
		if packed!=null: _remember_scene(identity,packed)
	if packed==null:
		failure_reason="Imported resource is not a PackedScene"
		return false
	fit=Node3D.new()
	add_child(fit)
	model=packed.instantiate() as Node3D
	if model==null:
		failure_reason="Model could not instantiate"
		return false
	fit.add_child(model)
	controller=_first(model,"AnimationPlayer") as AnimationPlayer
	if controller==null or controller.get_animation_list().is_empty():
		failure_reason="No source animation clips"
		return false
	_prepare_roles(info)
	if not boss_gate.is_empty(): _prepare_boss_roles()
	else: _prepare_creature_roles()
	if not clips.has("idle"):
		failure_reason="Idle role could not resolve"
		return false
	pose("idle")
	controller.advance(0)
	var bounds:=AABB()
	var first: bool=true
	for n in model.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=n
		if mesh.mesh==null: continue
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mesh.extra_cull_margin=0.35
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material=mesh.get_active_material(surface)
			if source is StandardMaterial3D:
				mesh.set_surface_override_material(surface,STYLE.finish(source as StandardMaterial3D,art,def,rare,identity))
				material_count+=1
		var b: AABB=(fit.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=b if first else bounds.merge(b)
		first=false
	if first or bounds.size.y<0.001 or not bounds.size.is_finite():
		failure_reason="Invalid visual bounds"
		return false
	var factor: float=STYLE.envelope(art,bounds.size,rare)
	model_factor=factor
	model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	fit.scale=Vector3.ONE*factor
	visual_size=bounds.size*factor
	visual_height=visual_size.y
	fit.position.y=hover_height
	base_fit_y=hover_height
	_setup_contacts()
	# Account for the hover clearance in overhead labels but not body scale.
	loaded=true
	return true

# Build an immutable role library once for each source rig. Imported animation
# resources remain untouched; roles can share source clips without conflicting
# loop flags. All movement is driven by the world controller, not clip root drift.
func _prepare_roles(info: Dictionary) -> void:
	var library: AnimationLibrary=prepared_libraries.get(identity) as AnimationLibrary
	if library==null:
		if identity=="field-merchant": _merchant_gestures()
		if info.get("ranges") is Array and controller.get_animation_list().size()==1: _slice_ranges(info)
		library=AnimationLibrary.new()
		for role in ["idle","walk","run","attack","hit","death","guard"]:
			var wanted: String=STYLE.role_name(identity,role,str(info.get("roles",{}).get(role,"")))
			var key: StringName=_clip(wanted)
			if identity=="field-merchant" and role in ["idle","attack","hit"]:
				key=StringName("merchant/"+role)
			if key!=&"" and not controller.has_animation(key): key=&""
			if key==&"": key=_find_role(role)
			if key==&"" and role=="idle":
				for candidate in controller.get_animation_list():
					if str(candidate)!="RESET": key=candidate;break
			if key==&"": continue
			var clip: Animation=controller.get_animation(key).duplicate(true) as Animation
			clip.loop_mode=Animation.LOOP_LINEAR if role in ["idle","walk","run"] else Animation.LOOP_NONE
			if role in ["walk","run"]: _in_place(clip)
			library.add_animation(role,clip)
		if not library.has_animation("walk") and identity=="dragon" and library.has_animation("idle"):
			var walk: Animation=_drake_walk(library.get_animation("idle"))
			if walk!=null: library.add_animation("walk",walk)
		if not library.has_animation("walk") and library.has_animation("run"):
			library.add_animation("walk",library.get_animation("run").duplicate(true))
		prepared_libraries[identity]=library
	controller.add_animation_library("hd8",library)
	for role in library.get_animation_list(): clips[str(role)]=StringName("hd8/"+str(role))

func _prepare_creature_roles() -> void:
	if creature_libraries.has(identity):
		controller.add_animation_library("pc8",creature_libraries[identity])
		return
	var bank:=AnimationLibrary.new()
	var moves: Dictionary=PC8.MOVES.get(identity,{})
	for mechanic in moves:
		for candidate in moves[mechanic]:
			var key: StringName=_clip(str(candidate))
			if key==&"" or not controller.has_animation(key): continue
			var motion: Animation=controller.get_animation(key).duplicate(true) as Animation
			motion.loop_mode=Animation.LOOP_NONE
			_in_place(motion)
			bank.add_animation(StringName(mechanic),motion)
			break
	if clips.has("attack"):
		var fallback: Animation=controller.get_animation(clips["attack"]).duplicate(true) as Animation
		fallback.loop_mode=Animation.LOOP_NONE
		_in_place(fallback)
		bank.add_animation(&"fallback",fallback)
	if not bank.get_animation_list().is_empty():
		creature_libraries[identity]=bank
		controller.add_animation_library("pc8",bank)

func creature_windup(intent: Dictionary,timer: float,serial: int) -> bool:
	if not boss_gate.is_empty() or controller==null: return false
	var kind: String=str(intent.get("kind",""))
	var key: String=str(intent.get("key",kind))
	if serial!=combat_serial or combat_clip==&"":
		var chosen:=StringName("pc8/"+key)
		if not controller.has_animation(chosen): chosen=StringName("pc8/"+kind)
		if not controller.has_animation(chosen): chosen=&"pc8/fallback"
		if not controller.has_animation(chosen): return false
		combat_serial=serial
		combat_clip=chosen
		contact_fraction=PC8.contact(identity,key)
		active="attack"
		controller.play(chosen,0.0)
		controller.advance(0.0)
	controller.speed_scale=0.0
	controller.seek(controller.get_animation(combat_clip).length*PC8.wind_cursor(timer,float(intent.get("wind",1.0)),contact_fraction),true)
	return true

func creature_recover(timer: float,serial: int,interrupted: bool) -> bool:
	if not boss_gate.is_empty() or controller==null or combat_serial!=serial or combat_clip==&"" or active!="attack": return false
	if interrupted:
		combat_clip=&""
		pose("hit" if clips.has("hit") else "idle",1.0,reaction_serial)
		return false
	controller.speed_scale=0.0
	controller.seek(controller.get_animation(combat_clip).length*PC8.recovery_cursor(timer,0.63,contact_fraction),true)
	return true

func _prepare_boss_roles() -> void:
	var cache_key: String=identity+"/"+boss_gate
	if boss_libraries.has(cache_key):
		controller.add_animation_library("pc9",boss_libraries[cache_key])
		return
	var bank:=AnimationLibrary.new()
	var moves: Dictionary=PC9.profile(boss_gate)["moves"]
	for kind in moves:
		for candidate in moves[kind]:
			var key: StringName=_clip(str(candidate))
			if key==&"" or not controller.has_animation(key): continue
			var clip: Animation=controller.get_animation(key).duplicate(true) as Animation
			clip.loop_mode=Animation.LOOP_NONE
			_in_place(clip)
			bank.add_animation(StringName(kind),clip)
			break
	# Generic attack is also copied in place, to avoid clip-driven displacement.
	if clips.has("attack"):
		var fallback: Animation=controller.get_animation(clips["attack"]).duplicate(true) as Animation
		fallback.loop_mode=Animation.LOOP_NONE
		_in_place(fallback)
		bank.add_animation(&"fallback",fallback)
	if not bank.get_animation_list().is_empty():
		boss_libraries[cache_key]=bank
		controller.add_animation_library("pc9",bank)

func boss_windup(intent: Dictionary,timer: float,phase: int,serial: int) -> bool:
	if boss_gate.is_empty() or controller==null: return false
	var kind: String=str(intent.get("kind",""))
	var key: String=str(intent.get("key",kind))
	if serial!=boss_serial or boss_clip==&"":
		boss_serial=serial
		boss_interrupted=false
		boss_contact=float(PC9.profile(boss_gate)["weight"])
		var chosen:=StringName("pc9/"+key)
		if not controller.has_animation(chosen): chosen=StringName("pc9/"+kind)
		if not controller.has_animation(chosen): chosen=&"pc9/fallback"
		if not controller.has_animation(chosen): return false
		boss_clip=chosen
		active="attack"
		controller.play(boss_clip,0.0)
		controller.advance(0.0)
	controller.speed_scale=0.0
	controller.seek(controller.get_animation(boss_clip).length*PC9.wind_phase(timer,float(intent.get("wind",1.0)),boss_contact,phase),true)
	return true

func boss_recover(timer: float,serial: int,interrupted: bool=false) -> bool:
	if boss_gate.is_empty() or controller==null or boss_serial!=serial or boss_clip==&"" or active!="attack": return false
	if interrupted: boss_interrupted=true
	if boss_interrupted:
		boss_clip=&""
		pose("hit" if clips.has("hit") else "idle")
		return false
	controller.speed_scale=0.0
	controller.seek(controller.get_animation(boss_clip).length*PC9.recovery_phase(timer,boss_contact),true)
	return true

func _in_place(clip: Animation) -> void:
	for track in range(clip.get_track_count()):
		if clip.track_get_type(track)!=Animation.TYPE_POSITION_3D or clip.track_get_key_count(track)<2: continue
		var path: NodePath=clip.track_get_path(track)
		var bone: String=str(path.get_concatenated_subnames()).to_lower()
		# Never flatten hip, spine, feet or limb translations.
		if bone.is_empty():
			var node_name: String=str(path.get_concatenated_names()).get_file().to_lower()
			if node_name not in [".","root","armature","bodyroot","characterarmature","animalarmature","dragonarmature"]: continue
		elif bone not in ["root","rootnode","bodyroot","rootmotion","root_motion"]: continue
		var start: Vector3=clip.track_get_key_value(track,0)
		var last: Vector3=clip.track_get_key_value(track,clip.track_get_key_count(track)-1)
		var drift: Vector3=last-start
		drift.y=0.0
		if drift.length()<0.005: continue
		for index in range(clip.track_get_key_count(track)):
			var value: Vector3=clip.track_get_key_value(track,index)
			var t: float=clip.track_get_key_time(track,index)/maxf(clip.length,0.001)
			clip.track_set_key_value(track,index,value-drift*clampf(t,0.0,1.0))

func _drake_walk(idle: Animation) -> Animation:
	var skeleton: Skeleton3D=_first(model,"Skeleton3D") as Skeleton3D
	if skeleton==null: return null
	var walk:=Animation.new()
	walk.length=1.20
	walk.loop_mode=Animation.LOOP_LINEAR
	# Resample the entire original idle cycle to avoid chopping its loop seam.
	for i in range(idle.get_track_count()):
		var type: int=idle.track_get_type(i)
		if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D] or idle.track_get_key_count(i)==0: continue
		var track: int=walk.add_track(type)
		walk.track_set_path(track,idle.track_get_path(i))
		for sample in range(25):
			var t: float=float(sample)/24.0
			var at: float=idle.length*t if sample<24 else 0.0
			var value: Variant
			match type:
				Animation.TYPE_POSITION_3D: value=idle.position_track_interpolate(i,at)
				Animation.TYPE_SCALE_3D: value=idle.scale_track_interpolate(i,at)
				_: value=idle.rotation_track_interpolate(i,at)
			walk.track_insert_key(track,t*walk.length,value)
	var root_path: String=""
	for i in range(walk.get_track_count()):
		if walk.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			var path: NodePath=walk.track_get_path(i)
			if skeleton.find_bone(str(path.get_concatenated_subnames()))>=0:
				root_path=str(path.get_concatenated_names())
				break
	if root_path.is_empty():
		var animation_root: Node=controller.get_node_or_null(controller.root_node)
		if animation_root==null: return null
		root_path=str(animation_root.get_path_to(skeleton))
	for side in ["L","R"]:
		for pair in [["UpperLeg",0.28],["LowerLeg",0.23],["Feet",0.15]]:
			var name: String=str(pair[0])+"."+side
			var bone: int=skeleton.find_bone(name)
			if bone<0: bone=skeleton.find_bone(name.replace(".","_"))
			if bone<0: continue
			name=skeleton.get_bone_name(bone)
			var path:=NodePath(root_path+":"+name)
			var track: int=walk.find_track(path,Animation.TYPE_ROTATION_3D)
			var q: Quaternion=skeleton.get_bone_pose_rotation(bone)
			if track>=0 and walk.track_get_key_count(track)>0:
				q=walk.rotation_track_interpolate(track,0.0)
				for key in range(walk.track_get_key_count(track)-1,-1,-1): walk.track_remove_key(track,key)
			elif track<0:
				track=walk.add_track(Animation.TYPE_ROTATION_3D)
				walk.track_set_path(track,path)
			var axis: Vector3=skeleton.get_bone_global_rest(bone).basis.inverse()*Vector3.RIGHT
			axis=axis.normalized()
			for frame in range(13):
				var t: float=float(frame)/12.0
				var wave: float=sin(t*TAU+(0.0 if side=="L" else PI)+(0.75 if pair[0]=="LowerLeg" else 0.0))
				walk.track_insert_key(track,t*walk.length,q*Quaternion(axis,float(pair[1])*wave))
	# Trim source idle keys beyond the new cycle length (some rigs have long idles).
	for track in range(walk.get_track_count()):
		for index in range(walk.track_get_key_count(track)-1,-1,-1):
			if walk.track_get_key_time(track,index)>walk.length+0.0001: walk.track_remove_key(track,index)
	return walk

func set_animation_lod(rate: int) -> void:
	if controller==null or animation_lod==rate: return
	if animation_lod>0 and animation_debt>0.0: controller.advance(animation_debt)
	animation_debt=0.0
	animation_lod=rate
	controller.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if rate>0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

func locomote(speed: float,dt: float,reduced: bool=false) -> void:
	if animation_lod>0:
		animation_debt+=dt
		if animation_debt<1.0/float(animation_lod): return
		dt=animation_debt
		animation_debt=0.0
		controller.advance(dt)
	var t: float=1.0-exp(-maxf(dt,0.0)*10.0)
	last_motion_speed=lerpf(last_motion_speed,maxf(speed,0.0),t)
	var threshold: float=0.09 if active in ["walk","run"] else 0.15
	if last_motion_speed>threshold and clips.has("walk"):
		var role: String="run" if clips.has("run") and last_motion_speed>patrol_speed*1.95 else "walk"
		var clip: Animation=controller.get_animation(clips[role])
		var distance: float=stride*(1.55 if role=="run" else 1.0)
		pose(role,clampf(last_motion_speed*clip.length/maxf(distance,0.15),0.22,1.65))
	else: pose("idle",0.0 if reduced else 1.0)
	present_motion(dt,reduced)

func _setup_contacts() -> void:
	if hover_motion or not FOOT_BONES.has(identity): return
	contact_rig=_first(model,"Skeleton3D") as Skeleton3D
	if contact_rig==null: return
	for bone_name in FOOT_BONES[identity]:
		var index: int=contact_rig.find_bone(str(bone_name))
		if index>=0: contact_bones.append(index)
	if contact_bones.size()<2:
		contact_bones.clear()
		return
	contact_reference=_lowest_contact()

func _lowest_contact() -> float:
	if not is_instance_valid(contact_rig) or contact_bones.is_empty(): return 0.0
	var local: Transform3D=fit.global_transform.affine_inverse()*contact_rig.global_transform
	var y: float=INF
	for index in contact_bones:
		y=minf(y,(local*contact_rig.get_bone_global_pose(index).origin).y*model_factor)
	return y

# Recoil is a presentation layer on the fitted visual root, not world
# movement. It never interrupts the enemy's authoritative windup.
func react(heavy: bool,serial: int,attacker: Vector3=Vector3.INF) -> void:
	if serial==reaction_serial: return
	reaction_duration=0.24 if heavy else 0.17
	reaction_left=reaction_duration
	reaction_serial=serial
	reaction_strength=0.085 if heavy else 0.045
	reaction_sign=1.0 if serial%2==0 else -1.0
	var local: Vector3=to_local(attacker) if attacker.is_finite() else Vector3(reaction_sign,0,1)
	recoil_direction=Vector2(local.x,local.z).normalized()

func present_motion(dt: float,reduced: bool=false) -> void:
	if fit==null: return
	reaction_left=maxf(0.0,reaction_left-maxf(dt,0.0))
	var recoil: float=sin(PI*clampf(reaction_left/reaction_duration,0.0,1.0))*reaction_strength if not reduced else 0.0
	fit.rotation.z=recoil*recoil_direction.x
	fit.rotation.x=-recoil*recoil_direction.y
	fit.position.x=-recoil_direction.x*recoil*0.38
	fit.position.z=-recoil_direction.y*recoil*0.38
	if not reduced: motion_clock+=maxf(dt,0.0)
	var bob: float=sin(motion_clock*2.3)*0.035 if hover_motion and not reduced else 0.0
	contact_clock+=dt
	if not reduced and not contact_bones.is_empty() and active in ["walk","run"]:
		if contact_clock>=1.0/30.0:
			contact_clock=0.0
			contact_goal=clampf(contact_reference-_lowest_contact(),-0.045,0.065)
	else: contact_goal=0.0
	contact_offset=lerpf(contact_offset,contact_goal,1.0-exp(-maxf(dt,0.0)*12.0))
	fit.position.y=base_fit_y+bob+contact_offset

func overhead() -> float:
	return visual_height+hover_height+0.23

# Port prepareTitheMerchant from the original browser renderer. The source
# mesh contains only locomotion; gestures are composed from its walk pose.
func _merchant_gestures() -> void:
	var source_key: StringName=_find_role("walk")
	if source_key==&"": return
	var original: Animation=controller.get_animation(source_key)
	var lib:=AnimationLibrary.new()
	for role in ["idle","attack","hit"]:
		var times: Array=[0.0,0.8,1.6,2.4,3.2] if role=="idle" else [0.0,0.22,0.4,0.53,0.65,1.0] if role=="attack" else [0.0,0.12,0.21,0.34]
		var clip:=Animation.new()
		clip.length=times[-1]
		for track in range(original.get_track_count()):
			var type: int=original.track_get_type(track)
			if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]: continue
			var path: NodePath=original.track_get_path(track)
			var bone: String=str(path.get_concatenated_subnames()).to_lower()
			var idx: int=clip.add_track(type)
			clip.track_set_path(idx,path)
			for t in times:
				var at: float=original.length*0.12
				var value: Variant
				match type:
					Animation.TYPE_POSITION_3D: value=original.position_track_interpolate(track,at)
					Animation.TYPE_SCALE_3D: value=original.scale_track_interpolate(track,at)
					_:
						var base: Quaternion=original.rotation_track_interpolate(track,at)
						var delta:=Vector3.ZERO
						if role=="idle":
							var f: float=sin(t*PI/1.6)
							if bone=="spine": delta=Vector3(0.028*f,0,0)
							if bone=="head": delta=Vector3(0,0.04*f,0)
						elif role=="attack":
							var f: float=t/0.4 if t<0.4 else 1.0 if t<0.55 else maxf(0,(1-t)/0.45)
							if bone=="rightarm": delta=Vector3(0,0.58*f,-0.7*f)
							elif bone=="rightforearm": delta=Vector3(-0.46*f,0.24*f,0)
							elif bone=="spine": delta=Vector3(0.04*f,0.24*f,0)
						else:
							var f: float=sin(t*PI/0.34)
							if bone=="spine": delta=Vector3(-0.18*f,0.10*f,0)
							elif bone=="head": delta=Vector3(-0.08*f,0,0)
						value=base*Quaternion.from_euler(delta)
				clip.track_insert_key(idx,t,value)
		lib.add_animation(role,clip)
	controller.add_animation_library("merchant",lib)

func _slice_ranges(info: Dictionary) -> void:
	var original: Animation=controller.get_animation(controller.get_animation_list()[0])
	var lib:=AnimationLibrary.new()
	for row in info["ranges"]:
		var start: float=float(row["from"])/float(info.get("fps",24))
		var finish: float=minf(original.length,float(row["to"]+1)/float(info.get("fps",24)))
		if finish<=start: continue
		var anim:=Animation.new()
		anim.length=finish-start
		for i in range(original.get_track_count()):
			var type: int=original.track_get_type(i)
			if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]: continue
			var idx: int=anim.add_track(type)
			anim.track_set_path(idx,original.track_get_path(i))
			for frame in range(int(row["from"]),int(row["to"])+2):
				var t: float=minf(finish,float(frame)/float(info.get("fps",24)))
				var value: Variant
				match type:
					Animation.TYPE_POSITION_3D: value=original.position_track_interpolate(i,t)
					Animation.TYPE_ROTATION_3D: value=original.rotation_track_interpolate(i,t)
					_: value=original.scale_track_interpolate(i,t)
				anim.track_insert_key(idx,t-start,value)
				if t>=finish: break
		lib.add_animation(row["name"],anim)
	controller.add_animation_library("segments",lib)

# Complete the authored follow-through after contact. A moving or struck
# opponent may instead transition back to locomotion or its hit role.
func finish_attack(recovery: float) -> bool:
	if controller==null or active!="attack" or not clips.has("attack") or not controller.is_playing(): return false
	var remaining: float=controller.current_animation_length-controller.current_animation_position
	if remaining<=0.01 or recovery<=0.01: return false
	controller.speed_scale=clampf(remaining/recovery,0.15,4.0)
	return true

func attack_rate(wind: float) -> float:
	if controller==null or not clips.has("attack"): return 1.0
	return clampf(controller.get_animation(clips["attack"]).length*0.48/maxf(0.15,wind),0.4,2.4)

func pose(role: String,rate: float=1.0,serial: int=-1) -> void:
	if controller==null: return
	var key: StringName=clips.get(role,clips.get("idle",&""))
	if key==&"": return
	if active!=role or (role in ["attack","hit"] and serial>=0 and serial!=last_serial):
		var phase: float=0.0
		var transfer: bool=active in ["walk","run"] and role in ["walk","run"] and controller.current_animation_length>0.001
		if transfer: phase=controller.current_animation_position/controller.current_animation_length
		controller.play(key,0.18 if role in ["idle","walk","run"] else 0.09)
		if transfer: controller.seek(phase*controller.get_animation(key).length,false)
		active=role
		last_serial=serial
	controller.speed_scale=rate

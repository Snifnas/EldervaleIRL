extends Node3D
signal refresh_requested
signal live_session_refresh_requested
const LIVE=preload("res://realtime_world.gd")
const REMOTE_ACTORS=preload("res://remote_adventurers.gd")
var live_context: Callable
var live_world: Node
var live_actors: Node3D
var live_button: Button
var live_status: Label
var live_roster_button: Button
var live_auth_clock: float=0.0
var live_status_clock: float=1.0
const JOURNAL = preload("res://journal.gd")
const QUEST_RULES=preload("res://quest_rules.gd")
const PROGRESSION=preload("res://progress_commands.gd")
const LEVEL_UP=preload("res://level_up_director.gd")
var level_up_director=LEVEL_UP.new()
const LEVEL_UP_FX=preload("res://level_up_fireworks.gd")
var level_up_fx: Node3D
const LEVEL_UP_TOAST=preload("res://level_up_notification.gd")
const LEVEL_PRESENTATION=preload("res://level_up_presentation.gd")
var level_up_toast: Control
var sublime_toast: Control
const SUBLIME_CEREMONY=preload("res://sublime_ceremony.gd")
const ECONOMY=preload("res://economy_commands.gd")
const HOME=preload("res://home_rules.gd")
const LORE=preload("res://lore_rules.gd")
const BATTLE=preload("res://combat_session.gd")
const BATTLE_PANEL=preload("res://combat_panel.gd")
const CREATURE=preload("res://combat_creature.gd")
const PC9=preload("res://boss_choreography.gd")
const PC10=preload("res://pc_performance.gd")
const PC8=preload("res://creature_choreography.gd")
var actor_lod_clock: float=0.0
var lock_check_clock: float=0.0
var boss_interrupted_serial: int=-1
const BATTLE_FX=preload("res://combat_feedback.gd")
const HD9_TIMING=preload("res://combat_timing.gd")
var battle_fx: Node3D
const PATROL=preload("res://creature_patrol.gd")
var encounter_refresh: float=1.0
var encounter_focus:=Vector2(INF,INF)
var encounter_candidates: Array=[]
var battle_visual_ready: bool=false
const COMBAT_RULES=preload("res://combat_rules.gd")
const COMBAT_LEDGER=preload("res://combat_progress.gd")
const SAVE_CONTRACT=preload("res://save_contract.gd")
var battle: RefCounted
var combat_hint: Label
var encounter_markers: Array=[]
var battle_live: bool=false
var battle_actor: Node3D
var battle_ring: MeshInstance3D
var battle_accumulator: float=0
var battle_commit_clock: float=0
var battle_hud: Control
var fight_button: Button
var vitality_bar: ProgressBar
var vitality_text: Label
var skill_hud: PanelContainer
var skill_buttons: Dictionary={}
var battle_rehearsal: bool=false
var direct_battle: bool=false
var voluntary_safe_battle: bool=false
var action_dock: PanelContainer
var health_dock: PanelContainer
var target_dock: PanelContainer
var click_origin:=Vector2.ZERO
var click_dragged: bool=false
var dodge_remaining: float=0.0
var dodge_direction:=Vector2.ZERO
var activity_log: RichTextLabel
var activity_events: Array[String]=[]
var battle_event_seen: int=-1
var practice_mode: bool=false
# AE4 survey traversal is opt-in and isolated from authenticated play.
var ae4_armed: bool=false
var ae4_layer: String="legacy"
var cloud_commit: Callable
var cloud_busy: bool=false
var cloud_blocked: bool=false
var practice_serial: int=0
var practice_rng:=RandomNumberGenerator.new()
const MAP = preload("res://map_view.gd")
const SOUND = preload("res://world_audio.gd")
const GAIT = preload("res://foot_contacts.gd")
const INTERIOR = preload("res://interior.gd")
const SOURCE_WORLD=preload("res://source_world.gd")
var source_map: Node3D
var curiosities: Array=[]
const EXPLORATION=preload("res://exploration_rules.gd")
const RARE_FRONTIER=preload("res://rare_frontier.gd")
var rare_points: Dictionary={}
var rare_nodes: Dictionary={}
var rare_failed: Dictionary={}
var exploration_pending: bool=false
const HIDDEN=preload("res://hidden_interiors.gd")
const PUZZLES=preload("res://frontier_puzzles.gd")
var exploration_nodes: Dictionary={}
var exploration_failed: Dictionary={}
var inspected: Dictionary={}
var curiosity_hint: Label
var last_npc_cell:=Vector2i(999,999)
var source_lights: Array[OmniLight3D]=[]
var gait: Node
var room: Node3D
var entrances: Array[Dictionary] = []
var return_position: Vector3
var return_yaw: float
var return_zoom: float
var return_pitch: float
var door_hint: Label
var soundscape: Node
var audio_listener: AudioListener3D
var audio_button: Button
var audio_environment_clock: float=1.0
var overlay: CanvasLayer
var modal: Control
var cloud_status: Label
var proximity_label: Label
var waypoint_label: Label
var tracker: PanelContainer
var tracked_objective: Label
var tracked_label: Label
var waypoint: Variant = null
var marker: Label3D
var route_marker: Label3D
var waypoint_route:=PackedVector2Array()
var route_index: int=1
var ae15_route_suffix:=PackedFloat32Array()
var ae15_route_ms: float=0.0
var ae15_hint_clock: float=1.0
var ae15_hint_layer: String=""
var route_clock: float=0
var route_origin:=Vector2(INF,INF)
var route_checked_from:=Vector2.INF
var route_checked_index: int=-1
var route_segment_clear: bool=false
var route_checks: int=0
var route_gate_key: String=""
const POSITION=preload("res://local_position.gd")
const NAV=preload("res://navigation_preferences.gd")
const MINI=preload("res://minimap.gd")
const UI_STYLE=preload("res://interface_style.gd")
var key_bindings: Dictionary=NAV.DEFAULTS.duplicate()
var minimap: Control
var minimap_enabled: bool=true
var minimap_radius: int=24
var minimap_clock: float=1.0
var bookmarks: Array=[]
var guidance: Button
var shortcut_buttons: Dictionary={}
var notice_label: Label
var notice_clock: float=0.0
var waypoint_title: String=""
var last_tracked: String=""
var tracked_point: Variant=null
var tracking_dirty: bool=true
var last_notice_region: String=""
var position_owner: String=""
const FIELD_ARCHIVE=preload("res://ae14_field_archive.gd")
var field_archive=FIELD_ARCHIVE.new()
var field_owner_name: String=""
var field_archive_configured: bool=false
var position_clock: float=0
var last_position_record: Dictionary={}
var last_safe_position: Vector2=Vector2.ZERO
var npc_entries: Array[Dictionary] = []
const AE9_POPULATION=preload("res://ae9_population.gd")
const AE11=preload("res://ae11_atlas.gd")
var ae11_goal_layer: String=""
var ae9_population: Node3D
var ae9_attempted: bool=false
const ROADWARD=preload("res://roadward_merchant.gd")
const INCIDENTS=preload("res://regional_incidents.gd")
const FESTIVAL=preload("res://lantern_festival.gd")
const PHENOMENON=preload("res://distant_lights.gd")
const LIGHT_MOTES=preload("res://distant_lights_art.gd")
var phenomenon_live: bool=false
var phenomenon_root: Node3D
var phenomenon_site: Vector2=Vector2.INF
var festival_live: bool=false
var festival_root: Node3D
var festival_sites: Array=[]
var festival_anchor_attempted: bool=false
var roadward_occurrence: String=""
var roadward_failed_occurrence: String=""
var roadward_cached_site: Dictionary={}
var roadward_cached_world: int=0
var roadward_timer: Timer
const ROUTINE=preload("res://npc_routine.gd")
const LIFE=preload("res://life_chronicle.gd")
var life_archive: Array=[]
var life_archive_owner: String=""
var world_event_book
const EVENT_BOOK=preload("res://world_event_book.gd")
var life_archive_revision: String=""
var life_archive_status: String=""
var routine_clock: float=1.0
var routine_hour: float=12.0
var catalog: Dictionary = {}
# First walkable native district. No network or reward operations.
const MODEL = preload("res://assets/adventurer.glb")
const MODULAR = preload("res://modular_avatar.gd")
const ART = preload("res://world_art.gd")
var modular: Node3D
const WATER = preload("res://water.gdshader")
const GRASS = preload("res://grass.gdshader")
var rng := RandomNumberGenerator.new()
var player: Node3D
var avatar: Node3D
var camera: Camera3D
var animation: AnimationPlayer
var yaw := 0.0
var zoom := 10.0
var obstacles: Array[Rect2] = []
var location: Label
var heading := 0.0
var character_snapshot: Dictionary = {}
var velocity_flat := Vector2.ZERO
var visual_gait: String="idle"
const AAA11=preload("res://aaa11_motion.gd")
const AAA12=preload("res://aaa12_camera.gd")
var camera_focus:=Vector3.INF
const PERSPECTIVE=preload("res://perspective.gd")
var perspective: Dictionary=PERSPECTIVE.DEFAULTS.duplicate()
var first_pitch: float=0.0
var first_bob_phase: float=0.0
var first_bob: float=0.0
var first_mouse_free: bool=false
var action_lock: String=""
var first_crosshair: Label
var first_masked: Dictionary={}
var first_mask_active: bool=false
var third_near: float=0.05
var photo_pan:=Vector2.ZERO
var photo_height: float=0.90
var photo_guides: Control
var zoom_target := 10.0
var pitch := 0.63
var orbit_drag := false
var orbit_button: int=0
var animation_clips: Dictionary = {}
var motion_label: Label
var equipment_label: Label
const PALETTE = preload("res://equipment_palette.gd")
var ground_mat: StandardMaterial3D
var wood: StandardMaterial3D
var stone: StandardMaterial3D
var slate: StandardMaterial3D
var plaster: StandardMaterial3D
var glass: StandardMaterial3D
var paths: Array[Vector2] = [Vector2(0, -19), Vector2(0, 0), Vector2(0, 17), Vector2(15, -1.5)]
var spots := {"Alderwick square": Vector2.ZERO, "Copperleaf Market": Vector2(0,-13), "Barleyfield": Vector2(7,8), "Silverbrook Crossing": Vector2(15,-1.5), "Brickwright Workshop": Vector2(-11.5,10.5)}
var defer_initial_music: bool=false

func start_initial_music() -> void:
	if is_instance_valid(soundscape): soundscape.call("start_music")
	call_deferred("_show_scholar_reward")

var scholar_reward_shown: bool=false

# Explicit external grant receipt, not a generic login/refresh level comparison.
# Once per receipt on this installation, no account mutation and no extra XP.
func _show_scholar_reward() -> void:
	if scholar_reward_shown or practice_mode or not character_snapshot.get("cloud_play",false): return
	var state: Dictionary=character_snapshot.get("state",{})
	if not preload("res://scholar_catalog.gd").earned(state): return
	var grant: Dictionary=state.get("scholarlyV1",{})
	var stamp: String=str(grant.get("sheaGrantedAt",""))
	var receipt: Variant=grant.get("sheaCelebration")
	if stamp.is_empty() or not receipt is Dictionary: return
	var key: String=(str(character_snapshot.get("username",""))+":"+stamp).sha256_text()
	var seen:=ConfigFile.new()
	seen.load("user://scholar_reward_seen.cfg")
	if seen.get_value("receipts",key,false): return
	var old: Dictionary=receipt.get("before",{})
	var current: Dictionary=receipt.get("after",{})
	var events: Array[Dictionary]=LEVEL_UP.transitions({"xp":old},{"xp":current},["Magic","Runecraft","Thieving","Defence"])
	if events.is_empty(): return
	for event in events:
		event["event_id"]=(key+":"+str(event["skill"])).sha256_text()
		event["revision"]=stamp
		event["source"]="scholarly_completion"
		event["practice"]=false
		event["unlocked_regions"]=[]
	scholar_reward_shown=true
	_notice("QUEST COMPLETE: The Art of Understanding · +3,860 XP · +1,980 GP · +3 QP")
	_on_level_up_notification(events)
	if is_instance_valid(soundscape): soundscape.call("play_reward","major")
	seen.set_value("receipts",key,true)
	seen.save("user://scholar_reward_seen.cfg")

func _ready() -> void:
	rng.seed = 51239
	practice_rng.randomize()
	_setup_environment()
	wood = _material("#59402b")
	stone = _material("#858578")
	slate = _material("#43565b")
	plaster = _material("#d7c3a0")
	glass = _material("#d2a35a")
	source_map=SOURCE_WORLD.new()
	add_child(source_map)
	if source_map.call("open",character_snapshot):
		_setup_source_map()
		if not practice_mode and source_map.call("ae4_live_available"): ae4_armed=true
		_configure_field_archive()
	else:
		source_map.queue_free()
		source_map=null
		push_warning("Full map assets are missing. Pull the validated generated world commit; loading old prototype.")
		_terrain()
		_river()
		_buildings()
		_village_detail()
		_vegetation()
	_create_player()
	_restore_position()
	_spawn_npcs()
	roadward_timer=Timer.new()
	roadward_timer.wait_time=30.0
	add_child(roadward_timer)
	roadward_timer.timeout.connect(_refresh_roadward)
	roadward_timer.timeout.connect(_refresh_festival)
	roadward_timer.timeout.connect(_refresh_phenomenon)
	roadward_timer.start()
	_refresh_roadward()
	_refresh_festival()
	_refresh_phenomenon()
	call_deferred("_capture_life_archive")
	var prefs: Dictionary=NAV.load_ui()
	key_bindings=prefs["keys"]
	minimap_enabled=prefs["minimap"]
	minimap_radius=prefs["range"]
	bookmarks=NAV.load_bookmarks(position_owner,practice_mode,_navigation_edge())
	if AE11.available(source_map): bookmarks.append_array(NAV.load_annex_bookmarks(position_owner,practice_mode,source_map))
	_hud()
	perspective=PERSPECTIVE.load_settings()
	_apply_perspective()
	_build_encounter_markers()
	battle_fx=BATTLE_FX.new()
	add_child(battle_fx)
	level_up_fx=LEVEL_UP_FX.new()
	add_child(level_up_fx)
	var celebration_layer:=CanvasLayer.new()
	celebration_layer.layer=8
	add_child(celebration_layer)
	level_up_toast=LEVEL_UP_TOAST.new()
	celebration_layer.add_child(level_up_toast)
	sublime_toast=SUBLIME_CEREMONY.new()
	celebration_layer.add_child(sublime_toast)
	level_up_director.levels_earned.connect(_on_level_up_notification)
	level_up_toast.connect("batch_started",_on_level_up_fireworks)
	audio_listener=AudioListener3D.new()
	add_child(audio_listener)
	audio_listener.global_position=player.global_position+Vector3.UP*1.55
	audio_listener.global_rotation=Vector3(0,yaw,0)
	audio_listener.make_current()
	soundscape=SOUND.new()
	soundscape.set("initial_music_held",defer_initial_music)
	add_child(soundscape)
	level_up_fx.connect("spatial_cue",Callable(soundscape,"play_level_spatial"))
	level_up_fx.connect("sequence_cancelled",Callable(soundscape,"stop_level_spatial"))
	soundscape.connect("track_changed",_audio_caption)
	soundscape.call("configure_score",str(character_snapshot.get("username","")),practice_mode)
	if not defer_initial_music: start_initial_music()
	gait=GAIT.new()
	add_child(gait)
	gait.connect("contact",_foot_contact)
	_bind_gait()
	_setup_live_world()

func _on_level_up_notification(events: Array[Dictionary]) -> void:
	if not is_instance_valid(level_up_toast): return
	var reduced: bool=bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false
	level_up_toast.call("enqueue",events,reduced)

func _on_level_up_fireworks(events: Array[Dictionary]) -> void:
	if not is_instance_valid(level_up_fx) or not is_instance_valid(player): return
	if is_instance_valid(soundscape): soundscape.call("play_level_up",events)
	var quality: String="balanced"
	var daylight: float=1.0
	var visual: String="full"
	if is_instance_valid(atmosphere):
		quality=LEVEL_PRESENTATION.quality(str(atmosphere.get("profile")),float(atmosphere.get("render_scale")),int(atmosphere.get("slow_windows")))
		visual=LEVEL_PRESENTATION.visual(str(atmosphere.get("level_up_effects")),bool(atmosphere.get("reduced_motion")))
		daylight=float(atmosphere.get("daylight"))
	level_up_fx.call("cancel")
	if visual=="off" or photo_active: return
	level_up_fx.call("celebrate",events,player,quality,room.get_instance_id() if is_instance_valid(room) else 0,visual=="subtle",daylight)

func _bind_gait() -> void:
	if not is_instance_valid(gait): return
	if is_instance_valid(modular):
		gait.call("bind_rig",modular.get("target"),modular.get("controller"),modular.get("clips"))
		modular.call("enable_motion_graph")
		gait.set("motion_source",modular)
	elif is_instance_valid(avatar):
		var rigs: Array[Node]=avatar.find_children("*","Skeleton3D",true,false)
		if not rigs.is_empty():
			gait.call("bind_rig",rigs[0],animation,animation_clips)

func _foot_contact(position: Vector3,speed: float,_foot: String) -> void:
	if is_instance_valid(modal) or not is_instance_valid(soundscape): return
	var point:=Vector2(position.x,position.z)
	var inside: String=str(room.get("room_source").get("type","room")) if is_instance_valid(room) else ""
	var gate: String=str(source_map.call("gate",point)) if is_instance_valid(source_map) and inside.is_empty() else "alderwick"
	var wetness: float=float(atmosphere.get("wetness")) if is_instance_valid(atmosphere) else 0.0
	var surface: String=preload("res://audio_policy.gd").surface(inside,_on_bridge(point) or ae4_layer in ["rookgate_walk","creek_walk"],_path_distance(point.x,point.y),gate,wetness)
	if inside.is_empty() and ae4_layer=="annex" and is_instance_valid(source_map):
		var environment: RefCounted=source_map.get("annex_environment")
		if environment.get("ready"):
			var snow: float=float(atmosphere.get("snow_cover")) if is_instance_valid(atmosphere) else 0.0
			surface=environment.call("surface",point,wetness,snow)
	var gear: Dictionary=character_snapshot.get("equipment",{})
	var weight: float=0.0
	for slot in ["body","legs","shield"]:
		if str(gear.get(slot,"")).to_lower().contains("plate") or str(gear.get(slot,"")).to_lower().contains("metal"): weight+=0.33
	if inside.is_empty() and ae4_layer=="legacy" and not _on_bridge(point) and absf(point.x-_river_x(point.y))<1.7 and _walk_height(point)<-0.1: surface="water"
	soundscape.call("play_contact",surface,speed,wetness,weight)

func _audio_caption(title: String) -> void:
	if is_instance_valid(audio_button):
		audio_button.tooltip_text="Audio mixer · "+title

func _material(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.86
	return m

var atmosphere: Node3D
var graphics_label: Label
var precipitation: Control
var photo_active: bool=false
var photo_panel: Control
var hud_root: Control
var diagnostic_label: Label
const PERFORMANCE_PROBE=preload("res://performance_probe.gd")
var perf_probe=PERFORMANCE_PROBE.new()
var diagnostic_clock: float=1.0
var graphics_clock: float=1.0
var npc_pending: bool=false
var last_actor_profile: String=""
var last_actor_reduce: bool=false
var npc_spawned_frame: int=-1
var avatar_refresh_pending: bool=false
var photo_previous: Dictionary={}
var photo_capturing: bool=false

func _setup_environment() -> void:
	atmosphere=preload("res://atmosphere.gd").new()
	add_child(atmosphere)

func _river_x(z: float) -> float:
	if is_instance_valid(source_map): return float(source_map.call("river_x",z))
	return 15.0 + 1.25 * sin(z * 0.105)

func _path_distance(x: float,z: float) -> float:
	if is_instance_valid(source_map): return float(source_map.call("road_distance",x,z))
	var p := Vector2(x,z)
	var d := absf(x) if z > -20.0 and z < 19.0 else 20.0
	d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(15,-1.5))))
	d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(-12,10.5))))
	return d

func _height(x: float,z: float) -> float:
	if is_instance_valid(source_map): return float(source_map.call("height",x,z))
	var h := 0.14 * sin(x*0.36)*cos(z*0.31) + 0.08*sin(x*0.74+z*0.6)
	var rim := smoothstep(13.0,35.0,Vector2(x,z).length())
	h += rim * (1.3+0.9*sin(x*0.16)*cos(z*0.13))
	var bank := smoothstep(1.7,3.8,absf(x-_river_x(z)))
	return lerpf(-0.9,h,bank)

func _terrain() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-40,40):
		for x in range(-40,40):
			var a := Vector2(x,z)
			var b := a+Vector2(1,0)
			var c := a+Vector2(0,1)
			var d := a+Vector2.ONE
			for p in [a,c,b,b,c,d]:
				var h := _height(p.x,p.y)
				var variation: float = 0.5+0.5*sin(p.x*0.91)*cos(p.y*0.67)
				var col := Color("#344c28").lerp(Color("#657a39"),variation)
				col = Color("#8d7e5e").lerp(col,smoothstep(0.9,1.8,_path_distance(p.x,p.y)))
				if absf(p.x-_river_x(p.y)) < 3.2:
					col = Color("#8d8265").lerp(col,smoothstep(1.8,3.2,absf(p.x-_river_x(p.y))))
				s.set_color(col)
				s.set_uv(p*0.12)
				s.add_vertex(Vector3(p.x,h,p.y))
	s.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = s.commit()
	var detail := ShaderMaterial.new()
	detail.shader = preload("res://ground.gdshader")
	terrain.material_override = detail
	add_child(terrain)

func _mesh(parent: Node3D, shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = mat
	parent.add_child(n)
	n.position = pos
	return n

func _box(parent: Node3D,pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(parent,m,pos,mat)

func _beam(parent: Node3D,a: Vector3,b: Vector3,width: float,mat: Material) -> void:
	var n := _box(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),mat)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _river() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-40,40):
		for p in [Vector2(-1.85,z),Vector2(-1.85,z+1),Vector2(1.85,z),Vector2(1.85,z),Vector2(-1.85,z+1),Vector2(1.85,z+1)]:
			s.set_uv(Vector2(p.x,p.y)*0.35)
			s.add_vertex(Vector3(_river_x(p.y)+p.x,-0.36,p.y))
	s.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = WATER
	_mesh(self,s.commit(),Vector3.ZERO,m)
	var center := _river_x(-1.5)
	for i in range(23):
		_box(self,Vector3(center-3.1+i*0.28,0.27,-1.5),Vector3(0.27,0.14,2.4),wood)
	for z in [-2.7,-0.3]:
		_beam(self,Vector3(center-3.3,1.0,z),Vector3(center+3.3,1.0,z),0.11,wood)
		for x in [-3.1,-1.5,0.0,1.5,3.1]:
			_beam(self,Vector3(center+x,0.2,z),Vector3(center+x,1.1,z),0.14,wood)

func _house(x: float,z: float,w: float,d: float,h: float,roof_color: String,wall_color: String,caption: String) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(x,_height(x,z),z)
	var wall := _material(wall_color)
	var roof := _material(roof_color)
	_box(root,Vector3(0,0.25,0),Vector3(w+0.25,0.5,d+0.25),stone)
	_box(root,Vector3(0,h*0.5+0.35,0),Vector3(w,h,d),wall)
	var pitch := 1.4
	var slope := sqrt(pow(w*0.5+0.35,2)+pitch*pitch)
	for side in [-1,1]:
		var panel := _box(root,Vector3(side*(w*0.25+0.17),h+0.35+pitch*0.5,0),Vector3(slope,0.18,d+0.65),roof)
		panel.rotation.z = -side*atan2(pitch,w*0.5+0.35)
		for k in range(1,6):
			var t := float(k)/6.0
			var px: float = float(side)*t*(w*0.5+0.35)
			_box(root,Vector3(px,h+0.35+pitch*(1.0-t)+0.13,0),Vector3(0.055,0.08,d+0.7),roof)
	_box(root,Vector3(0,h+0.35+pitch,0),Vector3(0.18,0.17,d+0.75),wood)
	for side in [-1,1]:
		var zz: float = float(side)*(d*0.5+0.035)
		var gable := SurfaceTool.new()
		gable.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector3(-w*0.5,h+0.35,zz),Vector3(w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz)]:
			gable.add_vertex(p)
		gable.generate_normals()
		var gm := _material(wall_color)
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh(root,gable.commit(),Vector3.ZERO,gm)
		_beam(root,Vector3(-w*0.5,0.4,zz),Vector3(-w*0.5,h+0.35,zz),0.13,wood)
		_beam(root,Vector3(w*0.5,0.4,zz),Vector3(w*0.5,h+0.35,zz),0.13,wood)
		_beam(root,Vector3(-w*0.5,h+0.35,zz),Vector3(w*0.5,h+0.35,zz),0.15,wood)
		_beam(root,Vector3(0,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.12,wood)
		_beam(root,Vector3(-w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.13,wood)
		_beam(root,Vector3(w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.13,wood)
		for u in [-0.32,0.32]:
			var wx: float = w*float(u)
			_box(root,Vector3(wx,1.65,zz),Vector3(0.74,0.85,0.13),wood)
			_box(root,Vector3(wx,1.65,zz+side*0.08),Vector3(0.57,0.66,0.07),glass)
			_box(root,Vector3(wx,1.65,zz+side*0.13),Vector3(0.07,0.71,0.05),wood)
			_box(root,Vector3(wx,1.65,zz+side*0.13),Vector3(0.62,0.07,0.05),wood)
	_box(root,Vector3(0,0.96,d*0.5+0.08),Vector3(0.86,1.65,0.18),wood)
	_box(root,Vector3(w*0.26,h+1.02,-d*0.24),Vector3(0.56,2.0,0.57),stone)
	var tag := Label3D.new()
	tag.text = caption
	tag.font_size = 30
	tag.pixel_size = 0.008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(tag)
	tag.position = Vector3(0,2.7,d*0.5+0.25)
	obstacles.append(Rect2(Vector2(x-w*0.5-0.45,z-d*0.5-0.45),Vector2(w+0.9,d+0.9)))

func _buildings() -> void:
	_place_building("Inn",-5,-4,5.6,4.7,"The Fox & Fig")
	_place_building("House_3",5,-5,4.5,4.2,"Alderwick provisioner")
	_place_building("House_4",-6,4,4.6,4.2,"The cottage")
	_place_building("Blacksmith",-11.5,10.5,6.2,5.0,"Brickwright Workshop")
	_place_building("House_3",6,-15,5.0,4.4,"Copperleaf Market")
	for i in range(4):
		var x: float = -5.0+i*2.7
		var z: float = -12.0
		ART.place(self,"MarketStand_1" if i%2==0 else "MarketStand_2",Vector3(x,_height(x,z),z),2.2,0.0,Color.WHITE)
		obstacles.append(Rect2(Vector2(x-1.1,z-0.8),Vector2(2.2,1.6)))
	ART.place(self,"Well",Vector3(2.7,_height(2.7,2.4),2.4),1.9,0.3,Color.WHITE)
	obstacles.append(Rect2(Vector2(1.7,1.4),Vector2(2.0,2.0)))
	for p in [Vector2(-2.6,3.8),Vector2(3.0,4.1),Vector2(-3.2,-8.2)]:
		ART.place(self,"Bench_1",Vector3(p.x,_height(p.x,p.y),p.y),1.55,0.0,Color.WHITE)

func _village_detail() -> void:
	for p in [Vector2(-3.2,-1.7),Vector2(-7.3,-4.5),Vector2(3.2,-13.1),Vector2(7.7,-13.8),Vector2(-9.1,8.4)]:
		ART.place(self,"Barrel",Vector3(p.x,_height(p.x,p.y),p.y),0.64,0.5,Color.WHITE)
	for p in [Vector2(-4.5,-11),Vector2(4.5,-12.5),Vector2(-10.2,7.8)]:
		ART.place(self,"Crate",Vector3(p.x,_height(p.x,p.y),p.y),0.74,0.2,Color.WHITE)
	ART.place(self,"Cart",Vector3(3.7,_height(3.7,-10.0),-10.0),1.75,0.5,Color.WHITE)
	# Plant a real crop field near Barleyfield, keeping the road and entrance clear.
	for row in range(7):
		for col in range(10):
			var x: float = 6.3+col*0.52
			var z: float = 6.1+row*0.72
			ART.place(self,"Wheat" if row%3!=0 else "Corn_1",Vector3(x,_height(x,z),z),0.25,randf_range(-0.15,0.15),Color.WHITE)
	for i in range(5):
		var x: float = 6.3+i*1.1
		ART.place(self,"Fence",Vector3(x,_height(x,5.6),5.6),1.14,0.0,Color.WHITE)
	ART.place(self,"Bell_Tower",Vector3(-11.0,_height(-11.0,-16.0),-16.0),3.7,0.15,Color.WHITE)
	obstacles.append(Rect2(Vector2(-12.9,-17.9),Vector2(3.8,3.8)))

func _place_building(asset: String,x: float,z: float,w: float,d: float,caption: String) -> void:
	var root: Node3D = ART.place(self,asset,Vector3(x,_height(x,z),z),w,0.0,Color.WHITE)
	var tag := Label3D.new()
	tag.text=caption
	tag.font_size=28
	tag.pixel_size=0.007
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(tag)
	tag.position=Vector3(0,2.8,d*0.5+0.3)
	obstacles.append(Rect2(Vector2(x-w*0.5-0.2,z-d*0.5-0.2),Vector2(w+0.4,d+0.4)))
	entrances.append({"name":caption,"point":Vector2(x,z+d*0.5+0.9)})

func _vegetation() -> void:
	var trees: Array[String] = ["CommonTree_1","BirchTree_2","Willow_3"]
	for i in range(145):
		var x := rng.randf_range(-37,37)
		var z := rng.randf_range(-37,37)
		if Vector2(x,z).length()<8 or _path_distance(x,z)<2.5 or absf(x-_river_x(z))<3.6 or _blocked(Vector2(x,z)):
			continue
		var type: String = trees[i%trees.size()]
		ART.place(self,type,Vector3(x,_height(x,z),z),rng.randf_range(3.0,5.8),rng.randf_range(0,TAU),Color.WHITE)
		obstacles.append(Rect2(Vector2(x-0.36,z-0.36),Vector2(0.72,0.72)))
	var small: Array[String] = ["Flowers","BushBerries_1","Rock_Moss_4"]
	for i in range(165):
		var x := rng.randf_range(-32,32)
		var z := rng.randf_range(-32,32)
		if _path_distance(x,z)<1.9 or absf(x-_river_x(z))<2.6 or _blocked(Vector2(x,z)):
			continue
		ART.place(self,small[i%3],Vector3(x,_height(x,z),z),rng.randf_range(0.18,0.58),rng.randf_range(0,TAU),Color.WHITE)
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-0.045,0,0),Vector3(0.045,0,0),Vector3(0.025,0.16,0.025),Vector3(-0.055,0,0),Vector3(0.025,0.16,0.025),Vector3(-0.025,0.16,0.025),Vector3(-0.025,0.16,0.025),Vector3(0.025,0.16,0.025),Vector3(0.01,0.32,0.065)]:
		blade.add_vertex(p)
	blade.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade.commit()
	mm.instance_count = 26000
	var count := 0
	for i in range(65000):
		if count >= mm.instance_count:
			break
		var x := rng.randf_range(-36,36)
		var z := rng.randf_range(-36,36)
		if _path_distance(x,z)<1.9 or absf(x-_river_x(z))<2.8 or _blocked(Vector2(x,z)):
			continue
		var sz := rng.randf_range(0.42,1.0)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sz)
		mm.set_instance_transform(count,Transform3D(basis,Vector3(x,_height(x,z),z)))
		count += 1
	mm.visible_instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = GRASS
	node.material_override = mat
	add_child(node)

func _blocked(p: Vector2) -> bool:
	if is_instance_valid(source_map): return bool(source_map.call("blocked",p))
	for rect in obstacles:
		if rect.has_point(p):
			return true
	return false

func _create_player() -> void:
	player = Node3D.new()
	add_child(player)
	player.position = Vector3(0,_height(0,0),0)
	modular = MODULAR.new()
	modular.set("prefer_tripo_player",true)
	player.add_child(modular)
	var ready: bool = modular.call("build",character_snapshot.get("equipment",{}))
	if ready:
		avatar=modular
	else:
		modular.queue_free()
		modular=null
		avatar = MODEL.instantiate()
		player.add_child(avatar)
		var bounds := AABB()
		var found := false
		for node in avatar.find_children("*","MeshInstance3D",true,false):
			var mesh_node := node as MeshInstance3D
			var box: AABB = (avatar.global_transform.affine_inverse() * mesh_node.global_transform) * mesh_node.get_aabb()
			bounds = bounds.merge(box) if found else box
			found = true
		if found and bounds.size.y > 0.01:
			var factor := 1.72/bounds.size.y
			avatar.scale = Vector3.ONE*factor
			avatar.position = Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-bounds.get_center().z*factor)
		for node in avatar.find_children("*","AnimationPlayer",true,false):
			animation = node as AnimationPlayer
			break
		_configure_animation()
		_apply_equipment_tints()
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 52.0
	third_near=camera.near
	_update_camera(1.0)

func _setup_source_map() -> void:
	var data: Dictionary=source_map.get("data")
	spots.clear()
	for item in data["landmarks"]:
		spots[str(item[0])]=Vector2(float(item[1]),float(item[2]))
	for item in data["districts"]+data["publicGreens"]:
		spots[str(item["name"])]=Vector2(float(item["x"]),float(item["z"]))
	for item in data["rooms"]:
		if item.get("native_archive",false): spots[str(item["name"])]=Vector2(float(item["x"]),float(item["z"]))
		var p:=Vector2(float(item["x"]),float(item["z"])+float(item["door"])*(float(item["d"])*0.5+0.6))
		entrances.append({"name":str(item["name"]),"point":p,"room":item})
	for item in data["curiosities"]:
		if item.get("placed",false): curiosities.append(item)
	source_map.call("install_exploration_sites",EXPLORATION.layout(source_map))
	_resolve_rare_points()
	source_map.call("stream_at",Vector2.ZERO,true)

const SILAS=preload("res://wayfarer_chronicler.gd")
var silas_met: bool=false

func _silas_site_clear(p: Vector2) -> bool:
	if not _walkable(p): return false
	if is_instance_valid(source_map) and source_map.call("gate",p)!="alderwick": return false
	for i in range(8):
		var angle: float=TAU*float(i)/8.0
		if not _walkable(p+Vector2(cos(angle),sin(angle))*0.6): return false
	for entry in npc_entries:
		if p.distance_to(entry["point"])<2.8: return false
	for door in entrances:
		if p.distance_to(door["point"])<2.5: return false
	return true

func _spawn_npcs() -> void:
	var parsed: Variant=preload("res://scholar_catalog.gd").load_catalog()
	if parsed is Dictionary: catalog=parsed
	var raw: Array=[]
	if is_instance_valid(source_map):
		var data: Dictionary=source_map.get("data")
		raw=data["people"].duplicate()
	else:
		raw=catalog.get("npcs",[])
		var chosen: Array[String]=["Mara","Elin","Oswin","Ilyra","Doric","Nessa","Rowan","Harlan"]
		raw=raw.filter(func(entry: Dictionary):return chosen.has(str(entry.get("name",""))))
	# The source extension registers Elias only after the site passes validation.
	for entry in raw:
		if not entry is Dictionary: continue
		var point:=Vector2(float(entry.get("x",0)),float(entry.get("z",0)))
		npc_entries.append({"data":entry,"point":point,"authored_point":point,"node":null,"label":null,"rig":null,"failed":false})
	var silas_point: Variant=null
	if not is_instance_valid(source_map) or not source_map.get("wayfarer_installed"): silas_point=SILAS.site(_silas_site_clear)
	if silas_point is Vector2:
		var person: Dictionary=SILAS.person(silas_point)
		npc_entries.append({"data":person,"point":silas_point,"authored_point":silas_point,"node":null,"label":null,"rig":null,"failed":false})
	# VA1: choose a walkable temporary outpost without changing the exported map.
	var veiled=preload("res://veiled_archive_catalog.gd")
	for point in veiled.candidate_points():
		if not _silas_site_clear(point): continue
		var person: Dictionary=veiled.person(point)
		var art=preload("res://veiled_archive_art.gd")
		# The outpost is a safe entry marker, not a new unvalidated world collider.
		entrances.append({"name":art.TITLE,"point":point,"room":art.room_record(point)})
		var sign:=Label3D.new()
		sign.text="THE VEILED ARCHIVE"
		sign.font_size=29
		sign.pixel_size=0.005
		sign.modulate=Color("#e4c891")
		sign.outline_size=5
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		add_child(sign)
		sign.position=Vector3(point.x,_walk_height(point)+2.7,point.y)
		spots[art.TITLE]=point
		npc_entries.append({"data":person,"point":point,"authored_point":point,"node":null,"label":null,"rig":null,"failed":false})
		for site in catalog.get("questSites",[]):
			if site.get("hub")!=veiled.ID: continue
			site["x"]=point.x
			site["z"]=point.y
		break
	_update_people(Vector2(player.position.x,player.position.z),true)

# A single seasonal visitor joins the existing distance-streamed NPC pool.
# Never spawn a second actor system or move the stall with a resident routine.
func _refresh_roadward() -> void:
	_refresh_roadward_at(int(Time.get_unix_time_from_system()))

func _refresh_roadward_at(now: int) -> void:
	if not is_instance_valid(player) or is_instance_valid(room) or not is_instance_valid(source_map): return
	var occurrence: Dictionary=ROADWARD.active(now)
	var key: String=str(occurrence.get("key",""))
	if key==roadward_occurrence or (not key.is_empty() and key==roadward_failed_occurrence): return
	roadward_failed_occurrence=""
	for i in range(npc_entries.size()-1,-1,-1):
		var old: Dictionary=npc_entries[i]
		if not old["data"].has("roadward"): continue
		if is_instance_valid(old["node"]):
			old["node"].hide()
			old["node"].queue_free()
		npc_entries.remove_at(i)
	roadward_occurrence=""
	if not occurrence.is_empty():
		var site: Dictionary=_roadward_site()
		if not site.is_empty():
			var point: Vector2=site["point"]
			var data: Dictionary=ROADWARD.person(occurrence)
			npc_entries.append({"data":data,"point":point,"authored_point":point,"cart_point":site["cart"],"node":null,"label":null,"rig":null,"failed":false})
			roadward_occurrence=key
		else: roadward_failed_occurrence=key
	npc_pending=true

# Outdoor-only checks, independent of interior movement coordinates.
func _roadward_clear(point: Vector2,door_margin: float) -> bool:
	if not source_map.call("walkable",point) or source_map.call("gate",point)!="alderwick": return false
	for door in entrances:
		if point.distance_squared_to(door["point"])<door_margin*door_margin: return false
	for resident in npc_entries:
		if resident["data"].has("roadward"): continue
		if point.distance_squared_to(resident["authored_point"])<9.0: return false
	for hidden in source_map.get("exploration_sites"):
		if point.distance_squared_to(hidden["point"])<9.0: return false
	return true

func _roadward_cart_clear(cart: Vector2) -> bool:
	if not _roadward_clear(cart,3.5) or float(source_map.call("road_distance",cart.x,cart.y))<1.6: return false
	for j in range(8):
		var corner: Vector2=cart+Vector2(cos(float(j)*TAU/8.0),sin(float(j)*TAU/8.0))*1.6
		if not source_map.call("walkable",corner) or source_map.call("gate",corner)!="alderwick": return false
	return true

func _roadward_candidate(cart: Vector2) -> Dictionary:
	if not _roadward_cart_clear(cart): return {}
	# Cart and merchant directions are independent; radial alignment was too restrictive.
	for j in range(16):
		var angle: float=float(j)*TAU/16.0
		var point: Vector2=cart+Vector2(cos(angle),sin(angle))*2.2
		if _roadward_clear(point,3.0): return {"point":point,"cart":cart}
	return {}

func _roadward_site() -> Dictionary:
	if not is_instance_valid(source_map): return {}
	var instance: int=source_map.get_instance_id()
	if roadward_cached_world!=instance:
		roadward_cached_world=instance
		roadward_cached_site={}
	if not roadward_cached_site.is_empty() and _roadward_cart_clear(roadward_cached_site["cart"]) and _roadward_clear(roadward_cached_site["point"],3.0):
		return roadward_cached_site.duplicate()
	# Preferred cart positions pre-screened against the exported town; authoritative
	# runtime clearance (including exploration additions) is always rechecked.
	for cart in [Vector2(-5,6.25),Vector2(4.75,4.75),Vector2(-12.5,4.75),Vector2(-13.25,7.75),Vector2(-8.75,16.75),Vector2(-16.25,8.5),Vector2(5.5,-8.75),Vector2(4.75,25.75),Vector2(-23.75,10.75),Vector2(18.25,25),Vector2(-30.5,10),Vector2(15.25,-23.75),Vector2(-6.5,-32.75),Vector2(-40.25,22),Vector2(-38.75,-17.75),Vector2(-41,-17),Vector2(-30.5,-32.75)]:
		var candidate: Dictionary=_roadward_candidate(cart)
		if not candidate.is_empty():
			roadward_cached_site=candidate
			return candidate.duplicate()
	# Bounded deterministic spiral grid, once per occurrence on failure.
	var origin:=Vector2(-1.75,7.0)
	for radius in range(2,35):
		for x in range(-radius,radius+1):
			for z in [-radius,radius]:
				var candidate: Dictionary=_roadward_candidate(origin+Vector2(x,z)*1.5)
				if not candidate.is_empty():
					roadward_cached_site=candidate
					return candidate.duplicate()
		for z in range(-radius+1,radius):
			for x in [-radius,radius]:
				var candidate: Dictionary=_roadward_candidate(origin+Vector2(x,z)*1.5)
				if not candidate.is_empty():
					roadward_cached_site=candidate
					return candidate.duplicate()
	roadward_cached_site={}
	return {}

# WE4: reuse the world timer and NPC-cell streaming cadence; no extra lights.
func _refresh_festival() -> void:
	_refresh_festival_at(int(Time.get_unix_time_from_system()))

func _refresh_festival_at(now: int) -> void:
	var live: bool=not FESTIVAL.active(now).is_empty()
	if live!=festival_live:
		festival_live=live
		festival_sites.clear()
		festival_anchor_attempted=false
	# An unsuccessful search retries only on the shared timer, not every movement cell.
	if festival_live and festival_sites.is_empty(): festival_anchor_attempted=false
	if not is_instance_valid(player): return
	_stream_festival(Vector2(player.position.x,player.position.z))

func _festival_anchors() -> Array:
	var sites: Array=[]
	if not is_instance_valid(source_map) or is_instance_valid(room): return sites
	# Decorative stands and flowers on open ground, clear of doors and paths.
	for radius in [5.0,7.0,9.0,11.0,13.0,15.0,17.0]:
		for i in range(16):
			var angle: float=TAU*float(i)/16.0
			var p:=Vector2(cos(angle),sin(angle))*float(radius)
			if source_map.call("gate",p)!="alderwick" or not _walkable(p) or float(source_map.call("road_distance",p.x,p.y))<1.6: continue
			var safe: bool=true
			for j in range(8):
				var corner: Vector2=p+Vector2(cos(TAU*float(j)/8.0),sin(TAU*float(j)/8.0))*1.4
				if source_map.call("gate",corner)!="alderwick" or not _walkable(corner): safe=false;break
			if not safe: continue
			for door in entrances:
				if p.distance_to(door["point"])<3.0: safe=false;break
			if not safe: continue
			for npc in npc_entries:
				if p.distance_to(npc["authored_point"])<3.0 or (npc.has("cart_point") and p.distance_to(npc["cart_point"])<3.0): safe=false;break
			if not safe: continue
			for item in curiosities:
				if p.distance_to(Vector2(float(item["x"]),float(item["z"])))<2.8: safe=false;break
			if not safe: continue
			for hidden in source_map.get("exploration_sites"):
				if p.distance_to(hidden["point"])<3.0: safe=false;break
			if not safe: continue
			for site in sites:
				if p.distance_to(site)<4.0: safe=false;break
			if not safe: continue
			sites.append(p)
			if sites.size()>=3: return sites
	return sites

func _stream_festival(here: Vector2) -> void:
	var should_show: bool=festival_live and not is_instance_valid(room) and is_instance_valid(source_map) and here.length()<(30.0 if is_instance_valid(festival_root) else 25.0)
	if not should_show:
		if is_instance_valid(festival_root):
			festival_root.hide()
			festival_root.queue_free()
			festival_root=null
		return
	if is_instance_valid(festival_root): return
	if festival_sites.is_empty() and not festival_anchor_attempted:
		festival_anchor_attempted=true
		festival_sites=_festival_anchors()
	if festival_sites.is_empty(): return
	festival_root=Node3D.new()
	festival_root.name="LanternGatheringDecor"
	add_child(festival_root)
	for i in range(festival_sites.size()):
		var p: Vector2=festival_sites[i]
		var model: String="MarketStand_1" if i==0 else "Flowers"
		var pos:=Vector3(p.x,_walk_height(p),p.y)
		ART.place(festival_root,model,pos,2.1 if i==0 else 0.85,0.0,Color.WHITE)

func _refresh_phenomenon() -> void:
	_refresh_phenomenon_at(int(Time.get_unix_time_from_system()))

func _refresh_phenomenon_at(now: int) -> void:
	phenomenon_live=not PHENOMENON.active(now).is_empty()
	if phenomenon_live and not phenomenon_site.is_finite() and is_instance_valid(source_map):
		for item in curiosities:
			if item.get("id")==PHENOMENON.SITE:
				phenomenon_site=Vector2(float(item["x"]),float(item["z"]))
				break
	if not is_instance_valid(player): return
	_stream_phenomenon(Vector2(player.position.x,player.position.z))

func _clear_phenomenon() -> void:
	if is_instance_valid(phenomenon_root):
		phenomenon_root.hide()
		phenomenon_root.queue_free()
		phenomenon_root=null

func _stream_phenomenon(here: Vector2) -> void:
	var visible_here: bool=phenomenon_live and not is_instance_valid(room) and is_instance_valid(source_map) and phenomenon_site.is_finite() and here.distance_to(phenomenon_site)<(24.0 if is_instance_valid(phenomenon_root) else 19.0)
	if not visible_here:
		_clear_phenomenon()
		return
	if is_instance_valid(phenomenon_root): return
	if not source_map.call("unlocked",source_map.call("gate",phenomenon_site)): return
	phenomenon_root=LIGHT_MOTES.build()
	add_child(phenomenon_root)
	phenomenon_root.position=Vector3(phenomenon_site.x,_walk_height(phenomenon_site),phenomenon_site.y)

func _clear_exploration() -> void:
	_clear_rare()
	for node in exploration_nodes.values():
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	exploration_nodes.clear()
	exploration_failed.clear()
	exploration_pending=false

func _stream_exploration(here: Vector2,budget: int=0) -> int:
	exploration_pending=false
	if not is_instance_valid(source_map) or is_instance_valid(room):
		_clear_exploration()
		return 0
	# Unload existing groups independently from the nearby candidate query.
	for id in exploration_nodes.keys():
		var node: Node3D=exploration_nodes[id]
		if not is_instance_valid(node):
			exploration_nodes.erase(id)
			continue
		var point:=Vector2(node.position.x,node.position.z)
		if here.distance_squared_to(point)>484.0 or not source_map.call("unlocked",source_map.call("gate",point)):
			node.hide()
			node.queue_free()
			exploration_nodes.erase(id)
	for failed_id in exploration_failed.keys():
		if here.distance_squared_to(exploration_failed[failed_id])>484.0: exploration_failed.erase(failed_id)
	var built: int=0
	var candidates: Array=source_map.call("nearby_exploration",here,16.0)
	candidates.sort_custom(func(a: Dictionary,b: Dictionary):return here.distance_squared_to(a["point"])<here.distance_squared_to(b["point"]))
	for site in candidates:
		var id: String=site["id"]
		var point: Vector2=site["point"]
		var existing: Node3D=exploration_nodes.get(id)
		var distance: float=here.distance_to(point)
		var allowed: bool=source_map.call("unlocked",site["region"])
		if is_instance_valid(existing):
			if distance>22.0 or not allowed:
				existing.hide()
				existing.queue_free()
				exploration_nodes.erase(id)
			continue
		if distance>16.0 or not allowed or exploration_failed.has(id): continue
		if budget>0 and built>=budget:
			exploration_pending=true
			continue
		built+=1
		var group:=Node3D.new()
		group.name="Frontier_"+id
		add_child(group)
		group.position=Vector3(point.x,_walk_height(point),point.y)
		var model: Node3D=ART.place(group,site["model"],Vector3.ZERO,float(site["width"]),0.45,Color.WHITE)
		if model.get_child_count()==0:
			group.queue_free()
			exploration_failed[id]=point
			continue
		var loaded: int=0
		for prop in site.get("dressing",[]):
			var p: Vector2=prop["point"]
			var local:=Vector3(p.x-point.x,_walk_height(p)-group.position.y,p.y-point.y)
			var decoration: Node3D=ART.place(group,prop["model"],local,float(prop["width"]),float(prop["angle"]),Color.WHITE)
			if decoration.get_child_count()==0:
				decoration.hide()
				decoration.queue_free()
			else: loaded+=1
		group.set_meta("dressing_count",loaded)
		exploration_nodes[id]=group
	return built

func _resolve_rare_points() -> void:
	rare_points.clear()
	for encounter in RARE_FRONTIER.ENCOUNTERS:
		for site in source_map.get("exploration_sites"):
			if site["id"]!=encounter["site"]: continue
			var point: Vector2=RARE_FRONTIER.locate(source_map,site)
			if point.is_finite(): rare_points[encounter["id"]]=point
			break

func _rare_condition(row: Dictionary) -> bool:
	return is_instance_valid(atmosphere) and RARE_FRONTIER.matches(row,str(atmosphere.get("time_mode")),str(atmosphere.call("effective_weather")),float(atmosphere.get("daylight")))

func _clear_rare() -> void:
	for node in rare_nodes.values():
		if is_instance_valid(node):
			node.hide()
			node.queue_free()
	rare_nodes.clear()
	rare_failed.clear()

func _stream_rare(here: Vector2) -> void:
	if not is_instance_valid(source_map) or is_instance_valid(room) or photo_active:
		_clear_rare()
		return
	var state: Dictionary=character_snapshot.get("state",{})
	for row in RARE_FRONTIER.ENCOUNTERS:
		var id: String=row["id"]
		if not rare_points.has(id): continue
		var point: Vector2=rare_points[id]
		var current: Node3D=rare_nodes.get(id)
		var distance: float=here.distance_to(point)
		var allowed: bool=RARE_FRONTIER.eligible(catalog,state,row) and _rare_condition(row) and source_map.call("walkable",point)
		if not allowed or distance>24.0:
			if is_instance_valid(current):
				current.hide()
				current.queue_free()
				rare_nodes.erase(id)
			rare_failed.erase(id)
			continue
		if is_instance_valid(current) or distance>17.0 or rare_failed.has(id): continue
		var creature: Dictionary={}
		if row["kind"]=="creature":
			creature=COMBAT_RULES.definition(catalog,row["creature"])
			if creature.is_empty():
				rare_failed[id]=true
				continue
			if not CREATURE.prefetch(creature): continue
		var root:=Node3D.new()
		root.name="Rare_"+id
		add_child(root)
		root.position=Vector3(point.x,_walk_height(point),point.y)
		var ready: bool=true
		match str(row["kind"]):
			"traveller":
				var actor: Node3D=MODULAR.new()
				root.add_child(actor)
				ready=bool(actor.call("build",preload("res://npc_appearance.gd").equipment(row["person"],catalog)))
				if ready:
					actor.call("move_animation","idle",0.0)
					actor.call("cloth_quality",str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")),Vector2.ZERO)
					root.set_meta("rare_actor",actor)
			"creature":
				var animal: Node3D=CREATURE.new()
				root.add_child(animal)
				ready=bool(animal.call("build",creature,false))
				if ready: root.set_meta("rare_actor",animal)
			"lights":
				root.add_child(LIGHT_MOTES.build())
			_: ready=false
		if not ready:
			root.hide()
			root.queue_free()
			rare_failed[id]=true
			continue
		rare_nodes[id]=root

func _nearest_rare() -> Dictionary:
	if is_instance_valid(room) or photo_active: return {}
	var p:=Vector2(player.position.x,player.position.z)
	var distance: float=2.3
	var best: Dictionary={}
	for id in rare_nodes:
		if not is_instance_valid(rare_nodes[id]) or not rare_points.has(id): continue
		var row: Dictionary=RARE_FRONTIER.definition(id)
		if not _rare_condition(row) or not RARE_FRONTIER.eligible(catalog,character_snapshot.get("state",{}),row): continue
		var point: Vector2=rare_points[id]
		var d: float=p.distance_to(point)
		if d<distance and (not _first_person() or PERSPECTIVE.facing(yaw,p,point)):
			distance=d
			best=RARE_FRONTIER.definition(id)
	return best

func _inspect_rare(row: Dictionary) -> void:
	if not _world_panel_available() or _nearest_rare().get("id")!=row["id"] or not _rare_condition(row): return
	if not RARE_FRONTIER.eligible(catalog,character_snapshot.get("state",{}),row): return
	var id: String=row["id"]
	if not RARE_FRONTIER.recorded(character_snapshot.get("state",{}),id) and _can_progress():
		await _practice_command({"kind":"rare_observation","id":id,"site":row["site"],"_revision":character_snapshot.get("revision"),"_tab":"Exploration"})
	if not _world_panel_available(): return
	var ui=preload("res://interface_style.gd")
	var panel:=PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-290
	panel.offset_right=290
	panel.offset_top=-145
	panel.offset_bottom=145
	_add_overlay_child(panel)
	modal=panel
	var stack:=VBoxContainer.new()
	panel.add_child(stack)
	ui.heading(stack,row["name"],"Rare encounter")
	var label:=Label.new()
	label.text=row["detail"]
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	ui.label(stack,"Observation preserved in your journal." if RARE_FRONTIER.recorded(character_snapshot.get("state",{}),id) else "Observation not saved.",14,ui.MUTED)
	var close:=Button.new()
	close.text="Continue exploring"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _nearest_exploration() -> Dictionary:
	if not is_instance_valid(source_map) or is_instance_valid(room): return {}
	var p:=Vector2(player.position.x,player.position.z)
	var distance: float=2.65
	var best: Dictionary={}
	for site in source_map.call("nearby_exploration",p,distance):
		if not is_instance_valid(exploration_nodes.get(site["id"])): continue
		var point: Vector2=site["point"]
		var d: float=p.distance_to(point)
		if d<distance and (not _first_person() or PERSPECTIVE.facing(yaw,p,point)):
			distance=d
			best=site
	return best

func _inspect_exploration(site: Dictionary) -> void:
	var id: String=site["id"]
	if not EXPLORATION.discovered(character_snapshot.get("state",{}),id) and _can_progress():
		await _practice_command({"kind":"exploration","id":id,"_revision":character_snapshot.get("revision"),"_tab":"Exploration"})
	if not _world_panel_available(): return
	var saved: bool=EXPLORATION.discovered(character_snapshot.get("state",{}),id)
	var ui=preload("res://interface_style.gd")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-310
	dialog.offset_right=310
	dialog.offset_top=-210
	dialog.offset_bottom=210
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var stack:=VBoxContainer.new()
	dialog.add_child(stack)
	var scene: Dictionary=preload("res://frontier_environment.gd").definition(id)
	ui.section(stack,scene.get("scene","Hidden discovery"))
	ui.heading(stack,site["name"],EXPLORATION.region_name(catalog,site["region"])+" · field notes")
	var line:=Label.new()
	line.text=site["detail"]
	var rendered: Node3D=exploration_nodes.get(id)
	if is_instance_valid(rendered) and not scene.is_empty() and int(rendered.get_meta("dressing_count",0))==scene.get("props",[]).size():
		line.text=str(scene["observation"])+"\n\n"+line.text
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(line)
	ui.label(stack,"Recorded in your exploration journal and atlas." if saved else "Preview only; discovery has not been saved.",14,ui.MUTED)
	var hidden: Dictionary=HIDDEN.for_site(id)
	if saved and HIDDEN.accessible(catalog,character_snapshot.get("state",{}),hidden):
		var enter:=Button.new()
		enter.text="Descend into "+str(hidden["name"])
		stack.add_child(enter)
		enter.pressed.connect(func():
			if _nearest_exploration().get("id")!=id or not HIDDEN.accessible(catalog,character_snapshot.get("state",{}),hidden): return
			_close_modal()
			_enter_interior({"name":hidden["name"],"point":site["point"],"room":HIDDEN.room_record(hidden)}))
	var journal_button:=Button.new()
	journal_button.text="Exploration journal"
	stack.add_child(journal_button)
	journal_button.pressed.connect(func(): _close_modal();_open_journal("Exploration"))
	var close:=Button.new()
	close.text="Continue exploring"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _update_people(here: Vector2,force: bool=false) -> void:
	var cell:=Vector2i(floori(here.x/4),floori(here.y/4))
	if cell==last_npc_cell and not force and not npc_pending and not exploration_pending: return
	var spawned: int=0
	if cell!=last_npc_cell or force:
		_stream_festival(here)
		_stream_phenomenon(here)
		_stream_rare(here)
	if cell!=last_npc_cell or force or exploration_pending:
		spawned=_stream_exploration(here,0 if force else 1)
		if spawned>0 and is_instance_valid(source_map):
			source_map.set("defer_stream_frame",Engine.get_process_frames())
	last_npc_cell=cell
	npc_pending=false
	for i in range(npc_entries.size()):
		var entry: Dictionary=npc_entries[i]
		var point: Vector2=entry["point"]
		var data: Dictionary=entry["data"]
		var allowed: bool=true
		if is_instance_valid(source_map):
			allowed=source_map.call("unlocked",str(data.get("gate","alderwick")))
		if data.has("roadward"):
			allowed=allowed and data["roadward"]==roadward_occurrence
		if data.has("loreAct"):
			allowed=allowed and int(data["loreAct"])==QUEST_RULES.chapter(catalog,character_snapshot.get("state",{})) and LORE.visible(catalog,character_snapshot.get("state",{}),str(data.get("gate","alderwick")))
		var d: float=here.distance_to(point)
		if is_instance_valid(entry["node"]):
			if d>26.0 or not allowed:
				entry["node"].hide()
				entry["node"].queue_free()
				entry["node"]=null
				entry["label"]=null
				entry["rig"]=null
			continue
		if d>26.0: entry["failed"]=false
		if d>19.0 or not allowed or entry.get("failed",false): continue
		# Initial/explicit refresh keeps its old synchronous contract.
		# Ordinary walking constructs at most one new avatar per frame.
		if not force and spawned>=1:
			npc_pending=true
			continue
		spawned+=1
		npc_spawned_frame=Engine.get_process_frames()
		if is_instance_valid(source_map): source_map.set("defer_stream_frame",npc_spawned_frame)
		var safe: Vector2=_npc_spot(entry.get("authored_point",point))
		entry["routine_home"]=safe
		entry["routine_activity"]=""
		entry.erase("routine_desired")
		entry["routine_target"]=safe
		var root:=Node3D.new()
		add_child(root)
		root.position=Vector3(safe.x,_walk_height(safe),safe.y)
		root.rotation.y=0.25
		var rig: Node3D=MODULAR.new()
		root.add_child(rig)
		var outfit: Dictionary=preload("res://npc_appearance.gd").equipment(data,catalog)
		if not bool(rig.call("build",outfit)):
			entry["failed"]=true
			root.hide()
			root.queue_free()
			continue
		if is_instance_valid(atmosphere):
			rig.call("cloth_quality",str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")),Vector2.ZERO)
		var tag:=Label3D.new()
		tag.text=str(data.get("name",""))+"  ◆"
		tag.font_size=29
		tag.pixel_size=0.0075
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate=Color("#e4c88a")
		tag.outline_size=3
		root.add_child(tag)
		tag.position=Vector3(0,2.1,0)
		entry["point"]=safe
		entry["node"]=root
		entry["label"]=tag
		entry["rig"]=rig
		if data.has("roadward"):
			var cart: Vector2=entry["cart_point"]
			var offset: Vector3=root.to_local(Vector3(cart.x,_walk_height(cart),cart.y))
			preload("res://world_art.gd").place(root,"Cart",offset,2.4,-root.rotation.y,Color.WHITE)

func _update_npc_routines(delta: float,here: Vector2) -> void:
	if is_instance_valid(room) or photo_active: return
	routine_clock+=delta
	var refresh: bool=routine_clock>=0.5
	if refresh:
		routine_clock=0.0
		routine_hour=ROUTINE.hour(str(atmosphere.get("time_mode")) if is_instance_valid(atmosphere) else "live",Time.get_time_dict_from_system())
	var planned: bool=false
	for entry in npc_entries:
		var node: Node3D=entry.get("node")
		var rig: Node3D=entry.get("rig")
		if not is_instance_valid(node) or not is_instance_valid(rig): continue
		var point: Vector2=entry["point"]
		var data: Dictionary=entry["data"]
		if data.has("roadward") or SILAS.identity(data) or data.get("id")=="veiled-archive":
			if refresh: rig.call("move_animation","idle",0.0)
			continue
		var id: String=str(data.get("id",data.get("name","resident")))
		var gate: String=str(data.get("gate","alderwick"))
		if refresh or not entry.has("routine_desired"): entry["routine_desired"]=ROUTINE.activity(id,routine_hour)
		var activity: String=entry["routine_desired"]
		var home: Vector2=entry.get("routine_home",point)
		var allowed:=func(p: Vector2) -> bool: return _walkable(p) and (not is_instance_valid(source_map) or source_map.call("gate",p)==gate)
		if not planned and entry.get("routine_activity","")!=activity:
			planned=true
			var destination: Vector2=ROUTINE.anchor(home,id,activity,allowed)
			# Prefer a real local inn entrance at breaks, or the resident\'s own doorway at night.
			if activity in ["Taking a break","Evening stroll","Resting"]:
				var best: float=6.0
				for entrance in entrances:
					var building: Dictionary=entrance.get("room",{})
					var eligible: bool=str(building.get("id",""))==id if activity=="Resting" else str(building.get("type",""))=="inn"
					if not eligible: continue
					var door: Vector2=entrance["point"]
					var distance: float=home.distance_to(door)
					if distance<best and ROUTINE.clear(home,door,allowed):
						best=distance
						destination=door
			entry["routine_activity"]=activity
			entry["routine_target"]=destination
			# Travel through workplace when a direct route is blocked.
			entry["routine_via"]=not ROUTINE.clear(point,destination,allowed)
			var label: Label3D=entry["label"]
			label.text=str(data.get("name",""))+"  ◆ · "+activity
		var target: Vector2=entry.get("routine_target",home)
		if bool(entry.get("routine_via",false)):
			if point.distance_to(home)<0.06: entry["routine_via"]=false
			else: target=home
		# Remain accessible when the player is speaking or standing nearby.
		if point.distance_to(here)<2.2 or point.distance_to(target)<0.04:
			var role: String="talk" if point.distance_to(here)<2.2 else ROUTINE.social_role(activity,str(data.get("role","")).to_lower(),false,float(Time.get_ticks_msec())/1000.0,id,false)
			if not bool(rig.call("npc_activity",role,role in ["work","farm","drink","eat"])): rig.call("move_animation","idle",0.0)
			continue
		var next: Vector2=ROUTINE.step(point,target,delta)
		if not allowed.call(next):
			entry["routine_target"]=point
			entry["routine_via"]=false
			rig.call("move_animation","idle",0.0)
			continue
		var motion: Vector2=next-point
		entry["point"]=next
		node.position=Vector3(next.x,_walk_height(next),next.y)
		node.rotation.y=lerp_angle(node.rotation.y,atan2(motion.x,motion.y),1.0-exp(-delta*9.0))
		rig.call("move_animation","walk",motion.length()/maxf(delta,0.001))

func _refresh_npc_quality(quality: String,reduce: bool) -> void:
	if quality==last_actor_profile and reduce==last_actor_reduce: return
	last_actor_profile=quality
	last_actor_reduce=reduce
	for entry in npc_entries:
		if is_instance_valid(entry.get("rig")): entry["rig"].call("cloth_quality",quality,reduce,Vector2.ZERO)
	var traveller: Node3D=rare_nodes.get("dusk-traveller")
	if is_instance_valid(traveller) and traveller.has_meta("rare_actor"):
		var actor: Node3D=traveller.get_meta("rare_actor")
		if is_instance_valid(actor): actor.call("cloth_quality",quality,reduce,Vector2.ZERO)

func _update_actor_lod(delta: float,focus: Vector3,quality: String) -> void:
	actor_lod_clock+=delta
	if actor_lod_clock<0.20: return
	actor_lod_clock=0.0
	var cinematic: bool=quality=="cinematic"
	for entry in npc_entries:
		var rig: Node3D=entry.get("rig")
		if not is_instance_valid(rig): continue
		var distance: float=focus.distance_to(rig.global_position)
		rig.call("set_animation_lod",PC10.actor_rate(distance,int(rig.get("animation_lod")),photo_active,cinematic))
	for entry in encounter_markers:
		var actor: Node3D=entry.get("creature")
		if not is_instance_valid(actor): continue
		var distance: float=focus.distance_to(actor.global_position)
		actor.call("set_animation_lod",PC10.actor_rate(distance,int(actor.get("animation_lod")),photo_active,cinematic))
	for root in rare_nodes.values():
		if not is_instance_valid(root) or not root.has_meta("rare_actor"): continue
		var actor: Node3D=root.get_meta("rare_actor")
		if is_instance_valid(actor):
			actor.call("set_animation_lod",PC10.actor_rate(focus.distance_to(actor.global_position),int(actor.get("animation_lod")),photo_active,cinematic))
	if is_instance_valid(battle_actor): battle_actor.call("set_animation_lod",0)
	if is_instance_valid(battle_fx): battle_fx.call("set_budget",quality)

func _npc_spot(p: Vector2) -> Vector2:
	if _walkable(p): return p
	for radius in [0.4,0.8,1.3,2.4,3.5,4.4]:
		for i in range(16):
			var a: float=TAU*i/16.0
			var q: Vector2=p+Vector2(cos(a),sin(a))*float(radius)
			if _walkable(q): return q
	return p

func _nearest_npc() -> Dictionary:
	if ae4_layer!="legacy": return {}
	if is_instance_valid(room): return room.call("nearest_resident",Vector2(player.position.x,player.position.z))
	var here:=Vector2(player.position.x,player.position.z)
	var best: Dictionary={}
	var distance: float=3.0
	var compact: bool=is_instance_valid(source_map) and source_map.call("gate",here)=="alderwick"
	var labels: Array[Dictionary]=[]
	for entry in npc_entries:
		if not is_instance_valid(entry["node"]): continue
		var d: float=here.distance_to(entry["point"])
		var tag: Label3D=entry["label"]
		if compact:
			if d<9.0:
				# Retain a bounded nearest-four list, not a full sort.
				var index: int=0
				while index<labels.size() and float(labels[index].distance)<=d: index+=1
				if index<4:
					labels.insert(index,{"tag":tag,"distance":d})
					if labels.size()>4: labels.pop_back()
		else:
			var wanted: bool=d<13.0
			if tag.visible!=wanted: tag.visible=wanted
		if d<distance and (not _first_person() or PERSPECTIVE.facing(yaw,here,entry["point"])):
			distance=d
			best=entry
	if compact:
		# Reserve a slot for the actual interaction target in first person.
		if not best.is_empty() and not labels.any(func(row: Dictionary): return row.tag==best["label"]):
			if labels.size()>=4: labels.pop_back()
			labels.append({"tag":best["label"],"distance":distance})
		var visible_tags: Array[Label3D]=[]
		for row in labels: visible_tags.append(row.tag)
		for entry in npc_entries:
			if not is_instance_valid(entry["node"]): continue
			var tag: Label3D=entry["label"]
			var wanted: bool=visible_tags.has(tag)
			# Do not hide/show the same four labels every frame.
			if tag.visible!=wanted: tag.visible=wanted
	return best

func _world_panel_available() -> bool:
	return ae4_layer=="legacy" and not cloud_busy and not battle_live and not photo_active and not is_instance_valid(modal)

func _navigation_edge() -> float:
	return float(source_map.get("play_edge")) if is_instance_valid(source_map) else 36.0

func _key(action: String) -> String:
	return OS.get_keycode_string(int(key_bindings.get(action,0)))

func _notice(message: String) -> void:
	if not is_instance_valid(notice_label): return
	notice_label.text=message
	if is_instance_valid(activity_log):
		if activity_events.is_empty() or activity_events[-1]!=message:
			activity_events.append(message)
			if activity_events.size()>4: activity_events.pop_front()
			activity_log.text="\n".join(activity_events)
	notice_label.show()
	notice_clock=4.0

func _save_navigation_ui() -> void:
	if not NAV.save_ui(key_bindings,minimap_enabled,minimap_radius): _notice("Navigation preferences could not be saved.")

func _refresh_shortcut_labels() -> void:
	for action in shortcut_buttons:
		var b: Button=shortcut_buttons[action]
		if is_instance_valid(b):
			if b.has_meta("icon_only"): b.tooltip_text=str(b.get_meta("base"))+" ("+_key(action)+")"
			else: b.text=str(b.get_meta("base"))+"  "+_key(action)

func _tracked_destination() -> Variant:
	if not tracking_dirty: return tracked_point
	tracking_dirty=false
	tracked_point=null
	var state: Dictionary=character_snapshot.get("state",{})
	last_tracked=QUEST_RULES.target(catalog,state) if not state.is_empty() and not catalog.is_empty() else ""
	if last_tracked.is_empty() or not QUEST_RULES.known(state,last_tracked) or not is_instance_valid(source_map): return null
	if last_tracked==preload("res://media_collectibles.gd").NAME:
		if source_map.get("archive_installed"):
			tracked_point=NAV.destination(source_map,preload("res://lantern_archive_site.gd").DOOR,_navigation_edge())
		return tracked_point
	if not preload("res://game_catalog.gd").quest_route(last_tracked).is_empty():
		for entry in npc_entries:
			if SILAS.identity(entry["data"]):
				var point: Vector2=preload("res://wayfarer_site.gd").DOOR if source_map.get("wayfarer_installed") else entry["point"]
				tracked_point=NAV.destination(source_map,point,_navigation_edge())
				break
		return tracked_point
	var archive=preload("res://veiled_archive_catalog.gd")
	if archive.ID==QUEST_RULES.site(catalog,last_tracked).get("hub"):
		for entry in npc_entries:
			if entry["data"].get("id")==archive.ID:
				tracked_point=NAV.destination(source_map,entry["point"],_navigation_edge())
				break
		return tracked_point
	for site in source_map.get("data").get("questSites",[]):
		if site.get("q")!=last_tracked or not site.get("placed",false): continue
		var point:=Vector2(site["x"],site["z"])
		tracked_point=NAV.destination(source_map,point,_navigation_edge())
		break
	return tracked_point

func _navigate_to(point: Vector2,title: String="") -> bool:
	if not _world_panel_available() or is_instance_valid(room): return false
	var dest: Variant=NAV.destination(source_map,point,_navigation_edge())
	if not dest is Vector2:
		_notice("No accessible waypoint near that location.")
		return false
	waypoint_title=title
	_set_waypoint(dest)
	_notice("Waypoint placed"+(" · "+title if not title.is_empty() else ""))
	return true

func _guide_quest() -> void:
	if not _world_panel_available(): return
	if is_instance_valid(room):
		_notice("Return outside to follow the tracked quest.")
		return
	var point: Variant=_tracked_destination()
	if point is Vector2: _navigate_to(point,last_tracked)
	else: _notice("Track a discovered quest with an accessible world location first.")

func _update_bookmarks(records: Array) -> void:
	var legacy: Array=NAV.valid_bookmarks(records,_navigation_edge())
	var west: Array=NAV.valid_annex_bookmarks(records,source_map) if AE11.available(source_map) else []
	bookmarks=legacy+west
	if not practice_mode and not position_owner.is_empty():
		var saved: bool=NAV.save_bookmarks(position_owner,false,_navigation_edge(),legacy)
		if AE11.available(source_map): saved=NAV.save_annex_bookmarks(position_owner,false,source_map,west) and saved
		if not saved: _notice("Bookmark changed for this session; local save failed.")
	minimap_clock=1.0

func _update_minimap(dt: float,force: bool=false) -> void:
	if not is_instance_valid(minimap): return
	minimap.visible=ae4_layer=="legacy" and minimap_enabled and not is_instance_valid(modal) and not photo_active and not diagnostic_label.visible
	minimap.set("active",_world_panel_available())
	minimap.mouse_filter=Control.MOUSE_FILTER_STOP if _world_panel_available() else Control.MOUSE_FILTER_IGNORE
	if not minimap.visible: return
	minimap_clock+=dt
	if not force and minimap_clock<0.20: return
	minimap_clock=0.0
	var p:=Vector2(player.position.x,player.position.z)
	var plan: Dictionary={}
	var markers: Array=[]
	var path:=PackedVector2Array()
	var quest: Variant=null
	if is_instance_valid(room):
		var local: Vector3=room.to_local(player.position)
		p=Vector2(local.x,local.z)
		plan=room.get("plan")
	else:
		quest=_tracked_destination()
		for entry in npc_entries:
			if is_instance_valid(entry.get("node")) and p.distance_squared_to(entry["point"])<float(minimap_radius*minimap_radius*3):
				markers.append({"point":entry["point"],"color":Color("#a8e7ae")})
		for entry in entrances:
			var q: Vector2=entry["point"]
			if p.distance_squared_to(q)>float(minimap_radius*minimap_radius*3): continue
			if is_instance_valid(source_map) and not source_map.call("unlocked",str(entry.get("room",{}).get("gate","alderwick"))): continue
			markers.append({"point":q,"color":Color("#e9ac82")})
		if is_instance_valid(source_map):
			for site in source_map.call("nearby_exploration",p,float(minimap_radius)*sqrt(3.0)):
				if source_map.call("unlocked",site["region"]) and EXPLORATION.discovered(character_snapshot.get("state",{}),site["id"]):
					markers.append({"point":site["point"],"color":Color("#d3bd85")})
		if is_instance_valid(live_world) and live_world.get("mode")=="Connected":
			for peer in live_world.get("peers"):
				if peer.get("room")!=null: continue
				var remote_point: Vector2=peer["display"]
				if p.distance_squared_to(remote_point)>float(minimap_radius*minimap_radius*3): continue
				if is_instance_valid(source_map) and source_map.call("unlocked",source_map.call("gate",remote_point)):
					markers.append({"point":remote_point,"color":Color("#76e0cc")})
		if route_segment_clear and route_index<waypoint_route.size():
			path.append(p)
			for i in range(route_index,waypoint_route.size()): path.append(waypoint_route[i])
	minimap.call("frame",p,heading,plan,location.text,markers,path,waypoint if plan.is_empty() else null,quest,bookmarks)

func _open_controls() -> void:
	if not _ae12_settings_available(): return
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var bounds: Vector2=get_viewport().get_visible_rect().size
	var extent:=Vector2(minf(580.0,bounds.x-36.0),minf(620.0,bounds.y-36.0))
	dialog.offset_left=-extent.x*0.5
	dialog.offset_right=extent.x*0.5
	dialog.offset_top=-extent.y*0.5
	dialog.offset_bottom=extent.y*0.5
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",7)
	scroll.add_child(stack)
	UI_STYLE.heading(stack,"Settings")
	if is_instance_valid(atmosphere):
		_add_graphics_quality(stack)
		var graphics_button:=Button.new()
		graphics_button.name="GraphicsSettings"
		graphics_button.text="Advanced graphics & atmosphere (F8)"
		stack.add_child(graphics_button)
		graphics_button.pressed.connect(func():
			_close_modal()
			_open_graphics(_open_controls))
	_mixer_link(stack,_open_controls)
	UI_STYLE.section(stack,"Perspective")
	var first_check:=CheckButton.new()
	first_check.text="First-person view (F4)"
	first_check.button_pressed=bool(perspective["first"])
	stack.add_child(first_check)
	first_check.toggled.connect(func(value: bool): _set_first_person(value))
	UI_STYLE.label(stack,"Tab releases or captures the mouse; V remains dodge.")
	var action_check:=CheckButton.new()
	action_check.text="Action combat (F5)"
	action_check.button_pressed=bool(perspective.get("action",false))
	stack.add_child(action_check)
	action_check.toggled.connect(func(value: bool): _set_action_combat(value))
	UI_STYLE.label(stack,"Left click attacks; Shift + click heavy; right click guards; middle click locks target. Classic shortcuts remain.")
	for field in [["fov","First-person field of view",70.0,110.0,1.0],["sensitivity","Mouse sensitivity",0.001,0.008,0.00025],["bob","Head movement",0.0,1.0,0.05]]:
		var key: String=field[0]
		var title_label:=UI_STYLE.label(stack,str(field[1]))
		var slider:=HSlider.new()
		slider.min_value=float(field[2])
		slider.max_value=float(field[3])
		slider.step=float(field[4])
		slider.value=float(perspective[key])
		stack.add_child(slider)
		slider.value_changed.connect(func(value: float):
			perspective[key]=value
			if key=="fov" and _first_person(): camera.fov=value)
		slider.drag_ended.connect(func(_changed: bool): _save_perspective())
		slider.focus_exited.connect(_save_perspective)
	UI_STYLE.section(stack,"Navigation & controls")
	var show_map:=CheckButton.new()
	show_map.text="Show minimap"
	show_map.button_pressed=minimap_enabled
	stack.add_child(show_map)
	show_map.toggled.connect(func(value: bool): minimap_enabled=value; _save_navigation_ui())
	var fields:=VBoxContainer.new()
	fields.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_child(fields)
	var rebuild: Callable=func():
		for child in fields.get_children():
			fields.remove_child(child)
			child.queue_free()
		for action in NAV.DEFAULTS:
			var row:=HBoxContainer.new()
			fields.add_child(row)
			var label:=UI_STYLE.label(row,action)
			label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var chooser:=OptionButton.new()
			row.add_child(chooser)
			for key in NAV.available(action,key_bindings):
				chooser.add_item(OS.get_keycode_string(key))
				chooser.set_item_metadata(chooser.item_count-1,key)
				if key_bindings[action]==key: chooser.select(chooser.item_count-1)
			chooser.item_selected.connect(func(index: int):
				key_bindings[action]=chooser.get_item_metadata(index)
				_save_navigation_ui()
				_refresh_shortcut_labels()
				_close_modal()
				_open_controls())
	rebuild.call()
	var reset:=Button.new()
	reset.text="Reset shortcuts to defaults"
	stack.add_child(reset)
	reset.pressed.connect(func():
		key_bindings=NAV.DEFAULTS.duplicate()
		_save_navigation_ui()
		_refresh_shortcut_labels()
		rebuild.call())
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _setup_live_world() -> void:
	if practice_mode or position_owner.is_empty() or not live_context.is_valid() or not is_instance_valid(source_map): return
	if character_snapshot.get("state",{}).is_empty(): return
	live_world=LIVE.new()
	add_child(live_world)
	if not bool(live_world.call("configure",position_owner,str(character_snapshot.get("username","")),catalog,source_map.get("data"),live_context)):
		live_world.queue_free()
		live_world=null
		return
	if source_map.call("ae4_live_available"):
		live_world.get("presence").call("configure_layers",Callable(source_map,"ae4_presence_valid"))
	live_actors=REMOTE_ACTORS.new()
	add_child(live_actors)
	live_button.show()
	live_status.show()

func _toggle_live() -> void:
	if not _world_panel_available() or not is_instance_valid(live_world): return
	if live_world.get("enabled"):
		live_world.call("stop")
		live_actors.call("clear")
		_notice("Shared world disconnected.")
	else:
		if not bool(live_world.call("start")):
			live_session_refresh_requested.emit()
			_notice("Session unavailable. Refresh your account, then retry.")
			return
		_notice("Joining shared world.")
	live_status_clock=1.0
	_refresh_live_status()

func _room_live_key() -> Variant:
	if not is_instance_valid(room): return null
	var data: Dictionary=room.get("room_source")
	if ae4_layer!="legacy" or data.get("ae7_interior",false): return "private-home"
	if data.get("type")=="player-home" or str(data.get("id","")).is_empty() or room.get("plan").is_empty(): return "private-home"
	if data.get("frontier_passage",false): return str(data["id"])+"-"+str(data["from"])+"#0"
	return str(data["id"])+"#"+str(int(room.get("floor_index")))

func _refresh_live_status() -> void:
	if not is_instance_valid(live_world): return
	var enabled: bool=bool(live_world.get("enabled"))
	var mode: String=str(live_world.get("mode"))
	var names: Array=live_world.get("presence").online_names()
	live_status.text="World 1 · %d online" % (names.size()+1) if mode=="Connected" else "Shared world · "+mode
	live_button.tooltip_text=("Leave shared world" if enabled else "Join shared world")+" · "+live_status.text
	live_button.text=""
	live_roster_button.visible=mode=="Connected"
	live_roster_button.tooltip_text="Players ("+str(names.size())+")"
	live_roster_button.text=""

func _open_live_roster() -> void:
	if not _world_panel_available() or not is_instance_valid(live_world): return
	var panel:=PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-220
	panel.offset_right=220
	panel.offset_top=-210
	panel.offset_bottom=210
	_add_overlay_child(panel)
	modal=panel
	var stack:=VBoxContainer.new()
	panel.add_child(stack)
	UI_STYLE.heading(stack,"World 1","Shared presence · Names are client-advertised.")
	var list:=ItemList.new()
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stack.add_child(list)
	for name in live_world.get("presence").online_names(): list.add_item(str(name))
	if list.item_count==0: list.add_item("No other players currently listed")
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _update_live(dt: float,moving: bool=false,running: bool=false) -> void:
	if not is_instance_valid(live_world): return
	live_status_clock+=dt
	if live_status_clock>=0.5:
		live_status_clock=0.0
		_refresh_live_status()
	if not live_world.get("enabled"): return
	live_auth_clock+=dt
	if live_auth_clock>=10.0:
		live_auth_clock=0.0
		live_session_refresh_requested.emit()
	var key: Variant=_room_live_key()
	var expanded: bool=ae4_layer!="legacy" and not is_instance_valid(room)
	if expanded: key="ae4:"+ae4_layer
	var origin: Vector3=room.global_position if is_instance_valid(room) else Vector3.ZERO
	var p:=Vector2(player.position.x-origin.x,player.position.z-origin.z)
	live_world.call("publish",p,heading,moving,running,character_snapshot.get("equipment",{}),key)
	if live_world.get("mode")!="Connected":
		if not live_actors.get("actors").is_empty(): live_actors.call("clear")
		return
	var quality: String=str(atmosphere.get("profile")) if is_instance_valid(atmosphere) else "balanced"
	var reduce: bool=bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false
	var wind: Vector2=atmosphere.get("wind_vector") if is_instance_valid(atmosphere) else Vector2.ZERO
	var frame: int=Engine.get_process_frames()
	var can_build: bool=not is_instance_valid(modal) and not photo_active and npc_spawned_frame!=frame and (not is_instance_valid(source_map) or source_map.get("defer_stream_frame")!=frame)
	var allowed: Callable=Callable(self,"_walkable")
	var height: Callable=Callable(self,"_walk_height")
	if expanded:
		var layer: String=ae4_layer
		allowed=func(point: Vector2) -> bool: return bool(source_map.call("ae4_presence_valid",layer,point))
		height=func(point: Vector2) -> float:
			var pose: Dictionary=source_map.call("ae4_layer_pose",layer,point)
			return float(pose.position.y) if not pose.is_empty() else NAN
	live_actors.call("sync",live_world.get("peers"),key,origin,p,allowed,height,quality,reduce,wind,dt,can_build,Time.get_ticks_msec())
	if live_actors.get("built_this_frame") and is_instance_valid(source_map): source_map.set("defer_stream_frame",frame)

func _add_overlay_child(child: Node) -> void:
	# CanvasLayer breaks Control theme inheritance; style each independent overlay root.
	if child is Control or child is Window:
		child.set("theme",UI_STYLE.THEME)
	overlay.add_child(child)

func _hud() -> void:
	overlay=CanvasLayer.new()
	add_child(overlay)
	precipitation=preload("res://precipitation.gd").new()
	_add_overlay_child(precipitation)
	var hud := Control.new()
	hud_root=hud
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_add_overlay_child(hud)
	first_crosshair=Label.new()
	first_crosshair.text="·"
	first_crosshair.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	first_crosshair.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	first_crosshair.mouse_filter=Control.MOUSE_FILTER_IGNORE
	first_crosshair.add_theme_font_size_override("font_size",24)
	first_crosshair.add_theme_color_override("font_color",Color(1.0,0.96,0.84,0.85))
	first_crosshair.add_theme_constant_override("outline_size",3)
	hud.add_child(first_crosshair)
	first_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	first_crosshair.offset_left=-12
	first_crosshair.offset_right=12
	first_crosshair.offset_top=-16
	first_crosshair.offset_bottom=16
	first_crosshair.hide()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left=8
	panel.offset_right=322
	panel.offset_top=-240
	panel.offset_bottom=-8
	panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size.x=280
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxTexture=UI_STYLE.frame(7.0)
	panel.add_theme_stylebox_override("panel",style)
	hud.add_child(panel)
	# Legacy status controls keep their references for navigation and presence;
	# no visible left-hand dashboard remains.
	panel.hide()
	diagnostic_label=Label.new()
	diagnostic_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	diagnostic_label.offset_left=-360
	diagnostic_label.offset_top=18
	diagnostic_label.offset_right=-18
	diagnostic_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	diagnostic_label.add_theme_font_size_override("font_size",13)
	diagnostic_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	diagnostic_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	diagnostic_label.add_theme_constant_override("shadow_offset_x",2)
	diagnostic_label.add_theme_constant_override("shadow_offset_y",2)
	diagnostic_label.hide()
	hud.add_child(diagnostic_label)
	minimap=MINI.new()
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left=-202
	minimap.offset_right=-8
	minimap.offset_top=8
	minimap.offset_bottom=214
	minimap.set("radius",minimap_radius)
	if is_instance_valid(source_map): minimap.set("edge",float(source_map.get("edge")))
	hud.add_child(minimap)
	minimap.connect("destination_requested",func(p: Vector2): _navigate_to(p))
	minimap.connect("atlas_requested",_open_map)
	minimap.connect("range_changed",func(radius: int): minimap_radius=radius; _save_navigation_ui())
	notice_label=Label.new()
	notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice_label.offset_left=-230
	notice_label.offset_right=230
	notice_label.offset_top=20
	notice_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice_label.add_theme_color_override("font_color",UI_STYLE.GOLD)
	notice_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	notice_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notice_label.hide()
	hud.add_child(notice_label)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",4)
	panel.add_child(stack)
	location=Label.new()
	location.add_theme_font_size_override("font_size",16)
	location.add_theme_color_override("font_color",Color("#e3c88a"))
	stack.add_child(location)
	equipment_label=Label.new()
	equipment_label.add_theme_font_size_override("font_size",13)
	stack.add_child(equipment_label)
	motion_label=Label.new()
	motion_label.add_theme_font_size_override("font_size",12)
	motion_label.modulate=Color("#b2c4ac")
	stack.add_child(motion_label)
	motion_label.hide()
	graphics_label=Label.new()
	graphics_label.modulate=Color("#b2c4ac")
	graphics_label.add_theme_font_size_override("font_size",11)
	stack.add_child(graphics_label)
	cloud_status=Label.new()
	cloud_status.text="Practice · local" if practice_mode else "Cloud play" if _can_progress() else "Cloud snapshot · combat rehearsal"
	cloud_status.add_theme_font_size_override("font_size",11)
	cloud_status.modulate=Color("#b2c4ac")
	stack.add_child(cloud_status)
	live_status=UI_STYLE.label(stack,"Shared world · Offline",12,UI_STYLE.MUTED)
	live_status.hide()
	live_button=Button.new()
	live_button.text="Join shared world"
	live_button.tooltip_text="Shares username, in-game location and equipped appearance with signed-in players. No quest records or real-life activities."
	stack.add_child(live_button)
	live_button.hide()
	live_button.pressed.connect(_toggle_live)
	live_roster_button=Button.new()
	live_roster_button.text="Players"
	stack.add_child(live_roster_button)
	live_roster_button.hide()
	live_roster_button.pressed.connect(_open_live_roster)
	waypoint_label=Label.new()
	waypoint_label.modulate=Color("#e1c781")
	waypoint_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	waypoint_label.custom_minimum_size.x=270
	stack.add_child(waypoint_label)
	tracker=PanelContainer.new()
	tracker.position=Vector2(12,12)
	tracker.custom_minimum_size.x=292
	tracker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tracker.add_theme_stylebox_override("panel",UI_STYLE.frame(7.0))
	hud.add_child(tracker)
	var tracker_copy:=VBoxContainer.new()
	tracker_copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tracker.add_child(tracker_copy)
	UI_STYLE.fixed_label(tracker_copy,"Tracked quest",12,UI_STYLE.GOLD)
	tracked_label=UI_STYLE.label(tracker_copy,"",16)
	tracked_objective=UI_STYLE.label(tracker_copy,"",14,UI_STYLE.MUTED)
	tracked_label.custom_minimum_size.x=276
	tracked_objective.custom_minimum_size.x=276
	tracked_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracked_objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.hide()
	guidance=Button.new()
	guidance.text="Guide tracked quest"
	guidance.set_meta("base","Guide")
	shortcut_buttons["Guide"]=guidance
	guidance.hide()
	guidance.pressed.connect(_guide_quest)
	stack.add_child(guidance)
	combat_hint=Label.new()
	combat_hint.modulate=Color("#e2c283")
	stack.add_child(combat_hint)
	combat_hint.add_theme_font_size_override("font_size",12)
	fight_button=Button.new()
	fight_button.text="Attack / encounter"
	fight_button.icon=load("res://assets/skills/attack.svg") as Texture2D
	fight_button.expand_icon=true
	fight_button.add_theme_constant_override("icon_max_width",18)
	fight_button.disabled=true
	stack.add_child(fight_button)
	fight_button.pressed.connect(_open_encounter)
	activity_log=RichTextLabel.new()
	activity_log.custom_minimum_size.y=45
	activity_log.add_theme_font_size_override("normal_font_size",11)
	activity_log.add_theme_color_override("default_color",Color("#d4c7a6"))
	activity_log.scroll_following=true
	activity_log.mouse_filter=Control.MOUSE_FILTER_IGNORE
	activity_log.text="Welcome to Eldervale."
	stack.add_child(activity_log)
	battle_hud=preload("res://combat_hud.gd").new()
	battle_hud.hide()
	stack.add_child(battle_hud)
	battle_hud.connect("action_requested",_combat_command)
	_build_health_and_actions(hud,style)
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom.offset_left=-282
	bottom.offset_right=-8
	bottom.offset_top=-112
	bottom.offset_bottom=-8
	bottom.grow_vertical=Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_stylebox_override("panel",style.duplicate())
	hud.add_child(bottom)
	var actions := GridContainer.new()
	actions.columns=5
	actions.add_theme_constant_override("h_separation",3)
	actions.add_theme_constant_override("v_separation",3)
	bottom.add_child(actions)
	for pair in [["Quests","Quests"],["Skills","Skills"],["Gear","Inventory"],["Daily","Daily"],["Habits","Habits"],["Lore","Lore"]]:
		var button := Button.new()
		button.text=str(pair[0])
		button.custom_minimum_size.y=26
		button.add_theme_font_size_override("font_size",11)
		actions.add_child(button)
		var tab: String = str(pair[1])
		if key_bindings.has(tab):
			button.set_meta("base",str(pair[0]))
			shortcut_buttons[tab]=button
		button.pressed.connect(func(): _open_journal(tab))
	var map_button := Button.new()
	map_button.text="Map"
	map_button.set_meta("base","Map")
	shortcut_buttons["Map"]=map_button
	actions.add_child(map_button)
	map_button.pressed.connect(_open_map)
	var refresh_button := Button.new()
	refresh_button.text="Refresh"
	refresh_button.visible=not practice_mode
	actions.add_child(refresh_button)
	refresh_button.pressed.connect(func():
		if not _world_panel_available(): return
		cloud_status.text="Refreshing cloud snapshot..."
		refresh_requested.emit())
	audio_button=Button.new()
	audio_button.text="Audio mixer"
	actions.add_child(audio_button)
	audio_button.pressed.connect(_open_audio)
	var controls_button:=Button.new()
	controls_button.text="Settings (F2)"
	actions.add_child(controls_button)
	controls_button.pressed.connect(_open_controls)
	var back := Button.new()
	back.text="End practice" if practice_mode else "Account"
	actions.add_child(back)
	back.pressed.connect(_back)
	# Retain shared-world and quest guidance access as compact icon controls.
	for item in [guidance,live_button,live_roster_button]: item.reparent(actions)
	var navigation_icons: Array=["quests","skills","gear","daily","habits","lore","map","refresh","audio","controls","account","guide","world","players"]
	var icon_index: int=0
	for control in actions.get_children():
		if control is Button:
			var caption: String=control.text
			var art: String=str(navigation_icons[icon_index])
			icon_index+=1
			UI_STYLE.icon_button(control,art,caption)
			control.focus_mode=Control.FOCUS_NONE
			control.custom_minimum_size=Vector2(36,30)
			control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_build_skill_hud(hud,bottom,style)
	proximity_label=Label.new()
	proximity_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	proximity_label.offset_left=-400
	proximity_label.offset_right=400
	proximity_label.offset_top=-125
	proximity_label.offset_bottom=-78
	proximity_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	proximity_label.add_theme_font_size_override("font_size",20)
	proximity_label.add_theme_color_override("font_color",Color("#ffe3a2"))
	proximity_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_child(proximity_label)
	door_hint=Label.new()
	door_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	door_hint.offset_left=-420
	door_hint.offset_right=420
	door_hint.offset_top=-158
	door_hint.offset_bottom=-122
	door_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	door_hint.add_theme_font_size_override("font_size",17)
	door_hint.add_theme_color_override("font_color",Color("#ffe3a2"))
	door_hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_child(door_hint)
	curiosity_hint=Label.new()
	curiosity_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	curiosity_hint.offset_left=-420
	curiosity_hint.offset_right=420
	curiosity_hint.offset_top=-190
	curiosity_hint.offset_bottom=-160
	curiosity_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	curiosity_hint.add_theme_color_override("font_color",Color("#e5c992"))
	hud.add_child(curiosity_hint)
	var arrange_hints: Callable=func():
		var extra: float=0.0
		proximity_label.offset_top=-125.0-extra
		proximity_label.offset_bottom=-78.0-extra
		door_hint.offset_top=-158.0-extra
		door_hint.offset_bottom=-122.0-extra
		curiosity_hint.offset_top=-190.0-extra
		curiosity_hint.offset_bottom=-160.0-extra
		if is_instance_valid(skill_hud):
			skill_hud.offset_bottom=bottom.offset_top-4.0
			skill_hud.offset_top=skill_hud.offset_bottom-232.0
	bottom.resized.connect(arrange_hints)
	arrange_hints.call()
	_refresh_shortcut_labels()
	_update_snapshot_label()
	_update_minimap(0.0,true)

func _build_health_and_actions(hud: Control,style: StyleBox) -> void:
	# A fixed-width overlay prevents the old H/P/4/1 vertical wrapping bug.
	health_dock=PanelContainer.new()
	health_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	health_dock.offset_left=12
	health_dock.offset_right=258
	health_dock.offset_top=-49
	health_dock.offset_bottom=-12
	health_dock.add_theme_stylebox_override("panel",UI_STYLE.surface(Color("#17130e"),Color("#a58a55"),4.0))
	hud.add_child(health_dock)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",5)
	health_dock.add_child(row)
	var heart:=TextureRect.new()
	heart.texture=load("res://assets/skills/hitpoints.svg") as Texture2D
	heart.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	heart.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heart.custom_minimum_size=Vector2(24,24)
	row.add_child(heart)
	var track:=Control.new()
	track.custom_minimum_size=Vector2(150,24)
	track.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(track)
	vitality_bar=ProgressBar.new()
	vitality_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vitality_bar.show_percentage=false
	vitality_bar.step=0.01
	var empty:=StyleBoxFlat.new()
	empty.bg_color=Color("#351712")
	empty.border_color=Color("#785038")
	empty.set_border_width_all(1)
	var fill:=StyleBoxFlat.new()
	fill.bg_color=Color("#ad302b")
	fill.border_color=Color("#e27455")
	fill.border_width_top=2
	fill.border_width_bottom=2
	vitality_bar.add_theme_stylebox_override("background",empty)
	vitality_bar.add_theme_stylebox_override("fill",fill)
	track.add_child(vitality_bar)
	vitality_text=Label.new()
	vitality_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vitality_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	vitality_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	vitality_text.add_theme_font_override("font",UI_STYLE.BOLD)
	vitality_text.add_theme_font_size_override("font_size",15)
	vitality_text.add_theme_color_override("font_color",Color("#fff4d8"))
	vitality_text.add_theme_color_override("font_outline_color",Color("#20130d"))
	vitality_text.add_theme_constant_override("outline_size",4)
	vitality_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	track.add_child(vitality_text)
	health_dock.tooltip_text="Life points · U for recovery"
	action_dock=PanelContainer.new()
	action_dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action_dock.offset_left=-174
	action_dock.offset_right=174
	action_dock.offset_top=-58
	action_dock.offset_bottom=-12
	action_dock.add_theme_stylebox_override("panel",style.duplicate())
	hud.add_child(action_dock)
	var ability_row: Control=battle_hud.get("action_row")
	ability_row.reparent(action_dock)
	target_dock=PanelContainer.new()
	target_dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_dock.offset_left=-152
	target_dock.offset_right=152
	target_dock.offset_top=8
	target_dock.offset_bottom=142
	target_dock.add_theme_stylebox_override("panel",UI_STYLE.surface(Color("#17130ee8"),Color("#8b7044"),5.0))
	target_dock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(target_dock)
	battle_hud.reparent(target_dock)
	target_dock.hide()
	battle_hud.hide()
	battle_hud.call("update_actions",null,false)

func _build_skill_hud(hud: Control,bottom: Control,style: StyleBox) -> void:
	skill_hud=PanelContainer.new()
	skill_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skill_hud.offset_left=bottom.offset_left
	skill_hud.offset_right=bottom.offset_right
	skill_hud.offset_bottom=bottom.offset_top-4.0
	skill_hud.offset_top=skill_hud.offset_bottom-232.0
	skill_hud.add_theme_stylebox_override("panel",style.duplicate())
	hud.add_child(skill_hud)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",2)
	skill_hud.add_child(body)
	UI_STYLE.label(body,"SKILLS",11,UI_STYLE.GOLD)
	var grid:=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",2)
	grid.add_theme_constant_override("v_separation",2)
	body.add_child(grid)
	for key in catalog.get("skills",[]):
		var skill: String=str(key)
		var button:=Button.new()
		button.text="1/99"
		button.focus_mode=Control.FOCUS_NONE
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size=Vector2(72,22)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",14)
		button.add_theme_stylebox_override("normal",UI_STYLE.surface(Color("#30291e"),Color("#6b583a"),2.0))
		button.add_theme_stylebox_override("hover",UI_STYLE.surface(Color("#55412b"),UI_STYLE.GOLD,2.0))
		var art: String="res://assets/skills/"+skill.to_lower()+".svg"
		if ResourceLoader.exists(art): button.icon=load(art) as Texture2D
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",20)
		grid.add_child(button)
		skill_buttons[skill]=button
		button.pressed.connect(func(): _open_journal("Skills","",skill))
	skill_hud.visible=not skill_buttons.is_empty()

func _update_snapshot_label() -> void:
	tracking_dirty=true
	minimap_clock=1.0
	var st: Variant = character_snapshot.get("state",{})
	if st is Dictionary and not st.is_empty():
		equipment_label.text=str(character_snapshot.get("username","Adventurer"))+"  •  %d GP  •  %d QP" % [int(st.get("coins",0)),int(st.get("qp",0))]
		if is_instance_valid(vitality_bar):
			var stats: Dictionary=COMBAT_RULES.stats(catalog,st)
			var hp: float=float(st.get("combatV56",{}).get("hp",stats["max"]))
			vitality_bar.max_value=maxf(1.0,float(stats["max"]))
			vitality_bar.value=hp
			vitality_text.text="%d / %d" % [int(hp),int(stats["max"])]
		for skill in skill_buttons:
			var xp: float=float(st.get("xp",{}).get(skill,0))
			var level: int=preload("res://game_rules.gd").level(xp)
			skill_buttons[skill].text="%d/99" % level
			skill_buttons[skill].tooltip_text="%s · Level %d · %d XP" % [skill,level,roundi(xp)]
	else:
		equipment_label.text="Guest exploration"
	if is_instance_valid(tracked_label):
		var active_quest: String=QUEST_RULES.target(catalog,st) if st is Dictionary and not st.is_empty() and not catalog.is_empty() else ""
		tracker.visible=not active_quest.is_empty() and QUEST_RULES.known(st,active_quest)
		tracked_label.text=active_quest
		tracked_objective.text=""
		if tracker.visible:
			if active_quest==preload("res://media_collectibles.gd").NAME:
				var episode: Dictionary=preload("res://media_quest.gd").projection(st).get("current",{})
				if not episode.is_empty():
					tracked_objective.text="Watch S%dE%02d · %s" % [episode["season"],episode["episode"],episode["title"]]
			elif not preload("res://game_catalog.gd").quest_route(active_quest).is_empty():
				var id: String=preload("res://game_catalog.gd").quest_route(active_quest)
				var current: Dictionary=preload("res://game_progress.gd").projection(st,id).get("current",{})
				if not current.is_empty(): tracked_objective.text="Complete "+str(current["label"])+" in RDR2"
			else:
				var quest: Dictionary=preload("res://game_rules.gd").quest(catalog,active_quest,str(st.get("name","")))
				var steps: Array=quest.get("steps",[])
				var index: int=int(st.get("quests",{}).get(active_quest,0))
				if index>=0 and index<steps.size() and steps[index] is Array and not steps[index].is_empty():
					tracked_objective.text="%d/%d · %s" % [index+1,steps.size(),steps[index][0]]
		tracked_objective.visible=not tracked_objective.text.is_empty()
		if is_instance_valid(guidance):
			guidance.visible=tracker.visible
			guidance.disabled=not (_tracked_destination() is Vector2)

func apply_snapshot(data: Dictionary,tab: String="Overview",quest: String="") -> void:
	if practice_mode and not data.get("practice",false):
		return
	var before: Variant = character_snapshot.get("equipment",{})
	var old_owner: String=str(character_snapshot.get("username",""))
	if not practice_mode and not data.get("state",{}).is_empty() and ((not old_owner.is_empty() and str(data.get("username",""))!=old_owner) or (not field_owner_name.is_empty() and str(data.get("username",""))!=field_owner_name)):
		push_warning("Rejected snapshot for another character; reopen world from Account.")
		return
	character_snapshot=data.duplicate(true)
	if old_owner!=str(character_snapshot.get("username","")) or character_snapshot.get("state",{}).is_empty():
		_clear_rare()
		field_archive=FIELD_ARCHIVE.new()
		field_archive_configured=false
		if is_instance_valid(source_map): source_map.get("annex_exploration").get("discovered").clear()
		if not character_snapshot.get("state",{}).is_empty(): _configure_field_archive()
		if is_instance_valid(modal) and modal.has_method("_build_markers"): _close_modal()
	if is_instance_valid(room) and room.get("room_source").get("frontier_hidden",false):
		var current_room: Dictionary=room.get("room_source")
		var hidden: Dictionary=HIDDEN.definition(str(current_room.get("id","")))
		var eligible: bool=HIDDEN.passage_valid(catalog,character_snapshot.get("state",{}),current_room) if current_room.get("frontier_passage",false) else HIDDEN.accessible(catalog,character_snapshot.get("state",{}),hidden)
		if not eligible:
			if is_instance_valid(modal): _close_modal()
			if is_instance_valid(source_map): source_map.call("update_state",character_snapshot)
			_leave_interior()
	call_deferred("_capture_life_archive")
	if character_snapshot.get("state",{}).is_empty():
		if is_instance_valid(level_up_toast): level_up_toast.call("cancel")
		if is_instance_valid(sublime_toast): sublime_toast.call("cancel")
		if is_instance_valid(level_up_fx): level_up_fx.call("cancel")
		if is_instance_valid(soundscape): soundscape.call("stop_level_up")
	if data.get("cloud_play",false): cloud_blocked=false
	if not field_archive_configured and not character_snapshot.get("state",{}).is_empty(): _configure_field_archive()
	if character_snapshot.get("state",{}).is_empty() and is_instance_valid(live_world):
		live_world.call("stop")
		live_actors.call("clear")
		live_button.disabled=true
	elif is_instance_valid(live_world): live_button.disabled=false
	encounter_refresh=1.0
	if is_instance_valid(room): room.call("refresh_home",character_snapshot.get("state",{}))
	if is_instance_valid(source_map):
		source_map.call("update_state",character_snapshot)
		if not is_instance_valid(room): _update_people(Vector2(player.position.x,player.position.z),true)
	_update_snapshot_label()
	cloud_status.text="Practice · local" if practice_mode else ("Cloud play · saved" if _can_progress() else "Cloud snapshot refreshed · read-only" if not data.is_empty() else "Refresh unavailable • character cleared")
	if before!=character_snapshot.get("equipment",{}) or (avatar_refresh_pending and not battle_live):
		avatar_refresh_pending=not _replace_avatar(character_snapshot.get("equipment",{}))
	if is_instance_valid(modal) and modal.has_method("open_snapshot"):
		modal.call("open_snapshot",character_snapshot,tab,quest)

# Build and validate the replacement before deleting the currently visible rig.
func _replace_avatar(equipment: Dictionary) -> bool:
	var candidate: Node3D=MODULAR.new()
	candidate.set("prefer_tripo_player",true)
	player.add_child(candidate)
	candidate.hide()
	if not bool(candidate.call("build",equipment)):
		player.remove_child(candidate)
		candidate.queue_free()
		push_warning("Equipment visual refresh failed; retaining last valid avatar")
		return false
	var previous: Node3D=avatar
	modular=candidate
	avatar=candidate
	animation=null
	if is_instance_valid(previous) and previous!=candidate:
		previous.hide()
		player.remove_child(previous)
		previous.queue_free()
	if is_instance_valid(atmosphere):
		modular.call("cloth_quality",str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")),atmosphere.get("wind_vector"))
	candidate.show()
	first_masked.clear()
	first_mask_active=false
	_refresh_first_mask()
	_bind_gait()
	return true

func _capture_life_archive() -> void:
	if practice_mode or position_owner.is_empty() or not character_snapshot.get("cloud_play",false) or character_snapshot.get("state",{}).is_empty(): return
	var revision: String=str(character_snapshot.get("revision",""))
	if revision.is_empty() or revision==life_archive_revision and life_archive_owner==position_owner: return
	if life_archive_owner!=position_owner:
		var stored: Dictionary=LIFE.load_archive(position_owner)
		life_archive_owner=position_owner
		life_archive_revision=""
		life_archive_status=""
		life_archive=stored["rows"]
		if not stored["ok"]:
			life_archive_status="Local archive unreadable; retained account records only. Original file preserved."
			return
	if life_archive_status.begins_with("Local archive unreadable"): return
	var merged: Array=LIFE.merge(life_archive,LIFE.project(catalog,character_snapshot["state"]))
	if merged!=life_archive:
		if not LIFE.save_archive(position_owner,merged):
			life_archive_status="Local archive could not be saved or reached its 8 MiB limit. Account records remain intact."
			return
		life_archive=merged
	life_archive_revision=revision
	life_archive_status="Lifetime archive preserved on this device. Earlier activity deleted before this installation cannot be recovered."
	if is_instance_valid(modal) and modal.has_method("_life_render"):
		modal.set("life_archive",life_archive)
		modal.set("life_archive_status",life_archive_status)

func _open_journal(tab: String="Quests",quest: String="",skill: String="",media_section: String="Viewing") -> void:
	if not _world_panel_available(): return
	modal=JOURNAL.new()
	modal.set("catalog",catalog)
	modal.set("world_dock",true)
	var event_owner: String=position_owner if not practice_mode and not character_snapshot.get("state",{}).is_empty() else ""
	if world_event_book==null or world_event_book.account_key!=event_owner or world_event_book.practice!=practice_mode:
		world_event_book=EVENT_BOOK.new()
		world_event_book.configure(event_owner,practice_mode)
	modal.set("event_book",world_event_book)
	if not practice_mode and live_context.is_valid() and not event_owner.is_empty():
		modal.set("grimoire_context",live_context)
		modal.set("grimoire_owner",event_owner)
	if not practice_mode and not position_owner.is_empty() and life_archive_owner==position_owner and not character_snapshot.get("state",{}).is_empty():
		modal.set("life_archive",life_archive)
		modal.set("life_archive_status",life_archive_status)
	modal.set("media_section",media_section)
	if not skill.is_empty(): modal.set("selected_skill",skill)
	_add_overlay_child(modal)
	modal.call("open_snapshot",character_snapshot,tab,quest)
	modal.connect("closed",func():
		modal=null
		if is_instance_valid(room):
			room.call("refresh_scholarly_art")
			room.call("refresh_photo_exhibition"))
	modal.connect("command_requested",func(command: Dictionary): call_deferred("_practice_command",command))

func _can_progress() -> bool:
	return ae4_layer=="legacy" and not character_snapshot.get("state",{}).is_empty() and (practice_mode or (cloud_commit.is_valid() and not cloud_busy and not cloud_blocked and character_snapshot.get("cloud_play",false)))

func _commit_cloud(candidate: Dictionary,tab: String="Overview",quest: String="",source: String="world_command") -> bool:
	if not _can_progress() or practice_mode or candidate.is_empty(): return false
	var previous_snapshot: Dictionary=character_snapshot.duplicate(true)
	cloud_busy=true
	cloud_status.text="Saving to cloud…"
	_notice("Saving to cloud…")
	var result: Variant=await cloud_commit.call(candidate,str(character_snapshot.get("revision","")))
	cloud_busy=false
	if result is Dictionary and result.get("snapshot") is Dictionary and not result["snapshot"].get("state",{}).is_empty() and result["snapshot"].get("username")==previous_snapshot.get("username") and character_snapshot.get("username")==previous_snapshot.get("username") and not character_snapshot.get("state",{}).is_empty():
		apply_snapshot(result["snapshot"],tab,quest)
		# Only the returned authoritative state, never the speculative candidate.
		if SAVE_CONTRACT.same_json(candidate,character_snapshot.get("state",{})):
			level_up_director.accept(previous_snapshot,character_snapshot,catalog.get("skills",[]),str(result.get("status","")),source,catalog)
			_present_sublime(previous_snapshot,str(result.get("status","")),source)
		_notice("Cloud saved")
		return true
	cloud_blocked=true
	cloud_status.text="Cloud save requires recovery"
	character_snapshot["cloud_play"]=false
	if is_instance_valid(modal) and modal.has_method("open_snapshot"): modal.call("open_snapshot",character_snapshot,tab,quest)
	_notice("Save not confirmed. Return to Account to recover the pending draft before continuing.")
	return false

func _present_sublime(previous: Dictionary,status: String,source: String) -> void:
	if not is_instance_valid(sublime_toast) or photo_active: return
	var event: Dictionary=SUBLIME_CEREMONY.event(previous,character_snapshot,status,source)
	if event.is_empty(): return
	var reduced: bool=bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false
	if sublime_toast.call("present",event,reduced) and is_instance_valid(soundscape): soundscape.call("play_reward","sublime")

func _practice_command(command: Dictionary) -> void:
	if not _can_progress() or command.get("_revision")!=character_snapshot.get("revision"):
		if is_instance_valid(modal) and modal.has_method("open_snapshot") and not cloud_busy:
			modal.call("open_snapshot",character_snapshot,str(command.get("_tab","Overview")),str(command.get("_quest","")))
			modal.call("show_command_result","Progress unavailable or character changed. Please retry.")
		return
	var unix: int=int(Time.get_unix_time_from_system())
	var stamp: String=Time.get_datetime_string_from_unix_time(unix)+".000Z"
	var previous_snapshot: Dictionary=character_snapshot.duplicate(true)
	var before: Dictionary=previous_snapshot.get("state",{})
	var result: Dictionary=PROGRESSION.apply(catalog,before,command,stamp,unix,practice_rng.randf(),practice_rng.randf())
	var tab: String=str(command.get("_tab","Overview"))
	var quest: String=str(command.get("_quest",""))
	if not result.get("ok",false):
		if is_instance_valid(modal) and modal.has_method("open_snapshot"):
			modal.call("open_snapshot",character_snapshot,tab,quest)
			modal.call("show_command_result","Not recorded: "+str(result.get("reason","unavailable")).replace("_"," "))
		_notice("Not recorded: "+str(result.get("reason","unavailable")).replace("_"," "))
		return
	var reward_source: String=str(command.get("kind","world_command"))
	if not practice_mode:
		if not await _commit_cloud(result["state"],tab,quest,reward_source): return
	else:
		practice_serial+=1
		var next: Dictionary=character_snapshot.duplicate(true)
		next["state"]=result["state"]
		next["equipment"]=ECONOMY.visual(catalog,result["state"])
		next["revision"]="practice:"+str(practice_serial)
		apply_snapshot(next,tab,quest)
		level_up_director.accept(previous_snapshot,character_snapshot,catalog.get("skills",[]),"practice",reward_source,catalog)
		_present_sublime(previous_snapshot,"practice",reward_source)
	if is_instance_valid(soundscape):
		var kind: String=str(command.get("kind",""))
		if kind in ["daily","habit","quest","objective"]:
			var completed: bool=kind=="quest" and preload("res://game_rules.gd").done(catalog,result["state"],str(command.get("quest","")))
			var unlock: bool=result["state"].get("worldUnlocks",{}).size()>before.get("worldUnlocks",{}).size()
			soundscape.call("discover_event",{"quest":completed,"unlock":unlock})
		elif kind=="lore_ending": soundscape.call("discover_event",{"major":true})
		var completed_quest: bool=kind=="quest" and preload("res://game_rules.gd").done(catalog,result["state"],str(command.get("quest","")))
		var cue: String=preload("res://audio_policy.gd").reward(before,result["state"],kind,completed_quest)
		if cue=="habit" and command.get("id")==preload("res://sublime_habit.gd").ID: cue="wonder"
		if kind=="media_complete": cue="quest" if preload("res://media_quest.gd").done(result["state"]) else "action"
		if kind=="game_complete" and cue!="level": cue="quest" if preload("res://game_progress.gd").case_earned(result["state"],str(command.get("route",""))) else "action"
		if kind=="quest" and command.get("quest")==preload("res://sublime_catalog.gd").NAME and completed_quest: cue=""
		# Confirmed level-up batches own the level cue, even if queued behind another toast.
		if cue=="level" and not LEVEL_UP.transitions(before,character_snapshot.get("state",{}),catalog.get("skills",[])).is_empty(): cue=""
		if not cue.is_empty(): soundscape.call("play_reward",cue)
	var archive=preload("res://veiled_archive_catalog.gd")
	if command.get("kind")=="quest" and archive.earned_count(result["state"])>archive.earned_count(before):
		var completed_count: int=archive.earned_count(result["state"])
		var artefact: String=archive.ROWS[completed_count-1][5]
		var notice: String="ARCHIVE COMPLETE: "+artefact+" recovered"
		for row in archive.TITLE_ROWS:
			if int(row[0])==completed_count: notice+=" · "+row[3]
		_notice(notice)
	if is_instance_valid(modal) and modal.has_method("show_command_result"):
		var earned: Dictionary=result.get("reward",{})
		modal.call("show_command_result",("Practice progress recorded (not synced)." if practice_mode else "Cloud progress saved.")+("  +%d XP · +%d gp" % [earned.get("xp",0),earned.get("gp",0)] if not earned.is_empty() else ""))

func _open_map() -> void:
	if not _world_panel_available() and (not _ae4_travel_allowed() or ae4_layer=="legacy" or cloud_busy or battle_live or photo_active or is_instance_valid(modal)): return
	orbit_drag=false
	if is_instance_valid(room):
		var plan: Dictionary=room.get("plan")
		if plan.is_empty(): return
		modal=MAP.new()
		_add_overlay_child(modal)
		var p: Vector3=room.to_local(player.position)
		modal.call("configure_interior",Vector2(p.x,p.z),plan)
		modal.connect("closed",func(): modal=null)
		return
	modal=MAP.new()
	_add_overlay_child(modal)
	var points: Array[Dictionary] = []
	for entry in npc_entries:
		var person: Dictionary=entry["data"]
		if person.has("loreAct") and (int(person["loreAct"])!=QUEST_RULES.chapter(catalog,character_snapshot.get("state",{})) or not LORE.visible(catalog,character_snapshot.get("state",{}),str(person.get("gate","alderwick")))): continue
		if SILAS.identity(person) and not silas_met and not preload("res://game_progress.gd").valid(character_snapshot.get("state",{}),preload("res://game_catalog.gd").RDR2): continue
		points.append({"name":str(person.get("name","NPC")),"point":entry["point"]})
	modal.call("configure",Vector2(player.position.x,player.position.z),spots,points,waypoint,source_map,character_snapshot,inspected,bookmarks,waypoint_route,waypoint_title,ae4_layer)
	modal.connect("closed",func(): modal=null)
	var map_panel: Control=modal
	modal.connect("waypoint_set",func(point: Variant):
		waypoint_title=str(map_panel.get("route_name")).left(48) if point is Vector2 else ""
		_set_waypoint(point)
		if point is Vector2 and is_instance_valid(map_panel): map_panel.call("set_world_route",waypoint_route))
	modal.connect("bookmarks_changed",_update_bookmarks)

func _set_waypoint(point: Variant) -> void:
	ae11_goal_layer=AE11.goal_layer(source_map,point) if point is Vector2 and AE11.available(source_map) else ""
	waypoint=point
	if not point is Vector2: waypoint_title=""
	minimap_clock=1.0
	waypoint_route.clear()
	route_index=1
	route_clock=1.0
	route_origin=Vector2(INF,INF)
	route_checked_from=Vector2.INF
	route_checked_index=-1
	route_segment_clear=false
	if is_instance_valid(route_marker): route_marker.queue_free()
	route_marker=null
	if is_instance_valid(marker):
		marker.queue_free()
		marker=null
	if point is Vector2:
		marker=Label3D.new()
		marker.text="◆"
		marker.font_size=54
		marker.pixel_size=0.016
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.modulate=Color("#efc76d")
		add_child(marker)
		var altitude: float=_walk_height(point)
		if ae11_goal_layer=="annex":
			var pose: Dictionary=source_map.get("infrastructure").call("layer_pose","annex",point)
			if pose.is_empty(): return
			altitude=float(pose.position.y)
		marker.position=Vector3(point.x,altitude+1.2,point.y)
		marker.visible=not is_instance_valid(room)
		if is_instance_valid(source_map) and not is_instance_valid(room): _refresh_world_route(Vector2(player.position.x,player.position.z))

func _refresh_world_route(here: Vector2) -> void:
	if not waypoint is Vector2 or not is_instance_valid(source_map) or is_instance_valid(room): return
	if AE11.available(source_map) and (ae4_layer!="legacy" or ae11_goal_layer=="annex"):
		var atlas: RefCounted=source_map.get("annex_atlas")
		if atlas.get("tile_bounds").is_empty(): atlas.call("configure",source_map)
		var began: int=Time.get_ticks_usec()
		waypoint_route=atlas.call("route",here,ae4_layer,waypoint,ae11_goal_layer if not ae11_goal_layer.is_empty() else "legacy")
		ae15_route_ms=float(Time.get_ticks_usec()-began)/1000.0
		ae15_route_suffix.resize(waypoint_route.size())
		if not ae15_route_suffix.is_empty():
			ae15_route_suffix[-1]=0.0
			for i in range(waypoint_route.size()-2,-1,-1):
				ae15_route_suffix[i]=ae15_route_suffix[i+1]+waypoint_route[i].distance_to(waypoint_route[i+1])
	else:
		waypoint_route=source_map.call("route",here,waypoint)
	route_index=1
	route_origin=here
	route_gate_key=str(source_map.get("navigation_key"))
	route_clock=0.0
	route_checked_from=here
	route_checked_index=route_index
	route_segment_clear=waypoint_route.size()>1

func _update_waypoint_route(here: Vector2,dt: float) -> void:
	if not waypoint is Vector2:
		waypoint_label.text=""
		return
	if AE11.available(source_map) and (ae4_layer!="legacy" or ae11_goal_layer=="annex"):
		_update_ae11_waypoint(here,dt)
		return
	var distance: float=here.distance_to(waypoint)
	if distance<0.7:
		_notice("Waypoint reached"+(" · "+waypoint_title if not waypoint_title.is_empty() else ""))
		_set_waypoint(null)
		waypoint_label.text=""
		return
	if not is_instance_valid(source_map):
		waypoint_label.text="◆ Waypoint · "+str(roundi(distance))+" m"
		return
	route_clock+=dt
	if route_gate_key!=str(source_map.get("navigation_key")):
		_refresh_world_route(here)
	while route_index<waypoint_route.size()-1 and here.distance_to(waypoint_route[route_index])<0.85: route_index+=1
	# Don't sample a long collision segment every frame while stationary.
	if route_checked_index!=route_index or not route_checked_from.is_finite() or here.distance_to(route_checked_from)>=0.35:
		route_checks+=1
		route_checked_from=here
		route_checked_index=route_index
		route_segment_clear=route_index<waypoint_route.size() and bool(source_map.call("_route_clear",here,waypoint_route[route_index]))
	if route_clock>=1.0 and not route_segment_clear and here.distance_to(route_origin)>1.5:
		_refresh_world_route(here)
	if waypoint_route.size()<2 or route_index>=waypoint_route.size() or not route_segment_clear:
		waypoint_label.text="◆ Waypoint · no accessible route"
		if is_instance_valid(route_marker): route_marker.hide()
		return
	var next: Vector2=waypoint_route[route_index]
	var total: float=here.distance_to(next)
	for i in range(route_index+1,waypoint_route.size()): total+=waypoint_route[i-1].distance_to(waypoint_route[i])
	waypoint_label.text="◆ "+(waypoint_title+" · " if not waypoint_title.is_empty() else "Walkable route · ")+str(roundi(total))+" m remaining"
	if not is_instance_valid(route_marker):
		route_marker=Label3D.new()
		route_marker.text="◇"
		route_marker.font_size=42
		route_marker.pixel_size=0.014
		route_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		route_marker.modulate=Color("#bde4b5")
		add_child(route_marker)
	route_marker.visible=next.distance_to(waypoint)>0.8
	route_marker.position=Vector3(next.x,_walk_height(next)+0.8,next.y)

func _talk_to_npc() -> void:
	if not _world_panel_available(): return
	var npc: Dictionary = _nearest_npc()
	if npc.is_empty(): return
	var data: Dictionary = npc["data"]
	if is_instance_valid(npc.get("rig")): npc["rig"].call("npc_activity","talk")
	if data.has("roadward"):
		_talk_to_roadward(data)
		return
	if preload("res://lantern_archivist.gd").identity(data):
		_talk_to_archivist(data)
		return
	if SILAS.identity(data):
		_talk_to_silas(data)
		return
	var ui=preload("res://interface_style.gd")
	var dialog := PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-340
	dialog.offset_right=340
	dialog.offset_top=-270
	dialog.offset_bottom=270
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",12)
	scroll.add_child(stack)
	ui.section(stack,"Conversation")
	ui.heading(stack,str(data.get("name","Villager")),str(data.get("role","")))
	var spoken: VBoxContainer=ui.card(stack)
	var speech := Label.new()
	speech.text=str(data.get("intro",""))
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size",17)
	spoken.add_child(speech)
	var state: Dictionary=character_snapshot.get("state",{})
	var hub: String=str(data.get("id",data.get("hub","")))
	if hub=="veiled-archive" and not practice_mode and str(state.get("name","")).to_lower()==preload("res://veiled_archive_catalog.gd").OWNER:
		var dossier: Dictionary=preload("res://veiled_archive_dossier.gd").view(state)
		if not dossier.is_empty():
			var dossier_button:=Button.new()
			dossier_button.text="Read private investigation dossier"
			stack.add_child(dossier_button)
			var dossier_card: VBoxContainer=ui.card(stack,ui.GOLD,true)
			dossier_card.hide()
			ui.section(dossier_card,"Veiled Archive · private evidence ledger")
			ui.label(dossier_card,"Read-only shared save. Edit in the mobile companion.",14,ui.MUTED)
			for observation in dossier["notes"]:
				ui.section(dossier_card,str(observation["quest"]))
				var note_label:=Label.new()
				note_label.text=str(observation["body"])
				note_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				dossier_card.add_child(note_label)
			for claim in dossier["claims"]:
				ui.section(dossier_card,str(claim["classification"])+" · "+str(claim["quest"]))
				var claim_label:=Label.new()
				claim_label.text=str(claim["claim"])+"\n"+str(claim["reference"])+"\n"+str(claim["reasoning"])
				claim_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				dossier_card.add_child(claim_label)
			if not str(dossier["conclusion"]).is_empty():
				ui.section(dossier_card,"Final assessment")
				var conclusion_label:=Label.new()
				conclusion_label.text=str(dossier["conclusion"])
				conclusion_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				dossier_card.add_child(conclusion_label)
			if dossier["notes"].is_empty() and dossier["claims"].is_empty() and str(dossier["conclusion"]).is_empty():
				ui.label(dossier_card,"No private entries yet.",14,ui.MUTED)
			var submitted: Array=preload("res://veiled_archive_dossier.gd").submissions(state)
			ui.section(dossier_card,"Submitted investigations")
			ui.label(dossier_card,"Submit and complete these assignments in the mobile companion.",14,ui.MUTED)
			for entry in submitted:
				var entry_label:=Label.new()
				entry_label.text="%s · %s · %s · %d/3 objectives" % [entry["title"],entry["type"],entry["status"],entry["completed"]]
				entry_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				dossier_card.add_child(entry_label)
			if submitted.is_empty():
				ui.label(dossier_card,"No submitted investigations yet.",14,ui.MUTED)
			var knowledge: Dictionary=preload("res://veiled_archive_dossier.gd").graph_summary(state)
			if not knowledge.is_empty():
				ui.section(dossier_card,"Knowledge graph")
				ui.label(dossier_card,"%d personal concepts · %d saved connections" % [knowledge["concepts"].size(),knowledge["saved_links"]],14,ui.MUTED)
				for title in knowledge["concepts"]:
					var concept_label:=Label.new()
					concept_label.text=title
					concept_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
					dossier_card.add_child(concept_label)
				ui.label(dossier_card,"Explore and edit the interactive graph in the mobile companion.",14,ui.MUTED)
			dossier_button.pressed.connect(func(): dossier_card.visible=not dossier_card.visible)
	_add_incident_conversation(stack,hub)
	_add_festival_action(stack,hub,false)
	_add_phenomenon_action(stack,hub,false)
	var frontier_referral: String=preload("res://frontier_connections.gd").referral(catalog,state,hub,int(Time.get_unix_time_from_system()))
	if not frontier_referral.is_empty():
		var frontier_card: VBoxContainer=ui.card(stack)
		ui.section(frontier_card,"Historical leads")
		var frontier_text:=Label.new()
		frontier_text.text=frontier_referral
		frontier_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		frontier_card.add_child(frontier_text)
	if hub in ["fox-fig","original-6"]:
		var incident_rumor: String=INCIDENTS.rumor(catalog,state,int(Time.get_unix_time_from_system()))
		if not incident_rumor.is_empty():
			var rumor_card: VBoxContainer=ui.card(stack)
			ui.section(rumor_card,"News from the roads")
			var rumor_text:=Label.new()
			rumor_text.text=incident_rumor
			rumor_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			rumor_card.add_child(rumor_text)
	var visiting: bool=bool(data.get("tavern_guest",false))
	var tavern=preload("res://tavern_rules.gd")
	if visiting:
		speech.text=tavern.guest_line(catalog,state,hub)
	elif hub=="fox-fig" and is_instance_valid(room):
		var now: int=int(Time.get_unix_time_from_system())
		var schedule: Dictionary=tavern.schedule(now)
		speech.text=tavern.GREETINGS[schedule["period"]]+"\n\nWhispers by the hearth: "+tavern.rumour(state,now)
	var offers: Array=QUEST_RULES.hub_offers(catalog,state,hub,str(data.get("quest","")),visiting)
	var offered_names: Dictionary={}
	var sublime=preload("res://sublime_catalog.gd")
	var assignment: VBoxContainer=ui.card(stack,ui.GOLD,true)
	ui.section(assignment,"Quests")
	ui.label(assignment,"Reputation: "+str(QUEST_RULES.hub_reputation(catalog,state,hub))+" completed assignments",14,ui.MUTED)
	if not visiting:
		for entry in catalog.get("questSites",[]):
			if entry.get("hub")!=hub or int(entry.get("minHubRep",0))<=0: continue
			var required: int=int(entry["minHubRep"])
			var candidate: String=str(entry.get("q",""))
			if not QUEST_RULES.known(state,candidate) and not preload("res://game_rules.gd").done(catalog,state,candidate) and QUEST_RULES.hub_reputation(catalog,state,hub,candidate)<required:
				ui.label(assignment,candidate+" · Unlocks after "+str(required)+" completed assignments here",13,ui.MUTED)
	ui.label(assignment,"Choose any available assignment. You can pursue several quests at once.",14,ui.MUTED)
	var presentation=preload("res://adventure_dialogue.gd")
	var presented: Array=presentation.offers(catalog,state,offers,"All","")
	for offer in offers: offered_names[offer["name"]]=true
	var filter:=OptionButton.new()
	for option in presentation.STATUSES: filter.add_item(option)
	if offers.filter(func(offer: Dictionary): return offer["status"]!="completed").is_empty(): filter.select(4)
	assignment.add_child(filter)
	var search:=LineEdit.new()
	search.placeholder_text="Find an assignment, activity or environment"
	assignment.add_child(search)
	var navigation:=HBoxContainer.new()
	assignment.add_child(navigation)
	var back:=Button.new()
	back.text="Previous"
	navigation.add_child(back)
	var counter: Label=ui.label(navigation,"",13,ui.MUTED)
	counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var forward:=Button.new()
	forward.text="Next"
	navigation.add_child(forward)
	var results:=VBoxContainer.new()
	results.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	assignment.add_child(results)
	var page: Array=[0]
	var render:=func():
		for child in results.get_children():
			results.remove_child(child)
			child.queue_free()
		var matches: Array=presentation.filtered(presented,filter.get_item_text(filter.selected),search.text)
		var last: int=maxi(0,ceili(float(matches.size())/float(presentation.PAGE_SIZE))-1)
		page[0]=clampi(int(page[0]),0,last)
		counter.text="%d assignments · %d / %d" % [matches.size(),int(page[0])+1,last+1]
		back.disabled=int(page[0])==0
		forward.disabled=int(page[0])>=last
		if matches.is_empty(): ui.label(results,"No matching assignments.",15,ui.MUTED)
		for offer in matches.slice(int(page[0])*presentation.PAGE_SIZE,(int(page[0])+1)*presentation.PAGE_SIZE):
			var name: String=offer["name"]
			var status: String=offer["status"]
			var card: VBoxContainer=ui.card(results)
			ui.section(card,name)
			if not str(offer["environment"]).is_empty():
				var context: String="%s · %s · %d min total" % [offer["environment"],offer["activity"],offer["minutes"]]
				if offer["secret"]: context="Discovered secret · "+context
				ui.label(card,context,13,ui.GOLD)
			var description: String=offer["description"]
			if hub=="mind" and not visiting and name==sublime.NAME:
				var dialogue: String=sublime.dialogue(state)
				if not dialogue.is_empty(): description=dialogue
				if status=="completed" and sublime.earned(state): description=sublime.FINALE
			if not description.is_empty():
				var detail:=Label.new()
				detail.text=description
				detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				card.add_child(detail)
			if not str(offer["environment"]).is_empty() and not str(offer["reward"]).is_empty():
				ui.label(card,"Keepsake: "+str(offer["reward"]),13,ui.MUTED)
			var button:=Button.new()
			button.text="Accept quest" if status=="available" else ("Continue quest" if status=="in_progress" else "Revisit completed quest")
			if state.get("trackedQuest")==name and status=="in_progress": button.text+=" · Tracked"
			button.disabled=status=="available" and not _can_progress()
			card.add_child(button)
			button.pressed.connect(func(): await _accept_npc_quest(name,not visiting))
	var reset:=func():
		page[0]=0
		render.call()
	filter.item_selected.connect(func(_index: int): reset.call())
	search.text_changed.connect(func(_query: String): reset.call())
	back.pressed.connect(func(): page[0]=int(page[0])-1; render.call())
	forward.pressed.connect(func(): page[0]=int(page[0])+1; render.call())
	render.call()
	var notice := Label.new()
	notice.text="Practice only. No changes will reach the cloud." if practice_mode else "Progress saved to your cloud account." if _can_progress() else "Preview only. Enable cloud play from Account to record progress."
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color",ui.MUTED)
	notice.add_theme_font_size_override("font_size",13)
	stack.add_child(notice)
	if not str(data.get("merchant","")).is_empty() or hub.begins_with("merchant-"):
		var trade:=Button.new()
		trade.text="Browse merchant stock"
		stack.add_child(trade)
		var gate: String=str(data.get("gate","alderwick"))
		trade.pressed.connect(func():
			_close_modal()
			_open_journal("Inventory")
			if is_instance_valid(modal):
				modal.get("economy_panel").call("open_merchant",gate))
	if data.has("loreAct") and _can_progress():
		var account:=Button.new()
		account.text="Recover traveller account"
		stack.add_child(account)
		account.pressed.connect(func():
			_close_modal()
			await _practice_command({"kind":"lore_traveller","id":str(int(data["loreAct"])),"_revision":character_snapshot.get("revision")})
			_open_journal("Lore"))
	if hub=="fox-fig" and not visiting and is_instance_valid(room):
		var adventure_board:=Button.new()
		adventure_board.text="Browse Alderwick adventure board"
		stack.add_child(adventure_board)
		adventure_board.pressed.connect(func():
			_close_modal()
			_open_journal("Adventures"))
		for errand in tavern.ERRANDS:
			if offered_names.has(errand): continue
			var site: Dictionary=QUEST_RULES.site(catalog,errand)
			if not QUEST_RULES.visible(catalog,state,site) or not QUEST_RULES.active(catalog,state,site): continue
			var task:=Button.new()
			task.text=errand
			stack.add_child(task)
			task.pressed.connect(func():
				_close_modal()
				if _can_progress() and not QUEST_RULES.known(character_snapshot.get("state",{}),errand):
					await _practice_command({"kind":"discover","quest":errand,"_revision":character_snapshot.get("revision")})
				_open_journal("Quests",errand))
		var daily_board:=Button.new()
		daily_board.text="Today’s village favours · same daily board"
		stack.add_child(daily_board)
		daily_board.pressed.connect(func(): _close_modal();_open_journal("Daily"))
	if hub=="steward":
		var home_button:=Button.new()
		home_button.text="Manage cottage"
		stack.add_child(home_button)
		home_button.pressed.connect(func(): _close_modal(); _open_journal("Cottage"))
		var daily := Button.new()
		daily.text="View daily commissions"
		stack.add_child(daily)
		daily.pressed.connect(func(): _close_modal(); _open_journal("Daily"))
	var close := Button.new()
	close.text="Leave"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _add_phenomenon_action(stack: VBoxContainer,source: String,site: bool) -> void:
	var state: Dictionary=character_snapshot.get("state",{})
	if not PHENOMENON.available(catalog,state,int(Time.get_unix_time_from_system())): return
	var step: int=PHENOMENON.stage(state)
	var ui=preload("res://interface_style.gd")
	if source=="fox-fig" and not site and step<PHENOMENON.STEPS.size():
		ui.label(stack,"Distant Lights · Lyra at the star watch has been recording unusual observations.",14,ui.MUTED)
	if step>=PHENOMENON.STEPS.size(): return
	var row: Array=PHENOMENON.STEPS[step]
	if source!=row[1] or site!=(row[0]=="inspect"): return
	var card: VBoxContainer=ui.card(stack,ui.GOLD)
	ui.section(card,PHENOMENON.TITLE)
	var line:=Label.new()
	line.text=row[3]
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(line)
	var button:=Button.new()
	button.text=row[2]
	button.disabled=not _can_progress()
	card.add_child(button)
	var action: String=row[0]
	var revision: String=str(character_snapshot.get("revision",""))
	button.pressed.connect(func():
		if not _can_progress() or revision!=str(character_snapshot.get("revision","")): return
		if site:
			if _nearest_curiosity().get("id")!=source: return
		else:
			var nearby: Dictionary=_nearest_npc()
			if nearby.is_empty(): return
			var person: Dictionary=nearby["data"]
			if str(person.get("id",person.get("hub","")))!=source: return
		_close_modal()
		await _practice_command({"kind":"phenomenon","action":action,"source":source,"_revision":revision,"_tab":"World"})
		if _world_panel_available(): _open_journal("World"))

func _add_festival_action(stack: VBoxContainer,source: String,site: bool) -> void:
	var state: Dictionary=character_snapshot.get("state",{})
	if not FESTIVAL.available(catalog,state,int(Time.get_unix_time_from_system())): return
	var step: int=FESTIVAL.stage(state)
	var ui=preload("res://interface_style.gd")
	if step>=FESTIVAL.STEPS.size():
		if source=="fox-fig" and not site: ui.label(stack,"Lantern Gathering · tradition remembered.",14,ui.MUTED)
		return
	var row: Array=FESTIVAL.STEPS[step]
	if source!=row[1] or site!=(row[0]=="inspect"): return
	var card: VBoxContainer=ui.card(stack,ui.GOLD)
	ui.section(card,FESTIVAL.TITLE)
	var line:=Label.new()
	line.text=row[3]
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(line)
	var button:=Button.new()
	button.text=row[2]
	button.disabled=not _can_progress()
	card.add_child(button)
	var action: String=row[0]
	var revision: String=str(character_snapshot.get("revision",""))
	button.pressed.connect(func():
		if not _can_progress() or revision!=str(character_snapshot.get("revision","")): return
		if site:
			if _nearest_curiosity().get("id")!=source: return
		else:
			var nearby: Dictionary=_nearest_npc()
			if nearby.is_empty(): return
			var person: Dictionary=nearby["data"]
			if str(person.get("id",person.get("hub","")))!=source: return
		_close_modal()
		await _practice_command({"kind":"festival","action":action,"source":source,"_revision":revision,"_tab":"World"})
		if _world_panel_available(): _open_journal("World"))

func _add_incident_conversation(stack: VBoxContainer,hub: String) -> void:
	var ui=preload("res://interface_style.gd")
	var state: Dictionary=character_snapshot.get("state",{})
	for incident in INCIDENTS.for_witness(catalog,state,hub,int(Time.get_unix_time_from_system())):
		var id: String=incident["id"]
		var step: int=INCIDENTS.stage(state,id)
		var card: VBoxContainer=ui.card(stack,ui.GOLD)
		ui.section(card,"Roadside Whispers")
		ui.label(card,incident["name"],18,ui.GOLD)
		var text:=Label.new()
		text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		text.text=incident["intro"] if step==0 else incident["hints"][step-1] if step in [1,2] else "You have both accounts. Let us put the evidence together." if step==3 else incident["ending"]
		card.add_child(text)
		if step not in [0,3]: continue
		var button:=Button.new()
		button.text="Investigate" if step==0 else "Present evidence"
		button.disabled=not _can_progress()
		card.add_child(button)
		var action: String="accept" if step==0 else "resolve"
		var revision: String=str(character_snapshot.get("revision",""))
		button.pressed.connect(func():
			if not _can_progress() or revision!=str(character_snapshot.get("revision","")): return
			var nearby: Dictionary=_nearest_npc()
			if nearby.is_empty(): return
			var person: Dictionary=nearby["data"]
			if str(person.get("id",person.get("hub","")))!=hub: return
			_close_modal()
			await _practice_command({"kind":"incident","id":id,"action":action,"source":hub,"_revision":revision,"_tab":"World"})
			if _world_panel_available(): _talk_to_npc())

func _add_incident_evidence(stack: VBoxContainer,site: String) -> void:
	var ui=preload("res://interface_style.gd")
	var state: Dictionary=character_snapshot.get("state",{})
	for incident in INCIDENTS.at_site(catalog,state,site,int(Time.get_unix_time_from_system())):
		var id: String=incident["id"]
		var step: int=INCIDENTS.stage(state,id)
		var card: VBoxContainer=ui.card(stack,ui.GOLD)
		ui.section(card,incident["name"]+" · Evidence")
		var text:=Label.new()
		text.text=incident["evidence"][step-1]
		text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		card.add_child(text)
		var button:=Button.new()
		button.text="Record evidence"
		button.disabled=not _can_progress()
		card.add_child(button)
		var revision: String=str(character_snapshot.get("revision",""))
		button.pressed.connect(func():
			if not _can_progress() or revision!=str(character_snapshot.get("revision","")) or _nearest_curiosity().get("id")!=site: return
			_close_modal()
			await _practice_command({"kind":"incident","id":id,"action":"inspect","source":site,"_revision":revision,"_tab":"World"})
			if _world_panel_available(): _open_journal("World"))

func _talk_to_roadward(data: Dictionary) -> void:
	var occurrence: Dictionary=ROADWARD.active(int(Time.get_unix_time_from_system()))
	if occurrence.is_empty() or data.get("roadward")!=occurrence["key"]:
		_notice("The caravan has departed.")
		_refresh_roadward()
		return
	var ui=preload("res://interface_style.gd")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-340
	dialog.offset_right=340
	dialog.offset_top=-280
	dialog.offset_bottom=280
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",10)
	scroll.add_child(stack)
	ui.heading(stack,"Rowan Vale","The Roadward Visit · Travelling merchant")
	var greeting:=Label.new()
	greeting.text="I carry things worth carrying. Have a look; next week the cart may hold something different."
	greeting.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(greeting)
	ui.label(stack,"Departs "+preload("res://world_event_calendar.gd").utc(occurrence["end"]),13,ui.MUTED)
	var state: Dictionary=character_snapshot.get("state",{})
	ui.label(stack,"Purse: "+str(int(state.get("coins",0)))+" gp",16,ui.GOLD)
	for entry in ROADWARD.stock(catalog,occurrence):
		var offer: Dictionary=ROADWARD.offer(catalog,state,occurrence,entry)
		var card: VBoxContainer=ui.card(stack)
		ui.label(card,offer["name"],17,ui.GOLD)
		var detail: String="%d gp" % offer["cost"]
		if not str(entry["skill"]).is_empty(): detail+=" · "+str(entry["skill"])+" "+str(entry["level"])
		ui.label(card,detail,14,ui.MUTED)
		var button:=Button.new()
		button.text="Buy" if offer["allowed"] else "Requirements or funds not met"
		button.disabled=not offer["allowed"] or not _can_progress()
		card.add_child(button)
		var name: String=offer["name"]
		var key: String=occurrence["key"]
		var revision: String=str(character_snapshot.get("revision",""))
		button.pressed.connect(func():
			if not _can_progress() or revision!=str(character_snapshot.get("revision","")): return
			var nearby: Dictionary=_nearest_npc()
			if nearby.is_empty() or nearby["data"].get("roadward")!=key: return
			_close_modal()
			await _practice_command({"kind":"roadward_buy","item":name,"occurrence":key,"_revision":revision,"_tab":"World"})
			if _world_panel_available(): _talk_to_npc())
	var rumor: VBoxContainer=ui.card(stack)
	ui.section(rumor,"News from the road")
	var line:=Label.new()
	line.text=ROADWARD.rumor(occurrence)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	rumor.add_child(line)
	ui.label(stack,"Ordinary trade rules apply. Stock also exists at its regular merchants; no XP or exclusive rewards.",13,ui.MUTED)
	var close:=Button.new()
	close.text="Leave"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _talk_to_silas(data: Dictionary) -> void:
	silas_met=true
	var ui=preload("res://interface_style.gd")
	var gc=preload("res://game_catalog.gd")
	var conversation: Dictionary=SILAS.conversation(character_snapshot.get("state",{}),is_instance_valid(source_map) and bool(source_map.get("wayfarer_installed")))
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-320
	dialog.offset_right=320
	dialog.offset_top=-280
	dialog.offset_bottom=280
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",10)
	scroll.add_child(stack)
	ui.section(stack,"Gaming Chronicles")
	var header:=HBoxContainer.new()
	stack.add_child(header)
	var portrait:=TextureRect.new()
	portrait.texture=preload("res://assets/hud/silas-portrait.svg")
	portrait.custom_minimum_size=Vector2(88,100)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(portrait)
	var title_box:=VBoxContainer.new()
	title_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	ui.heading(title_box,str(data["name"]),str(data["role"]))
	var spoken: VBoxContainer=ui.card(stack)
	var speech:=Label.new()
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.text=conversation["speech"]
	spoken.add_child(speech)
	var offer: VBoxContainer=ui.card(stack,ui.GOLD,true)
	ui.section(offer,"The Last Frontier")
	var objective:=Label.new()
	objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective.text=str(conversation["assignment"])+"\n"+str(conversation["status"])
	offer.add_child(objective)
	var notice:=Label.new()
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color",ui.MUTED)
	notice.text="Practice progress is discarded on exit." if practice_mode else ("Progress is recorded in your account." if _can_progress() else "Enable cloud play to record progress.")
	stack.add_child(notice)
	if conversation["mode"]=="offer":
		var choice:=OptionButton.new()
		choice.add_item("Begin from Chapter 1",0)
		var route: Dictionary=gc.route(gc.RDR2)
		for i in range(1,route["steps"].size()):
			choice.add_item("Resume after "+str(route["steps"][i-1]["label"])+" (no earlier XP)",i)
		offer.add_child(choice)
		var confirm:=CheckBox.new()
		confirm.text="I confirm the selected earlier chapters are complete."
		confirm.visible=false
		offer.add_child(confirm)
		var start:=Button.new()
		start.text="Accept The Last Frontier"
		start.disabled=not _can_progress()
		offer.add_child(start)
		choice.item_selected.connect(func(index: int):
			confirm.visible=index>0
			confirm.button_pressed=false
			start.disabled=not _can_progress() or index>0)
		confirm.toggled.connect(func(checked: bool): start.disabled=not _can_progress() or (choice.selected>0 and not checked))
		start.pressed.connect(func():
			if choice.selected>0 and not confirm.button_pressed: return
			await _silas_command({"kind":"game_accept","route":gc.RDR2,"archived":choice.selected,"confirm_archive":confirm.button_pressed},data))
	elif conversation["mode"]=="active":
		var current: Dictionary=conversation["current"]
		var story: Dictionary=current.get("story",{})
		if not story.is_empty():
			var prompt:=Label.new()
			prompt.text=story["intro"]
			prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			offer.add_child(prompt)
			var reveal:=CheckBox.new()
			reveal.text="Show optional mission landmarks (current chapter titles)"
			offer.add_child(reveal)
			var landmarks:=VBoxContainer.new()
			landmarks.visible=false
			offer.add_child(landmarks)
			reveal.toggled.connect(func(checked: bool): landmarks.visible=checked)
			var hint:=Label.new()
			hint.text="Optional, any order. Record only missions already completed. No XP or gold."
			hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			landmarks.add_child(hint)
			for marker in story.get("markers",[]):
				var button:=Button.new()
				button.text=("Recorded: " if marker["recorded"] else "Confirm: ")+str(marker["title"])
				button.disabled=marker["recorded"] or not _can_progress()
				landmarks.add_child(button)
				var marker_id: String=marker["id"]
				button.pressed.connect(func(): await _silas_command({"kind":"game_checkpoint","route":gc.RDR2,"step":current["id"],"marker":marker_id},data))
		var budget: Dictionary=current["reward"]
		var reward_label:=Label.new()
		reward_label.text="%d XP · %d gp · %d QP" % [int(budget["xp"]["Ranged"])+int(budget["xp"]["Agility"])+int(budget["xp"]["Thieving"]),budget["gp"],budget["qp"]]
		offer.add_child(reward_label)
		var confirm:=CheckBox.new()
		confirm.text="I have completed this chapter in RDR2."
		offer.add_child(confirm)
		var complete:=Button.new()
		complete.text="Record completed chapter"
		complete.disabled=true
		offer.add_child(complete)
		confirm.toggled.connect(func(checked: bool): complete.disabled=not checked or not _can_progress())
		complete.pressed.connect(func():
			if not confirm.button_pressed: return
			await _silas_command({"kind":"game_complete","route":gc.RDR2,"step":current["id"]},data))
	if conversation["mode"] in ["active","finished"]:
		var journal_button:=Button.new()
		journal_button.text="Open Gaming Chronicles"
		stack.add_child(journal_button)
		journal_button.pressed.connect(func(): _close_modal(); _open_journal("Quests",str(gc.route(gc.RDR2)["quest"])))
	for topic in conversation["topics"]:
		var button:=Button.new()
		button.text=topic["label"]
		stack.add_child(button)
		var line: String=topic["text"]
		button.pressed.connect(func(): speech.text=line)
	var close:=Button.new()
	close.text="Leave"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _silas_command(command: Dictionary,data: Dictionary) -> void:
	if not _can_progress(): return
	command["_revision"]=character_snapshot.get("revision")
	_close_modal()
	await _practice_command(command)
	if _world_panel_available(): _talk_to_silas(data)

func _talk_to_archivist(data: Dictionary) -> void:
	var ui=preload("res://interface_style.gd")
	var state: Dictionary=character_snapshot.get("state",{})
	var media=preload("res://media_quest.gd")
	var conversation: Dictionary=preload("res://lantern_archivist.gd").conversation(str(state.get("name","")),media.record(state))
	if media.present(state) and not media.valid_record(state):
		conversation={"speech":"The archive record is damaged. I will not overwrite it.","assignment":"","status":"Record unavailable","topics":[]}
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-320
	dialog.offset_right=320
	dialog.offset_top=-260
	dialog.offset_bottom=260
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",10)
	scroll.add_child(stack)
	ui.section(stack,"The Lantern Archive")
	ui.heading(stack,str(data["name"]),str(data["role"]))
	var spoken: VBoxContainer=ui.card(stack)
	var speech:=Label.new()
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.text=str(conversation["speech"])
	spoken.add_child(speech)
	var offer: VBoxContainer=ui.card(stack,ui.GOLD,true)
	ui.section(offer,"The Scarlet Archive")
	var objective:=Label.new()
	objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective.text=str(conversation["assignment"])+"\n"+str(conversation["status"]) if not str(conversation["assignment"]).is_empty() else str(conversation["status"])
	offer.add_child(objective)
	var notice:=Label.new()
	notice.text="Progress is recorded in your account." if _can_progress() and not practice_mode else "Practice progress is discarded on exit." if practice_mode else "Enable cloud play to record viewing progress."
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color",ui.MUTED)
	stack.add_child(notice)
	if media.present(state):
		var journal_button:=Button.new()
		journal_button.text="Open The Scarlet Archive"
		stack.add_child(journal_button)
		journal_button.pressed.connect(func(): _close_modal(); _open_journal("Quests",media.NAME))
	else:
		var checkpoint: String=preload("res://media_catalog.gd").suggested_checkpoint(str(state.get("name","")),media.ROUTE)
		if not checkpoint.is_empty():
			var resume:=Button.new()
			resume.text="Accept · resume after S4E11 (no retrospective rewards)"
			resume.disabled=not _can_progress()
			stack.add_child(resume)
			resume.pressed.connect(func(): await _accept_media(checkpoint))
		var start:=Button.new()
		start.text="Accept · begin from episode one"
		start.disabled=not _can_progress()
		stack.add_child(start)
		start.pressed.connect(func(): await _accept_media(""))
	for topic in conversation["topics"]:
		var button:=Button.new()
		button.text=str(topic["label"])
		stack.add_child(button)
		var line: String=str(topic["text"])
		button.pressed.connect(func(): speech.text=line)
	var close:=Button.new()
	close.text="Leave"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _accept_media(checkpoint: String) -> void:
	if not _can_progress(): return
	var media=preload("res://media_quest.gd")
	_close_modal()
	await _practice_command({"kind":"media_accept","route":media.ROUTE,"checkpoint":checkpoint,"_revision":character_snapshot.get("revision"),"_tab":"Quests","_quest":media.NAME})
	if media.present(character_snapshot.get("state",{})): _open_journal("Quests",media.NAME)

func _accept_npc_quest(quest: String,eligible: bool) -> void:
	if cloud_busy: return
	_close_modal()
	var current: Dictionary=character_snapshot.get("state",{})
	if not quest.is_empty() and eligible and not QUEST_RULES.known(current,quest):
		if QUEST_RULES.locked(catalog,current,quest):
			_notice("Complete the quest prerequisites first.")
			return
		if not _can_progress():
			_notice("Enable account saving to discover this quest.")
			return
		await _practice_command({"kind":"discover","quest":quest,"_revision":character_snapshot.get("revision"),"_tab":"Quests","_quest":quest})
		if not QUEST_RULES.known(character_snapshot.get("state",{}),quest):
			_notice("Quest was not recorded. Check its prerequisites or cloud save status.")
			return
	_open_journal("Quests",quest)

func _toggle_photo() -> void:
	if ae4_layer!="legacy" or battle!=null or is_instance_valid(modal): return
	if photo_active:
		photo_active=false
		if is_instance_valid(photo_panel): photo_panel.queue_free()
		photo_panel=null
		if is_instance_valid(photo_guides):
			photo_guides.hide()
			photo_guides.queue_free()
		photo_guides=null
		photo_pan=Vector2.ZERO
		photo_height=0.90
		atmosphere.set("photo_look","")
		hud_root.show()
		camera.fov=float(photo_previous.get("fov",camera.fov))
		atmosphere.set("photo_exposure",float(photo_previous.get("exposure",1.0)))
		atmosphere.set("time_mode",photo_previous.get("time","day"))
		atmosphere.set("weather",photo_previous.get("weather","clear"))
		pitch=float(photo_previous.get("pitch",pitch))
		zoom_target=float(photo_previous.get("zoom",zoom_target))
		yaw=float(photo_previous.get("yaw",yaw))
		zoom=zoom_target
		_refresh_first_mask()
		_sync_perspective_mouse()
		_update_camera(1.0)
		return
	if not is_instance_valid(atmosphere) or not is_instance_valid(camera): return
	photo_active=true
	_refresh_first_mask()
	_sync_perspective_mouse()
	if bool(perspective["first"]): camera.fov=52.0
	if is_instance_valid(level_up_fx): level_up_fx.call("cancel")
	orbit_drag=false
	photo_previous={"fov":camera.fov,"time":atmosphere.get("time_mode"),"weather":atmosphere.get("weather"),"pitch":pitch,"zoom":zoom_target,"yaw":yaw,"exposure":atmosphere.get("photo_exposure")}
	velocity_flat=Vector2.ZERO
	hud_root.hide()
	photo_pan=Vector2.ZERO
	photo_height=0.90
	photo_guides=preload("res://photo_guides.gd").new()
	_add_overlay_child(photo_guides)
	photo_guides.hide()
	var panel:=PanelContainer.new()
	panel.position=Vector2(16,16)
	panel.size=Vector2(306,minf(630.0,get_viewport().get_visible_rect().size.y-32.0))
	_add_overlay_child(panel)
	photo_panel=panel
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var caption:=Label.new()
	caption.text="PHOTO MODE · F9 / Esc to exit"
	stack.add_child(caption)
	var shot:=OptionButton.new()
	shot.name="PhotoShot"
	shot.add_item("Custom framing")
	for id in AAA12.SHOTS:
		shot.add_item(str(id).capitalize())
		shot.set_item_metadata(shot.item_count-1,id)
	stack.add_child(shot)
	var photo_sliders: Dictionary={}
	for row in [["FOV",32.0,82.0,camera.fov],["Height",0.26,1.15,pitch],["Distance",3.1,18.0,zoom_target],["Subject height",0.4,1.8,photo_height],["Pan",-1.2,1.2,photo_pan.x],["Vertical framing",-0.5,0.8,photo_pan.y],["Exposure",0.65,1.45,float(atmosphere.get("photo_exposure"))]]:
		var l:=Label.new()
		l.text=row[0]
		stack.add_child(l)
		var slider:=HSlider.new()
		slider.min_value=row[1];slider.max_value=row[2];slider.step=0.01;slider.value=row[3]
		slider.custom_minimum_size.x=260
		stack.add_child(slider)
		photo_sliders[row[0]]=slider
		slider.value_changed.connect(func(value: float):
			shot.select(0)
			if row[0]=="FOV": camera.fov=value
			elif row[0]=="Height": pitch=value
			elif row[0]=="Distance": zoom_target=value
			elif row[0]=="Subject height": photo_height=value
			elif row[0]=="Pan": photo_pan.x=value
			elif row[0]=="Vertical framing": photo_pan.y=value
			elif row[0]=="Exposure": atmosphere.set("photo_exposure",value)
		)
	shot.item_selected.connect(func(i: int):
		if i==0: return
		var preset: Dictionary=AAA12.SHOTS[str(shot.get_item_metadata(i))]
		camera.fov=float(preset["fov"])
		pitch=float(preset["pitch"])
		zoom_target=float(preset["zoom"])
		photo_height=float(preset["height"])
		photo_pan=Vector2.ZERO
		for key in ["FOV","Height","Distance","Subject height","Pan","Vertical framing"]:
			photo_sliders[key].set_value_no_signal({"FOV":camera.fov,"Height":pitch,"Distance":zoom_target,"Subject height":photo_height,"Pan":0.0,"Vertical framing":0.0}[key]))
	var grid:=CheckButton.new()
	grid.text="Composition grid"
	stack.add_child(grid)
	grid.toggled.connect(func(value: bool):
		if is_instance_valid(photo_guides): photo_guides.visible=value)
	_add_look_choice(stack,true)
	var status:=Label.new()
	status.name="PhotoStatus"
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(status)
	for row in [["time_mode",["day","dawn","dusk","night","live"]],["weather",["porto","clear","cloudy","rain","fog","snow"]]]:
		var choice:=OptionButton.new()
		for value in row[1]:
			choice.add_item(value.capitalize())
			choice.set_item_metadata(choice.item_count-1,value)
			if atmosphere.get(row[0])==value: choice.select(choice.item_count-1)
		stack.add_child(choice)
		choice.item_selected.connect(func(i: int): atmosphere.set(row[0],choice.get_item_metadata(i)))
	var take:=Button.new()
	take.text="Capture clean PNG · F10"
	stack.add_child(take)
	take.pressed.connect(_capture_photo)
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(_toggle_photo)

func _capture_photo() -> void:
	if not photo_active or not is_instance_valid(photo_panel) or photo_capturing: return
	photo_capturing=true
	var panel: Control=photo_panel
	var guides_were_visible: bool=is_instance_valid(photo_guides) and photo_guides.visible
	if is_instance_valid(photo_guides): photo_guides.hide()
	panel.hide()
	await RenderingServer.frame_post_draw
	photo_capturing=false
	if not photo_active or not is_instance_valid(panel): return
	var image: Image=get_viewport().get_texture().get_image()
	var dir: String=ProjectSettings.globalize_path("user://photos")
	DirAccess.make_dir_recursive_absolute(dir)
	var filename: String="eldervale-"+Time.get_datetime_string_from_system().replace(":","-")+"-"+str(Time.get_ticks_msec())+".png"
	var saved: int=image.save_png(dir.path_join(filename))
	panel.show()
	if is_instance_valid(photo_guides): photo_guides.visible=guides_were_visible
	var status: Label=panel.find_child("PhotoStatus",true,false) as Label
	if status!=null: status.text="Saved to "+dir.path_join(filename) if saved==OK else "PNG capture failed"

func _add_graphics_quality(parent: Control) -> void:
	var policy=preload("res://aaa9_lighting.gd")
	UI_STYLE.section(parent,"Graphics quality")
	var chooser:=OptionButton.new()
	chooser.name="GraphicsQuality"
	chooser.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var current: String=str(atmosphere.get("profile"))
	for id in policy.ORDER:
		chooser.add_item(policy.NAMES[id])
		chooser.set_item_metadata(chooser.item_count-1,id)
		if id==current: chooser.select(chooser.item_count-1)
	parent.add_child(chooser)
	var description:=Label.new()
	description.name="GraphicsQualityDescription"
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",12)
	description.text=policy.description(current,bool(atmosphere.get("forward_plus")))+"\nExperimental effects are individually selected in Advanced graphics."
	parent.add_child(description)
	chooser.item_selected.connect(func(i: int):
		var id: String=str(chooser.get_item_metadata(i))
		atmosphere.call("set_option","profile",id)
		description.text=policy.description(str(atmosphere.get("profile")),bool(atmosphere.get("forward_plus")))+"\nExperimental effects are individually selected in Advanced graphics."
		graphics_clock=1.0
		var effects: OptionButton=parent.find_child("ExperimentalEffect",true,false) as OptionButton
		if effects!=null:
			effects.select(0)
			effects.disabled=not bool(atmosphere.get("forward_plus")) or str(atmosphere.get("profile")) not in ["high","ultra","cinematic"])

func _add_look_choice(parent: Control,preview: bool=false) -> void:
	var caption:=Label.new()
	caption.text="Colour grading"
	parent.add_child(caption)
	var chooser:=OptionButton.new()
	chooser.name="PhotoLook" if preview else "ColourGrading"
	var current: String=str(atmosphere.get("photo_look")) if preview else str(atmosphere.get("colour_look"))
	if current.is_empty(): current=str(atmosphere.get("colour_look"))
	for id in AAA12.LOOKS:
		chooser.add_item(AAA12.LOOK_NAMES[id])
		chooser.set_item_metadata(chooser.item_count-1,id)
		if id==current: chooser.select(chooser.item_count-1)
	parent.add_child(chooser)
	chooser.item_selected.connect(func(i: int):
		var value: String=str(chooser.get_item_metadata(i))
		if preview: atmosphere.set("photo_look",value)
		else: atmosphere.call("set_option","colour_look",value))

func _open_graphics(return_to: Callable=Callable()) -> void:
	if not _ae12_settings_available() or not is_instance_valid(atmosphere): return
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var bounds: Vector2=get_viewport().get_visible_rect().size
	var extent:=Vector2(minf(520.0,bounds.x-36.0),minf(580.0,bounds.y-36.0))
	dialog.offset_left=-extent.x*0.5
	dialog.offset_right=extent.x*0.5
	dialog.offset_top=-extent.y*0.5
	dialog.offset_bottom=extent.y*0.5
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",7)
	scroll.add_child(stack)
	var label:=Label.new()
	label.text="Graphics & atmosphere"
	label.add_theme_font_size_override("font_size",24)
	stack.add_child(label)
	_add_graphics_quality(stack)
	_add_look_choice(stack)
	var artist_credits:=Label.new()
	artist_credits.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	artist_credits.text="HF1 models: Maple trees pack by LOLIPOP (https://skfb.ly/p9tGx); Fir tree by Georgeous (https://skfb.ly/pA8TG). Modified, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Fern 02 and Shrub 04 by Poly Haven artists (CC0)."
	artist_credits.add_theme_font_size_override("font_size",11)
	stack.add_child(artist_credits)
	_mixer_link(stack,_open_graphics)
	for row in [["Time preview","time",["day","dawn","dusk","night","live"]],["Weather","weather",["porto","clear","cloudy","rain","fog","snow"]]]:
		var caption:=Label.new()
		caption.text=row[0]
		stack.add_child(caption)
		var chooser:=OptionButton.new()
		var key: String=row[1]
		var current: String=str(atmosphere.get("time_mode" if key=="time" else key))
		for item in row[2]:
			chooser.add_item(item.capitalize())
			chooser.set_item_metadata(chooser.item_count-1,item)
			if item==current: chooser.select(chooser.item_count-1)
		stack.add_child(chooser)
		chooser.item_selected.connect(func(i: int): atmosphere.call("set_option",key,chooser.get_item_metadata(i)))
	var target_caption:=Label.new()
	target_caption.text="Adaptive FPS target (Forward+, Low–Ultra)"
	stack.add_child(target_caption)
	var target_chooser:=OptionButton.new()
	for target in [60,90,120]:
		target_chooser.add_item(str(target)+" FPS")
		target_chooser.set_item_metadata(target_chooser.item_count-1,target)
		if int(atmosphere.get("target_fps"))==target: target_chooser.select(target_chooser.item_count-1)
	stack.add_child(target_chooser)
	target_chooser.disabled=not bool(atmosphere.get("forward_plus"))
	target_chooser.tooltip_text="Adaptive resolution is not used in Cinematic mode."
	target_chooser.item_selected.connect(func(i: int): atmosphere.call("set_option","target_fps",target_chooser.get_item_metadata(i)))
	for pair in [["Reduce motion","reduce","reduced_motion"],["Camera look-ahead","camera_lead","camera_lead"],["Adaptive resolution","adaptive","adaptive"],["Artist vegetation (Medium or above)","artist_vegetation","artist_vegetation"]]:
		var check:=CheckButton.new()
		check.text=pair[0]
		if pair[1]=="artist_vegetation": check.tooltip_text="Use imported tree and plant models when the asset bank is installed. No experimental effects required. Turn off to restore original vegetation."
		check.button_pressed=bool(atmosphere.get(pair[2]))
		if pair[1]=="adaptive":
			check.disabled=not bool(atmosphere.get("forward_plus"))
			check.tooltip_text="Cinematic uses a fixed resolution; other Forward+ presets can adapt."
		stack.add_child(check)
		check.toggled.connect(func(value: bool): atmosphere.call("set_option",pair[1],value))
	var lab=preload("res://aaa13_budget.gd")
	UI_STYLE.section(stack,"Experimental rendering (session only)")
	var effects:=OptionButton.new()
	effects.name="ExperimentalEffect"
	for id in lab.MODES:
		effects.add_item(lab.LABELS[id])
		effects.set_item_metadata(effects.item_count-1,id)
		if id==str(atmosphere.get("requested_effect")): effects.select(effects.item_count-1)
	effects.disabled=not bool(atmosphere.get("forward_plus")) or str(atmosphere.get("profile")) not in ["high","ultra","cinematic"]
	stack.add_child(effects)
	var lab_note:=Label.new()
	lab_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lab_note.text="One effect at a time. High or above required. Changes activate after a short cooldown; all effects reset to Off on restart or preset change. Shared-world window reflections and temporal upscaling are disabled."
	stack.add_child(lab_note)
	var effect_state:=Label.new()
	effect_state.name="ExperimentalStatus"
	effect_state.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	effect_state.text=str(atmosphere.get("effect_status"))
	stack.add_child(effect_state)
	effects.item_selected.connect(func(i: int):
		atmosphere.call("set_option","effect_mode",effects.get_item_metadata(i)))
	var status_timer:=Timer.new()
	status_timer.wait_time=0.25
	status_timer.autostart=true
	dialog.add_child(status_timer)
	status_timer.timeout.connect(func():
		if not is_instance_valid(atmosphere): return
		effect_state.text=str(atmosphere.get("effect_status"))
		for i in range(effects.item_count):
			if str(effects.get_item_metadata(i))==str(atmosphere.get("requested_effect")):
				if effects.selected!=i: effects.select(i)
				break)
	var celebration_caption:=Label.new()
	celebration_caption.text="Level-up effects"
	stack.add_child(celebration_caption)
	var celebration_choice:=OptionButton.new()
	for mode in LEVEL_PRESENTATION.MODES:
		celebration_choice.add_item(mode.capitalize())
		celebration_choice.set_item_metadata(celebration_choice.item_count-1,mode)
		if mode==atmosphere.get("level_up_effects"): celebration_choice.select(celebration_choice.item_count-1)
	stack.add_child(celebration_choice)
	celebration_choice.item_selected.connect(func(i: int): atmosphere.call("set_option","level_up_effects",celebration_choice.get_item_metadata(i)))
	var note:=Label.new()
	note.text=("Forward+ · high-end lighting, world precipitation and reflections." if bool(atmosphere.get("forward_plus")) else "Compatibility renderer · simplified lighting and weather.")+"\nPorto uses a fixed public weather feed. Other options are local previews; no account or device-location data is sent."
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x=0
	stack.add_child(note)
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(func():
		_close_modal()
		if return_to.is_valid(): return_to.call())

func _mixer_link(parent: Control,return_to: Callable) -> void:
	var button:=Button.new()
	button.text="Audio mixer"
	button.icon=UI_STYLE.icon("audio")
	parent.add_child(button)
	button.pressed.connect(func():
		_close_modal()
		_open_audio(return_to))

func _open_audio(return_to: Callable=Callable()) -> void:
	if not _ae12_settings_available() or soundscape==null: return
	var dialog := PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-260
	dialog.offset_right=260
	dialog.offset_top=-245
	dialog.offset_bottom=245
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",8)
	scroll.add_child(stack)
	var label := Label.new()
	label.text="Audio mixer"
	label.add_theme_font_size_override("font_size",22)
	stack.add_child(label)
	var current := Label.new()
	current.text=str(soundscape.get("track_title"))
	stack.add_child(current)
	var update := func(title: String): current.text=title
	soundscape.connect("track_changed",update)
	dialog.tree_exited.connect(func(): 
		if is_instance_valid(soundscape) and soundscape.is_connected("track_changed",update): soundscape.disconnect("track_changed",update))
	for pair in [["Master","master_volume"],["Music","music_volume"],["Ambient effects","ambient_volume"],["Wildlife","wildlife_volume"],["Footsteps","step_volume"],["Combat","combat_volume"],["Rewards","reward_volume"]]:
		var row:=HBoxContainer.new()
		stack.add_child(row)
		var caption:=UI_STYLE.fixed_label(row,pair[0],14)
		caption.custom_minimum_size.x=116
		var setting: String=pair[1]
		var slide:=HSlider.new()
		slide.name=setting
		slide.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slide.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		slide.max_value=100
		slide.step=1
		slide.value=roundf(100*float(soundscape.get(setting)))
		slide.tooltip_text=pair[0]
		row.add_child(slide)
		var percent:=UI_STYLE.fixed_label(row,"%d%%" % int(slide.value),14)
		percent.custom_minimum_size.x=44
		percent.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		slide.value_changed.connect(func(value: float):
			percent.text="%d%%" % int(value)
			soundscape.call("set_level",setting,value/100.0))
	var intensity:=OptionButton.new()
	for option in ["full","quiet","off"]:
		intensity.add_item("Rewards · "+option.capitalize())
		intensity.set_item_metadata(intensity.item_count-1,option)
		if option==soundscape.get("reward_intensity"): intensity.select(intensity.item_count-1)
	stack.add_child(intensity)
	intensity.item_selected.connect(func(i: int): soundscape.call("set_reward_intensity",intensity.get_item_metadata(i)))
	var next := Button.new()
	next.text="Next track"
	stack.add_child(next)
	next.pressed.connect(func(): soundscape.call("next_track"))
	var library:=Button.new()
	library.text="Soundtrack collection & playlists"
	stack.add_child(library)
	library.pressed.connect(func():
		_close_modal()
		_open_score_library())
	var close := Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(func():
		_close_modal()
		if return_to.is_valid(): return_to.call())

func _open_score_library() -> void:
	if not _world_panel_available() or not is_instance_valid(soundscape): return
	var panel:=PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_overlay_child(panel)
	modal=panel
	var stack:=VBoxContainer.new()
	panel.add_child(stack)
	var title:=Label.new()
	title.text="ECHOES OF THE KINGDOM · COLLECTION"
	title.add_theme_font_size_override("font_size",26)
	stack.add_child(title)
	var controls:=HFlowContainer.new()
	stack.add_child(controls)
	for pair in [["World","world"],["Focus","focus"],["Playlist","playlist"]]:
		var button:=Button.new()
		button.text=pair[0]
		controls.add_child(button)
		button.pressed.connect(func(): soundscape.call("select_playback",pair[1]))
	for pair in [["Pause","pause_score"],["Play","resume_score"],["Next","next_track"]]:
		var button:=Button.new()
		button.text=pair[0]
		controls.add_child(button)
		button.pressed.connect(func(): soundscape.call(pair[1]))
	var mode:=OptionButton.new()
	for item in ["dynamic","peaceful","continuous","ambient"]:
		mode.add_item(item.capitalize())
		mode.set_item_metadata(mode.item_count-1,item)
		if soundscape.get("score_mode")==item: mode.select(mode.item_count-1)
	controls.add_child(mode)
	mode.item_selected.connect(func(i: int): soundscape.call("set_score_option","mode",mode.get_item_metadata(i)))
	for pair in [["Combat music","combat","score_combat"],["Natural silence","silence","score_silence"],["Repeat","repeat","score_repeat"],["Shuffle","shuffle","score_shuffle"]]:
		var check:=CheckButton.new()
		check.text=pair[0]
		check.button_pressed=bool(soundscape.get(pair[2]))
		controls.add_child(check)
		check.toggled.connect(func(value: bool): soundscape.call("set_score_option",pair[1],value))
	var count:=Label.new()
	count.text="%d / %d discovered · local preferences only" % [soundscape.get("discovered").size(),soundscape.get("playlist").size()]
	stack.add_child(count)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for item in soundscape.get("playlist"):
		var id: String=item["id"]
		var row:=HBoxContainer.new()
		list.add_child(row)
		var track:=Label.new()
		var available: bool=soundscape.call("eligible",id)
		track.text=str(item["title"]) if available else "Undiscovered · "+str(item["kind"]).capitalize()
		track.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(track)
		var play:=Button.new()
		play.text="Play"
		play.disabled=not available
		row.add_child(play)
		play.pressed.connect(func(): soundscape.call("play_id",id))
		for pair in [["Favorite","favorites"],["Playlist","personal_playlist"]]:
			var check:=CheckButton.new()
			check.text=pair[0]
			check.disabled=not available
			check.button_pressed=id in soundscape.get(pair[1])
			row.add_child(check)
			check.toggled.connect(func(_value: bool): soundscape.call("toggle_score_list",pair[1],id))
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _close_modal() -> void:
	if is_instance_valid(modal) and modal.has_method("close_grimoire_if_open") and modal.call("close_grimoire_if_open"): return
	if battle_live:
		_stop_live("Retreated.")
	if battle!=null:
		battle.call("retreat")
		_accept_battle_snapshot()
		battle=null
	if not is_instance_valid(modal):
		return
	var node: Control = modal
	modal=null
	node.hide()
	node.queue_free()
	minimap_clock=1.0

func _performance_settings() -> Dictionary:
	return {"gpu":RenderingServer.get_video_adapter_name(),"gpu_vendor":RenderingServer.get_video_adapter_vendor(),"graphics_api":RenderingServer.get_video_adapter_api_version(),"cpu":OS.get_processor_name(),"logical_processors":OS.get_processor_count(),"platform":OS.get_name(),"frame_cap":Engine.max_fps,"vsync":int(DisplayServer.window_get_vsync_mode()),"perspective":"first" if _first_person() else "third","action_combat":_action_mode(),"renderer":RenderingServer.get_current_rendering_method(),"viewport_width":int(get_viewport().get_visible_rect().size.x),"viewport_height":int(get_viewport().get_visible_rect().size.y),"profile":str(atmosphere.get("profile")),"target_fps":int(atmosphere.get("target_fps")),"adaptive":bool(atmosphere.get("adaptive")),"weather":str(atmosphere.call("effective_weather")),"time":str(atmosphere.get("time_mode")),"reduced_motion":bool(atmosphere.get("reduced_motion"))}

func _performance_metrics() -> Dictionary:
	var active_count: int=0
	var lod_counts: Dictionary={"full":0,"30hz":0,"15hz":0}
	for entry in encounter_markers:
		if is_instance_valid(entry["creature"]):
			active_count+=1
			var rate: int=int(entry["creature"].get("animation_lod"))
			lod_counts["full" if rate==0 else str(rate)+"hz"]+=1
	for entry in npc_entries:
		if is_instance_valid(entry.get("rig")):
			var rate: int=int(entry["rig"].get("animation_lod"))
			lod_counts["full" if rate==0 else str(rate)+"hz"]+=1
	return {"actor_lod":lod_counts,"combat_effects":battle_fx.get("effects").size() if is_instance_valid(battle_fx) else 0,"fx_pool_reuses":int(battle_fx.get("pooled_reuses")) if is_instance_valid(battle_fx) else 0,"fx_allocations":int(battle_fx.get("effect_allocations")) if is_instance_valid(battle_fx) else 0,"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,"texture_mib":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,"chunks":source_map.get("loaded").size() if is_instance_valid(source_map) else 0,"stream_pending":int(source_map.call("pending_jobs")) if is_instance_valid(source_map) else 0,"stream_peak_ms":float(source_map.get("peak_stream_ms")) if is_instance_valid(source_map) else 0.0,"stream_jobs":source_map.get("stream_completed").duplicate() if is_instance_valid(source_map) else [0,0,0],"uniform_updates":int(source_map.get("uniform_updates")) if is_instance_valid(source_map) else 0,"creatures":active_count,"render_scale":float(atmosphere.get("render_scale")),"window_reflections":source_map.call("window_budget_metrics") if is_instance_valid(source_map) else {},"annex":source_map.call("ae15_metrics") if is_instance_valid(source_map) else {},"annex_route_ms":ae15_route_ms,"annex_active_residents":ae9_population.get("active").size() if is_instance_valid(ae9_population) else 0}

func _toggle_performance_capture() -> void:
	if not is_instance_valid(atmosphere): return
	if perf_probe.active:
		perf_probe.finish(Time.get_ticks_usec(),"manual_stop")
		return
	if is_instance_valid(modal) or photo_active or not DisplayServer.window_is_focused(): return
	if is_instance_valid(source_map): source_map.set("peak_stream_ms",0.0)
	perf_probe.start(_performance_settings(),Time.get_ticks_usec())
	diagnostic_label.show()
	diagnostic_clock=1.0

func _process(delta: float) -> void:
	if player == null:
		return
	if is_instance_valid(ae9_population):
		var ae9_outside: bool=_ae4_travel_allowed() and ae4_layer=="annex" and not is_instance_valid(room)
		if not ae9_outside: ae9_population.call("clear_actors")
		ae9_population.process_mode=Node.PROCESS_MODE_INHERIT if ae9_outside and not photo_active and not is_instance_valid(modal) else Node.PROCESS_MODE_DISABLED
	lock_check_clock+=delta
	if lock_check_clock>=0.20:
		lock_check_clock=0.0
		if not battle_live and not action_lock.is_empty() and _direct_target(action_lock).is_empty(): action_lock=""
	_sync_perspective_mouse()
	if is_instance_valid(level_up_fx) and bool(level_up_fx.call("active")):
		var visual: String=LEVEL_PRESENTATION.visual(str(atmosphere.get("level_up_effects")),bool(atmosphere.get("reduced_motion"))) if is_instance_valid(atmosphere) else "full"
		if photo_active or visual=="off": level_up_fx.call("cancel")
		else: level_up_fx.call("context",room.get_instance_id() if is_instance_valid(room) else 0,visual=="subtle")
	if is_instance_valid(level_up_toast):
		level_up_toast.call("set_context",bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false,photo_active)
	if photo_active and is_instance_valid(sublime_toast) and sublime_toast.visible: sublime_toast.call("cancel")
	if notice_clock>0.0:
		notice_clock=maxf(0.0,notice_clock-delta)
		if notice_clock==0.0 and is_instance_valid(notice_label): notice_label.hide()
	if is_instance_valid(modal) or photo_active: _update_minimap(delta)
	if orbit_drag and orbit_button!=0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT if orbit_button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_RIGHT):
		orbit_drag=false
		orbit_button=0
	if is_instance_valid(skill_hud): skill_hud.visible=not is_instance_valid(modal) and not skill_buttons.is_empty()
	if is_instance_valid(action_dock): action_dock.visible=ae4_layer=="legacy" and not is_instance_valid(modal) and not photo_active and not is_instance_valid(room)
	if is_instance_valid(health_dock): health_dock.visible=not is_instance_valid(modal) and not photo_active
	if is_instance_valid(target_dock): target_dock.visible=battle_live and not photo_active and not is_instance_valid(modal)
	if is_instance_valid(notice_label):
		var celebration_visible: bool=is_instance_valid(level_up_toast) and level_up_toast.visible
		notice_label.offset_top=20.0 if celebration_visible else (196.0 if battle_live else 20.0)
	var now: int=Time.get_ticks_usec()
	if perf_probe.active and ((is_instance_valid(modal) and not modal.has_method("_build_markers")) or photo_active or not DisplayServer.window_is_focused()):
		perf_probe.finish(now,"interrupted")
	var metrics: Dictionary={}
	# Sample the renderer only once per second during a capture; diagnostics
	# use their own quarter-second refresh, avoiding per-frame HUD string churn.
	var need_metrics: bool=perf_probe.active and float(now-perf_probe.started)/1000000.0-perf_probe.last_metric_time>=1.0
	diagnostic_clock+=delta
	if need_metrics or (is_instance_valid(diagnostic_label) and diagnostic_label.visible and diagnostic_clock>=0.25):
		metrics=_performance_metrics()
	if perf_probe.sample(now,metrics): perf_probe.finish(now)
	if is_instance_valid(diagnostic_label) and diagnostic_label.visible and diagnostic_clock>=0.25:
		diagnostic_clock=0.0
		var stats: Dictionary=perf_probe.rolling_summary()
		diagnostic_label.text="%.1f FPS · p95 %.1f / p99 %.1f ms\n%d draws · %d chunks · %d queued\n%d creatures · %.0f MiB video · %.0f%% scale\n%s" % [stats["fps"],stats["p95_ms"],stats["p99_ms"],metrics.get("draw_calls",0),metrics.get("chunks",0),metrics.get("stream_pending",0),metrics.get("creatures",0),metrics.get("video_mib",0.0),float(metrics.get("render_scale",1.0))*100.0,perf_probe.notice]
		var reflections: Dictionary=metrics.get("window_reflections",{})
		if not reflections.is_empty():
			diagnostic_label.text+="\nGlass · %dx%d · budget %d · %d captures" % [reflections.get("width",0),reflections.get("height",0),reflections.get("pressure",0),reflections.get("captures",0)]
	position_clock+=delta
	if position_clock>=5.0:
		position_clock=0.0
		_save_position()
		if ae4_layer=="legacy": _stream_rare(Vector2(player.position.x,player.position.z))
	var outdoors: Vector3=return_position if is_instance_valid(room) else player.position
	var gate: String=source_map.call("gate",Vector2(outdoors.x,outdoors.z)) if is_instance_valid(source_map) and ae4_layer=="legacy" else "alderwick"
	if is_instance_valid(atmosphere):
		atmosphere.set("adaptive_paused",is_instance_valid(modal) or photo_active or not DisplayServer.window_is_focused())
		atmosphere.call("update_frame",delta,gate,is_instance_valid(room))
		graphics_clock+=delta
		if is_instance_valid(graphics_label) and graphics_clock>=0.25:
			graphics_clock=0.0
			graphics_label.text=str(atmosphere.get("label"))+" · "+str(atmosphere.get("profile")).capitalize()+" · %d FPS · F8 Graphics" % Engine.get_frames_per_second()
			if is_instance_valid(minimap): minimap.tooltip_text=location.text+" · "+graphics_label.text+"\n"+equipment_label.text+"\n"+cloud_status.text+"\nClick terrain to navigate · right-click for atlas · scroll to zoom"
		if is_instance_valid(source_map): source_map.call("configure_window_budget",delta,int(atmosphere.get("target_fps")),is_instance_valid(modal) or not DisplayServer.window_is_focused())
		if is_instance_valid(source_map): source_map.call("presentation",outdoors,float(atmosphere.get("wetness")),bool(atmosphere.get("reduced_motion")),str(atmosphere.get("profile")),atmosphere.get("wind_vector"),float(atmosphere.get("daylight")),float(atmosphere.get("precipitation_amount")) if str(atmosphere.call("effective_weather"))=="rain" else 0.0,atmosphere.call("sky_state"))
		var world_precip: bool=bool(atmosphere.call("update_world_weather",outdoors))
		var weather_kind: String=str(atmosphere.call("effective_weather"))
		if is_instance_valid(precipitation): precipitation.call("update_weather",delta,0.0 if world_precip or weather_kind not in ["rain","snow"] else float(atmosphere.get("precipitation_amount")),bool(atmosphere.get("reduced_motion")),is_instance_valid(room),str(atmosphere.get("profile")),weather_kind,atmosphere.get("wind_vector"))
		if is_instance_valid(modular):
			modular.call("cloth_quality",str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")),atmosphere.get("wind_vector"))
			modular.call("set_ground_query",Callable(self,"_ae4_player_height") if ae4_layer!="legacy" and not is_instance_valid(room) else Callable(self,"_walk_height"))
		_refresh_npc_quality(str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")))
		_update_actor_lod(delta,outdoors,str(atmosphere.get("profile")))
		if is_instance_valid(room): room.call("presentation",delta,player.position,str(atmosphere.get("profile")),bool(atmosphere.get("reduced_motion")),float(atmosphere.get("daylight")),float(atmosphere.get("current_cloud")))
		if is_instance_valid(soundscape):
			var fighting: bool=battle!=null and str(battle.get("outcome")).is_empty()
			var boss: bool=fighting and bool(battle.get("e").get("def",{}).get("boss",false))
			var time_mode: String=str(atmosphere.get("time_mode"))
			if time_mode=="live": time_mode="night" if float(atmosphere.get("daylight"))<0.2 else "day"
			soundscape.call("set_context",gate,time_mode,weather_kind=="rain",is_instance_valid(room),is_instance_valid(room) and room.get("room_source").get("type")=="inn",fighting,boss,is_instance_valid(room) and room.get("room_source").get("type") in ["cave","vault"],festival_live and gate=="alderwick" and not is_instance_valid(room))
			audio_environment_clock+=delta
			if audio_environment_clock>=0.20:
				var elapsed: float=audio_environment_clock
				audio_environment_clock=0.0
				var room_kind: String=str(room.get("room_source").get("type","room")) if is_instance_valid(room) else ""
				var river:=Vector3(_river_x(outdoors.z),-0.16,outdoors.z)
				var district_mix:=Vector3.ONE
				if is_instance_valid(source_map):
					var annex_env: RefCounted=source_map.get("annex_environment")
					if annex_env.get("ready"):
						river=annex_env.call("water_anchor",outdoors,river)
						var nature: Node3D=source_map.get("nature")
						var season: Vector4=nature.get("season_state") if is_instance_valid(nature) else Vector4(0,1,0,0)
						district_mix=annex_env.call("district_mix",Vector2(outdoors.x,outdoors.z),season)
				var fountain: Variant=null
				var distance: float=INF
				if room_kind.is_empty() and is_instance_valid(source_map):
					for item in source_map.get("data").get("fountains",[]):
						if not item is Dictionary or not item.has("x") or not item.has("z"): continue
						var p:=Vector3(item["x"],float(item.get("y",0.0))+0.6,item["z"])
						var d: float=p.distance_squared_to(player.position)
						if d<distance:
							distance=d
							fountain=p
				var wind: Vector2=atmosphere.get("wind_vector")
				var wildlife:=PackedVector3Array()
				if room_kind.is_empty() and is_instance_valid(source_map):
					var nature: Node3D=source_map.get("nature")
					if is_instance_valid(nature): wildlife=nature.call("wildlife_anchors",player.position)
				var fires:=PackedVector3Array()
				if is_instance_valid(room): fires=room.call("hearth_positions")
				var projector: Vector3=room.call("archive_projector_anchor") if is_instance_valid(room) else Vector3.INF
				soundscape.call("archive_projector_sample",projector,player.global_position)
				soundscape.call("update_environment",elapsed,gate,float(atmosphere.get("daylight")),float(atmosphere.get("precipitation_amount")) if weather_kind=="rain" else 0.0,clampf(wind.length()/8.0,0.0,1.0),room_kind,player.position,river,fountain,wildlife,fires,district_mix)
	if is_instance_valid(modal):
		if battle_live: _stop_live("Encounter interrupted.")
		orbit_drag=false
		velocity_flat=Vector2.ZERO
		visual_gait="idle"
		if is_instance_valid(gait): gait.call("reset")
		if modular!=null: modular.call("move_animation","idle",0.0)
		else: _play_animation("idle",0.0)
		_update_live(delta)
		return
	var movement := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): movement.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): movement.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): movement.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): movement.x += 1
	if DisplayServer.get_name()=="headless" or DisplayServer.window_is_focused():
		if Input.is_physical_key_pressed(KEY_Q): yaw -= delta*1.6
		if Input.is_physical_key_pressed(KEY_E): yaw += delta*1.6
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	var focused: bool=DisplayServer.get_name()=="headless" or DisplayServer.window_is_focused()
	var input_active := movement.length_squared()>0.0 and not photo_active and focused
	var desired := Vector2.ZERO
	if not focused:
		velocity_flat=Vector2.ZERO
		orbit_drag=false
	if battle_live and battle!=null and (not battle.get("pending").is_empty() or battle.get("status")=="root"):
		input_active=false
		velocity_flat=Vector2.ZERO
	if input_active:
		var direction := Vector3(movement.normalized().x,0,movement.normalized().y).rotated(Vector3.UP,yaw)
		var speed_factor: float=0.55 if battle_live and battle!=null and battle.get("status")=="frost" else 0.0 if battle_live and battle!=null and battle.get("status")=="root" else 1.0
		desired = Vector2(direction.x,direction.z)*(5.6 if running else 3.0)*speed_factor
	velocity_flat = velocity_flat.move_toward(desired, (20.0 if input_active else 28.0)*delta)
	var before := Vector2(player.position.x,player.position.z)
	var step := velocity_flat*minf(delta,0.05)
	if dodge_remaining>0.0:
		var dodge_dt: float=minf(dodge_remaining,minf(delta,0.05))
		dodge_remaining-=dodge_dt
		step=dodge_direction*5.5*dodge_dt
		velocity_flat=Vector2.ZERO
	var destination := before+step
	var preview_pose: Dictionary = {}
	if ae4_armed and _ae4_travel_allowed() and not cloud_busy and not is_instance_valid(room) and battle==null and not photo_active:
		preview_pose=_ae4_try_move(before,step)
	if not preview_pose.is_empty():
		var prior_layer: String=ae4_layer
		ae4_layer=str(preview_pose.layer)
		player.position=preview_pose.position
		destination=Vector2(player.position.x,player.position.z)
		if prior_layer!=ae4_layer:
			if is_instance_valid(gait): gait.call("reset")
			if ae4_layer!="legacy":
				if waypoint is Vector2: _refresh_world_route(Vector2(player.position.x,player.position.z))
				_notice(("Offline terrain survey · " if practice_mode else "Greater Alderwick · ")+ae4_layer.replace("_"," ").capitalize())
			else:
				if waypoint is Vector2: _refresh_world_route(Vector2(player.position.x,player.position.z))
				_notice("Returned to Old Alderwick")
			if is_instance_valid(live_actors): live_actors.call("clear")
			_save_position()
	elif ae4_layer!="legacy" and not is_instance_valid(room):
		destination=before
	else:
		if not _movement_allowed(before,destination):
			var x_only := before+Vector2(step.x,0)
			var z_only := before+Vector2(0,step.y)
			if _movement_allowed(before,x_only): destination=x_only
			elif _movement_allowed(before,z_only): destination=z_only
			else: destination=before
		player.position=Vector3(destination.x,_walk_height(destination),destination.y)
	var travelled := destination-before
	var actual_speed := travelled.length()/maxf(delta,0.001)
	if _first_person():
		# Keep the world avatar facing the camera direction when strafing.
		# An active authored combat pose retains its target-facing orientation.
		if not battle_live or not is_instance_valid(modular) or str(modular.get("combat_pose")).is_empty():
			heading=PERSPECTIVE.body_heading(yaw)
			player.rotation.y=heading
		var reduced: bool=is_instance_valid(atmosphere) and bool(atmosphere.get("reduced_motion"))
		var amount: float=0.0 if reduced else float(perspective["bob"])
		first_bob_phase=fposmod(first_bob_phase+actual_speed*delta*4.5,TAU)
		first_bob=lerpf(first_bob,sin(first_bob_phase)*0.024*amount*clampf(actual_speed/3.0,0.0,1.0),1.0-exp(-delta*12.0))
	elif travelled.length_squared()>0.000001:
		heading=lerp_angle(heading,atan2(travelled.x,travelled.y),1.0-exp(-delta*14.0))
		player.rotation.y=heading
	var moving := actual_speed>0.15
	visual_gait=AAA11.mode(actual_speed,visual_gait)
	var mode: String=visual_gait
	if modular != null:
		modular.call("move_animation",mode,actual_speed)
	else:
		_play_animation(mode,actual_speed)
	if is_instance_valid(gait): gait.set("active_speed",0.0 if modular!=null and not str(modular.get("combat_pose")).is_empty() else actual_speed)
	if motion_label != null:
		motion_label.text = mode.capitalize()+"  •  "+(str(modular.get("model_status")) if modular != null else "Legacy knight")
	zoom=lerpf(zoom,zoom_target,1.0-exp(-delta*10.0))
	_update_camera(1.0-exp(-delta*9.0))
	if is_instance_valid(room):
		curiosity_hint.text=""
		combat_hint.text=""
		if is_instance_valid(fight_button): fight_button.disabled=true
		location.text=str(room.get("room_title"))+"  •  Floor "+str(int(room.get("floor_index"))+1)
		var detail: Dictionary=room.call("nearest_detail",Vector2(player.position.x,player.position.z))
		var resident_entry: Dictionary=_nearest_npc()
		proximity_label.text=_key("Talk")+"  •  Talk to "+str(resident_entry["data"]["name"]) if not resident_entry.is_empty() else ""
		var interaction_label: String=str(detail.get("label",""))
		if detail.get("action")=="frontier_passage":
			var passage: Dictionary=HIDDEN.passage(str(detail.get("passage","")))
			if HIDDEN.passage_open(catalog,character_snapshot.get("state",{}),passage): interaction_label=str(passage["name"])
		curiosity_hint.text="" if detail.is_empty() else _key("Inspect")+"  •  "+interaction_label
		room.call("set_routine_mode",str(atmosphere.get("time_mode")) if is_instance_valid(atmosphere) else "live")
		room.call("update_resident",delta,player.position)
		door_hint.text=_key("Enter")+"  •  Retreat to surface entrance" if room.get("room_source").get("frontier_passage",false) else _key("Enter")+"  •  Return outside"
		if room.get("room_source").get("cb3_complete",false) and int(room.get("floor_index"))>0: door_hint.text=_key("Inspect")+"  •  Use stairs to ground floor · Esc exits"
		waypoint_label.text=""
		room.call("update_cutaway",camera.global_position,_first_person())
		room.call("archive_cutaway",camera.global_position,player.global_position)
		_update_minimap(delta)
		_update_live(delta,moving,mode=="run")
		return
	var here:=Vector2(player.position.x,player.position.z)
	if is_instance_valid(source_map): source_map.call("stream_at",here)
	if ae4_layer!="legacy":
		# Do not query or interact with actors beneath the raised deck.
		var district: Dictionary={}
		if ae4_layer=="annex": district=source_map.get("district_plan").call("district_at",here)
		var area_name: String=str(district.get("name","Greater Alderwick")) if ae4_layer=="annex" else "Rookgate crossing" if ae4_layer=="rookgate_walk" else "Creek crossing"
		var label_text: String=area_name+(" · Offline survey" if practice_mode else "")
		if location.text!=label_text: location.text=label_text
		if is_instance_valid(fight_button): fight_button.disabled=true
		var annex_active: bool=ae4_layer=="annex" and _ae4_travel_allowed()
		if annex_active: _ae9_tick(here,delta)
		var heading_text: String="Rookgate landing · %d m"%roundi(here.distance_to(Vector2(-110,32.5)))
		if annex_active: heading_text+="  ·  "+_key("Quests")+": Field notes"
		if waypoint is Vector2: _update_ae11_waypoint(here,delta)
		elif waypoint_label.text!=heading_text: waypoint_label.text=heading_text
		# Presentation-only hint refresh at 5Hz. Actual talk, inspect and entry
		# commands still run their full current-position validation on input.
		ae15_hint_clock+=delta
		if ae15_hint_layer!=ae4_layer or ae15_hint_clock>=0.2:
			ae15_hint_layer=ae4_layer
			ae15_hint_clock=0.0
			var resident_text: String=""
			var discovery_text: String=""
			var door_text: String="F6 · End survey (local reset) · No progression or multiplayer" if practice_mode else "Follow the crossing to return · Esc to leave world"
			if annex_active:
				var resident: Dictionary=_ae9_nearest()
				if not resident.is_empty(): resident_text=_key("Talk")+"  •  Talk to "+str(resident.data.name)
				var discovery: Dictionary=_ae10_nearest()
				if not discovery.is_empty():
					var known: bool=source_map.get("annex_exploration").get("discovered").has(discovery.id)
					discovery_text=_key("Inspect")+"  •  "+(str(discovery.name) if known else "Inspect unusual remains")
				var entry: Dictionary=_ae7_nearest()
				if not entry.is_empty(): door_text=_key("Enter")+"  •  Enter "+str(entry.name)
				else:
					var pending: Dictionary=source_map.get("annex_buildings").call("pending_entry",here,source_map.get("loaded"))
					if not pending.is_empty(): door_text=str(pending.name)+" · Interior being fitted"
			if proximity_label.text!=resident_text: proximity_label.text=resident_text
			if curiosity_hint.text!=discovery_text: curiosity_hint.text=discovery_text
			if not combat_hint.text.is_empty(): combat_hint.text=""
			if door_hint.text!=door_text: door_hint.text=door_text
		if is_instance_valid(minimap): minimap.hide()
		_update_live(delta,moving,mode=="run")
		return
	ae15_hint_layer=""
	_update_people(here)
	_update_npc_routines(delta,here)
	_update_encounter_markers(here,delta)
	if battle_live:
		_tick_live(delta,here)
		if is_instance_valid(modal):
			_update_live(delta)
			return
		here=Vector2(player.position.x,player.position.z)
	var entry: Dictionary=_nearest_entrance()
	door_hint.text="" if entry.is_empty() or battle_live else _key("Enter")+"  •  "+("View cottage deed" if entry.get("room",{}).get("type")=="player-home" and not HOME.state(catalog,character_snapshot.get("state",{}))["claimed"] else "Enter "+str(entry["name"]))
	var curiosity: Dictionary=_nearest_curiosity()
	var secret: Dictionary=_nearest_exploration()
	var rare: Dictionary=_nearest_rare()
	var secret_name: String=str(secret.get("name","")) if EXPLORATION.discovered(character_snapshot.get("state",{}),str(secret.get("id",""))) else "Unusual detail"
	curiosity_hint.text="" if battle_live else _key("Inspect")+"  •  Inspect "+secret_name if not secret.is_empty() else "" if curiosity.is_empty() else _key("Inspect")+"  •  Inspect "+str(curiosity["name"])
	if not battle_live and not rare.is_empty(): curiosity_hint.text=_key("Inspect")+"  •  Observe unusual encounter"
	var best: String=str(source_map.call("region_name",source_map.call("gate",here))) if is_instance_valid(source_map) else "Alderwick outskirts"
	var distance := 10.0
	for name in spots:
		var d: float = Vector2(player.position.x,player.position.z).distance_to(spots[name])
		if d<distance:
			distance=d
			best=name
	location.text = best
	if is_instance_valid(source_map):
		var current_region: String=str(source_map.call("gate",here))
		if current_region!=last_notice_region:
			if not last_notice_region.is_empty() and not battle_live and not photo_active:
				_notice("Entering "+str(source_map.call("region_name",current_region)))
			last_notice_region=current_region
	if ae4_armed and _ae4_travel_allowed() and here.distance_to(Vector2(-36,32.5))<4.0:
		door_hint.text="Rookgate · Walk onto the crossing"+(" · F6 to disarm" if practice_mode else "")
	var npc: Dictionary = _nearest_npc()
	if not npc.is_empty() and (preload("res://lantern_archivist.gd").identity(npc["data"]) or SILAS.identity(npc["data"])) and not battle_live and not photo_active:
		var actor: Node3D=npc["node"]
		var toward: Vector3=player.global_position-actor.global_position
		if Vector2(toward.x,toward.z).length()>0.12:
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),1.0-exp(-delta*4.0))
	proximity_label.text="" if npc.is_empty() or battle_live else _key("Talk")+"  •  Talk to "+str(npc["data"].get("name","Villager"))
	_update_waypoint_route(here,delta)
	_update_minimap(delta)
	_update_live(delta,moving,mode=="run")

func _build_encounter_markers() -> void:
	if not is_instance_valid(source_map): return
	for site in COMBAT_LEDGER.sites(catalog):
		var tag:=Label3D.new()
		tag.text=str(site["name"])
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size=24
		tag.pixel_size=0.006
		tag.modulate=Color("#e0c58e")
		tag.outline_size=5
		tag.position=Vector3(site["x"],source_map.call("height",site["x"],site["z"])+1.4,site["z"])
		tag.hide()
		add_child(tag)
		encounter_markers.append({"site":site,"node":tag,"creature":null,"failed":false,"def":site.get("variant",COMBAT_RULES.definition(catalog,site["def"])),"wanted":false,"patrol":null})

func _encounter_visible(site: Dictionary) -> bool:
	if not is_instance_valid(source_map) or not source_map.call("unlocked",site["gate"]): return false
	return COMBAT_LEDGER.site_visible(catalog,character_snapshot.get("state",{}),site,int(Time.get_unix_time_from_system()*1000))

func _nearest_encounter() -> Dictionary:
	if is_instance_valid(room) or not is_instance_valid(player): return {}
	var p:=Vector2(player.position.x,player.position.z)
	var distance: float=4.8
	var best: Dictionary={}
	for entry in encounter_markers:
		var site: Dictionary=entry["site"]
		var pos:=Vector2(site["x"],site["z"])
		if is_instance_valid(entry["creature"]) and entry["creature"].visible:
			var actor_position: Vector3=entry["creature"].position
			pos=Vector2(actor_position.x,actor_position.z)
		var d: float=p.distance_to(pos)
		if d<distance and _encounter_visible(site):
			distance=d
			best=site
	return best

func _refresh_encounter_visibility(p: Vector2) -> void:
	encounter_candidates.clear()
	var now: int=int(Time.get_unix_time_from_system()*1000)
	for entry in encounter_markers:
		var site: Dictionary=entry["site"]
		var origin:=Vector2(site["x"],site["z"])
		var distance: float=p.distance_to(origin)
		var existing: bool=is_instance_valid(entry["creature"])
		var available: bool=distance<26.0 and _encounter_visible(site)
		var status: String=COMBAT_LEDGER.status(catalog,character_snapshot.get("state",{}),site["id"],now) if available else ""
		var d: Dictionary=entry["def"]
		var engaged: bool=battle_live and battle!=null and battle.get("e").get("site",{}).get("id")==site["id"]
		entry["node"].visible=false
		entry["wanted"]=available and not engaged and status=="active" and distance<(24.0 if existing else 20.0) and (not site.get("observe",false) or not site.get("compact",false))
		if distance>=26.0: entry["failed"]=false
		if entry["wanted"]:
			entry["distance"]=distance
			encounter_candidates.append(entry)
		var text: String=str(site["name"])+(" · Model unavailable" if entry["failed"] and entry["wanted"] else "")
		if entry["node"].text!=text: entry["node"].text=text
	encounter_candidates.sort_custom(func(a: Dictionary,b: Dictionary): return float(a["distance"])<float(b["distance"]))
	for i in range(encounter_candidates.size()):
		if i>=14: encounter_candidates[i]["wanted"]=false
	for entry in encounter_markers:
		if not entry["wanted"] and is_instance_valid(entry["creature"]):
			entry["creature"].hide()
			entry["creature"].queue_free()
			entry["creature"]=null
			entry["patrol"]=null
			var site: Dictionary=entry["site"]
			entry["node"].position=Vector3(site["x"],_walk_height(Vector2(site["x"],site["z"]))+1.4,site["z"])

func _patrol_allowed(point: Vector2,gate: String) -> bool:
	return is_instance_valid(source_map) and _walkable(point) and source_map.call("gate",point)==gate

func _creature_space(point: Vector2,except_id: String) -> bool:
	for other in encounter_candidates:
		if str(other["site"]["id"])==except_id or not is_instance_valid(other["creature"]) or not other["creature"].visible: continue
		var other_position: Vector3=other["creature"].position
		if point.distance_squared_to(Vector2(other_position.x,other_position.z))<1.45*1.45: return false
	return true

func _new_patrol(entry: Dictionary) -> void:
	var actor: Node3D=entry["creature"]
	var site: Dictionary=entry["site"]
	var d: Dictionary=entry["def"]
	var origin:=Vector2(site["x"],site["z"])
	var id: String=str(site["id"])
	var gate: String=str(site["gate"])
	var allowed:=func(point: Vector2) -> bool: return _patrol_allowed(point,gate) and _creature_space(point,id)
	var home: Vector2=origin
	var best: float=INF
	var found: bool=false
	var phase: float=float(posmod(hash(id),628))*0.01
	# Prefer an accessible habitat with space from all other actors.
	for ring in [0.0,1.8,3.0,4.2,5.4]:
		for i in range(12):
			var angle: float=phase+float(i)*TAU/12.0
			var point: Vector2=origin+Vector2(cos(angle),sin(angle))*float(ring)
			if not allowed.call(point): continue
			var score: float=float(ring)+(10.0 if _combat_safe(point) else 0.0)
			if score<best:
				best=score
				home=point
				found=true
		if found and best<10.0: break
	if not found:
		actor.hide()
		entry["patrol"]=null
		return
	var patrol: RefCounted=PATROL.new()
	var radius: float=1.5 if d.get("boss",false) else 3.2
	var start: Vector2=patrol.call("setup",home,id,float(actor.get("patrol_speed"))*(0.78 if d.get("boss",false) else 1.0),allowed,radius)
	entry["patrol"]=patrol
	actor.position=Vector3(start.x,_walk_height(start),start.y)
	actor.rotation.y=float(patrol.get("heading"))
	actor.show()

func _update_encounter_markers(p: Vector2,delta: float=0.0) -> void:
	CREATURE.drain_prefetch()
	encounter_refresh+=maxf(delta,0.0)
	if encounter_refresh>=0.25 or not encounter_focus.is_finite() or encounter_focus.distance_to(p)>1.0:
		encounter_refresh=0.0
		encounter_focus=p
		_refresh_encounter_visibility(p)
	var reduced: bool=bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false
	var spawned: bool=false
	var requests: int=0
	# At most one new skeletal instance per frame; disk imports are threaded.
	for entry in encounter_candidates:
		if not entry["wanted"]: continue
		var site: Dictionary=entry["site"]
		var d: Dictionary=entry["def"]
		if battle_live and battle!=null and battle.get("e").get("site",{}).get("id")==site["id"]: continue
		if not is_instance_valid(entry["creature"]) and not entry["failed"] and not spawned and requests<3:
			requests+=1
			if not CREATURE.prefetch(d): continue
			if npc_spawned_frame==Engine.get_process_frames(): continue
			spawned=true
			if is_instance_valid(source_map): source_map.set("defer_stream_frame",Engine.get_process_frames())
			var creature:=CREATURE.new()
			add_child(creature)
			creature.position=Vector3(site["x"],_walk_height(Vector2(site["x"],site["z"])),site["z"])
			if creature.build(d,site.get("rare",false)):
				entry["creature"]=creature
				creature.hide()
				_new_patrol(entry)
			else:
				entry["failed"]=true
				push_warning("Creature visual unavailable: "+str(site["id"])+" · "+str(creature.get("failure_reason")))
				creature.queue_free()
		if not is_instance_valid(entry["creature"]): continue
		var actor: Node3D=entry["creature"]
		if entry["patrol"]==null:
			if encounter_refresh<delta: _new_patrol(entry)
			if entry["patrol"]==null: continue
		if not actor.visible: actor.show()
		if actor.process_mode==Node.PROCESS_MODE_DISABLED: actor.process_mode=Node.PROCESS_MODE_INHERIT
		_patrol_creature(entry,delta,reduced)
		entry["node"].position=actor.position+Vector3.UP*float(actor.call("overhead"))
	var nearest: Dictionary=_nearest_encounter()
	for entry in encounter_markers:
		var tag: Label3D=entry["node"]
		tag.visible=not battle_live and not nearest.is_empty() and entry["site"]["id"]==nearest["id"] and (entry["site"].get("observe",false) or (is_instance_valid(entry["creature"]) and entry["creature"].visible))
	var hint: String="" if battle_live or nearest.is_empty() else str(nearest["name"])
	if combat_hint.text!=hint: combat_hint.text=hint
	if is_instance_valid(fight_button):
		fight_button.disabled=nearest.is_empty() or character_snapshot.get("state",{}).is_empty() or battle_live
		fight_button.text=""
	if not battle_live and is_instance_valid(battle_hud): battle_hud.call("update_actions",null,not character_snapshot.get("state",{}).is_empty())

func _patrol_creature(entry: Dictionary,dt: float,reduced: bool=false) -> void:
	if dt<=0 or not is_instance_valid(entry["creature"]): return
	var actor: Node3D=entry["creature"]
	var site: Dictionary=entry["site"]
	var patrol: RefCounted=entry["patrol"]
	var allowed:=func(point: Vector2) -> bool: return _patrol_allowed(point,str(site["gate"])) and _creature_space(point,str(site["id"]))
	var next: Vector2=patrol.call("step",dt,allowed)
	actor.position=Vector3(next.x,_walk_height(next),next.y)
	actor.rotation.y=float(patrol.get("heading"))
	actor.call("locomote",float(patrol.get("actual_speed")),dt,reduced)

func _open_encounter() -> void:
	if not _world_panel_available(): return
	var site: Dictionary=_nearest_encounter()
	if site.is_empty():
		_notice("Approach a creature to engage.")
		return
	modal=BATTLE_PANEL.new()
	_add_overlay_child(modal)
	modal.call("offer",catalog,character_snapshot.get("state",{}),site,practice_mode,not _combat_safe(Vector2(player.position.x,player.position.z)),_can_progress() and not practice_mode)
	modal.connect("closed",func(): _close_modal())
	modal.connect("start_requested",func(id: String,mode: String,live: bool): _start_battle(id,mode,live))
	modal.connect("action_requested",func(action: String): _battle_turn(action))
	modal.connect("retreat_requested",func(): _close_modal())
	modal.connect("observe_requested",func(id: String,stage: int): _observe_legend(id,stage))

func _observe_legend(id: String,stage: int) -> void:
	if not _can_progress() or battle!=null or not is_instance_valid(modal): return
	var site: Dictionary=_nearest_encounter()
	if site.get("id")!=id or not site.get("observe",false) or int(site.get("stage",-1))!=stage: return
	var before: Dictionary=character_snapshot["state"]
	var next_state: Dictionary=before.duplicate(true)
	var stamp: String=Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()))+".000Z"
	var result: Dictionary=COMBAT_LEDGER.record_observation(catalog,next_state,site["legend"],stage,stamp)
	if result.is_empty() or not SAVE_CONTRACT.same_json(before["xp"],next_state["xp"]) or SAVE_CONTRACT.prepare("practice-owner","practice-revision",before,next_state,catalog["skills"]).is_empty(): return
	_close_modal()
	if not practice_mode:
		if not await _commit_cloud(next_state): return
	else:
		practice_serial+=1
		var next: Dictionary=character_snapshot.duplicate(true)
		next["state"]=next_state
		next["revision"]="practice:"+str(practice_serial)
		apply_snapshot(next)
	if is_instance_valid(soundscape):
		soundscape.call("discover_event",{"legend":result["resolved"]})
		soundscape.call("play_reward","legend" if result["resolved"] else "action")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.custom_minimum_size=Vector2(420,180)
	_add_overlay_child(dialog)
	modal=dialog
	var stack:=VBoxContainer.new()
	dialog.add_child(stack)
	var label:=Label.new()
	label.text=str(site["name"])+"\n"+str(result["body"])+("\nRecovered "+str(result["reward"]) if result["resolved"] else "")
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x=420
	stack.add_child(label)
	if not result["resolved"]:
		var find_next:=Button.new()
		find_next.text="Find next sighting"
		stack.add_child(find_next)
		find_next.pressed.connect(func():
			for entry in COMBAT_LEDGER.sites(catalog):
				if entry.get("legend")==site["legend"] and _encounter_visible(entry):
					_set_waypoint(Vector2(entry["x"],entry["z"]))
					break
			_close_modal())
	var done:=Button.new()
	done.text="Continue"
	stack.add_child(done)
	done.pressed.connect(_close_modal)

func _start_battle(id: String,mode: String,live: bool=false,direct: bool=false) -> void:
	if cloud_busy or cloud_blocked or battle!=null or (not direct and not is_instance_valid(modal)) or character_snapshot.get("state",{}).is_empty(): return
	var site: Dictionary=_nearest_encounter() if not direct else _direct_target(id)
	if site.get("id")!=id: return
	var session: RefCounted=BATTLE.new()
	if not session.call("start",catalog,character_snapshot.get("state",{}),id,mode,int(Time.get_unix_time_from_system()*1000),str(character_snapshot["revision"]),practice_rng.randi()):
		if is_instance_valid(modal): modal.call("offer",catalog,character_snapshot.get("state",{}),site,practice_mode,not _combat_safe(Vector2(player.position.x,player.position.z)),_can_progress() and not practice_mode)
		_notice(str(session.get("start_error")))
		return
	battle_rehearsal=not _can_progress()
	direct_battle=direct
	voluntary_safe_battle=direct and _combat_safe(Vector2(player.position.x,player.position.z))
	if (live and (direct or not site.get("compact",false))) or (_can_progress() and not practice_mode):
		var creature: Node3D
		# Transfer the actual streamed actor, avoiding a reload and visual snap.
		for entry in encounter_markers:
			if entry["site"]["id"]==id and is_instance_valid(entry["creature"]) and entry["creature"].visible:
				creature=entry["creature"]
				entry["creature"]=null
				entry["patrol"]=null
				entry["wanted"]=false
				entry["node"].hide()
				break
		var reused: bool=is_instance_valid(creature)
		if not reused:
			creature=CREATURE.new()
			add_child(creature)
			if not creature.call("build",session.get("e")["def"],site.get("rare",false)):
				creature.queue_free()
				if is_instance_valid(modal): modal.call("offer",catalog,character_snapshot.get("state",{}),site,practice_mode)
				else: _notice("Creature model is unavailable.")
				return
		battle_actor=creature
		battle=session
		battle.call("begin_live")
		if reused:
			battle.get("e")["x"]=creature.position.x
			battle.get("e")["z"]=creature.position.z
			battle.get("e")["heading"]=creature.rotation.y
		battle_visual_ready=false
		encounter_refresh=1.0
		battle_live=true
		battle_accumulator=0
		battle_commit_clock=0
		battle_event_seen=-1
		var offer: Control=modal
		modal=null
		if is_instance_valid(offer): offer.queue_free()
		_make_battle_ring()
		battle_hud.show()
		if is_instance_valid(target_dock): target_dock.show()
		if battle_rehearsal: _notice("Local combat rehearsal. Cloud progression is unchanged.")
		_accept_battle_snapshot()
		_render_live()
		return
	battle=session
	_accept_battle_snapshot()
	modal.call("show_battle",battle)

func _accept_battle_snapshot() -> bool:
	if battle==null or battle.get("base_revision")!=character_snapshot.get("revision"): return false
	# The session owns a deep copy; the rehearsal never touches the cloud character.
	if battle_rehearsal or (cloud_commit.is_valid() and not practice_mode): return not battle.call("snapshot").is_empty()
	if not practice_mode: return false
	var previous_snapshot: Dictionary=character_snapshot
	var previous: Dictionary=previous_snapshot["state"]
	var next_state: Dictionary=battle.call("snapshot")
	if next_state.is_empty() or SAVE_CONTRACT.prepare("practice-owner","practice-revision",previous,next_state,catalog["skills"]).is_empty(): return false
	if SAVE_CONTRACT.same_json(previous,next_state): return true
	practice_serial+=1
	var next: Dictionary=character_snapshot.duplicate(true)
	next["state"]=next_state
	next["equipment"]=ECONOMY.visual(catalog,next_state)
	next["revision"]="practice:"+str(practice_serial)
	battle.set("base_revision",next["revision"])
	apply_snapshot(next)
	level_up_director.accept(previous_snapshot,character_snapshot,catalog.get("skills",[]),"practice","combat",catalog)
	return true

func _battle_turn(action: String) -> void:
	if battle==null or not is_instance_valid(modal) or (not practice_mode and not battle_rehearsal): return
	if battle.get("base_revision")!=character_snapshot.get("revision"): return
	if not battle.call("turn",action,int(Time.get_unix_time_from_system()*1000)): return
	if not _accept_battle_snapshot():
		battle=null
		_close_modal()
		return
	if battle.get("outcome")=="Defeat":
		var opponent: String=str(battle.get("e").get("def",{}).get("name","the enemy"))
		battle=null
		_close_modal()
		_show_death_screen(opponent,"You will awaken at Alderwick.")
		return
	if battle.get("outcome")=="Victory" and is_instance_valid(soundscape):
		var d: Dictionary=battle.get("e")["def"]
		soundscape.call("play_reward","boss" if d["boss"] else "species" if battle.get("result").get("first",false) else "kill")
	modal.call("show_battle",battle)

func _open_recovery() -> void:
	if battle!=null or not _world_panel_available(): return
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.custom_minimum_size=Vector2(420,220)
	_add_overlay_child(dialog)
	modal=dialog
	var stack:=VBoxContainer.new()
	dialog.add_child(stack)
	var s: Dictionary=character_snapshot.get("state",{})
	if s.is_empty():
		var unavailable:=Label.new()
		unavailable.text="No adventurer loaded."
		stack.add_child(unavailable)
	else:
		var stats: Dictionary=COMBAT_RULES.stats(catalog,s)
		var hp: float=float(s.get("combatV56",{}).get("hp",stats["max"]))
		var safe: bool=is_instance_valid(room) or _combat_safe(Vector2(player.position.x,player.position.z))
		var label:=Label.new()
		label.text="VITALITY & RECOVERY\nHP %d / %d\n%s" % [hp,stats["max"],"Protected settlement · full rest is free" if safe else "Reach a protected settlement to rest"]
		stack.add_child(label)
		for pair in [["Rest fully","rest","",safe and hp<stats["max"]],["Trail provisions · 12 gp","buy","Trail provisions",safe and s["coins"]>=12],["Restorative draught · 28 gp","buy","Restorative draught",safe and s["coins"]>=28]]:
			var b:=Button.new()
			b.text=pair[0]
			b.disabled=not _can_progress() or not pair[3]
			stack.add_child(b)
			b.pressed.connect(func(): _recovery_action(pair[1],pair[2]))
		for name in s.get("inventory",{}):
			if s["inventory"][name]<=0 or catalog.get("items",{}).get(name,{}).get("slot")!="food": continue
			var b:=Button.new()
			b.text="Consume "+name+" × "+str(int(s["inventory"][name]))
			b.disabled=not _can_progress() or hp>=stats["max"]
			stack.add_child(b)
			b.pressed.connect(func(): _recovery_action("food",name))
		var locate:=Button.new()
		locate.text="Find protected settlement"
		stack.add_child(locate)
		locate.disabled=not is_instance_valid(source_map)
		locate.pressed.connect(func():
			if not is_instance_valid(source_map): return
			var outside: Vector3=return_position if is_instance_valid(room) else player.position
			var p:=Vector2(outside.x,outside.z)
			var best: Variant=null
			var distance: float=INF
			for a in catalog.get("combat",{}).get("safePoints",[]):
				var point:=Vector2(a["x"],a["z"])
				if not source_map.call("walkable",point): continue
				var d: float=p.distance_to(point)
				if d<distance:
					distance=d
					best=point
			if best is Vector2:
				_set_waypoint(best)
				_close_modal())
	var close:=Button.new()
	close.text="Return"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _recovery_action(action: String,item: String) -> void:
	if not _can_progress() or battle!=null or not is_instance_valid(modal): return
	var safe: bool=is_instance_valid(room) or _combat_safe(Vector2(player.position.x,player.position.z))
	var before: Dictionary=character_snapshot["state"]
	var s: Dictionary=before.duplicate(true)
	var stats: Dictionary=COMBAT_RULES.stats(catalog,s)
	var x: Dictionary=COMBAT_LEDGER.state(s,int(stats["max"]))
	match action:
		"rest":
			if not safe or x["hp"]>=stats["max"]: return
			x["hp"]=stats["max"]
		"buy":
			if not safe or item not in ["Trail provisions","Restorative draught"]: return
			var price: int=12 if item=="Trail provisions" else 28
			if s["coins"]<price: return
			s["coins"]-=price
			s["inventory"][item]=int(s["inventory"].get(item,0))+1
			if item not in s["collection"]: s["collection"].append(item)
		"food":
			if COMBAT_LEDGER.consume(catalog,s,item,stats)<=0: return
		_: return
	if not SAVE_CONTRACT.same_json(before["xp"],s["xp"]) or SAVE_CONTRACT.prepare("practice-owner","practice-revision",before,s,catalog["skills"]).is_empty(): return
	_close_modal()
	if not practice_mode:
		if not await _commit_cloud(s): return
	else:
		practice_serial+=1
		var next: Dictionary=character_snapshot.duplicate(true)
		next["state"]=s
		next["revision"]="practice:"+str(practice_serial)
		apply_snapshot(next)
	if is_instance_valid(soundscape): soundscape.call("play_combat","heal" if action!="buy" else "coin",player.position,0.8)
	_open_recovery()

func _combat_safe(p: Vector2) -> bool:
	for a in catalog.get("combat",{}).get("safePoints",[]):
		if p.distance_to(Vector2(a["x"],a["z"]))-float(a["r"])<1.6: return true
	return false

func _combat_line(a: Vector2,b: Vector2) -> bool:
	var count: int=maxi(1,ceili(a.distance_to(b)/0.22))
	for i in range(count+1):
		if not _walkable(a.lerp(b,float(i)/count)): return false
	return true

func _direct_target(id: String="") -> Dictionary:
	if not is_instance_valid(player) or is_instance_valid(room): return {}
	var state: Dictionary=character_snapshot.get("state",{})
	if state.is_empty(): return {}
	var stats: Dictionary=COMBAT_RULES.stats(catalog,state)
	var origin:=Vector2(player.position.x,player.position.z)
	var best: Dictionary={}
	var distance: float=INF
	for entry in encounter_markers:
		var site: Dictionary=entry["site"]
		if site.get("observe",false) or (not id.is_empty() and site["id"]!=id): continue
		var actor: Node3D=entry["creature"]
		if not is_instance_valid(actor) or not actor.visible or not _encounter_visible(site): continue
		var point:=Vector2(actor.position.x,actor.position.z)
		var d: float=origin.distance_to(point)
		var reach: float=float(stats["range"])+float(entry["def"].get("size",1.0))*0.20
		if d>reach or d>=distance or not _combat_line(origin,point): continue
		distance=d
		best=site
	return best

func _combat_command(action: String,target_id: String="") -> void:
	if ae4_layer!="legacy" or cloud_busy or cloud_blocked or photo_active or is_instance_valid(room) or is_instance_valid(modal): return
	if action=="retreat":
		if battle_live: _stop_live("Retreated.")
		return
	if battle_live:
		_live_action(action)
		return
	if action not in ["attack","heavy"]:
		if action=="special": _notice("Build special charge with normal or heavy attacks.")
		if action=="food": _notice("Use recovery (U) outside combat.")
		return
	var site: Dictionary=_direct_target(target_id)
	if site.is_empty():
		_notice("Move within weapon range of a creature.")
		return
	var modes: Array=COMBAT_RULES.catalog(catalog).get("modes",[])
	if modes.is_empty(): return
	var mode: String=str(modes[0]["id"])
	for candidate in modes:
		if candidate["id"]=="normal": mode="normal"
	if site.has("legend") and modes.size()>2: mode=str(modes[2]["id"])
	_start_battle(str(site["id"]),mode,true,true)
	if battle_live: _live_action(action)

func _clicked_creature(screen: Vector2) -> String:
	if not is_instance_valid(camera): return ""
	if battle_live and battle!=null:
		return str(battle.get("e")["site"]["id"]) if _creature_screen_hit(battle_actor,screen) else ""
	var best: String=""
	var nearest_depth: float=INF
	for entry in encounter_markers:
		var actor: Node3D=entry["creature"]
		if not is_instance_valid(actor) or not actor.visible or entry["site"].get("observe",false): continue
		var depth: float=camera.global_position.distance_squared_to(actor.global_position)
		if _creature_screen_hit(actor,screen) and depth<nearest_depth:
			nearest_depth=depth
			best=str(entry["site"]["id"])
	return best

func _creature_screen_hit(actor: Node3D,screen: Vector2) -> bool:
	if not is_instance_valid(actor) or not actor.visible: return false
	var height: float=maxf(0.35,float(actor.get("visual_height")))
	var center: Vector3=actor.global_position+Vector3.UP*(height*0.52+float(actor.get("hover_height")))
	if camera.is_position_behind(center): return false
	var projected: Vector2=camera.unproject_position(center)
	var top: Vector2=camera.unproject_position(center+Vector3.UP*height*0.5)
	var radius: float=clampf(projected.distance_to(top)*1.3,12.0,65.0)
	return projected.distance_to(screen)<=radius

func _live_action(action: String) -> void:
	if battle==null or not battle_live or is_instance_valid(modal): return
	var p:=Vector2(player.position.x,player.position.z)
	if not battle.call("live_action",action,p,Callable(self,"_combat_line")): return
	if modular!=null:
		var role: String=action
		var duration: float=0.55
		if action in ["attack","heavy","special"]:
			var plan: Dictionary=battle.get("pending")
			var type: String=plan.get("type","sword")
			role=modular.call("weapon_attack_role",type,action)
			duration=float(plan.get("total",0.9))
		elif action=="prayer": role="ward"
		elif action=="dodge": duration=0.70
		elif action=="guard": duration=1.5
		# A non-cancelling ward must not overwrite an in-flight attack pose.
		if role!="food" and not (role=="ward" and not battle.get("pending").is_empty()):
			var direction: Vector2=Vector2(battle.call("enemy_position"))-p
			heading=atan2(direction.x,direction.y)
			player.rotation.y=heading
			modular.call("play_combat",role,duration)
			if action in ["attack","heavy","special"]: modular.call("sync_attack",battle.get("pending"),0.0)
	if action in ["attack","heavy","special","dodge"]: velocity_flat=Vector2.ZERO
	if action=="dodge":
		var direction:=Vector2((1.0 if Input.is_physical_key_pressed(KEY_D) else 0.0)-(1.0 if Input.is_physical_key_pressed(KEY_A) else 0.0),(1.0 if Input.is_physical_key_pressed(KEY_S) else 0.0)-(1.0 if Input.is_physical_key_pressed(KEY_W) else 0.0))
		dodge_direction=direction.normalized().rotated(-yaw) if not direction.is_zero_approx() else (p-Vector2(battle.call("enemy_position"))).normalized()
		if dodge_direction.is_zero_approx(): dodge_direction=Vector2(0,1).rotated(-yaw)
		dodge_remaining=0.18
	_accept_battle_snapshot()
	_play_battle_events()

func _make_battle_ring() -> void:
	battle_ring=MeshInstance3D.new()
	var shape:=PlaneMesh.new()
	shape.size=Vector2(2.0,2.0)
	battle_ring.mesh=shape
	battle_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/combat_telegraph.gdshader")
	battle_ring.material_override=material
	add_child(battle_ring)
	battle_ring.hide()

func _render_live(dt: float=0.0) -> void:
	if battle==null: return
	var e: Dictionary=battle.get("e")
	var p: Vector2=battle.call("enemy_position")
	var reduced: bool=bool(atmosphere.get("reduced_motion")) if is_instance_valid(atmosphere) else false
	var plan: Dictionary=battle.get("pending")
	if modular!=null:
		var shown_time: float=float(plan.get("elapsed",0.0))+battle_accumulator
		if not plan.get("released",false): shown_time=minf(shown_time,float(plan.get("release",0.0)))
		modular.call("sync_attack",plan,shown_time)
	if is_instance_valid(battle_fx): battle_fx.call("set_trail",modular,plan,reduced)
	if is_instance_valid(battle_actor):
		var target:=Vector3(p.x,_walk_height(p),p.y)
		var before: Vector3=battle_actor.position
		var snap: bool=not battle_visual_ready or before.distance_to(target)>2.0 or dt<=0.0
		battle_actor.position=target if snap else before.lerp(target,1.0-exp(-dt*23.0))
		var shown: Vector3=battle_actor.position
		var visual_point:=Vector2(shown.x,shown.z)
		battle_actor.position.y=_walk_height(visual_point)
		battle_actor.rotation.y=float(e.get("heading",0)) if snap else lerp_angle(battle_actor.rotation.y,float(e.get("heading",0)),1.0-exp(-dt*13.0))
		battle_visual_ready=true
		var speed: float=Vector2(shown.x-before.x,shown.z-before.z).length()/maxf(dt,0.001) if not snap else 0.0
		if e["state"]=="windup":
			var intent: Dictionary=e.get("intent",{})
			var serial: int=int(battle.get("attack_serial"))
			if not bool(battle_actor.call("boss_windup",intent,float(e["timer"]),int(e["phase"]),serial)) and not bool(battle_actor.call("creature_windup",intent,float(e["timer"]),serial)):
				var rate: float=battle_actor.call("attack_rate",float(intent.get("wind",0.75)))
				battle_actor.call("pose","attack",rate,serial)
			battle_actor.call("present_motion",dt,reduced)
		elif e["state"]=="recover" and bool(e["def"]["boss"]) and bool(battle_actor.call("boss_recover",float(e["timer"]),int(battle.get("attack_serial")),boss_interrupted_serial==int(battle.get("attack_serial")))):
			battle_actor.call("present_motion",dt,reduced)
		elif e["state"]=="recover" and speed<0.15 and bool(battle_actor.call("creature_recover",float(e["timer"]),int(battle.get("attack_serial")),boss_interrupted_serial==int(battle.get("attack_serial")))):
			battle_actor.call("present_motion",dt,reduced)
		elif float(battle_actor.get("reaction_left"))>0.0 and battle_actor.get("clips").has("hit"):
			battle_actor.call("pose","hit",1.0,int(battle_actor.get("reaction_serial")))
			battle_actor.call("present_motion",dt,reduced)
		elif e["state"]=="recover" and speed<0.15 and bool(battle_actor.call("finish_attack",float(e["timer"]))):
			battle_actor.call("present_motion",dt,reduced)
		else:
			battle_actor.call("locomote",speed if e["state"] in ["chase","recover"] else 0.0,dt,reduced)
	if is_instance_valid(battle_ring):
		battle_ring.visible=e["state"]=="windup"
		if battle_ring.visible:
			var intent: Dictionary=e["intent"]
			var center: Vector2=PC9.center(intent,p)
			battle_ring.position=Vector3(center.x,_walk_height(center)+0.06,center.y)
			battle_ring.scale=Vector3.ONE*float(intent["radius"])
			var warning: ShaderMaterial=battle_ring.material_override as ShaderMaterial
			warning.set_shader_parameter("warning_color",BATTLE_FX.spell_color(str(intent["kind"])))
			warning.set_shader_parameter("progress",clampf(1.0-float(e["timer"])/maxf(0.01,float(intent["wind"])),0.0,1.0))
			warning.set_shader_parameter("reduced_motion",reduced)
			warning.set_shader_parameter("motif",PC9.motif(str(intent["kind"])) if bool(e["def"]["boss"]) else 0)
			warning.set_shader_parameter("phase",int(e["phase"]))
	battle_hud.call("update_encounter",battle)
	vitality_bar.max_value=maxf(1.0,float(battle.get("stats")["max"]))
	vitality_bar.value=float(battle.call("hp"))
	vitality_text.text="%d / %d" % [int(vitality_bar.value),int(vitality_bar.max_value)]

func _tick_live(delta: float,p: Vector2) -> void:
	if battle==null: return
	if battle.get("base_revision")!=character_snapshot.get("revision") or is_instance_valid(room):
		_stop_live("Encounter interrupted.")
		return
	battle_accumulator+=minf(delta,0.2)
	while battle_accumulator>=1.0/30.0 and battle.get("outcome")=="":
		battle_accumulator-=1.0/30.0
		var gate: String=battle.get("e")["def"]["gate"]
		var walk:=func(pos: Vector2) -> bool: return _walkable(pos) and source_map.call("gate",pos)==gate
		if voluntary_safe_battle and not _combat_safe(p): voluntary_safe_battle=false
		var safe:=func(pos: Vector2) -> bool: return not voluntary_safe_battle and _combat_safe(pos)
		battle.call("live_step",1.0/30.0,p,walk,Callable(self,"_combat_line"),safe,int(Time.get_unix_time_from_system()*1000))
	battle_commit_clock+=delta
	if battle_commit_clock>=0.25 or battle.get("outcome")!="":
		battle_commit_clock=0
		if not _accept_battle_snapshot():
			_stop_live("Encounter state invalidated.")
			return
	var presentation_events: Array=battle.call("drain_events")
	for event in presentation_events:
		if event["kind"]=="interrupt": boss_interrupted_serial=int(event["attack_id"])
	_render_live(delta)
	_play_battle_events(presentation_events)
	if battle.get("outcome")!="":
		var outcome: String=battle.get("outcome")
		if outcome=="Victory" and is_instance_valid(battle_fx) and is_instance_valid(battle_actor):
			battle_fx.call("retire_actor",battle_actor)
			battle_actor=null
		_clear_live_visuals(outcome=="Victory")
		var defeated: bool=outcome=="Defeat"
		var opponent: String=str(battle.get("e").get("def",{}).get("name","the enemy"))
		if not practice_mode and not battle_rehearsal:
			var candidate: Dictionary=battle.call("snapshot")
			battle=null
			var saved: bool=await _commit_cloud(candidate,"Overview","","combat")
			if saved: _notice(outcome+" · cloud saved")
			_update_snapshot_label()
			if defeated: _show_death_screen(opponent,"Defeat saved to your account." if saved else "Save not confirmed. Recover the pending save from Account.")
			return
		if defeated:
			battle=null
			_update_snapshot_label()
			_show_death_screen(opponent,"You will awaken at Alderwick.")
			return
		if direct_battle or outcome=="Retreated":
			var result_note: String=str(battle.get("note"))
			if battle_rehearsal and outcome=="Victory": result_note="Victory · local rehearsal (no saved rewards)"
			battle=null
			_update_snapshot_label()
			_notice(result_note)
			return
		modal=BATTLE_PANEL.new()
		_add_overlay_child(modal)
		modal.connect("closed",func(): _close_modal())
		modal.set("rehearsal",battle_rehearsal)
		modal.call("show_battle",battle)

func _play_battle_events(batch: Variant=null) -> void:
	if battle==null: return
	var d: Dictionary=battle.get("e")["def"]
	var pending_events: Array=battle.call("drain_events") if batch==null else batch
	for event in pending_events:
		var kind: String=event["kind"]
		if kind=="interrupt": boss_interrupted_serial=int(event["attack_id"])
		if kind=="phase" and bool(d["boss"]): _notice(str(d["name"])+" · Phase "+str(event["phase"])+" · "+str(PC9.profile(str(d["gate"]))["title"]))
		var point: Vector2=event["enemy"]
		var contact_height: float=float(battle_actor.get("visual_height"))*0.56+float(battle_actor.get("hover_height")) if is_instance_valid(battle_actor) else 0.85
		var enemy:=Vector3(point.x,_walk_height(point)+contact_height,point.y)
		var user:=player.global_position+Vector3.UP*0.9
		var muzzle: Vector3=user
		if modular!=null and is_instance_valid(modular.get("weapon")):
			var held: Node3D=modular.get("weapon")
			muzzle=held.global_position
			var held_mesh: MeshInstance3D=held as MeshInstance3D
			if event["type"]=="staff" and held_mesh!=null and held_mesh.mesh!=null:
				var bounds: AABB=held_mesh.mesh.get_aabb()
				muzzle=held_mesh.to_global(Vector3(bounds.get_center().x,bounds.end.y,bounds.get_center().z))
		if is_instance_valid(battle_actor) and kind=="hit" and int(event["damage"])>0:
			battle_actor.call("react",event["action"] in ["heavy","special"],int(event["serial"]),user)
		event["material"]=PC8.surface(str(d["shape"]))
		if is_instance_valid(battle_fx): battle_fx.call("emit_event",event,user,enemy,d["boss"],muzzle)
		var cue: String=""
		var at: Vector3=enemy
		match kind:
			"release":
				cue="magic" if event["type"]=="staff" else "bow" if event["type"]=="bow" else "sword"
				at=muzzle
			"hit":
				cue="heavy" if event["action"] in ["heavy","special"] else str(event["material"])
			"take":
				cue="damage";at=user
				if modular!=null and battle.get("pending").is_empty(): modular.call("play_combat","hit",0.45)
			"block","guard":
				cue="guard"
				if kind=="guard" or event.get("source","player")=="enemy": at=user
			"miss","dodge","evade":
				cue="dodge"
				if kind=="dodge" or (kind=="evade" and event.get("source","player")=="enemy"): at=user
			"ward": cue="magic";at=user
			"heal": cue="heal";at=user
			"windup": cue="windup"
			"phase": cue="magic"
			"interrupt": cue="guard"
			"enemy_release": cue="heavy" if bool(d["boss"]) else ""
			"victory": cue="death"
		if is_instance_valid(soundscape):
			if not cue.is_empty(): soundscape.call("play_combat",cue,at,0.55 if kind=="windup" else 0.60 if kind=="release" else 1.0,str(battle.get_instance_id())+":"+str(event["serial"])+":"+kind)
			if kind=="victory": soundscape.call("play_reward","boss" if d["boss"] else "species" if battle.get("result").get("first",false) else "kill")

func _clear_live_visuals(keep_victory: bool=false) -> void:
	if is_instance_valid(battle_fx):
		if keep_victory: battle_fx.call("finish_trail")
		else: battle_fx.call("clear_all")
	battle_live=false
	boss_interrupted_serial=-1
	battle_visual_ready=false
	encounter_refresh=1.0
	if modular!=null: modular.call("cancel_combat")
	if is_instance_valid(gait): gait.call("reset")
	if is_instance_valid(battle_actor): battle_actor.queue_free()
	battle_actor=null
	if is_instance_valid(battle_ring): battle_ring.queue_free()
	battle_ring=null
	if is_instance_valid(battle_hud): battle_hud.hide()
	if is_instance_valid(target_dock): target_dock.hide()
	dodge_remaining=0.0
	voluntary_safe_battle=false
	if is_instance_valid(battle_hud): battle_hud.call("update_actions",null,not character_snapshot.get("state",{}).is_empty())

func _show_death_screen(opponent: String,detail: String) -> void:
	_close_modal()
	var screen:=ColorRect.new()
	screen.color=Color(0.055,0.012,0.009,0.94)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_STOP
	screen.set_meta("death_screen",true)
	_add_overlay_child(screen)
	modal=screen
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var frame:=PanelContainer.new()
	frame.custom_minimum_size.x=420
	frame.add_theme_stylebox_override("panel",UI_STYLE.surface(Color("#211511"),Color("#9a6945"),24.0))
	center.add_child(frame)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",16)
	frame.add_child(stack)
	var title: Label=UI_STYLE.label(stack,"YOU HAVE FALLEN",34,Color("#d98a70"))
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var text: Label=UI_STYLE.label(stack,"Defeated by "+opponent+"\n"+detail,16,UI_STYLE.TEXT)
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var respawn:=Button.new()
	respawn.text="Awaken in Alderwick"
	UI_STYLE.primary(respawn)
	stack.add_child(respawn)
	respawn.pressed.connect(_dismiss_death)
	respawn.grab_focus()

func _dismiss_death() -> void:
	if not is_instance_valid(modal) or not modal.has_meta("death_screen"): return
	_close_modal()
	_respawn_player()

func _respawn_player() -> void:
	ae4_layer="legacy"
	var p:=Vector2.ZERO
	if not _walkable(p): p=_npc_spot(p)
	player.position=Vector3(p.x,_walk_height(p),p.y)
	velocity_flat=Vector2.ZERO
	if is_instance_valid(gait): gait.call("reset")
	if is_instance_valid(source_map): source_map.call("stream_at",p,true)
	_update_people(p,true)
	encounter_refresh=1.0
	route_checked_from=Vector2.INF
	_update_camera(1.0)

func _stop_live(reason: String) -> void:
	var candidate: Dictionary={}
	if battle!=null:
		battle.call("retreat")
		battle.set("note",reason)
		_accept_battle_snapshot()
		if not practice_mode and not battle_rehearsal: candidate=battle.call("snapshot")
	battle=null
	_clear_live_visuals()
	if not candidate.is_empty(): await _commit_cloud(candidate,"Overview","","combat")
	_update_snapshot_label()

func _ae10_nearest() -> Dictionary:
	if not _ae4_travel_allowed() or ae4_layer!="annex" or is_instance_valid(room) or not is_instance_valid(source_map) or photo_active or is_instance_valid(modal): return {}
	var plan: RefCounted=source_map.get("annex_exploration")
	var here:=Vector2(player.position.x,player.position.z)
	var row: Dictionary=plan.call("nearest",here,source_map.get("loaded"))
	if not row.is_empty() and _first_person() and here.distance_to(row.point)>0.25 and not PERSPECTIVE.facing(yaw,here,row.point): return {}
	return row

func _ae10_notes(site: Dictionary={}) -> void:
	if not _ae4_travel_allowed() or ae4_layer!="annex" or is_instance_valid(room) or not is_instance_valid(source_map) or photo_active or is_instance_valid(modal): return
	var plan: RefCounted=source_map.get("annex_exploration")
	if not plan.get("ready"): return
	if not site.is_empty():
		var nearest: Dictionary=_ae10_nearest()
		if nearest.get("id","")!=site.get("id","") or not plan.call("inspect",str(site.id)): return
		field_archive.record_site(str(site.id))
	var ui=preload("res://interface_style.gd")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-325
	dialog.offset_right=325
	dialog.offset_top=-240
	dialog.offset_bottom=240
	dialog.add_theme_stylebox_override("panel",ui.surface(ui.INK,ui.GOLD,18.0,true))
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",12)
	scroll.add_child(stack)
	var seen: Dictionary=plan.get("discovered")
	var records: Dictionary=plan.get("records")
	ui.section(stack,"Greater Alderwick · field notes")
	ui.heading(stack,str(site.get("name","Survey journal")),"%d / %d local discoveries"%[seen.size(),records.size()])
	if not site.is_empty():
		var note:=Label.new()
		note.text=str(site.detail)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(note)
		# Compare only existing, recorded WE6 sources. The new survey note
		# does not enter the persistent historical evidence board.
		var state: Dictionary=character_snapshot.get("state",{})
		for thread in preload("res://frontier_connections.gd").project(catalog,state):
			if thread.id!=site.get("thread",""): continue
			var comparison: VBoxContainer=ui.card(stack)
			ui.section(comparison,"Related recorded evidence")
			var line:=Label.new()
			line.text=str(thread.title)+" — "+str(thread.reading)
			line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			comparison.add_child(line)
		var journal:=Button.new()
		journal.text="Open field journal"
		stack.add_child(journal)
		journal.pressed.connect(func(): _close_modal();_ae10_notes())
	else:
		for id in records:
			var row: Dictionary=records[id]
			var card: VBoxContainer=ui.card(stack)
			ui.section(card,str(row.name) if seen.has(id) else "Unexplored")
			var note:=Label.new()
			note.text=str(row.detail) if seen.has(id) else str(row.hint)
			note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			card.add_child(note)
	if site.is_empty():
		# Living Frontier calendar is read-only. Do not start event scenes
		# or unlock any reward from the survey journal.
		var now: int=int(Time.get_unix_time_from_system())
		for event in preload("res://world_event_calendar.gd").calendar(now,["alderwick"]):
			if event.phase!="Active": continue
			var card: VBoxContainer=ui.card(stack)
			ui.section(card,str(event.name))
			var rumor:=Label.new()
			rumor.text=str(event.rumor)
			rumor.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			card.add_child(rumor)
	ui.label(stack,field_archive.status+" · "+str(field_archive.people.size())+" residents met. No XP, quest progress or cloud discovery records.",14,ui.MUTED)
	var close:=Button.new()
	close.text="Continue exploring"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _ae9_tick(here: Vector2,delta: float) -> void:
	if not ae9_attempted:
		ae9_attempted=true
		ae9_population=AE9_POPULATION.new()
		add_child(ae9_population)
		if not bool(ae9_population.call("configure",source_map)):
			push_warning("AE9 population unavailable: "+str(ae9_population.get("errors")))
	if not is_instance_valid(ae9_population): return
	var hour: int=ROUTINE.hour(str(atmosphere.get("time_mode")) if is_instance_valid(atmosphere) else "live",Time.get_time_dict_from_system())
	var quality: String=str(atmosphere.get("profile")) if is_instance_valid(atmosphere) else "high"
	var reduce: bool=is_instance_valid(atmosphere) and bool(atmosphere.get("reduced_motion"))
	ae9_population.call("tick",here,delta,hour,catalog,quality,reduce,photo_active or is_instance_valid(modal))

func _ae9_nearest() -> Dictionary:
	if not _ae4_travel_allowed() or ae4_layer!="annex" or is_instance_valid(room) or not is_instance_valid(ae9_population) or photo_active or is_instance_valid(modal): return {}
	var here:=Vector2(player.position.x,player.position.z)
	var row: Dictionary=ae9_population.call("nearest",here)
	if not row.is_empty() and _first_person() and not PERSPECTIVE.facing(yaw,here,row.point): return {}
	return row

func _ae9_talk() -> void:
	var row: Dictionary=_ae9_nearest()
	if not row.is_empty():
		field_archive.record_person(str(row.id))
		var hint: String=source_map.get("annex_exploration").call("resident_hint",str(row.id))
		_notice(str(row.data.name)+": "+(hint if not hint.is_empty() else str(row.data.intro)))

func _ae7_nearest() -> Dictionary:
	if ae4_layer!="annex" or is_instance_valid(room) or not _ae4_travel_allowed(): return {}
	var buildings: RefCounted=source_map.get("annex_buildings")
	if buildings==null or not buildings.get("ready"): return {}
	return buildings.call("nearest",Vector2(player.position.x,player.position.z),source_map.get("loaded"))

func _ae4_travel_allowed() -> bool:
	return is_instance_valid(source_map) and (practice_mode or (not character_snapshot.get("state",{}).is_empty() and bool(source_map.call("ae4_live_available"))))

func _ae4_try_move(before: Vector2,step: Vector2) -> Dictionary:
	if not ae4_armed or not _ae4_travel_allowed(): return {}
	var infra: RefCounted=source_map.get("infrastructure")
	if infra==null or not infra.call("preview_available"): return {}
	# Ordinary practice movement is unchanged until the exact entry portal.
	if ae4_layer=="legacy" and before.distance_to(Vector2(-36,32.5))>1.0: return {}
	for delta in [step,Vector2(step.x,0),Vector2(0,step.y)]:
		var pose: Dictionary=infra.call("preview_step",ae4_layer,player.position,before+delta)
		if pose.is_empty(): continue
		# Wait for the actual near terrain/bridge streaming job before advancing.
		var p: Vector3=pose.position
		var kind: String="ground" if pose.layer=="annex" else "infrastructure"
		if pose.layer!="legacy":
			var cell:=Vector2i(floori(p.x/16.0),floori(p.z/16.0))
			var prefix: String="ae3_west_" if kind=="ground" else "ae4_crossing_"
			var key: String=prefix+"%d_%d"%[cell.x,cell.y]
			if not source_map.get("loaded").has(key): continue
		return pose
	return {}

func _ae4_player_height(p: Vector2) -> float:
	if ae4_layer=="legacy" or not is_instance_valid(source_map): return _walk_height(p)
	var infra: RefCounted=source_map.get("infrastructure")
	return float(infra.call("preview_height",ae4_layer,p,player.position.y))

func _ae4_toggle_survey() -> void:
	if not practice_mode or not is_instance_valid(source_map) or is_instance_valid(room) or is_instance_valid(modal) or battle!=null or photo_active: return
	if ae4_layer!="legacy":
		# Explicit local-only emergency exit, never used for ordinary traversal.
		ae4_layer="legacy"
		ae4_armed=false
		var p:=Vector2(-36,32.5)
		if not _walkable(p): p=_npc_spot(Vector2.ZERO)
		player.position=Vector3(p.x,_walk_height(p),p.y)
		velocity_flat=Vector2.ZERO
		if is_instance_valid(gait): gait.call("reset")
		source_map.call("stream_at",p,true)
		_update_people(p,true)
		_update_camera(1.0)
		_notice("Offline survey ended · returned to Rookgate")
		return
	var infra: RefCounted=source_map.get("infrastructure")
	if infra==null or not infra.call("preview_available"):
		_notice("Rookgate survey unavailable · ramp clearance needs review")
		return
	ae4_armed=not ae4_armed
	if ae4_armed:
		_navigate_to(Vector2(-36,32.5),"Rookgate survey entrance")
		_notice("Survey armed · follow the waypoint, then walk west onto the deck")
	else:
		if waypoint_title=="Rookgate survey entrance": _set_waypoint(null)
		_notice("Survey disarmed")

func _on_bridge(p: Vector2) -> bool:
	if is_instance_valid(source_map): return bool(source_map.call("bridge",p))
	return absf(p.y+1.5)<1.03 and absf(p.x-_river_x(-1.5))<3.35

func _movement_allowed(before: Vector2,destination: Vector2) -> bool:
	if is_instance_valid(room) and room.get("room_source").get("cb3_complete",false): return bool(room.call("complete_step_allowed",before,destination))
	return _walkable(destination)

func _walkable(p: Vector2) -> bool:
	if is_instance_valid(room): return bool(room.call("walkable",p))
	if is_instance_valid(source_map): return bool(source_map.call("walkable",p))
	return p.length()<36.0 and not _blocked(p) and (_on_bridge(p) or absf(p.x-_river_x(p.y))>2.05)

func _walk_height(p: Vector2) -> float:
	if is_instance_valid(room): return float(room.call("floor_height",p))
	if is_instance_valid(source_map): return float(source_map.call("walk_height",p))
	return 0.35 if _on_bridge(p) else _height(p.x,p.y)

func _configure_animation() -> void:
	if animation == null:
		return
	# Original GLB contains Idle, Walking and Run plus combat variants.
	# Select the exact ordinary locomotion suffix, never an attack clip.
	for clip in animation.get_animation_list():
		var lower: String = str(clip).to_lower().replace("|","_").replace("/","_")
		for mode in ["idle","walk","run"]:
			var suffix: String = "walking" if mode=="walk" else str(mode)
			if lower==suffix or lower.ends_with("_"+suffix):
				animation_clips[mode] = clip
				var anim: Animation = animation.get_animation(clip)
				if anim != null:
					anim.loop_mode=Animation.LOOP_LINEAR
	_play_animation("idle",0.0)

func _play_animation(wanted: String, speed: float) -> void:
	if animation == null:
		return
	var clip: StringName = animation_clips.get(wanted, &"")
	if clip == &"":
		clip=animation_clips.get("idle",&"")
	if clip == &"":
		return
	if animation.current_animation != clip or not animation.is_playing():
		animation.play(clip,0.18)
	animation.speed_scale=clampf(speed/(5.6 if wanted=="run" else 3.0),0.55,1.35) if wanted!="idle" and animation_clips.has(wanted) else 1.0

func _apply_equipment_tints() -> void:
	var gear: Dictionary = character_snapshot.get("equipment",{})
	for node in avatar.find_children("*","MeshInstance3D",true,false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface in range(mesh_node.mesh.get_surface_count()):
			var mat: Material = mesh_node.get_active_material(surface)
			if not mat is StandardMaterial3D:
				continue
			var key: String = mat.resource_name.to_lower()
			var slot: String = "body" if "armor" in key else ("feet" if "boots" in key else "")
			if slot.is_empty():
				continue
			var item_name: String = str(gear.get(slot,""))
			if not PALETTE.COLORS.has(item_name):
				continue
			var copy := mat.duplicate() as StandardMaterial3D
			copy.albedo_color=Color(str(PALETTE.COLORS[item_name]))
			mesh_node.set_surface_override_material(surface,copy)

func _first_person() -> bool:
	return bool(perspective["first"]) and not photo_active

func _save_perspective() -> void:
	if not PERSPECTIVE.save_settings(perspective): _notice("Camera preferences could not be saved.")

func _set_action_combat(value: bool) -> void:
	perspective["action"]=value
	action_lock=""
	_save_perspective()
	_notice("Action combat • mouse attacks, guard and target lock" if value else "Classic combat")

func _action_mode() -> bool:
	return bool(perspective.get("action",false))

func _aimed_target(screen: Vector2) -> String:
	var target: String=_clicked_creature(screen)
	if battle_live and battle!=null:
		if target.is_empty(): return ""
		var p:=Vector2(player.position.x,player.position.z)
		var enemy: Vector2=battle.call("enemy_position")
		if not _combat_line(p,enemy): return ""
		return target
	if target.is_empty() or _direct_target(target).is_empty(): return ""
	return target

func _action_pointer(event: InputEventMouseButton) -> bool:
	if ae4_layer!="legacy" or not _action_mode() or not event.pressed or cloud_busy or cloud_blocked or is_instance_valid(room): return false
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]: return false
	if _first_person() and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return false
	var screen: Vector2=get_viewport().get_visible_rect().get_center() if _first_person() else event.position
	if event.button_index==MOUSE_BUTTON_MIDDLE:
		if not action_lock.is_empty(): action_lock=""; _notice("Target lock released")
		else:
			action_lock=_aimed_target(screen)
			if not action_lock.is_empty(): _notice("Target locked")
		return true
	if event.button_index==MOUSE_BUTTON_RIGHT:
		if not battle_live: return _first_person()
		_combat_command("guard")
		return true
	var selected: String=action_lock
	if not selected.is_empty():
		if battle_live and battle!=null:
			if selected!=str(battle.get("e")["site"]["id"]): selected=""
		elif _direct_target(selected).is_empty(): selected=""
	if selected.is_empty(): selected=_aimed_target(screen)
	if selected.is_empty():
		if _first_person(): _notice("Aim at a creature within weapon range.")
		return _first_person() or battle_live
	_combat_command("heavy" if event.shift_pressed else "attack",selected)
	return true

func _set_first_person(value: bool) -> void:
	if bool(perspective["first"])==value: return
	perspective["first"]=value
	_apply_perspective()
	_save_perspective()
	_notice("First-person • F4 to switch, Tab for cursor" if value else "Third-person view")

func _apply_perspective() -> void:
	first_pitch=0.0
	first_bob=0.0
	first_bob_phase=0.0
	first_mouse_free=false
	orbit_drag=false
	orbit_button=0
	camera_focus=Vector3.INF
	_refresh_first_mask()
	_update_camera(1.0)
	_sync_perspective_mouse()

func _refresh_first_mask() -> void:
	var active: bool=_first_person()
	if active==first_mask_active: return
	first_mask_active=active
	if not active:
		for mesh in first_masked:
			if is_instance_valid(mesh): mesh.cast_shadow=first_masked[mesh]
		first_masked.clear()
		return
	if not is_instance_valid(avatar): return
	var head: Node3D=modular.get("helmet") if is_instance_valid(modular) else null
	var legacy: bool=not is_instance_valid(modular) or not str(modular.get("model_status")).begins_with("Modular")
	for node in avatar.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		if legacy or PERSPECTIVE.head_part(str(mesh.name)) or (is_instance_valid(head) and (mesh==head or head.is_ancestor_of(mesh))):
			first_masked[mesh]=mesh.cast_shadow
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _sync_perspective_mouse() -> void:
	var capture: bool=_first_person() and not first_mouse_free and not is_instance_valid(modal) and DisplayServer.get_name()!="headless" and DisplayServer.window_is_focused()
	if _first_person() or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var wanted: Input.MouseMode=Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode!=wanted: Input.mouse_mode=wanted
	if is_instance_valid(first_crosshair): first_crosshair.visible=capture

func _input(event: InputEvent) -> void:
	if not is_instance_valid(camera) or photo_active or is_instance_valid(modal): return
	if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
		if event.physical_keycode==KEY_F4:
			_set_first_person(not bool(perspective["first"]))
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_F5:
			_set_action_combat(not _action_mode())
			get_viewport().set_input_as_handled()
		elif event.physical_keycode==KEY_TAB and _first_person():
			first_mouse_free=not first_mouse_free
			_sync_perspective_mouse()
			get_viewport().set_input_as_handled()
	if _first_person() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event is InputEventMouseButton:
		if _action_pointer(event): get_viewport().set_input_as_handled(); return
	if _first_person() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		yaw=wrapf(yaw-event.screen_relative.x*float(perspective["sensitivity"]),-PI,PI)
		first_pitch=PERSPECTIVE.look_pitch(first_pitch,event.screen_relative.y,float(perspective["sensitivity"]))
		get_viewport().set_input_as_handled()

func _update_camera(weight: float) -> void:
	if _first_person():
		var forward: Vector3=PERSPECTIVE.forward(yaw)
		var ahead: Vector3=player.position+forward*PERSPECTIVE.EYE_FORWARD
		var advance: bool=(ae4_layer!="legacy" and not is_instance_valid(room)) or _movement_allowed(Vector2(player.position.x,player.position.z),Vector2(ahead.x,ahead.z))
		camera.position=player.position+PERSPECTIVE.eye_offset(yaw,advance,first_bob)
		camera.rotation=Vector3(first_pitch,yaw,0)
		camera.fov=float(perspective["fov"])
		camera.near=0.045
		if is_instance_valid(modular): modular.call("set_first_view",true,camera.global_transform)
		camera_focus=Vector3.INF
		if is_instance_valid(audio_listener):
			audio_listener.global_position=camera.global_position
			audio_listener.global_rotation=Vector3(0,yaw,0)
		return
	if is_instance_valid(modular): modular.call("set_first_view",false,Transform3D.IDENTITY)
	camera.near=third_near
	if not photo_active: camera.fov=52.0
	var offset := Vector3(0,zoom*pitch,zoom).rotated(Vector3.UP,yaw)
	var reduced: bool=is_instance_valid(atmosphere) and bool(atmosphere.get("reduced_motion"))
	var lead_enabled: bool=is_instance_valid(atmosphere) and bool(atmosphere.get("camera_lead")) and not reduced
	var inside: bool=is_instance_valid(room)
	var target: Vector3=player.position+Vector3.UP*(photo_height if photo_active else 0.9)
	if photo_active: target+=AAA12.photo_offset(yaw,photo_pan)
	else: target+=AAA12.lead(velocity_flat,inside,battle_live or orbit_drag,lead_enabled)
	var snap: bool=weight>=0.999 or reduced or not camera_focus.is_finite() or camera_focus.distance_to(target)>6.0
	camera_focus=AAA12.approach(camera_focus,target,weight,snap)
	camera.position=AAA12.approach(camera.position,camera_focus+offset,weight,snap)
	if is_instance_valid(source_map) and not inside:
		var terrain_y: float=_height(camera.position.x,camera.position.z)
		if ae4_layer!="legacy":
			var land: RefCounted=source_map.get("annex")
			var camera_point:=Vector2(camera.position.x,camera.position.z)
			if land!=null and land.call("contains",camera_point): terrain_y=float(land.call("height",camera_point))
		camera.position.y=AAA12.terrain_clearance(camera.position.y,terrain_y)
	if inside:
		camera.position=room.call("indoor_camera",player.position+Vector3.UP*0.9,camera.position)
		camera_focus=player.position+Vector3.UP*0.9
	if camera.position.distance_squared_to(camera_focus)>0.001: camera.look_at(camera_focus)
	if is_instance_valid(audio_listener):
		audio_listener.global_position=player.global_position+Vector3.UP*1.55
		audio_listener.global_rotation=Vector3(0,yaw,0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F6 and practice_mode:
		_ae4_toggle_survey()
		get_viewport().set_input_as_handled()
		return
	if ae4_layer!="legacy" and event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(modal):
			if event.physical_keycode==KEY_ESCAPE: _close_modal()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode==KEY_ESCAPE:
			if is_instance_valid(room): _leave_interior()
			elif practice_mode: _ae4_toggle_survey()
			else: _back()
		elif event.physical_keycode==int(key_bindings.get("Enter",0)):
			if is_instance_valid(room):
				if room.get("room_source").get("cb3_complete",false) and int(room.get("floor_index"))>0:
					if not _complete_stair_action(): _notice("Use the stairs to return to the ground floor.")
				else: _leave_interior()
			else:
				var entry: Dictionary=_ae7_nearest()
				if not entry.is_empty(): _enter_interior(entry)
		elif event.physical_keycode==int(key_bindings.get("Map",0)):
			_open_map()
		elif event.physical_keycode==int(key_bindings.get("Talk",0)) and _ae4_travel_allowed() and ae4_layer=="annex" and not is_instance_valid(room):
			_ae9_talk()
		elif event.physical_keycode==int(key_bindings.get("Quests",0)) and _ae4_travel_allowed() and ae4_layer=="annex" and not is_instance_valid(room):
			_ae10_notes()
		elif event.physical_keycode==int(key_bindings.get("Inspect",0)) and _ae4_travel_allowed() and ae4_layer=="annex" and not is_instance_valid(room):
			var discovery: Dictionary=_ae10_nearest()
			if not discovery.is_empty(): _ae10_notes(discovery)
		elif event.physical_keycode==int(key_bindings.get("Inspect",0)) and is_instance_valid(room) and room.get("room_source").get("cb3_complete",false):
			_complete_stair_action()
		elif event.physical_keycode==KEY_F2: _open_controls()
		elif event.physical_keycode==KEY_F8: _open_graphics()
		elif event.physical_keycode==KEY_F7: _toggle_performance_capture()
		elif event.physical_keycode==KEY_F3 and is_instance_valid(diagnostic_label): diagnostic_label.visible=not diagnostic_label.visible
		get_viewport().set_input_as_handled()
		return
	if photo_active:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F9):
			_toggle_photo()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F10:
			_capture_photo()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode not in [KEY_Q,KEY_E]: return
	if battle_live and battle!=null:
		if event.is_action_pressed("ui_cancel"):
			_stop_live("Retreated.")
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var action: String={KEY_Z:"attack",KEY_C:"heavy",KEY_G:"guard",KEY_V:"dodge",KEY_R:"special",KEY_T:"food",KEY_Y:"prayer"}.get(event.physical_keycode,"")
			if not action.is_empty():
				_live_action(action)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(modal):
			if cloud_busy: return
			if modal.has_meta("death_screen"): _dismiss_death()
			else: _close_modal()
		elif is_instance_valid(room):
			_leave_interior()
		else:
			_back()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(modal):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not battle_live and not photo_active and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
			var combat_action: String={KEY_Z:"attack",KEY_C:"heavy",KEY_V:"dodge",KEY_R:"special",KEY_T:"food",KEY_Y:"prayer"}.get(event.physical_keycode,"")
			if not combat_action.is_empty():
				_combat_command(combat_action)
				get_viewport().set_input_as_handled()
				return
			var action: String=str(key_bindings.find_key(event.physical_keycode)) if key_bindings.values().has(event.physical_keycode) else ""
			if action in ["Quests","Skills","Inventory","Daily","Habits"]: _open_journal(action)
			elif action=="Map": _open_map()
			elif action=="Talk": _talk_to_npc()
			elif action=="Inspect": _inspect_or_exit()
			elif action=="Enter": _toggle_interior()
			elif action=="Encounter":
				var nearby: Dictionary=_nearest_encounter()
				if nearby.get("observe",false) or event.shift_pressed: _open_encounter()
				else: _combat_command("attack")
			elif action=="Recovery": _open_recovery()
			elif action=="Guide": _guide_quest()
			if not action.is_empty():
				get_viewport().set_input_as_handled()
				return
		match event.physical_keycode:
			KEY_F2: _open_controls()
			KEY_F3:
				if is_instance_valid(diagnostic_label): diagnostic_label.visible=not diagnostic_label.visible
			KEY_F7: _toggle_performance_capture()
			KEY_F8: _open_graphics()
			KEY_F9: _toggle_photo()
			KEY_F11:
				var fullscreen: bool=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event is InputEventMouseButton and not photo_active and _action_mode():
		if _action_pointer(event): get_viewport().set_input_as_handled(); return
	if _first_person() and event is InputEventMouseButton:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var target: String=_clicked_creature(get_viewport().get_visible_rect().get_center())
			if not target.is_empty(): _combat_command("attack",target)
		return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				orbit_drag=true
				orbit_button=event.button_index
				click_origin=event.position
				click_dragged=false
			elif orbit_button==event.button_index:
				if event.button_index==MOUSE_BUTTON_LEFT and not click_dragged and click_origin.distance_to(event.position)<5.0 and not photo_active:
					var target: String=_clicked_creature(event.position)
					if not target.is_empty(): _combat_command("attack",target)
				orbit_drag=false
				orbit_button=0
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_target=maxf(3.1 if photo_active else 4.5,zoom_target-1.0)
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_target=minf(18.0,zoom_target+1.0)
	if event is InputEventMouseMotion and orbit_drag:
		if not click_dragged and event.position.distance_to(click_origin)<5.0: return
		click_dragged=true
		yaw-=event.relative.x*0.007
		pitch=clampf(pitch+event.relative.y*0.003,0.26,1.15)

func _back() -> void:
	if cloud_busy:
		_notice("Cloud save in progress. Return to Account once it finishes.")
		return
	if perf_probe.active: perf_probe.finish(Time.get_ticks_usec(),"left_world")
	if battle_live: await _stop_live("Left encounter.")
	if is_instance_valid(live_world): live_world.call("stop")
	_save_position()
	if _first_person(): Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	queue_free()

func _exit_tree() -> void:
	if bool(perspective["first"]) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if perf_probe.active: perf_probe.finish(Time.get_ticks_usec(),"window_closed")
		if is_instance_valid(live_world): live_world.call("stop")
		_save_position()

func _restore_position() -> void:
	if not is_instance_valid(source_map): return
	var record: Dictionary=POSITION.load_for(position_owner,practice_mode,source_map)
	if record.is_empty(): return
	var point:=Vector2(record["x"],record["z"])
	if record.get("version")==2 and not source_map.call("ae4_prepare_resume",str(record.get("layer","")),point):
		record=POSITION.load_legacy(position_owner,practice_mode,source_map)
		if record.is_empty(): return
		point=Vector2(record["x"],record["z"])
	if record.get("version")==2:
		var layer: String=str(record.get("layer",""))
		var pose: Dictionary=source_map.call("ae4_layer_pose",layer,point)
		if pose.is_empty(): return
		ae4_layer=layer
		ae4_armed=true
		player.position=pose.position
	else:
		player.position=Vector3(point.x,_walk_height(point),point.y)
	yaw=float(record["yaw"])
	heading=float(record["heading"])
	pitch=float(record["pitch"])
	zoom_target=float(record["zoom"])
	zoom=zoom_target
	player.rotation.y=heading
	last_safe_position=point if ae4_layer=="legacy" else Vector2(-36,32.5)
	last_position_record=record
	source_map.call("stream_at",point,true)
	_update_camera(1.0)

func _save_position() -> void:
	if practice_mode or cloud_busy or photo_active or position_owner.is_empty() or not is_instance_valid(player) or not is_instance_valid(source_map) or character_snapshot.get("state",{}).is_empty() or battle!=null: return
	var outside: Vector3=return_position if is_instance_valid(room) else player.position
	var point:=Vector2(outside.x,outside.z)
	var expanded: bool=ae4_layer!="legacy"
	if expanded:
		if source_map.call("ae4_layer_pose",ae4_layer,point).is_empty(): return
	elif source_map.call("walkable",point): last_safe_position=point
	elif source_map.call("walkable",last_safe_position): point=last_safe_position
	else: return
	var record: Dictionary={"version":2 if expanded else 1,"x":point.x,"z":point.y,"yaw":wrapf(return_yaw if is_instance_valid(room) else yaw,-PI,PI),"heading":wrapf(heading,-PI,PI),"pitch":clampf(return_pitch if is_instance_valid(room) else pitch,0.26,1.15),"zoom":clampf(return_zoom if is_instance_valid(room) else zoom_target,4.5,18)}
	if expanded: record["layer"]=ae4_layer
	if record==last_position_record: return
	if POSITION.save_for(position_owner,practice_mode,source_map,record): last_position_record=record

func _nearest_entrance() -> Dictionary:
	if ae4_layer!="legacy": return {}
	if is_instance_valid(room): return {}
	var p:=Vector2(player.position.x,player.position.z)
	var best: Dictionary={}
	var distance: float=2.3
	for entry in entrances:
		if is_instance_valid(source_map) and entry.has("room") and not bool(source_map.call("unlocked",str(entry["room"].get("gate","alderwick")))): continue
		var d: float=p.distance_to(entry["point"])
		if d<distance:
			distance=d
			best=entry
	return best

func _toggle_interior() -> void:
	if not _world_panel_available(): return
	if is_instance_valid(room):
		_leave_interior()
		return
	var entry: Dictionary=_nearest_entrance()
	if not entry.is_empty():
		if entry.get("room",{}).get("type")=="player-home" and not HOME.state(catalog,character_snapshot.get("state",{}))["claimed"]:
			_open_journal("Cottage")
		else: _enter_interior(entry)

func _enter_interior(entry: Dictionary) -> void:
	if battle_live or cloud_busy or is_instance_valid(room): return
	var requested_room: Dictionary=entry.get("room",{})
	var prepared: Node3D=null
	if requested_room.get("ae7_interior",false):
		if _ae7_nearest().get("room",{}).get("id")!=requested_room.get("id"): return
		prepared=INTERIOR.new()
		add_child(prepared)
		prepared.position=Vector3(500,0,500)
		prepared.call("build",str(entry.name),requested_room)
		var arrival: Vector3=prepared.to_global(prepared.get("spawn_point"))
		if not prepared.get_meta("ae7_furnished",false) or not prepared.call("walkable",Vector2(arrival.x,arrival.z)):
			prepared.queue_free()
			_notice("This interior is unavailable.")
			return
	if requested_room.get("frontier_hidden",false):
		var hidden: Dictionary=HIDDEN.definition(str(requested_room.get("id","")))
		if not HIDDEN.accessible(catalog,character_snapshot.get("state",{}),hidden) or _nearest_exploration().get("id")!=hidden["site"]: return
		entry={"name":hidden["name"],"point":entry["point"],"room":HIDDEN.room_record(hidden)}
	_clear_phenomenon()
	_clear_exploration()
	if is_instance_valid(festival_root):
		festival_root.hide()
		festival_root.queue_free()
		festival_root=null
	if is_instance_valid(level_up_fx): level_up_fx.call("cancel")
	if is_instance_valid(source_map): source_map.call("set_outdoor_active",false)
	if is_instance_valid(marker): marker.hide()
	if is_instance_valid(route_marker): route_marker.hide()
	for npc in npc_entries:
		if is_instance_valid(npc["node"]):
			npc["node"].hide()
			npc["node"].process_mode=Node.PROCESS_MODE_DISABLED
	return_position=player.position
	for encounter in encounter_markers:
		encounter["node"].hide()
		if is_instance_valid(encounter["creature"]):
			encounter["creature"].hide()
			encounter["creature"].process_mode=Node.PROCESS_MODE_DISABLED
	return_yaw=yaw
	return_zoom=zoom_target
	return_pitch=pitch
	velocity_flat=Vector2.ZERO
	if is_instance_valid(gait): gait.call("reset")
	room=prepared if is_instance_valid(prepared) else INTERIOR.new()
	if not is_instance_valid(prepared): add_child(room)
	room.position=Vector3(500,0,500)
	room.call("configure_home",catalog,character_snapshot.get("state",{}))
	var room_id: String=str(entry.get("room",{}).get("id",""))
	if room_id=="fox-fig":
		var guest_data: Dictionary={}
		for npc in catalog.get("npcs",[]):
			var data: Dictionary=npc.duplicate(true)
			data["id"]=data.get("hub","")
			guest_data[str(data["id"])]=data
		room.call("configure_guests",guest_data)
	for npc in npc_entries:
		if npc["data"].get("id")==room_id and not room_id.is_empty() and (npc["data"].has("quest") or preload("res://lantern_archivist.gd").identity(npc["data"]) or SILAS.identity(npc["data"]) or npc["data"].get("id")=="veiled-archive"):
			room.call("configure_resident",npc["data"])
			break
	if not is_instance_valid(prepared): room.call("build",str(entry["name"]),entry.get("room",{}))
	var event_owner: String=position_owner if not practice_mode and not character_snapshot.get("state",{}).is_empty() else ""
	if not practice_mode and live_context.is_valid() and room.get("room_source").get("type")=="player-home" and not event_owner.is_empty():
		room.call_deferred("configure_photo_exhibition",event_owner,live_context)
	player.position=room.to_global(room.get("spawn_point"))
	_sync_room_audio()
	if is_instance_valid(live_actors): live_actors.call("clear")
	_update_live(0.0)
	yaw=0.0
	pitch=0.90
	zoom=7.6
	zoom_target=7.6
	_update_camera(1.0)

# EX8: reuse the existing isolated interior slot. Validate the candidate before
# removing the previous room, and retain the original outdoor camera settings.
func _swap_frontier_room(record: Dictionary,local: Vector2) -> bool:
	if not is_instance_valid(room) or record.is_empty() or battle_live or cloud_busy: return false
	var candidate: Node3D=INTERIOR.new()
	add_child(candidate)
	candidate.position=room.position
	candidate.hide()
	candidate.call("configure_home",catalog,character_snapshot.get("state",{}))
	candidate.call("build",str(record["name"]),record)
	var arrival: Vector3=candidate.to_global(Vector3(local.x,0.02,local.y))
	if candidate.get("plan").is_empty() or not candidate.call("walkable",Vector2(arrival.x,arrival.z)):
		remove_child(candidate)
		candidate.queue_free()
		return false
	var previous: Node3D=room
	previous.hide()
	remove_child(previous)
	previous.queue_free()
	room=candidate
	candidate.show()
	player.position=arrival
	velocity_flat=Vector2.ZERO
	if is_instance_valid(gait): gait.call("reset")
	if is_instance_valid(level_up_fx): level_up_fx.call("cancel")
	if is_instance_valid(live_actors): live_actors.call("clear")
	_sync_room_audio()
	_update_live(0.0)
	yaw=0.0
	_update_camera(1.0)
	return true

func _frontier_surface(room_id: String) -> Vector3:
	if not is_instance_valid(source_map): return Vector3.INF
	var hidden: Dictionary=HIDDEN.definition(room_id)
	if hidden.is_empty(): return Vector3.INF
	for site in source_map.get("exploration_sites"):
		if site["id"]!=hidden["site"]: continue
		var point: Vector2=site["point"]
		if source_map.call("unlocked",site["region"]) and source_map.call("walkable",point):
			return Vector3(point.x,float(source_map.call("walk_height",point)),point.y)
	return Vector3.INF

func _travel_frontier_passage(detail: Dictionary) -> void:
	if not _world_panel_available() or not is_instance_valid(room): return
	var current: Dictionary=room.get("room_source")
	if not current.get("frontier_hidden",false): return
	# Re-query proximity instead of trusting a stale UI or a supplied destination.
	var actual: Dictionary=room.call("nearest_detail",Vector2(player.position.x,player.position.z))
	if actual!=detail: return
	var state: Dictionary=character_snapshot.get("state",{})
	if current.get("frontier_passage",false):
		if detail.get("action")!="frontier_passage_exit" or not HIDDEN.passage_valid(catalog,state,current): return
		var target: String=str(detail.get("target",""))
		if target not in [current["from"],current["to"]]: return
		var hidden: Dictionary=HIDDEN.definition(target)
		var surface: Vector3=_frontier_surface(target)
		if not surface.is_finite():
			_notice("The surface entrance is unavailable. Return to the previous chamber.")
			return
		var link: Dictionary=HIDDEN.passage(str(current["id"]))
		var point: Array=link["a_point"] if link["a"]==target else link["b_point"]
		if _swap_frontier_room(HIDDEN.room_record(hidden),Vector2(float(point[0]),float(point[1]))):
			return_position=surface
			_notice("Reached "+str(hidden["name"])+". The surface exit is now here.")
		return
	if detail.get("action")!="frontier_passage": return
	var link: Dictionary=HIDDEN.passage(str(detail.get("passage","")))
	var from: String=str(current.get("id",""))
	if not HIDDEN.passage_open(catalog,state,link) or HIDDEN.other_end(link,from).is_empty():
		_notice("The passage remains sealed. Preserve the evidence in both chambers.")
		return
	if not _frontier_surface(HIDDEN.other_end(link,from)).is_finite():
		_notice("The far entrance is unavailable.")
		return
	var corridor: Dictionary=HIDDEN.corridor(link,from)
	var spawn: Dictionary=corridor["plans"][0]["spawn"]
	if _swap_frontier_room(corridor,Vector2(float(spawn["x"]),float(spawn["z"]))):
		_notice(str(link["name"])+" · Walk to the far end, or return the way you came.")

func _leave_interior() -> void:
	if not is_instance_valid(room): return
	if is_instance_valid(level_up_fx): level_up_fx.call("cancel")
	var old: Node3D=room
	var deck: Node3D=old.get("record_player")
	if is_instance_valid(deck): deck.call("stop")
	room=null
	old.queue_free()
	if is_instance_valid(source_map): source_map.call("set_outdoor_active",true)
	if is_instance_valid(marker): marker.show()
	route_checked_from=Vector2.INF
	for npc in npc_entries:
		if is_instance_valid(npc["node"]):
			npc["node"].show()
			npc["node"].process_mode=Node.PROCESS_MODE_INHERIT
	player.position=return_position
	if is_instance_valid(source_map):
		var destination:=Vector2(player.position.x,player.position.z)
		if ae4_layer=="annex":
			var pose: Dictionary=source_map.get("infrastructure").call("layer_pose","annex",destination)
			if not pose.is_empty(): player.position=pose.position
			else:
				ae4_layer="legacy"
				destination=Vector2(-36,32.5)
				player.position=Vector3(destination.x,_walk_height(destination),destination.y)
		elif not source_map.call("walkable",destination):
			var fallback: Vector2=last_safe_position if source_map.call("walkable",last_safe_position) else _npc_spot(Vector2.ZERO)
			if source_map.call("walkable",fallback):
				player.position=Vector3(fallback.x,float(source_map.call("walk_height",fallback)),fallback.y)
				destination=fallback
		source_map.call("stream_at",destination)
	_sync_room_audio()
	if is_instance_valid(live_actors): live_actors.call("clear")
	_update_live(0.0)
	# Reevaluate legacy eligibility only on the legacy surface.
	if ae4_layer=="legacy":
		_refresh_roadward()
		_refresh_festival()
		_refresh_phenomenon()
		_update_people(Vector2(player.position.x,player.position.z),true)
	encounter_refresh=1.0
	velocity_flat=Vector2.ZERO
	if is_instance_valid(gait): gait.call("reset")
	yaw=return_yaw
	pitch=return_pitch
	zoom=return_zoom
	zoom_target=return_zoom
	if waypoint is Vector2: _refresh_world_route(Vector2(player.position.x,player.position.z))
	_update_camera(1.0)

func _sync_room_audio() -> void:
	if is_instance_valid(audio_listener): audio_listener.global_position=player.global_position+Vector3.UP*1.55
	if not is_instance_valid(soundscape): return
	var kind: String=str(room.get("room_source").get("type","room")) if is_instance_valid(room) else ""
	soundscape.call("transition_room",kind)
	audio_environment_clock=1.0

func _nearest_curiosity() -> Dictionary:
	if ae4_layer!="legacy": return {}
	if is_instance_valid(room): return {}
	var p:=Vector2(player.position.x,player.position.z)
	var best: Dictionary={}
	var dist: float=3.05
	for item in curiosities:
		var d: float=p.distance_to(Vector2(float(item["x"]),float(item["z"])))
		if d<dist and (not _first_person() or PERSPECTIVE.facing(yaw,p,Vector2(float(item["x"]),float(item["z"])))):
			dist=d
			best=item
	return best

func _complete_stair_action() -> bool:
	if not _ae4_travel_allowed() or ae4_layer!="annex" or not is_instance_valid(room) or not room.get("room_source").get("cb3_complete",false) or is_instance_valid(modal): return false
	var point:=Vector2(player.position.x,player.position.z)
	var detail: Dictionary=room.call("nearest_detail",point)
	if detail.get("action")!="floor" or not room.call("complete_stair",point,int(detail.target)): return false
	player.position=room.to_global(room.get("spawn_point"))
	velocity_flat=Vector2.ZERO
	if is_instance_valid(gait): gait.call("reset")
	room.call("update_cutaway",camera.global_position,_first_person())
	_update_camera(1.0)
	return true

func _inspect_or_exit() -> void:
	if is_instance_valid(room) and room.get("room_source").get("cb3_complete",false):
		_complete_stair_action()
		return
	if not _world_panel_available(): return
	if is_instance_valid(room):
		var detail: Dictionary=room.call("nearest_detail",Vector2(player.position.x,player.position.z))
		if detail.is_empty(): return
		match str(detail["action"]):
			"floor":
				if room.call("load_floor",int(detail["target"])):
					player.position=room.to_global(room.get("spawn_point"))
					_sync_room_audio()
					velocity_flat=Vector2.ZERO
					if is_instance_valid(gait): gait.call("reset")
					_update_camera(1.0)
			"door":
				room.call("toggle_door",int(detail["door"]))
			_:
				_show_interior_detail(detail)
		return
	var rare: Dictionary=_nearest_rare()
	if not rare.is_empty():
		await _inspect_rare(rare)
		return
	var secret: Dictionary=_nearest_exploration()
	if not secret.is_empty():
		await _inspect_exploration(secret)
		return
	var item: Dictionary=_nearest_curiosity()
	if item.is_empty():
		_toggle_interior()
		return
	var id: String=str(item["id"])
	inspected[id]=true
	if _can_progress():
		await _practice_command({"kind":"curiosity","id":id,"_revision":character_snapshot.get("revision")})
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-300
	dialog.offset_right=300
	dialog.offset_top=-240
	dialog.offset_bottom=240
	_add_overlay_child(dialog)
	modal=dialog
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",14)
	scroll.add_child(stack)
	var name:=Label.new()
	name.text=str(item["name"])
	name.add_theme_font_size_override("font_size",24)
	name.add_theme_color_override("font_color",Color("#e2c283"))
	stack.add_child(name)
	var description:=Label.new()
	description.text=str(item.get("text",""))
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(description)
	var note:=Label.new()
	var state: Dictionary=character_snapshot.get("state",{})
	note.text=("Recorded in this practice session" if practice_mode else "Already discovered in cloud history") if state.get("milestones",{}).has("town:"+id) else "Inspected locally. Cloud discovery rewards are not yet enabled."
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(note)
	_add_incident_evidence(stack,id)
	_add_festival_action(stack,id,true)
	_add_phenomenon_action(stack,id,true)
	var close:=Button.new()
	close.text="Continue exploring"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _open_frontier_puzzle(source: Dictionary) -> void:
	var id: String=source["id"]
	var row: Dictionary=PUZZLES.definition(id)
	if row.is_empty(): return
	var ui=preload("res://interface_style.gd")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-290
	dialog.offset_right=290
	dialog.offset_top=-215
	dialog.offset_bottom=215
	_add_overlay_child(dialog)
	modal=dialog
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	dialog.add_child(stack)
	ui.heading(stack,row["name"],"Environmental mechanism")
	var state: Dictionary=character_snapshot.get("state",{})
	if PUZZLES.released(state,id):
		ui.label(stack,"The compartment is already released.",16,ui.GREEN)
	else:
		ui.label(stack,row["hint"],15,ui.MUTED)
		var values: Array=[-1,-1,-1]
		var status: Label=ui.label(stack,"",14,ui.MUTED)
		var submit:=Button.new()
		submit.text="Test alignment"
		submit.disabled=true
		var picks: Array[OptionButton]=[]
		for i in range(3):
			var line:=HBoxContainer.new()
			stack.add_child(line)
			var label: Label=ui.label(line,"Seal "+str(i+1) if row["mode"]=="sequence" else row["labels"][i],15,ui.GOLD)
			label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var selector:=OptionButton.new()
			line.add_child(selector)
			selector.add_item("Choose…")
			for option in row.get("options",row["labels"]): selector.add_item(option)
			picks.append(selector)
			selector.item_selected.connect(func(index: int):
				values[i]=index-1
				submit.disabled=values.has(-1) or not _can_progress()
				status.text="")
		stack.add_child(submit)
		var revision: Variant=character_snapshot.get("revision")
		submit.pressed.connect(func():
			if not _can_progress() or revision!=character_snapshot.get("revision") or not is_instance_valid(room): return
			if room.get("room_source").get("id")!=id or room.call("nearest_detail",Vector2(player.position.x,player.position.z)).get("action")!="frontier_puzzle": return
			if not PUZZLES.correct(id,values):
				status.text="The mechanism does not release. Reconsider the inscription."
				return
			_close_modal()
			await _practice_command({"kind":"frontier_puzzle","id":id,"attempt":values.duplicate(),"_revision":revision,"_tab":"Exploration"})
			if PUZZLES.solved(character_snapshot.get("state",{}),id): _notice(row["success"])
			else: _notice("Solution not saved. Inspect the mechanism again."))
	var close:=Button.new()
	close.text="Leave mechanism"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _show_interior_detail(detail: Dictionary) -> void:
	var action: String=str(detail.get("action",""))
	var source: Dictionary=room.get("room_source")
	if action in ["frontier_passage","frontier_passage_exit"]:
		_travel_frontier_passage(detail)
		return
	if action=="frontier_puzzle" and source.get("frontier_hidden",false):
		_open_frontier_puzzle(source)
		return
	if action=="frontier_evidence" and source.get("frontier_hidden",false) and not PUZZLES.released(character_snapshot.get("state",{}),str(source.get("id",""))):
		_notice("The evidence compartment is sealed. Inspect the nearby mechanism.")
		return
	if action in ["archive_catalogue","archive_evidence","archive_theories"] and source.get("native_archive",false):
		var media=preload("res://media_quest.gd")
		if media.present(character_snapshot.get("state",{})):
			_open_journal("Quests",media.NAME,"","Evidence" if action=="archive_evidence" else "Theories" if action=="archive_theories" else "Viewing")
		else: _notice("Speak to Elias Voss to accept The Scarlet Archive.")
		return
	if action=="archive_projector" and source.get("native_archive",false):
		var running: bool=room.call("toggle_archive_projector")
		if is_instance_valid(soundscape): soundscape.call("archive_projector_sample",room.call("archive_projector_anchor"),player.global_position)
		_notice("Projector running" if running else "Projector stopped")
		return
	if action=="veiled_collection" and source.get("native_veiled",false):
		_open_journal("Overview")
		return
	if action=="record_player" and source.get("type")=="player-home":
		var deck: Node3D=room.get("record_player")
		if not is_instance_valid(deck) or practice_mode:
			_notice("The record collection is available in your signed-in cottage.")
			return
		deck.call("configure",catalog,character_snapshot.get("state",{}),soundscape)
		var record_dialog:=PanelContainer.new()
		record_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		record_dialog.offset_left=-315
		record_dialog.offset_right=315
		record_dialog.offset_top=-215
		record_dialog.offset_bottom=215
		_add_overlay_child(record_dialog)
		modal=record_dialog
		var record_stack:=VBoxContainer.new()
		record_stack.add_theme_constant_override("separation",10)
		record_dialog.add_child(record_stack)
		deck.call("populate",record_stack,_close_modal)
		return
	if action=="photo_album" and source.get("type")=="player-home":
		if practice_mode or not live_context.is_valid():
			_notice("Your private photography collection is available when signed in.")
			return
		_open_journal("Cottage","photo:album")
		return
	if action=="writing_grimoire" and source.get("type")=="player-home":
		if practice_mode or not live_context.is_valid():
			_notice("Your private writing collection is available when signed in.")
			return
		_open_journal("Cottage","writing:grimoire")
		return
	if action in ["trophies","scholar_book"] and source.get("type")=="player-home":
		_open_journal("Cottage",str(detail.get("library_id","")))
		return
	if action=="journal":
		_open_journal("History")
		return
	if action=="quest":
		var name: String=QUEST_RULES.hub_target(catalog,character_snapshot.get("state",{}),str(source.get("id","")))
		if not name.is_empty():
			if _can_progress() and not QUEST_RULES.known(character_snapshot.get("state",{}),name):
				await _practice_command({"kind":"discover","quest":name,"_revision":character_snapshot.get("revision")})
			_open_journal("Quests",name)
			return
	var recorded: bool=false
	if action=="frontier_evidence" and source.get("frontier_hidden",false):
		var hidden_id: String=source["id"]
		if not HIDDEN.recorded(character_snapshot.get("state",{}),hidden_id) and _can_progress():
			await _practice_command({"kind":"hidden_evidence","id":hidden_id,"evidence":detail["label"],"_revision":character_snapshot.get("revision"),"_tab":"Exploration"})
		recorded=HIDDEN.recorded(character_snapshot.get("state",{}),hidden_id)
	if action=="secret" and _can_progress():
		var previous_revision: Variant=character_snapshot.get("revision")
		await _practice_command({"kind":"interior_secret","room":source.get("id"),"floor":room.get("floor_index"),"_revision":previous_revision})
		recorded=previous_revision!=character_snapshot.get("revision")
	var dialog:=PanelContainer.new()
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dialog.offset_left=-300
	dialog.offset_right=300
	dialog.offset_top=-190 if action=="frontier_evidence" else -100
	dialog.offset_bottom=190 if action=="frontier_evidence" else 100
	_add_overlay_child(dialog)
	modal=dialog
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	dialog.add_child(stack)
	var label:=Label.new()
	label.text=str(detail["label"])
	label.add_theme_font_size_override("font_size",24)
	stack.add_child(label)
	var body:=Label.new()
	body.text=str(detail.get("text","A carefully made "+str(detail["label"]).to_lower()+" belonging to "+str(source.get("name","this building"))+"."))
	if recorded:
		body.text+="\n\nDiscovery recorded. No skill XP."
		if action=="frontier_evidence":
			var recovered: Array=preload("res://frontier_relics.gd").for_room(str(source.get("id","")))
			for artifact in recovered: body.text+="\nCollection: "+str(artifact["name"])
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(body)
	var close:=Button.new()
	close.text="Continue exploring"
	stack.add_child(close)
	close.pressed.connect(_close_modal)

func _update_ae11_waypoint(here: Vector2,dt: float) -> void:
	if not waypoint is Vector2: return
	if ae4_layer==ae11_goal_layer and here.distance_to(waypoint)<0.7:
		_notice("Waypoint reached"+(" · "+waypoint_title if not waypoint_title.is_empty() else ""))
		_set_waypoint(null)
		return
	route_clock+=dt
	while route_index<waypoint_route.size()-1 and here.distance_to(waypoint_route[route_index])<1.6:
		route_index+=1
	# Rebuild only after meaningful deviation, not every frame.
	if route_clock>=2.0 and here.distance_to(route_origin)>4.0:
		var near_path: bool=false
		if route_index>0 and route_index<waypoint_route.size():
			near_path=here.distance_to(Geometry2D.get_closest_point_to_segment(here,waypoint_route[route_index-1],waypoint_route[route_index]))<3.0
		if not near_path: _refresh_world_route(here)
		else: route_clock=0.0
	if is_instance_valid(route_marker): route_marker.hide()
	if waypoint_route.size()<2 or route_index>=waypoint_route.size():
		waypoint_label.text="◆ "+waypoint_title+" · no verified route"
		return
	var remaining: float=here.distance_to(waypoint_route[route_index])
	if ae15_route_suffix.size()==waypoint_route.size(): remaining+=ae15_route_suffix[route_index]
	waypoint_label.text="◆ "+(waypoint_title if not waypoint_title.is_empty() else "Waypoint")+" · "+str(roundi(remaining))+" m · M: atlas"

func _ae12_settings_available() -> bool:
	return _world_panel_available() or (ae4_layer!="legacy" and _ae4_travel_allowed() and not cloud_busy and not battle_live and not photo_active and not is_instance_valid(modal))

func _configure_field_archive() -> void:
	if field_archive_configured or not is_instance_valid(source_map): return
	var exploration: RefCounted=source_map.get("annex_exploration")
	if not exploration.get("ready"): return
	var name: String=str(character_snapshot.get("username",""))
	if not practice_mode and (name.is_empty() or character_snapshot.get("state",{}).is_empty() or not source_map.call("ae4_live_available")): return
	if not field_owner_name.is_empty() and name!=field_owner_name: return
	field_owner_name=name
	field_archive.configure(position_owner,practice_mode,exploration.get("records"),source_map.get("annex_people"))
	field_archive_configured=true
	exploration.set("discovered",field_archive.sites.duplicate())

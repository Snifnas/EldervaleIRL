extends Node3D
# Separate, walkable indoor spaces. Deliberately isolated from cloud writes.
const ART=preload("res://world_art.gd")
const HF_ARTIST=preload("res://hf_artist_models.gd")
const HD=preload("res://architecture_hd.gd")
const HEARTH=preload("res://hearth_art.gd")
const BOTANICAL=preload("res://botanical_trophy.gd")
const MEDIA_ART=preload("res://media_collectible_art.gd")
const SCHOLAR_BOOK=preload("res://scholar_book.gd")
var library_anchors: Array=[]
const GAME_COLLECTION=preload("res://game_collection.gd")
var record_player: Node3D
const RECORD_PLAYER=preload("res://record_player.gd")
const GRIMOIRE_ART=preload("res://writing_grimoire_art.gd")
var grimoire_desk: Node3D
var grimoire_approach: Vector2
const PHOTO_ART=preload("res://photo_album_art.gd")
const PHOTO_STORE=preload("res://photo_album_store.gd")
var photo_desk: Node3D
var photo_approach: Vector2
var photo_store
var photo_refresh_busy: bool=false
var game_shelf: Node3D
var game_shelf_key: String=""
var library_root: Node3D
var wonder_root: Node3D
const WONDER=preload("res://wonder_lantern.gd")
const GLIMPSE=preload("res://sublime_habit.gd")
var library_art_key: String=""
const LIBRARY=preload("res://scholarly_library.gd")
const CELESTIAL=preload("res://celestial_sphere.gd")
const SUBLIME_BOOK=preload("res://sublime_book.gd")
const MEDIA_COLLECTIBLES=preload("res://media_collectibles.gd")
const ARCHIVE_ART=preload("res://archive_interior_art.gd")
const AAA10=preload("res://aaa10_interior.gd")
const AE7_ROOM=preload("res://ae_annex_interior.gd")
const IV1=preload("res://interior_visibility.gd")
const CB3=preload("res://ae_complete_room.gd")
var complete_room: RefCounted
var room_details: Node3D
var room_trim_count: int=0
var archive_art: Node3D
var hearths: Array[Node3D]=[]
var hd_surface_count: int=0
var room_lighting: Dictionary={}
var secondary_shadow: OmniLight3D
var room_probe: ReflectionProbe
const STATIC_REFLECTION_LAYER: int=1<<18
var room_title: String=""
var room_source: Dictionary={}
var spawn_point: Vector3=Vector3(0,0.02,2.4)
var half: Vector2=Vector2(4.5,3.8)
var furniture: Array[Rect2]=[]
var wall_groups: Array[Node3D]=[]
var wood: Material
var plaster: Material
var stone: Material
var floor_mat: Material
var source_plans: Array=[]
var plan: Dictionary={}
var floor_index: int=0
var imported: Node3D
var door_pivots: Dictionary={}
var home_catalog: Dictionary={}
var home_state: Dictionary={}
var home_groups: Dictionary={}
var variant_roots: Dictionary={}
var fixtures: Array=[]
var flame_material: ShaderMaterial
var cutaway_nodes: Array[Node3D]=[]
var frontier_ceiling: MeshInstance3D
var frontier_evidence_prop: Node3D
var frontier_mechanism_label: Label3D
var frontier_passage_labels: Dictionary={}
const FRONTIER_ROOMS=preload("res://hidden_interiors.gd")
const PUZZLES=preload("res://frontier_puzzles.gd")
const RELICS=preload("res://frontier_relics.gd")
const RELIC_ART=preload("res://frontier_relic_art.gd")
const ADVENTURE_ART=preload("res://adventure_trophy_art.gd")
var light_clock: float=0
var light_budget_clock: float=0
var shadow_fixture: OmniLight3D
var local_quality: String="high"
var local_reduce: bool=false
const HOME=preload("res://home_rules.gd")
const MODULAR=preload("res://modular_avatar.gd")
const QUEST=preload("res://quest_rules.gd")
const RULES=preload("res://game_rules.gd")
var resident_data: Dictionary={}
var resident: Node3D
var resident_tag: Label3D
var resident_rig: Node3D
const TAVERN=preload("res://tavern_rules.gd")
var guest_catalog: Dictionary={}
var guests: Array=[]
var guest_key: String=""
var guest_clock: float=0
const ROUTINE=preload("res://npc_routine.gd")
const PC10=preload("res://pc_performance.gd")
var routine_mode: String="live"
var social_clock: float=0.0
var social_refresh: float=1.0
var resident_social: Dictionary={}
var seat_assignments: Dictionary={}
var chat_pair: String=""
const SOURCE_GEAR=preload("res://source_gear.gd")
const EC5_GEAR=preload("res://ec5_gear.gd")
var trophy_root: Node3D
var trophy_key: String=""

func _material(color: String) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=0.92
	return m

func _box(parent: Node3D,p: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=p
	return node

func build(title: String,source: Dictionary={}) -> void:
	room_title=title
	room_source=source.duplicate(true)
	room_lighting=HD.room_profile(str(source.get("type","home")))
	source_plans=source.get("plans",[]).duplicate(true)
	if not source_plans.is_empty() and load_floor(0): return
	if source.get("ae7_interior",false): return
	match title:
		"The Fox & Fig": half=Vector2(6.0,4.7)
		"Brickwright Workshop": half=Vector2(5.5,4.4)
		"Copperleaf Market": half=Vector2(5.4,4.0)
		"The cottage": half=Vector2(4.2,3.6)
		_: half=Vector2(4.8,4.0)
	if not source.is_empty():
		half=Vector2(maxf(half.x,float(source.get("w",0))*0.85),maxf(half.y,float(source.get("d",0))*0.85))
	spawn_point=Vector3(0,0.02,half.y-0.9)
	wood=_material("#59402b")
	plaster=_material("#aa9273")
	stone=_material("#6e6960")
	var floor_shader:=ShaderMaterial.new()
	floor_shader.shader=preload("res://interior_floor.gdshader")
	floor_shader.set_shader_parameter("stone_floor",title=="Brickwright Workshop" or title=="Copperleaf Market")
	floor_mat=floor_shader
	_box(self,Vector3(0,-0.09,0),Vector3(half.x*2.0,0.18,half.y*2.0),floor_mat)
	_walls()
	_lamp(Vector3(0,3.4,0),Color("#ffe0ad"),2.8,10.0)
	match title:
		"The Fox & Fig": _inn()
		"Brickwright Workshop": _smithy()
		"The cottage": _cottage()
		"Copperleaf Market": _market()
		_:
			var type: String=str(source.get("type",""))
			if type in ["forge","workshop","brick","salvage","laboratory"]: _smithy()
			elif type in ["inn","kitchen"]: _inn()
			elif type in ["home","player-home","infirmary"]: _cottage()
			elif type in ["library","tower","observatory","maproom","detective","post","music","musicroom","museum"]:
				_study()
			else: _provisioner()
	# Door mat and two lanterns mark the exit.
	_prop("Carpet_1",Vector3(0,0.015,half.y-0.45),1.4,0,false)
	_lamp(Vector3(-0.9,1.8,half.y-0.5),Color("#ffc984"),0.6,3.0)
	_lamp(Vector3(0.9,1.8,half.y-0.5),Color("#ffc984"),0.6,3.0)
	IV1.prepare(self)
	_mark_reflection_geometry(self)

func _walls() -> void:
	for i in range(4):
		var group:=Node3D.new()
		add_child(group)
		wall_groups.append(group)
		var along_x: bool=i<2
		var length: float=half.x*2.0 if along_x else half.y*2.0
		group.position=Vector3(0,0,-half.y if i==0 else half.y) if along_x else Vector3(-half.x if i==2 else half.x,0,0)
		if not along_x: group.rotation.y=PI/2.0
		if i==1 and floor_index==0 and not room_source.get("frontier_passage",false):
			var span: float=(length-1.30)*0.5
			for side in [-1.0,1.0]:
				var x: float=float(side)*(0.65+span*0.5)
				_box(group,Vector3(x,0.22,0),Vector3(span,0.44,0.22),stone)
				_box(group,Vector3(x,1.65,0),Vector3(span,2.45,0.20),plaster)
			_box(group,Vector3(0,2.58,0),Vector3(1.30,0.58,0.20),plaster)
		else:
			_box(group,Vector3(0,0.22,0),Vector3(length,0.44,0.22),stone)
			_box(group,Vector3(0,1.65,0),Vector3(length,2.45,0.20),plaster)
		_box(group,Vector3(0,2.92,0),Vector3(length,0.16,0.27),wood)
		for j in range(5):
			var x: float=-length*0.5+length*float(j)/4.0
			if i==1 and floor_index==0 and absf(x)<0.83: continue
			_box(group,Vector3(x,1.63,0),Vector3(0.16,2.54,0.29),wood)
		# Interior timber frame braces on each wall.
		for j in [-1,1]:
			if i==1 and floor_index==0 and length<5.0: continue
			var brace:=_box(group,Vector3(float(j)*length*0.25,2.43,0),Vector3(length*0.23,0.11,0.28),wood)
			brace.rotation.z=float(j)*0.43
	# Keep a low outline when a wall is cut away to preserve room readability.
	for i in [-1,1]:
		_box(self,Vector3(float(i)*half.x,0.05,0),Vector3(0.12,0.10,half.y*2.0),wood)
		_box(self,Vector3(0,0.05,float(i)*half.y),Vector3(half.x*2.0,0.10,0.12),wood)
	frontier_ceiling=_box(self,Vector3(0,3.05,0),Vector3(half.x*2.0,0.10,half.y*2.0),plaster)
	frontier_ceiling.name="ceiling"
	frontier_ceiling.hide()
	cutaway_nodes.append(frontier_ceiling)

func _lamp(p: Vector3,color: Color,energy: float,radius: float,fire: bool=false,kind: String="lamp") -> void:
	var l:=OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=color
	l.light_energy=energy
	l.omni_range=radius
	l.shadow_enabled=false
	l.light_volumetric_fog_energy=0.0
	l.omni_attenuation=1.85
	l.shadow_bias=0.035
	l.shadow_normal_bias=0.26
	l.light_indirect_energy=0.75
	fixtures.append({"node":l,"energy":energy,"fire":fire,"kind":kind,"color":color,"phase":float(fixtures.size())*1.73})

func _prop(id: String,p: Vector3,width: float,angle: float,block: bool=true) -> Node3D:
	var node: Node3D=ART.place(self,id,p,width,angle,Color.WHITE)
	if block:
		var size: Vector2=Vector2.ONE*(width+0.28)
		furniture.append(Rect2(Vector2(p.x,p.z)-size*0.5,size))
	return node

func _hearth(p: Vector3) -> void:
	_prop("Fireplace",p,1.75,0)
	var fire: Node3D=HEARTH.build(self,p+Vector3(0,0.10,0.25),Vector3(0.55,0.55,0.38))
	hearths.append(fire)
	_lamp(p+Vector3(0,0.55,0.55),Color("#ffad67"),1.9,4.8,true)

func _table(p: Vector3) -> void:
	_prop("Table_RoundLarge",p,1.35,0)
	for i in [-1,1]:
		_prop("Chair_1",p+Vector3(float(i)*1.1,0,0),0.58,float(i)*PI/2.0)
	_prop("Book1_Closed",p+Vector3(0.14,0.76,0),0.20,0.4,false)

func _inn() -> void:
	_hearth(Vector3(-3.8,0,-3.65))
	_table(Vector3(-3.15,0,-0.8))
	_table(Vector3(3.0,0,0.8))
	_prop("Shelf_Large",Vector3(3.6,0,-3.7),2.2,0)
	_prop("Barrel",Vector3(4.85,0,-2.0),0.76,0)
	_prop("Barrel",Vector3(4.85,0,-0.9),0.76,0.3)
	_prop("Bench_1",Vector3(-4.8,0,2.1),1.45,PI/2.0)
	_prop("Carpet_1",Vector3(0,0.01,-1.7),2.5,0,false)

func _cottage() -> void:
	_hearth(Vector3(-2.8,0,-2.55))
	_prop("Bed_Single",Vector3(2.45,0,-1.95),1.95,PI/2.0)
	_prop("Bookshelf",Vector3(2.9,0,1.0),1.2,-PI/2.0)
	_prop("Table_RoundLarge",Vector3(-2.3,0,0.5),1.1,0)
	_prop("Stool",Vector3(-2.3,0,1.55),0.48,0)
	_prop("Carpet_1",Vector3(0,0.01,-0.5),2.0,0,false)
	_prop("Crate",Vector3(-3.3,0,2.2),0.62,0.1)

func _smithy() -> void:
	_hearth(Vector3(0,0,-3.1))
	_prop("Cauldron",Vector3(-3.2,0,-2.5),1.0,0)
	_prop("Shelf_Large",Vector3(4.0,0,-2.9),2.1,0)
	_prop("Table_RoundLarge",Vector3(-3.2,0,0.6),1.5,0)
	_prop("Hammer_Small",Vector3(-3.0,0.82,0.55),0.42,0.8,false)
	_prop("Sword",Vector3(-3.5,0.82,0.68),0.76,1.1,false)
	_prop("Crate",Vector3(3.8,0,1.3),0.9,0.2)
	_prop("Barrel",Vector3(4.2,0,2.5),0.85,0)

func _market() -> void:
	for i in [-1,1]:
		_prop("Shelf_Large",Vector3(float(i)*3.65,0,-2.9),1.85,0)
		_prop("Crate",Vector3(float(i)*3.6,0,0.0),0.85,0.3)
		_prop("Bag",Vector3(float(i)*3.6,0,1.2),0.65,0)
	_prop("Table_RoundLarge",Vector3(0,0,-2.25),1.45,0)
	_prop("Parchment",Vector3(0,0.8,-2.25),0.35,0.2,false)

func _provisioner() -> void:
	_prop("Shelf_Large",Vector3(0,0,-3.0),2.3,0)
	_prop("Bookshelf",Vector3(-3.3,0,-1.8),1.55,PI/2.0)
	_prop("Table_RoundLarge",Vector3(2.75,0,-0.8),1.45,0)
	_prop("Bag",Vector3(2.8,0.78,-0.8),0.34,0,false)
	_prop("Barrel",Vector3(3.5,0,1.9),0.85,0)
	_prop("Crate",Vector3(-3.4,0,1.6),0.86,0)

func walkable(world_point: Vector2) -> bool:
	var p: Vector2=world_point-Vector2(global_position.x,global_position.z)
	if not plan.is_empty(): return _plan_allowed(p)
	if absf(p.x)>half.x-0.38 or absf(p.y)>half.y-0.38: return false
	for rect in furniture:
		if rect.has_point(p): return false
	return true

func update_cutaway(_world_camera: Vector3,first_person: bool=false) -> void:
	if complete_room!=null and complete_room.get("ready"):
		complete_room.call("presentation",first_person)
		return
	IV1.show_shell(self,first_person)

func indoor_camera(target: Vector3,desired: Vector3) -> Vector3:
	if complete_room!=null and complete_room.get("ready"): return complete_room.call("camera",self,target,desired)
	return IV1.orbit(self,target,desired)

func complete_step_allowed(a: Vector2,b: Vector2) -> bool:
	if complete_room==null: return walkable(b)
	var origin:=Vector2(global_position.x,global_position.z)
	return bool(complete_room.call("step_allowed",a-origin,b-origin))

func complete_stair(world_point: Vector2,target: int) -> bool:
	if complete_room==null: return false
	var local: Vector2=world_point-Vector2(global_position.x,global_position.z)
	if not complete_room.call("stair_near",local,target): return false
	if not complete_room.call("activate",self,target,true): return false
	_clear_room_probe()
	return true

func _study() -> void:
	_prop("Bookshelf",Vector3(-2.8,0,-2.5),1.6,0)
	_prop("Bookshelf",Vector3(2.8,0,-2.5),1.6,0)
	_table(Vector3(0,0,-0.5))
	_prop("Parchment",Vector3(-0.2,0.78,-0.55),0.38,0.4,false)
	_prop("Carpet_1",Vector3(0,0.01,1.6),2.1,0,false)
	_hearth(Vector3(-3.3,0,1.0))

func configure_guests(data: Dictionary) -> void:
	guest_catalog=data.duplicate(true)

func configure_resident(data: Dictionary) -> void:
	resident_data=data.duplicate(true)

func configure_home(c: Dictionary,s: Dictionary) -> void:
	home_catalog=c
	home_state=s.duplicate(true)

func _load_glb(path: String) -> Node3D:
	var bytes:=FileAccess.get_file_as_bytes(path).decompress_dynamic(100*1024*1024,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	var scene: Node=doc.generate_scene(state)
	return scene as Node3D

func _home_files(index: int) -> Array:
	if room_source.get("type")!="player-home": return []
	var variants: Dictionary=home_catalog.get("home",{}).get("variants",{})
	if variants.get("room")!=room_source.get("id"): return []
	var floors: Array=variants.get("floors",[])
	return floors[index] if index>=0 and index<floors.size() else []

func _register_home_groups(root: Node3D,tier: int) -> void:
	for n in root.find_children("*","Node3D",true,false):
		var key: String=str(n.name).to_lower().replace("_","-")
		if not key.begins_with("home-slot-"): continue
		var slot: String=key.trim_prefix("home-slot-")
		if not home_groups.has(slot): home_groups[slot]={}
		home_groups[slot][tier]=n

func refresh_home(s: Dictionary) -> void:
	home_state=s.duplicate(true)
	if room_source.get("frontier_hidden",false):
		_refresh_frontier_mechanism()
		_refresh_frontier_passages()
		return
	if room_source.get("native_veiled",false):
		_refresh_veiled_exhibits()
		return
	if room_source.get("native_archive",false):
		_refresh_archive_evidence()
		return
	if room_source.get("native_wayfarer",false):
		_refresh_wayfarer_collection()
		return
	var files: Array=_home_files(floor_index)
	if files.size()!=4 or home_groups.is_empty():
		_refresh_trophies()
		return
	var h: Dictionary=HOME.state(home_catalog,home_state)
	for slot in home_groups.keys():
		var tier: int=clampi(int(h["equipped"].get(slot,0)),0,3)
		if tier>0 and not variant_roots.has(tier):
			var root: Node3D=_load_glb("res://data/"+str(files[tier]["file"]))
			if root!=null:
				add_child(root)
				hd_surface_count+=HD.dress_interior(root)
				HF_ARTIST.replace_tagged(root)
				_dress_fire(root)
				_mark_reflection_geometry(root)
				variant_roots[tier]=root
				_clear_room_probe()
				_register_home_groups(root,tier)
	var reflection_changed: bool=false
	for slot in home_groups:
		var tier: int=clampi(int(h["equipped"].get(slot,0)),0,3)
		if not home_groups[slot].has(tier): tier=0
		for n in home_groups[slot]:
			var shown: bool=int(n)==tier
			if home_groups[slot][n].visible!=shown: reflection_changed=true
			home_groups[slot][n].visible=shown
	if reflection_changed:
		_clear_room_probe()
		trophy_key=""
		if is_instance_valid(room_details): _refresh_room_details()
	_refresh_trophies()

func load_floor(index: int) -> bool:
	if index<0 or index>=source_plans.size(): return false
	if room_source.get("cb3_complete",false):
		if complete_room==null:
			if index!=0: return false
			complete_room=CB3.new()
			if not complete_room.call("setup",self,room_source): return false
			_mark_reflection_geometry(self)
			return true
		# Complete rooms switch only through the verified landing interaction.
		return false
	if not _load_floor_geometry(index): return false
	remove_meta("iv1_exit")
	IV1.prepare(self)
	_mark_reflection_geometry(self)
	return true

func _load_floor_geometry(index: int) -> bool:
	var next: Dictionary=source_plans[index]
	if room_source.get("ae7_interior",false):
		if index!=0: return false
		var candidate: Dictionary=next.duplicate(true)
		if not AE7_ROOM.furnish(self,room_source,candidate): return false
		plan=candidate
		floor_index=0
		half=Vector2(float(plan.w),float(plan.d))*0.5
		spawn_point=Vector3(float(plan.spawn.x),0.02,float(plan.spawn.z))
		_mark_reflection_geometry(self)
		return true
	if room_source.get("native_veiled",false): return _load_veiled_interior(index,next)
	if room_source.get("native_archive",false): return _load_archive_interior(index,next)
	if room_source.get("native_wayfarer",false): return _load_wayfarer_interior(index,next)
	if room_source.get("frontier_hidden",false): return _load_frontier_interior(index,next)
	var files: Array=_home_files(index)
	var file: String="res://data/"+str(files[0]["file"]) if files.size()==4 else "res://assets/world/"+str(next["file"])
	var generated: Node3D=_load_glb(file)
	if generated==null:
		push_error("Could not import browser interior "+file)
		return false
	resident=null
	resident_tag=null
	resident_rig=null
	guests.clear()
	guest_key=""
	guest_clock=0
	resident_social.clear()
	seat_assignments.clear()
	chat_pair=""
	trophy_root=null
	trophy_key=""
	library_root=null
	wonder_root=null
	library_art_key=""
	library_anchors.clear()
	record_player=null
	grimoire_desk=null
	photo_desk=null
	game_shelf=null
	game_shelf_key=""
	room_details=null
	room_trim_count=0
	home_groups.clear()
	variant_roots.clear()
	fixtures.clear()
	hearths.clear()
	shadow_fixture=null
	secondary_shadow=null
	room_probe=null
	hd_surface_count=0
	light_budget_clock=0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	imported=generated
	add_child(imported)
	cutaway_nodes.clear()
	for child in imported.find_children("*","Node3D",true,false):
		var label: String=str(child.name).to_lower().replace("_","-")
		if label in ["wall-north","wall-south","wall-east","wall-west","ceiling"] or label.begins_with("partition-"): cutaway_nodes.append(child)
	plan=next.duplicate(true)
	hd_surface_count=HD.dress_interior(imported)
	HF_ARTIST.replace_tagged(imported)
	_dress_fire(imported)
	_mark_reflection_geometry(imported)
	floor_index=index
	if files.size()==4:
		_register_home_groups(imported,0)
		refresh_home(home_state)
	half=Vector2(float(plan["w"])*0.5,float(plan["d"])*0.5)
	room_trim_count=AAA10.skirting(self,imported,plan,str(room_source.get("type","")))
	_mark_reflection_geometry(imported)
	_refresh_room_details()
	var foundation: Material=HD.surface_material("stone_wall",Color("#72604d"),0.94)
	if foundation==null: foundation=_material("#51463c")
	if not plan.has("down"):
		_box(self,Vector3(0,-0.26,0),Vector3(half.x*2.0+0.12,0.22,half.y*2.0+0.12),foundation)
	else:
		# Preserve the opening and stair geometry on upper floors.
		for sign_value in [-1.0,1.0]:
			_box(self,Vector3(half.x*float(sign_value),-0.26,0),Vector3(0.13,0.22,half.y*2.0+0.12),foundation)
			_box(self,Vector3(0,-0.26,half.y*float(sign_value)),Vector3(half.x*2.0,0.22,0.13),foundation)
	var spawn: Dictionary=plan["spawn"]
	spawn_point=Vector3(float(spawn["x"]),0.02,float(spawn["z"]))
	door_pivots.clear()
	for n in imported.find_children("*","Node3D",true,false):
		var k: String=str(n.name).to_lower().replace("_","-")
		if k.begins_with("door-pivot-"):
			door_pivots[int(k.trim_prefix("door-pivot-"))]=n
	for light in plan["lights"]:
		var fire: bool=str(light["kind"])=="fire"
		_lamp(Vector3(float(light["x"]),float(light["y"]),float(light["z"])),Color(room_lighting["warm"]) if fire else Color(room_lighting["fill"]).lerp(Color(room_lighting["warm"]),0.65),float(room_lighting["fire"]) if fire else float(room_lighting["lamp"]),float(room_lighting["range"]),fire,str(light["kind"]))
	if room_source.get("type") in ["home","player-home"]:
		# Broad, gentle fill rather than competing bright point sources.
		_lamp(Vector3(0,2.7,0),Color("#e2d4bc"),0.42,maxf(half.x,half.y)*1.6)
	_refresh_trophies()
	if floor_index==0 and room_source.get("type")=="player-home" and HOME.state(home_catalog,home_state)["claimed"]:
		var placement: Dictionary=RECORD_PLAYER.site(plan)
		if not placement.is_empty():
			record_player=RECORD_PLAYER.new()
			add_child(record_player)
			record_player.call("build",placement)
			var p: Vector2=placement["position"]
			var footprint: Vector2=placement["size"]
			plan["blocks"].append({"x":p.x,"z":p.y,"w":footprint.x,"d":footprint.y})
			_mark_reflection_geometry(record_player)
		var writing_site: Dictionary=GRIMOIRE_ART.placement(plan)
		if not writing_site.is_empty():
			grimoire_desk=GRIMOIRE_ART.build(writing_site)
			add_child(grimoire_desk)
			grimoire_approach=writing_site["approach"]
			var wp: Vector2=writing_site["position"]
			var ws: Vector2=writing_site["size"]
			plan["blocks"].append({"x":wp.x,"z":wp.y,"w":ws.x,"d":ws.y})
			_mark_reflection_geometry(grimoire_desk)
		var photo_site: Dictionary=PHOTO_ART.placement(plan)
		if not photo_site.is_empty():
			photo_desk=PHOTO_ART.build(photo_site)
			add_child(photo_desk)
			photo_approach=photo_site["approach"]
			var pp: Vector2=photo_site["position"]
			var ps: Vector2=photo_site["size"]
			plan["blocks"].append({"x":pp.x,"z":pp.y,"w":ps.x,"d":ps.y})
			_mark_reflection_geometry(photo_desk)
	_spawn_resident()
	_refresh_guests(int(Time.get_unix_time_from_system()))
	return true

func _refresh_room_details() -> void:
	if not is_instance_valid(imported) or room_source.get("native_archive",false): return
	if is_instance_valid(room_details):
		room_details.hide()
		room_details.queue_free()
	var roots: Array=[imported]
	for root in variant_roots.values(): roots.append(root)
	room_details=AAA10.decorate(self,roots,plan,str(room_source.get("type","")))
	_mark_reflection_geometry(room_details)

func _load_frontier_interior(index: int,next: Dictionary) -> bool:
	# Architectural shell uses existing photographic stone surfaces. Furnishings
	# use the authored artist asset bank; no placeholder furniture or NPCs.
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wall_groups.clear()
	furniture.clear()
	fixtures.clear()
	hearths.clear()
	cutaway_nodes.clear()
	frontier_evidence_prop=null
	frontier_mechanism_label=null
	frontier_passage_labels.clear()
	imported=null
	room_probe=null
	shadow_fixture=null
	secondary_shadow=null
	resident=null
	resident_tag=null
	resident_rig=null
	plan=next.duplicate(true)
	floor_index=index
	half=Vector2(float(plan["w"])*0.5,float(plan["d"])*0.5)
	spawn_point=Vector3(float(plan["spawn"]["x"]),0.02,float(plan["spawn"]["z"]))
	stone=HD.surface_material("stone_wall",Color("#817a6d"),0.96)
	floor_mat=HD.surface_material("cobble",Color("#746d61"),0.96)
	if stone==null: stone=_material("#655f56")
	if floor_mat==null: floor_mat=stone
	_box(self,Vector3(0,-0.10,0),Vector3(half.x*2.0,0.20,half.y*2.0),floor_mat)
	frontier_ceiling=_box(self,Vector3(0,3.4,0),Vector3(half.x*2.0,0.20,half.y*2.0),stone)
	frontier_ceiling.hide()
	cutaway_nodes.append(frontier_ceiling)
	# Four independently cut-away structural walls, compatible with first person.
	for i in range(4):
		var group:=Node3D.new()
		add_child(group)
		wall_groups.append(group)
		var along_x: bool=i<2
		var length: float=half.x*2.0 if along_x else half.y*2.0
		group.position=Vector3(0,0,-half.y if i==0 else half.y) if along_x else Vector3(-half.x if i==2 else half.x,0,0)
		if not along_x: group.rotation.y=PI*0.5
		if i==1 and index==0 and not room_source.get("frontier_passage",false) and room_source.get("type")!="cave":
			var span: float=(length-1.30)*0.5
			for side in [-1.0,1.0]:
				_box(group,Vector3(float(side)*(0.65+span*0.5),1.65,0),Vector3(span,3.3,0.38),stone)
			_box(group,Vector3(0,2.80,0),Vector3(1.30,1.0,0.38),stone)
		else: _box(group,Vector3(0,1.65,0),Vector3(length,3.3,0.38),stone)
		if room_source.get("type")=="cave":
			# Irregular rock silhouettes are authored rock instances, not primitives.
			for j in range(3):
				ART.place(group,"Rock_Moss_4",Vector3(-length*0.32+float(j)*length*0.32,0,-0.2),1.75,0.7*float(i+j),Color.WHITE)
	var evidence_table: Node3D=null
	for item in plan["items"]:
		var prop: Node3D=ART.place(self,item["kind"],Vector3(float(item["x"]),0,float(item["z"])),float(item["w"]),float(item["angle"]),Color.WHITE)
		if item["kind"]=="Table_RoundLarge": evidence_table=prop
	# Measure the real imported tabletop to avoid hovering or buried evidence.
	if is_instance_valid(evidence_table):
		var box: AABB=HF_ARTIST.bounds(evidence_table,true)
		if HF_ARTIST.valid_box(box):
			frontier_evidence_prop=Node3D.new()
			add_child(frontier_evidence_prop)
			var relics: Array=RELICS.for_room(str(room_source.get("id","")))
			for i in range(relics.size()):
				var p:=Vector3(box.get_center().x+(float(i)-0.5)*0.46,box.end.y+0.006,box.get_center().z)
				RELIC_ART.place(frontier_evidence_prop,relics[i]["id"],p,0.22 if i==0 else -0.3,1.35)
	# Reuse authored props as physical mechanism and inscription supports.
	var mechanism: Dictionary=PUZZLES.definition(str(room_source.get("id","")))
	if not mechanism.is_empty():
		var p: Array=mechanism["point"]
		var clue: Array=mechanism["clue_point"]
		var mechanism_prop: Node3D=ART.place(self,"Crate",Vector3(float(p[0])-0.75,0,float(p[1])),0.58,0.4,Color.WHITE)
		ART.place(self,"Parchment",Vector3(float(clue[0]),0.025,float(clue[1])),0.48,0.4,Color.WHITE)
		frontier_mechanism_label=Label3D.new()
		frontier_mechanism_label.font_size=28
		frontier_mechanism_label.pixel_size=0.004
		frontier_mechanism_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		frontier_mechanism_label.modulate=Color("#e4c78c")
		add_child(frontier_mechanism_label)
		frontier_mechanism_label.position=mechanism_prop.position+Vector3(0,0.95,0)
		_refresh_frontier_mechanism()
	for spot in plan["spots"]:
		if spot.get("action") not in ["frontier_passage","frontier_passage_exit"]: continue
		var point:=Vector3(float(spot["x"]),0,float(spot["z"]))
		if room_source.get("frontier_passage",false):
			var wall: float=signf(point.z)*(half.y-0.42)
			var arch: Node3D=ART.place(self,"FrontierGate",Vector3(0,0,wall),2.15,PI*0.5,Color.WHITE)
			# The arch is a visual threshold, not a second collision system.
			if arch.get_child_count()==0: arch.queue_free()
		else:
			ART.place(self,"Parchment",point+Vector3(0,0.025,0),0.38,0.3,Color.WHITE)
		var marker:=Label3D.new()
		marker.text=str(spot["label"])
		marker.font_size=28
		marker.pixel_size=0.004
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.modulate=Color("#e4c78c")
		add_child(marker)
		marker.position=point+Vector3.UP*0.9
		if spot.get("action")=="frontier_passage": frontier_passage_labels[spot["passage"]]=marker
	_refresh_frontier_passages()
	if room_source.get("frontier_passage",false):
		_lamp(Vector3(0,2.5,half.y*0.55),Color("#ffc796"),0.85,6.0,false,"lamp")
		_lamp(Vector3(0,2.5,-half.y*0.55),Color("#c1d9e8"),0.72,6.0,false,"lamp")
	else:
		_lamp(Vector3(-2.2,2.5,1.8),Color("#ffc796"),0.85,6.0,false,"lamp")
		_lamp(Vector3(2.2,2.5,-2.6),Color("#c1d9e8"),0.72,6.0,false,"lamp")
	_mark_reflection_geometry(self)
	return true

func _refresh_frontier_passages() -> void:
	for id in frontier_passage_labels:
		var marker: Label3D=frontier_passage_labels[id]
		if not is_instance_valid(marker): continue
		var link: Dictionary=FRONTIER_ROOMS.passage(id)
		marker.text=str(link["name"]) if FRONTIER_ROOMS.passage_open(home_catalog,home_state,link) else "Sealed passage"

func _refresh_frontier_mechanism() -> void:
	var id: String=str(room_source.get("id",""))
	var released: bool=PUZZLES.released(home_state,id)
	if is_instance_valid(frontier_evidence_prop) and frontier_evidence_prop.visible!=released:
		frontier_evidence_prop.visible=released
		_clear_room_probe()
	if is_instance_valid(frontier_mechanism_label): frontier_mechanism_label.text="Released" if released else "Sealed"

var wayfarer_journals: Array[Node3D]=[]
var wayfarer_count: int=-1
var wayfarer_shelf_origin: Vector3=Vector3.ZERO

func _refresh_wayfarer_collection() -> void:
	var progress=preload("res://game_progress.gd")
	var catalog=preload("res://game_catalog.gd")
	var count: int=progress.completed_count(home_state,catalog.RDR2)
	if count==wayfarer_count: return
	wayfarer_count=count
	# Do not instantiate seven invisible books for someone who has just started.
	while wayfarer_journals.size()>count:
		var old: Node3D=wayfarer_journals.pop_back()
		if is_instance_valid(old):
			old.hide()
			old.queue_free()
	while wayfarer_journals.size()<count:
		var i: int=wayfarer_journals.size()
		var journal: Node3D=ART.place(self,"Book1_Closed",wayfarer_shelf_origin+Vector3((float(i)-3.5)*0.27,1.18,0),0.23,0.08*float(i%3-1),Color.WHITE)
		_mark_reflection_geometry(journal)
		wayfarer_journals.append(journal)
	_clear_room_probe()

const VEILED_ART=preload("res://veiled_archive_art.gd")
var veiled_exhibits: Node3D
var veiled_signature: String=""

func _load_veiled_interior(index: int,next: Dictionary) -> bool:
	if index!=0: return false
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wall_groups.clear()
	furniture.clear()
	fixtures.clear()
	hearths.clear()
	cutaway_nodes.clear()
	imported=null
	resident=null
	resident_tag=null
	resident_rig=null
	room_probe=null
	shadow_fixture=null
	secondary_shadow=null
	veiled_exhibits=null
	veiled_signature=""
	floor_index=0
	plan=next.duplicate(true)
	half=Vector2(float(plan["w"])*0.5,float(plan["d"])*0.5)
	spawn_point=Vector3(float(plan["spawn"]["x"]),0.02,float(plan["spawn"]["z"]))
	wood=HD.surface_material("timber",Color("#48332b"),0.82)
	plaster=HD.surface_material("plaster",Color("#a99b8b"),0.92)
	stone=HD.surface_material("stone_wall",Color("#6b6568"),0.93)
	floor_mat=HD.surface_material("floorboards",Color("#654837"),0.86)
	if wood==null: wood=_material("#48332b")
	if plaster==null: plaster=_material("#a99b8b")
	if stone==null: stone=_material("#6b6568")
	if floor_mat==null: floor_mat=wood
	_box(self,Vector3(0,-0.09,0),Vector3(half.x*2.0,0.18,half.y*2.0),floor_mat)
	_walls()
	for item in plan["items"]:
		var p:=Vector3(float(item["x"]),0,float(item["z"]))
		var kind: String=item["kind"]
		if kind=="collection" or kind=="branchcase":
			VEILED_ART.furniture(self,p,Vector3(item["w"],0.93 if kind=="collection" else 0.78,item["d"]))
		else:
			var prop: Node3D=ART.place(self,kind,p,float(item["w"]),float(item.get("angle",0)),Color.WHITE)
			if kind=="Table_RoundLarge" and is_instance_valid(prop):
				var bounds: AABB=HF_ARTIST.bounds(prop,true)
				if HF_ARTIST.valid_box(bounds):
					ART.place(self,"Parchment",Vector3(bounds.get_center().x,bounds.end.y+0.006,bounds.get_center().z),0.28,0.2,Color.WHITE)
	_prop("Carpet_1",Vector3(0,0.012,1.8),2.1,0,false)
	VEILED_ART.label(self,"THE VEILED ARCHIVE",Vector3(0,2.4,-4.34),44,0.0034)
	VEILED_ART.label(self,"MANUSCRIPTS · EVIDENCE · INQUIRY",Vector3(0,2.02,-4.32),30,0.0025)
	_lamp(Vector3(-3.3,2.55,-2.7),Color("#ffe0b4"),0.85,5.0)
	_lamp(Vector3(3.3,2.55,-2.7),Color("#ffe0b4"),0.85,5.0)
	_lamp(Vector3(0,2.5,2.0),Color("#e7d2bd"),0.7,5.0)
	_refresh_veiled_exhibits()
	_spawn_resident()
	_mark_reflection_geometry(self)
	return true

func _refresh_veiled_exhibits() -> void:
	var key: String=VEILED_ART.signature(home_state)
	if is_instance_valid(veiled_exhibits) and key==veiled_signature: return
	if is_instance_valid(veiled_exhibits):
		veiled_exhibits.hide()
		veiled_exhibits.queue_free()
	veiled_signature=key
	veiled_exhibits=Node3D.new()
	veiled_exhibits.name="ConfirmedArchiveArtefacts"
	add_child(veiled_exhibits)
	VEILED_ART.display(veiled_exhibits,home_state)
	_mark_reflection_geometry(veiled_exhibits)
	_clear_room_probe()

func _load_wayfarer_interior(index: int,next: Dictionary) -> bool:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wall_groups.clear()
	furniture.clear()
	fixtures.clear()
	hearths.clear()
	cutaway_nodes.clear()
	wayfarer_journals.clear()
	wayfarer_count=-1
	imported=null
	resident=null
	resident_tag=null
	resident_rig=null
	room_probe=null
	shadow_fixture=null
	secondary_shadow=null
	floor_index=index
	plan=next.duplicate(true)
	half=Vector2(float(plan["w"])*0.5,float(plan["d"])*0.5)
	spawn_point=Vector3(float(plan["spawn"]["x"]),0.02,float(plan["spawn"]["z"]))
	wood=HD.surface_material("timber",Color("#5d412b"),0.82)
	plaster=HD.surface_material("plaster",Color("#a6977c"),0.92)
	stone=HD.surface_material("stone_wall",Color("#787063"),0.93)
	floor_mat=HD.surface_material("floorboards",Color("#70513a"),0.86)
	if wood==null: wood=_material("#5d412b")
	if plaster==null: plaster=_material("#a6977c")
	if stone==null: stone=_material("#787063")
	if floor_mat==null: floor_mat=wood
	_box(self,Vector3(0,-0.09,0),Vector3(half.x*2.0,0.18,half.y*2.0),floor_mat)
	_walls()
	for item in plan["items"]:
		var p:=Vector3(float(item["x"]),0,float(item["z"]))
		var kind: String=item["kind"]
		if kind=="collection":
			_box(self,p+Vector3(0,0.55,0),Vector3(2.4,1.1,0.55),wood)
			_box(self,p+Vector3(0,1.13,0),Vector3(2.46,0.08,0.61),wood)
			wayfarer_shelf_origin=p
		elif kind=="Fireplace": _hearth(p)
		else:
			var prop: Node3D=ART.place(self,kind,p,float(item["w"]),float(item["angle"]),Color.WHITE)
			if kind=="Table_RoundLarge":
				var bounds: AABB=HF_ARTIST.bounds(prop,true)
				if HF_ARTIST.valid_box(bounds):
					ART.place(self,"Book1_Closed",Vector3(bounds.get_center().x-0.18,bounds.end.y+0.005,bounds.get_center().z),0.24,0.3,Color.WHITE)
					ART.place(self,"Parchment",Vector3(bounds.get_center().x+0.18,bounds.end.y+0.006,bounds.get_center().z),0.30,-0.18,Color.WHITE)
	_prop("Carpet_1",Vector3(0,0.012,1.4),2.0,0,false)
	_lamp(Vector3(-2.2,2.4,0.7),Color("#ffd19a"),0.85,4.8)
	_lamp(Vector3(2.6,2.5,-1.8),Color("#ffe3c3"),0.85,4.8)
	_refresh_wayfarer_collection()
	_spawn_resident()
	_mark_reflection_geometry(self)
	return true

func _load_archive_interior(index: int,next: Dictionary) -> bool:
	# Native interior, with the same plan API as imported floors.
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wall_groups.clear()
	furniture.clear()
	fixtures.clear()
	hearths.clear()
	cutaway_nodes.clear()
	imported=null
	resident=null
	resident_tag=null
	resident_rig=null
	room_probe=null
	shadow_fixture=null
	secondary_shadow=null
	hd_surface_count=0
	floor_index=index
	plan=next.duplicate(true)
	half=Vector2(float(plan["w"])*0.5,float(plan["d"])*0.5)
	spawn_point=Vector3(float(plan["spawn"]["x"]),0.02,float(plan["spawn"]["z"]))
	wood=HD.surface_material("timber",Color("#49332c"),0.81)
	plaster=HD.surface_material("plaster",Color("#b7a58d"),0.92)
	stone=HD.surface_material("stone_wall",Color("#77716a"),0.92)
	if wood==null: wood=_material("#49332c")
	if plaster==null: plaster=_material("#b7a58d")
	if stone==null: stone=_material("#77716a")
	floor_mat=HD.surface_material("floorboards",Color("#71503c"),0.85)
	if floor_mat==null: floor_mat=_material("#71503c")
	_box(self,Vector3(0,-0.09,0),Vector3(half.x*2.0,0.18,half.y*2.0),floor_mat)
	_walls()
	archive_art=ARCHIVE_ART.new()
	add_child(archive_art)
	archive_art.call("build",plan)
	_refresh_archive_evidence()
	_mark_reflection_geometry(archive_art)
	# Warm, restrained room-specific lights; the existing shadow budget applies.
	_lamp(Vector3(-2.15,2.65,-2.4),Color("#ffe3c3"),0.62,5.3)
	_lamp(Vector3(-2.15,2.55,2.8),Color("#ffbe91"),0.65,4.5)
	_lamp(Vector3(4.0,2.65,-2.6),Color("#ffd19a"),1.15,4.2)
	_lamp(Vector3(4.1,2.55,2.8),Color("#ffc58e"),1.10,4.0)
	_lamp(Vector3(-5.2,1.95,-0.7),Color("#eeb47c"),0.44,3.0)
	_lamp(Vector3(-2.15,2.0,4.3),Color("#ffc98d"),0.52,2.8)

	_spawn_resident()
	return true

func _refresh_archive_evidence() -> void:
	if not is_instance_valid(archive_art): return
	var projection: Dictionary=preload("res://media_quest.gd").projection(home_state)
	var cards: Array=preload("res://media_investigation.gd").evidence(projection)
	archive_art.call("refresh_evidence",cards)
	archive_art.call("refresh_collectibles",MEDIA_COLLECTIBLES.earned_chapters(home_state))

func archive_projector_anchor() -> Vector3:
	return archive_art.call("sound_anchor") if is_instance_valid(archive_art) else Vector3.INF

func toggle_archive_projector() -> bool:
	if not is_instance_valid(archive_art): return false
	var running: bool=not bool(archive_art.get("active"))
	archive_art.call("set_running",running)
	return running

func archive_cutaway(_camera: Vector3,_viewer: Vector3) -> void:
	if is_instance_valid(archive_art): archive_art.call("show_partitions")

func _dress_fire(root: Node3D) -> void:
	if flame_material==null:
		flame_material=ShaderMaterial.new()
		flame_material.shader=preload("res://interior_fire.gdshader")
	var hidden:=ShaderMaterial.new()
	hidden.shader=preload("res://hearth_hidden.gdshader")
	# Group original emissive geometry by its containing furniture and nearby
	# authored hearth light. Never alter walls, collision or upgrade visibility.
	var groups: Dictionary={}
	for part in root.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=part as MeshInstance3D
		if mesh.mesh==null or mesh.material_override!=null: continue
		var owner_node: Node3D=root
		var ancestor: Node=mesh.get_parent()
		while ancestor!=null and ancestor!=root:
			var label: String=str(ancestor.name).to_lower().replace("_","-")
			if label.begins_with("home-slot-") or label.begins_with("wall-") or label.begins_with("partition-"):
				owner_node=ancestor as Node3D
				break
			ancestor=ancestor.get_parent()
		for i in range(mesh.mesh.get_surface_count()):
			var mat: Material=mesh.get_active_material(i)
			if not mat is StandardMaterial3D or not mat.emission_enabled: continue
			var glow: Color=mat.emission
			if not (glow.r>glow.b*2.0 and glow.r>glow.g*1.15): continue
			var arrays: Array=mesh.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			if vertices.is_empty(): continue
			var clusters: Dictionary={}
			var unmatched: bool=false
			var local_transform: Transform3D=global_transform.affine_inverse()*mesh.global_transform
			for vertex in vertices:
				var point: Vector3=local_transform*vertex
				var anchor: Vector3=Vector3.INF
				var best: float=1.45
				for light in plan.get("lights",[]):
					if str(light.get("kind",""))!="fire": continue
					var p:=Vector3(float(light["x"]),float(light["y"]),float(light["z"]))
					var d: float=point.distance_to(p)
					if d<best:
						best=d
						anchor=p
				if not anchor.is_finite():
					unmatched=true
					break
				if clusters.has(anchor):
					var previous: AABB=clusters[anchor]
					clusters[anchor]=previous.expand(point)
				else: clusters[anchor]=AABB(point,Vector3.ZERO)
			# Do not hide a mixed emissive surface unless every cluster is hearth-sized.
			var valid: bool=not unmatched and not clusters.is_empty()
			for bounds in clusters.values():
				if bounds.size.length()>1.9 or bounds.size.y<0.035: valid=false
			if not valid:
				mesh.set_surface_override_material(i,flame_material)
				continue
			for anchor in clusters:
				var bounds: AABB=clusters[anchor]
				var key: String=str(owner_node.get_instance_id())+":"+str(anchor)
				if not groups.has(key):
					groups[key]={"owner":owner_node,"bounds":bounds,"surfaces":[]}
				else:
					groups[key]["bounds"]=groups[key]["bounds"].merge(bounds)
				groups[key]["surfaces"].append([mesh,i])
	for group in groups.values():
		var bounds: AABB=group["bounds"]
		var size:=Vector3(clampf(bounds.size.x,0.32,0.85),clampf(bounds.size.y,0.28,0.80),clampf(bounds.size.z,0.22,0.60))
		var base: Vector3=bounds.get_center()
		base.y=bounds.position.y
		var hearth: Node3D=HEARTH.build(group["owner"],Vector3.ZERO,size)
		# Cancel imported scale/rotation while inheriting its visibility.
		hearth.global_transform=Transform3D(global_transform.basis.orthonormalized(),to_global(base))
		hearths.append(hearth)
		for surface in group["surfaces"]:
			surface[0].set_surface_override_material(surface[1],hidden)

func hearth_positions() -> PackedVector3Array:
	var points:=PackedVector3Array()
	for fire in hearths:
		if is_instance_valid(fire) and fire.is_visible_in_tree(): points.append(fire.global_position+Vector3.UP*0.18)
	# Fallback for merged source fires whose original geometry was retained.
	if points.is_empty():
		for fixture in fixtures:
			if fixture["fire"] and is_instance_valid(fixture["node"]): points.append(fixture["node"].global_position)
	return points

func _plan_allowed(p: Vector2) -> bool:
	if complete_room!=null: return bool(complete_room.call("walkable",p))
	if absf(p.x)>half.x-0.38 or absf(p.y)>half.y-0.38: return false
	for b in plan["blocks"]:
		if absf(p.x-float(b["x"]))<float(b["w"])*0.5+0.18 and absf(p.y-float(b["z"]))<float(b["d"])*0.5+0.18: return false
	for door in plan["doors"]:
		if not bool(door["open"]) and absf(p.x-float(door["x"]))<float(door["w"])*0.5+0.18 and absf(p.y-float(door["z"]))<0.25: return false
	return true

func floor_height(world_point: Vector2) -> float:
	if complete_room!=null:
		return float(complete_room.call("floor_y",world_point-Vector2(global_position.x,global_position.z)))
	if plan.is_empty(): return 0.02
	var p: Vector2=world_point-Vector2(global_position.x,global_position.z)
	for key in ["stair","down"]:
		if not plan.has(key): continue
		var stair: Dictionary=plan[key]
		if absf(p.x-float(stair["x"]))<0.54 and p.y>=float(stair["top"])-0.02 and p.y<=float(stair["bottom"])+0.02:
			var t: float=clampf((float(stair["bottom"])-p.y)/(float(stair["bottom"])-float(stair["top"])),0,1)
			return 0.02+3.1*(t if bool(stair["up"]) else t-1.0)
	return 0.02

func nearest_detail(world_point: Vector2) -> Dictionary:
	if plan.is_empty(): return {}
	var p: Vector2=world_point-Vector2(global_position.x,global_position.z)
	var best: Dictionary={}
	var distance: float=1.05
	if floor_index==0 and room_source.get("type")=="player-home":
		for entry in library_anchors:
			var point: Vector2=entry["point"]
			var d: float=p.distance_to(point)
			if d<distance:
				distance=d
				best={"x":point.x,"z":point.y,"name":entry["name"],"label":entry["name"],"title":"Inspect your scholarly collection","action":"scholar_book","library_id":entry["id"]}
	if floor_index==0 and is_instance_valid(game_shelf):
		var game_point: Vector2=GAME_COLLECTION.APPROACH
		var game_distance: float=p.distance_to(game_point)
		if game_distance<distance:
			distance=game_distance
			best={"x":game_point.x,"z":game_point.y,"name":"Gaming Chronicles","label":"Gaming Chronicles","title":"Inspect your game collection","action":"scholar_book","library_id":"gaming:collection"}
	if floor_index==0 and is_instance_valid(record_player):
		var rp: Vector2=record_player.get("approach")
		var rd: float=p.distance_to(rp)
		if rd<distance:
			distance=rd
			best={"x":rp.x,"z":rp.y,"name":"Record player","label":"Record player","title":"Play your own music","action":"record_player"}
	if floor_index==0 and is_instance_valid(grimoire_desk):
		var wd: float=p.distance_to(grimoire_approach)
		if wd<distance:
			distance=wd
			best={"x":grimoire_approach.x,"z":grimoire_approach.y,"name":"Writer’s Grimoire","label":"Writer’s Grimoire","title":"Read or write your manuscript","action":"writing_grimoire"}
	if floor_index==0 and is_instance_valid(photo_desk):
		var pd: float=p.distance_to(photo_approach)
		if pd<distance:
			distance=pd
			best={"x":photo_approach.x,"z":photo_approach.y,"name":"Photographer’s Chronicle","label":"Photography album","title":"Open your private photo collection","action":"photo_album"}
	if not best.is_empty() and distance<0.82: return best
	for spot in plan["spots"]:
		var d: float=p.distance_to(Vector2(float(spot["x"]),float(spot["z"])))
		if d<distance:
			distance=d
			best=spot
	return best

func toggle_door(index: int) -> void:
	if not plan.has("doors") or index<0 or index>=plan["doors"].size(): return
	var door: Dictionary=plan["doors"][index]
	door["open"]=not bool(door["open"])
	if door_pivots.has(index):
		door_pivots[index].rotation.y=PI/2 if door["open"] else 0.0
	_clear_room_probe()

# Source-authored light points remain at their original coordinates. Only
# the closest important lamp casts shadows; no per-frame shadow switching.
func _mark_reflection_geometry(root: Node3D) -> void:
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		mesh.layers=mesh.layers|STATIC_REFLECTION_LAYER

func _clear_room_probe() -> void:
	if is_instance_valid(room_probe):
		room_probe.hide()
		room_probe.queue_free()
	room_probe=null

func _update_room_probe(quality: String) -> void:
	# One static capture per floor/quality; no per-frame cubemap rendering.
	var wanted: bool=quality in ["ultra","cinematic"] and not plan.is_empty() and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	if not wanted:
		_clear_room_probe()
		return
	if is_instance_valid(room_probe): return
	room_probe=ReflectionProbe.new()
	room_probe.name="IndoorStaticReflection"
	room_probe.update_mode=ReflectionProbe.UPDATE_ONCE
	room_probe.interior=true
	room_probe.box_projection=true
	room_probe.ambient_mode=ReflectionProbe.AMBIENT_ENVIRONMENT
	room_probe.intensity=0.42
	room_probe.size=Vector3(half.x*2.0,3.8,half.y*2.0)
	room_probe.max_distance=maxf(half.x,half.y)*2.5
	room_probe.blend_distance=0.75
	room_probe.cull_mask=STATIC_REFLECTION_LAYER
	room_probe.enable_shadows=false
	add_child(room_probe)
	var floor_y: float=spawn_point.y-0.02 if complete_room!=null else 0.0
	room_probe.position=Vector3(0,floor_y+1.55,0)

func presentation(dt: float,position: Vector3,quality: String,reduce: bool,day: float=1.0,cloud: float=0.1) -> void:
	_update_room_probe(quality)
	if is_instance_valid(archive_art): archive_art.call("presentation",dt,quality,reduce)
	if quality!=local_quality or reduce!=local_reduce:
		if is_instance_valid(resident_rig): resident_rig.call("cloth_quality",quality,reduce,Vector2.ZERO)
		for visitor in guests:
			if is_instance_valid(visitor.get("rig")): visitor["rig"].call("cloth_quality",quality,reduce,Vector2.ZERO)
	local_quality=quality
	local_reduce=reduce
	if is_instance_valid(flame_material): flame_material.set_shader_parameter("animate",not reduce)
	for fire in hearths:
		if is_instance_valid(fire): HEARTH.presentation(fire,quality,reduce)
	if not reduce: light_clock+=minf(dt,0.08)
	light_budget_clock+=dt
	var shadows: bool=quality in ["high","ultra","cinematic"]
	if light_budget_clock>=0.5 or not is_instance_valid(shadow_fixture):
		light_budget_clock=0.0
		var candidate: OmniLight3D
		var runner_up: OmniLight3D
		var best: float=INF
		var second: float=INF
		for fixture in fixtures:
			var lamp: OmniLight3D=fixture["node"]
			if not is_instance_valid(lamp): continue
			if fixture.get("kind")=="window" and day<0.15: continue
			var distance: float=lamp.global_position.distance_to(position)+(0.0 if fixture["fire"] else 0.6)-(0.55 if lamp==shadow_fixture else 0.25 if lamp==secondary_shadow else 0.0)
			if distance<best:
				second=best;runner_up=candidate
				best=distance;candidate=lamp
			elif distance<second:
				second=distance;runner_up=lamp
		if candidate!=shadow_fixture:
			if is_instance_valid(shadow_fixture): shadow_fixture.shadow_enabled=false
			shadow_fixture=candidate
		if runner_up!=secondary_shadow:
			if is_instance_valid(secondary_shadow): secondary_shadow.shadow_enabled=false
			secondary_shadow=runner_up
	if is_instance_valid(shadow_fixture): shadow_fixture.shadow_enabled=shadows
	if is_instance_valid(secondary_shadow): secondary_shadow.shadow_enabled=quality in ["ultra","cinematic"]
	for fixture in fixtures:
		var lamp: OmniLight3D=fixture["node"]
		if not is_instance_valid(lamp): continue
		var energy: float=fixture["energy"]
		if fixture.get("kind")=="window":
			energy*=AAA10.window_energy(day,cloud)
			lamp.light_color=AAA10.window_color(day,cloud)
		var phase: float=fixture["phase"]
		var variation: float=0.045*sin(light_clock*3.1+phase)+0.035*sin(light_clock*6.7+phase*2)+0.018*sin(light_clock*11.3+phase) if fixture["fire"] and not reduce else 0.0
		lamp.light_energy=energy*(1.0+variation)

func _spawn_resident() -> void:
	if floor_index!=0 or resident_data.is_empty() or not plan.has("npc"): return
	var hub: String=str(resident_data.get("id",""))
	var q: String=QUEST.hub_target(home_catalog,home_state,hub,str(resident_data.get("quest","")))
	if not RULES.region(home_catalog,home_state,str(resident_data.get("gate","alderwick"))): return
	if not preload("res://lantern_archivist.gd").identity(resident_data) and not preload("res://wayfarer_chronicler.gd").identity(resident_data) and hub!=VEILED_ART.ID:
		if q.is_empty(): return
		var site: Dictionary=QUEST.site(home_catalog,q)
		if not QUEST.visible(home_catalog,home_state,site): return
	var anchor: Dictionary=plan["npc"]
	var point:=Vector2(anchor["x"],anchor["z"])
	if not _plan_allowed(point): return
	var actor:=Node3D.new()
	add_child(actor)
	actor.position=Vector3(point.x,0.02,point.y)
	var rig:=MODULAR.new()
	actor.add_child(rig)
	var gear: Dictionary=preload("res://npc_appearance.gd").equipment(resident_data,home_catalog)
	if not rig.build(gear):
		actor.queue_free()
		return
	resident=actor
	resident_rig=rig
	rig.call("cloth_quality",local_quality,local_reduce,Vector2.ZERO)
	resident_tag=Label3D.new()
	resident_tag.text=str(resident_data["name"])+"  ◆"
	resident_tag.font_size=29
	resident_tag.pixel_size=0.0075
	resident_tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	resident_tag.modulate=Color("#e4c88a")
	resident_tag.outline_size=5
	actor.add_child(resident_tag)
	resident_tag.position=Vector3(0,2.1,0)
	resident_social={"data":resident_data,"node":resident,"label":resident_tag,"rig":resident_rig,"anchor":Vector2(resident.position.x,resident.position.z),"activity":"","seat":{},"role":""}

func nearest_resident(world_point: Vector2) -> Dictionary:
	var best: Dictionary={}
	var distance: float=3.0
	var entries: Array=guests.duplicate()
	if is_instance_valid(resident): entries.append({"data":resident_data,"node":resident,"label":resident_tag,"rig":resident_rig})
	for entry in entries:
		if not is_instance_valid(entry["node"]): continue
		var p:=Vector2(entry["node"].global_position.x,entry["node"].global_position.z)
		var d: float=p.distance_to(world_point)
		if d<distance:
			distance=d
			best=entry.duplicate()
			best["point"]=p
	return best

func set_routine_mode(mode: String) -> void:
	routine_mode=mode

func _social_seat(entry: Dictionary,bed: bool=false) -> Dictionary:
	var actor: Node3D=entry["node"]
	var anchor: Vector2=entry.get("anchor",Vector2(actor.position.x,actor.position.z))
	var best: Dictionary={}
	var distance: float=3.0
	for index in range(plan.get("items",[]).size()):
		var item: Dictionary=plan["items"][index]
		if (item.get("kind")!="bed" if bed else item.get("kind") not in ["chair","bench"]) or seat_assignments.has(index): continue
		var point:=Vector2(float(item["x"]),float(item["z"]))
		var heading: float=PI*0.5 if item.get("turn",false) else 0.0
		var forward:=Vector2(sin(heading),cos(heading))
		var approach: Vector2=point+(Vector2(forward.y,-forward.x)*(float(item.get("w",1.12))*0.5+0.42) if bed else forward*(float(item.get("d",0.5))*0.5+0.38))
		if not _plan_allowed(approach) or not ROUTINE.clear(anchor,approach,Callable(self,"_plan_allowed")): continue
		var d: float=anchor.distance_to(approach)
		if d>=distance: continue
		distance=d
		best={"index":index,"point":point,"approach":approach,"heading":heading,"bed":bed}
	if not best.is_empty(): seat_assignments[best["index"]]=str(entry["data"].get("id",entry["data"].get("name","")))
	return best

func _release_seat(entry: Dictionary) -> void:
	var seat: Dictionary=entry.get("seat",{})
	if not seat.is_empty(): seat_assignments.erase(seat["index"])
	entry["seat"]={}

func _indoor_actor(entry: Dictionary,dt: float,user: Vector3,hour: float,refresh: bool,partner: Node3D) -> void:
	var actor: Node3D=entry["node"]
	var rig: Node3D=entry["rig"]
	if not is_instance_valid(actor) or not is_instance_valid(rig): return
	var data: Dictionary=entry["data"]
	var id: String=str(data.get("id",data.get("name","resident")))
	var local_user: Vector3=to_local(user)
	var toward: Vector3=local_user-actor.position
	var nearby: bool=toward.length()<2.4
	var activity: String=ROUTINE.activity(id,hour)
	var visitor: bool=bool(data.get("tavern_guest",false))
	if visitor: activity="Taking a break"
	if refresh or entry.get("activity","")!=activity:
		entry["activity"]=activity
		if activity in ["Resting","Taking a break","Evening stroll"] and not nearby and not local_reduce and rig.call("has_npc_activity","sit"):
			if entry.get("seat",{}).is_empty():
				entry["seat"]=_social_seat(entry,activity=="Resting" and not visitor)
				if entry["seat"].is_empty(): entry["seat"]=_social_seat(entry)
		else: _release_seat(entry)
	var seat: Dictionary=entry.get("seat",{})
	var seated: bool=not seat.is_empty() and not nearby and not local_reduce
	var anchor: Vector2=entry.get("anchor",Vector2(actor.position.x,actor.position.z))
	var target: Vector2=seat["approach"] if seated else anchor
	var point:=Vector2(actor.position.x,actor.position.z)
	var delta: Vector2=target-point
	var next_step: Vector2=ROUTINE.step(point,target,dt)
	var moving: bool=delta.length()>0.05 and _plan_allowed(next_step)
	if moving and not nearby:
		var next: Vector2=next_step
		actor.position=Vector3(next.x,0.02,next.y)
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.y),1.0-exp(-dt*8.0))
		rig.call("move_animation","walk",0.82)
		entry["role"]=""
	else:
		var aligned: bool=seated and delta.length()<0.07
		var station: String=str(plan.get("activity",{}).get("kind",""))
		var has_partner: bool=is_instance_valid(partner) and actor.position.distance_to(partner.position)<4.0
		var reclining: bool=aligned and bool(seat.get("bed",false))
		var role: String=ROUTINE.social_role(activity,station,aligned and not reclining,social_clock,id,has_partner)
		if reclining: role="rest"
		if nearby: role="talk" if not local_reduce else ""
		if local_reduce: role=""
		if aligned:
			actor.rotation.y=lerp_angle(actor.rotation.y,float(seat["heading"]),1.0-exp(-dt*7.0))
		elif nearby and toward.length()>0.05:
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),1.0-exp(-dt*5.0))
		elif role=="talk" and has_partner:
			var face: Vector3=partner.position-actor.position
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(face.x,face.z),1.0-exp(-dt*5.0))
		elif activity=="Working" and plan.has("activity"):
			var station_point: Dictionary=plan["activity"]
			var face:=Vector2(float(station_point["x"]),float(station_point["z"]))-point
			if face.length()>0.05: actor.rotation.y=lerp_angle(actor.rotation.y,atan2(face.x,face.y),1.0-exp(-dt*5.0))
		var offset:=Vector3.ZERO
		if aligned:
			var world_offset: Vector2=seat["point"]-point
			offset=Vector3(world_offset.x,0.65 if reclining else 0.0,world_offset.y).rotated(Vector3.UP,-actor.rotation.y)
			if reclining: offset.z+=0.68
		rig.position=rig.position.lerp(offset,1.0-exp(-dt*10.0))
		rig.rotation.x=lerpf(rig.rotation.x,-PI*0.5 if reclining else 0.0,1.0-exp(-dt*6.0))
		if role!=entry.get("role",""):
			if role.is_empty() or not rig.call("npc_activity",role,role in ["work","farm","drink","eat"]):
				rig.call("end_npc_activity")
			entry["role"]=role
		elif refresh and role in ["work","farm","drink","eat"] and fposmod(social_clock+float(posmod(hash(id),19)),9.0)<1.0:
			rig.call("npc_activity",role,true)
	if moving or not seated:
		rig.position=rig.position.lerp(Vector3.ZERO,1.0-exp(-dt*12.0))
		rig.rotation.x=lerpf(rig.rotation.x,0.0,1.0-exp(-dt*8.0))
	if refresh:
		rig.call("set_animation_lod",PC10.actor_rate(actor.global_position.distance_to(user),int(rig.get("animation_lod")),nearby,local_quality=="cinematic"))
		var label: Label3D=entry["label"]
		label.text=str(data.get("name","Resident"))+" · "+("Talking" if entry.get("role") in ["talk","sittalk"] else "Sleeping" if seated and bool(seat.get("bed",false)) else activity)
		if not nearby and is_instance_valid(partner) and actor.position.distance_to(partner.position)<4.0 and entry.get("role") in ["talk","sittalk"]:
			var lines: Array=ROUTINE.lines("work" if activity=="Working" else "rest" if activity=="Resting" else "social")
			label.text+="\n"+str(lines[int(floor(social_clock/2.5))%lines.size()])
		label.visible=actor.global_position.distance_to(user)<8.0

func update_resident(dt: float,user: Vector3) -> void:
	social_clock+=minf(dt,0.1)
	social_refresh+=dt
	var refresh: bool=social_refresh>=0.5
	if refresh: social_refresh=0.0
	guest_clock+=dt
	if guest_clock>=15.0:
		guest_clock=0
		_refresh_guests(int(Time.get_unix_time_from_system()))
	var hour: float=ROUTINE.hour(routine_mode,Time.get_time_dict_from_system())
	var entries: Array=guests.duplicate()
	if is_instance_valid(resident) and not resident_social.is_empty(): entries.append(resident_social)
	for i in range(entries.size()):
		var entry: Dictionary=entries[i]
		var partner: Node3D=null
		if entries.size()>1: partner=entries[(i+1)%entries.size()].get("node")
		_indoor_actor(entry,dt,user,hour,refresh,partner)

# Accessible room-local grid, with reserved spacing around spawn and keepers.
func _guest_point(goal: Vector2,occupied: Array) -> Variant:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i(-ceili(half.x*4),-ceili(half.y*4)),Vector2i(ceili(half.x*4)*2+1,ceili(half.y*4)*2+1))
	grid.cell_size=Vector2(0.25,0.25)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			grid.set_point_solid(Vector2i(x,y),not _plan_allowed(Vector2(x,y)*0.25))
	var start:=Vector2i(roundi(spawn_point.x*4),roundi(spawn_point.z*4))
	if grid.is_point_solid(start): return null
	var candidates: Array=[]
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			var id:=Vector2i(x,y)
			if grid.is_point_solid(id): continue
			var p:=Vector2(id)*0.25
			if occupied.any(func(q: Vector2): return p.distance_to(q)<0.85): continue
			candidates.append({"id":id,"distance":p.distance_squared_to(goal)})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return a["distance"]<b["distance"])
	for candidate in candidates:
		if not grid.get_id_path(start,candidate["id"]).is_empty(): return Vector2(candidate["id"])*0.25
	return null

func _refresh_guests(unix: int) -> void:
	if room_source.get("id")!="fox-fig" or floor_index!=0 or plan.is_empty(): return
	var sched: Dictionary=TAVERN.schedule(unix)
	var key: String=str(sched["visitors"])
	if key==guest_key: return
	guest_key=key
	for entry in guests:
		_release_seat(entry)
		if is_instance_valid(entry["node"]):
			entry["node"].hide()
			entry["node"].queue_free()
	guests.clear()
	var occupied: Array=[Vector2(spawn_point.x,spawn_point.z)]
	if is_instance_valid(resident): occupied.append(Vector2(resident.position.x,resident.position.z))
	for index in range(sched["visitors"].size()):
		var hub: String=sched["visitors"][index]
		var data: Dictionary=guest_catalog.get(hub,{})
		if data.is_empty(): continue
		var goal:=Vector2(-half.x*0.60,half.y*0.38) if index==0 else Vector2(half.x*0.60,-half.y*0.28)
		var point: Variant=_guest_point(goal,occupied)
		if not point is Vector2: continue
		occupied.append(point)
		var actor:=Node3D.new()
		add_child(actor)
		actor.position=Vector3(point.x,0.02,point.y)
		var rig:=MODULAR.new()
		actor.add_child(rig)
		if not rig.build(preload("res://npc_appearance.gd").equipment(data,home_catalog)):
			actor.queue_free()
			continue
		var tag:=Label3D.new()
		tag.text=str(data["name"])+"  · Visitor"
		tag.font_size=29
		tag.pixel_size=0.0075
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate=Color("#e4c88a")
		tag.outline_size=5
		actor.add_child(tag)
		tag.position=Vector3(0,2.1,0)
		var guest: Dictionary=data.duplicate(true)
		guest["tavern_guest"]=true
		rig.call("cloth_quality",local_quality,local_reduce,Vector2.ZERO)
		guests.append({"data":guest,"node":actor,"label":tag,"rig":rig,"anchor":point,"activity":"","seat":{},"role":""})

func refresh_scholarly_art() -> void:
	if floor_index==0 and room_source.get("type")=="player-home":
		if library_art_key!=LIBRARY.signature(home_state): _refresh_trophies()
		else: _refresh_game_shelf()

func _refresh_game_shelf() -> void:
	if floor_index!=0 or room_source.get("type")!="player-home" or plan.is_empty(): return
	var entries: Array=GAME_COLLECTION.owned(home_catalog,home_state)
	var spine: bool=GAME_COLLECTION.preference(home_state)
	var eligible: bool=not entries.is_empty() and GAME_COLLECTION.clear_site(plan)
	var key: String=GAME_COLLECTION.signature(entries,home_state,spine) if eligible else ""
	if key==game_shelf_key and (not eligible or is_instance_valid(game_shelf)): return
	game_shelf_key=key
	if is_instance_valid(game_shelf):
		game_shelf.hide()
		game_shelf.queue_free()
		game_shelf=null
	if not eligible: return
	game_shelf=GAME_COLLECTION.build(entries,home_state,spine)
	add_child(game_shelf)
	game_shelf.position=Vector3(GAME_COLLECTION.CENTRE.x,0,GAME_COLLECTION.CENTRE.y)
	game_shelf.rotation.y=GAME_COLLECTION.TURN
	_mark_reflection_geometry(game_shelf)
	_clear_room_probe()
	for row in entries:
		preload("res://game_case_art.gd").fetch_missing(self,home_state,row["route"],_refresh_game_shelf)

func _refresh_trophies() -> void:
	if room_source.get("type")!="player-home" or plan.is_empty(): return
	_refresh_game_shelf()
	var displays: Array=HOME.displays(home_catalog,home_state)
	var botanical: Dictionary=HOME.botanical_exhibit(home_catalog,home_state) if floor_index==0 else {}
	var cinema: Dictionary=HOME.media_exhibit(home_catalog,home_state) if floor_index==0 else {}
	var volumes: Array=HOME.library(home_catalog,home_state) if floor_index==0 else []
	var sphere: bool=floor_index==0 and HOME.sphere_exhibit(home_catalog,home_state)
	var wonder: Dictionary=HOME.wonder_exhibit(home_catalog,home_state) if floor_index==0 else {}
	var has_wonder: bool=not wonder.is_empty()
	var key: String=str(displays)+str(botanical)+str(cinema)+LIBRARY.layout_signature(volumes,sphere)+("|wonder" if has_wonder else "")
	var art_key: String=LIBRARY.signature(home_state,volumes) if floor_index==0 else ""
	var unchanged: bool=trophy_key==key and is_instance_valid(trophy_root)
	if unchanged and has_wonder and is_instance_valid(wonder_root):
		WONDER.update_count(wonder_root,int(wonder["count"]))
	if unchanged and library_art_key==art_key: return
	var cabinet: Dictionary={}
	for item in plan.get("items",[]):
		if item.get("kind")=="trophy":
			cabinet=item
			break
	if cabinet.is_empty(): return
	var turn: float=PI/2 if cabinet.get("turn",false) else 0.0
	_clear_room_probe()
	library_art_key=art_key
	var occupied: bool=not botanical.is_empty() or not cinema.is_empty() or sphere or has_wonder
	if unchanged:
		# Private cover replacement leaves expensive unrelated trophies intact.
		if is_instance_valid(library_root):
			library_root.hide()
			trophy_root.remove_child(library_root)
			library_root.queue_free()
		library_root=null
		library_anchors=library_anchors.filter(func(entry: Dictionary): return entry["id"] in [LIBRARY.SPHERE_ID,GLIMPSE.LANTERN_ID])
		if not volumes.is_empty(): _place_library(volumes,cabinet,turn,occupied)
		return
	trophy_key=key
	if is_instance_valid(trophy_root):
		trophy_root.hide()
		trophy_root.queue_free()
	trophy_root=Node3D.new()
	library_root=null
	wonder_root=null
	library_anchors.clear()
	add_child(trophy_root)
	# Original cabinet and regular trophy placements are preserved.
	# Four non-overlapping reserved top bays when the small lantern is earned.
	if not botanical.is_empty(): _place_botanical(cabinet,turn,-0.49 if has_wonder else (-0.43 if sphere or not cinema.is_empty() else 0.0))
	if not cinema.is_empty(): _place_media_trophy(cabinet,turn,0.47 if has_wonder else (0.43 if sphere or not botanical.is_empty() else 0.0))
	if sphere:
		var instrument: Node3D=CELESTIAL.build(home_state)
		trophy_root.add_child(instrument)
		instrument.position=Vector3(float(cabinet["x"]),_cabinet_top(cabinet)+0.006,float(cabinet["z"]))+Vector3(-0.14 if has_wonder else 0.0,0,0).rotated(Vector3.UP,turn)
		instrument.rotation.y=turn
		_mark_reflection_geometry(instrument)
		library_anchors.append({"id":LIBRARY.SPHERE_ID,"name":"The Celestial Sphere","point":Vector2(instrument.position.x,instrument.position.z)+Vector2(0,0.38).rotated(-turn)})
	if has_wonder:
		wonder_root=WONDER.build(int(wonder["count"]))
		trophy_root.add_child(wonder_root)
		wonder_root.position=Vector3(float(cabinet["x"]),_cabinet_top(cabinet)+0.006,float(cabinet["z"]))+Vector3(0.10,0,0).rotated(Vector3.UP,turn)
		wonder_root.rotation.y=turn
		_mark_reflection_geometry(wonder_root)
		library_anchors.append({"id":GLIMPSE.LANTERN_ID,"name":GLIMPSE.LANTERN_NAME,"point":Vector2(wonder_root.position.x,wonder_root.position.z)+Vector2(0,0.38).rotated(-turn)})
	if not volumes.is_empty(): _place_library(volumes,cabinet,turn,occupied)
	for j in range(displays.size()):
		var row: Dictionary=displays[j]
		var trophy: Dictionary=row["trophy"]
		if trophy.is_empty(): continue
		var p:=Vector3(float(cabinet["x"]),0.20+j*0.41,float(cabinet["z"]))+Vector3(0.13,0,0.10).rotated(Vector3.UP,turn)
		var title: String=str(trophy["name"])
		var replica: MeshInstance3D=EC5_GEAR.build(title) if trophy["kind"]=="item" else null
		if replica==null and trophy["kind"]=="item": replica=SOURCE_GEAR.build(title,home_catalog.get("sourceGear",{}))
		if is_instance_valid(replica):
			trophy_root.add_child(replica)
			var box: AABB=replica.get_aabb()
			var size: float=maxf(maxf(box.size.x,box.size.y),box.size.z)
			if size>0.001:
				var factor: float=0.25/size
				replica.scale=Vector3.ONE*factor
				replica.rotation.y=turn
				replica.position=p-(box.position+Vector3(box.size.x*0.5,0,box.size.z*0.5)).rotated(Vector3.UP,turn)*factor
		elif trophy.has("souvenir"):
			var souvenir: Node3D=ADVENTURE_ART.place(trophy_root,trophy["souvenir"],p,turn)
			if is_instance_valid(souvenir):
				_mark_reflection_geometry(souvenir)
				title=str(trophy["souvenir"]["reward"])
		elif trophy["kind"]=="archaeology":
			var artifact: Node3D=RELIC_ART.place(trophy_root,str(trophy.get("relic","")),p,turn)
			if is_instance_valid(artifact): _mark_reflection_geometry(artifact)
		else:
			var id: String="Parchment" if trophy["kind"] in ["quest","festival"] else "Book1_Closed"
			ART.place(trophy_root,id,p,0.20,turn,Color.WHITE)
		var plaque:=Label3D.new()
		plaque.text=title
		plaque.font_size=24
		plaque.pixel_size=0.0015
		plaque.outline_size=4
		plaque.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		trophy_root.add_child(plaque)
		plaque.position=p+Vector3(0,0.30,0)

# The ground-floor storage shelf is a distinct, pre-existing furniture slot.
# Measure the equipped tier; no new collision geometry or overlap with mounts.
func _library_surface(shelf: Dictionary) -> float:
	var cx: float=float(shelf["x"])
	var cz: float=float(shelf["z"])
	var w: float=float(shelf["w"])
	var d: float=float(shelf["d"])
	var top: float=0.0
	for slot in home_groups:
		if not "shelf" in str(slot).to_lower(): continue
		for group in home_groups[slot].values():
			if not is_instance_valid(group) or not group.is_visible_in_tree(): continue
			var meshes: Array=group.find_children("*","MeshInstance3D",true,false)
			if group is MeshInstance3D: meshes.append(group)
			for mesh in meshes:
				if not mesh.is_visible_in_tree() or mesh.mesh==null: continue
				var bounds: AABB=(global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
				if bounds.position.x>cx+w*0.5 or bounds.end.x<cx-w*0.5 or bounds.position.z>cz+d*0.5 or bounds.end.z<cz-d*0.5: continue
				if bounds.end.y>=0.65 and bounds.end.y<=2.4: top=maxf(top,bounds.end.y)
	return top

func _place_library(volumes: Array,cabinet: Dictionary,cabinet_turn: float,cabinet_used: bool) -> void:
	var shelf: Dictionary={}
	for item in plan.get("items",[]):
		if item.get("kind")=="shelf" or item.get("kind")=="books":
			shelf=item
			break
	var top: float=_library_surface(shelf) if not shelf.is_empty() else 0.0
	# If source geometry cannot be measured, do not float books or overlap trophies.
	if top<=0.0:
		if cabinet_used: return
		shelf=cabinet
		top=_cabinet_top(cabinet)
	var turn: float=PI*0.5 if shelf.get("turn",false) else 0.0
	if shelf==cabinet: turn=cabinet_turn
	var width: float=float(shelf.get("d",0.45)) if shelf.get("turn",false) else float(shelf.get("w",1.42))
	var fit: Dictionary=LIBRARY.layout(volumes,width)
	if fit["placed"].is_empty(): return
	library_root=Node3D.new()
	library_root.name="ScholarlyVolumes"
	trophy_root.add_child(library_root)
	for row in fit["placed"]:
		var model: Node3D=null
		match row["builder"]:
			"shea": model=SCHOLAR_BOOK.build(home_state)
			"greene": model=SUBLIME_BOOK.build(home_state)
			"veiled": model=VEILED_ART.cottage_book(home_state,row["id"])
		if model==null: continue
		library_root.add_child(model)
		model.position=Vector3(float(shelf["x"]),top+0.004,float(shelf["z"]))+Vector3(float(row["offset"]),0,0.025).rotated(Vector3.UP,turn)
		model.rotation.y=turn
		_mark_reflection_geometry(model)
		library_anchors.append({"id":row["id"],"name":row["name"],"point":Vector2(model.position.x,model.position.z)+Vector2(0,0.36).rotated(-turn)})

# Measure the visible furniture group in room coordinates. Exclude animated
# or unrelated geometry and clamp to the authored cabinet footprint.
func _cabinet_top(cabinet: Dictionary) -> float:
	var cx: float=float(cabinet["x"])
	var cz: float=float(cabinet["z"])
	var w: float=float(cabinet.get("w",1.52))
	var d: float=float(cabinet.get("d",0.52))
	var top: float=0.0
	for slot in home_groups:
		if not "trophy" in str(slot).to_lower() and not "cabinet" in str(slot).to_lower(): continue
		for group in home_groups[slot].values():
			if not is_instance_valid(group) or not group.is_visible_in_tree(): continue
			for mesh in group.find_children("*","MeshInstance3D",true,false):
				if not mesh.is_visible_in_tree() or mesh.mesh==null: continue
				var bounds: AABB=(global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
				if bounds.position.x>cx+w*0.5 or bounds.end.x<cx-w*0.5 or bounds.position.z>cz+d*0.5 or bounds.end.z<cz-d*0.5: continue
				if bounds.end.y>=1.55 and bounds.end.y<=2.15: top=maxf(top,bounds.end.y)
	# Default source shelves use the existing 0.20 + j*0.41 layout.
	return top if top>0.0 else 1.87

func _place_botanical(cabinet: Dictionary,turn: float,offset: float=0.0) -> void:
	var model: Node3D=BOTANICAL.build()
	trophy_root.add_child(model)
	model.name="JapaneseMapleBonsai"
	model.position=Vector3(float(cabinet["x"]),_cabinet_top(cabinet)+0.006,float(cabinet["z"]))+Vector3(offset,0,0).rotated(Vector3.UP,turn)
	model.rotation.y=turn
	model.scale=Vector3.ONE*0.93

func _place_media_trophy(cabinet: Dictionary,turn: float,offset: float) -> void:
	var model: Node3D=MEDIA_ART.projector()
	trophy_root.add_child(model)
	model.position=Vector3(float(cabinet["x"]),_cabinet_top(cabinet)+0.006,float(cabinet["z"]))+Vector3(offset,0,0).rotated(Vector3.UP,turn)
	model.rotation.y=turn
	model.scale=Vector3.ONE*0.88

func configure_photo_exhibition(owner: String,provider: Callable) -> void:
	if room_source.get("type")!="player-home" or not HOME.state(home_catalog,home_state)["claimed"] or owner.is_empty() or not provider.is_valid(): return
	if not is_instance_valid(photo_store):
		photo_store=PHOTO_STORE.new()
		add_child(photo_store)
	photo_store.configure(owner,provider)
	await refresh_photo_exhibition()

func refresh_photo_exhibition() -> void:
	if photo_refresh_busy or not is_instance_valid(photo_store) or not is_instance_valid(photo_desk) or floor_index!=0 or room_source.get("type")!="player-home": return
	photo_refresh_busy=true
	var desk: Node3D=photo_desk
	for slot in range(1,5): PHOTO_ART.set_frame(desk,slot,null)
	var entries: Dictionary=await photo_store.list_frames()
	if not is_inside_tree() or not is_instance_valid(desk) or desk!=photo_desk:
		photo_refresh_busy=false
		return
	if entries.get("ok",false):
		for row in entries["rows"]:
			var image: Image=await photo_store.fetch_image(row,"thumb")
			if not is_inside_tree() or not is_instance_valid(desk) or desk!=photo_desk: break
			PHOTO_ART.set_frame(desk,int(row["frame_slot"]),image)
	photo_refresh_busy=false

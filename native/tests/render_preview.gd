extends SceneTree
# Fixed offline review fixture. No account data or network requests.
func _initialize() -> void:
	call_deferred("_render")

func _frame(path: String,settle: int=10) -> void:
	for i in range(settle):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var result: int = image.save_png(ProjectSettings.globalize_path("res://previews/"+path))
	if result!=OK: push_error("Could not save frame "+path)

func _interface_review(world: Node3D,prefix: String) -> void:
	# Presentation-only synthetic account; no production state or credentials.
	var c: Dictionary=world.get("catalog")
	var data: Dictionary=world.get("character_snapshot").duplicate(true)
	var fixture: Dictionary=data.get("state",{}).duplicate(true)
	fixture["name"]="preview_adventurer"
	var stamp: String=Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()))+".000Z"
	for site in c.get("questSites",[]):
		var discovered: Dictionary=preload("res://quest_rules.gd").discover(c,fixture,str(site["q"]),stamp)
		if discovered.is_empty(): continue
		fixture=discovered
		break
	for slot in data.get("equipment",{}):
		var item: Variant=data["equipment"][slot]
		if item is String and c.get("items",{}).has(item):
			fixture["equip"][slot]=item
			fixture["inventory"][item]=1
	data["state"]=fixture
	data["username"]="preview_adventurer"
	world.call("apply_snapshot",data)
	world.call("_open_journal","Overview")
	var journal: Control=world.get("modal")
	if not is_instance_valid(journal):
		push_error("N3 review journal unavailable")
		return
	await _frame(prefix+"journal-overview.png",5)
	journal.call("select_page","Quests")
	await _frame(prefix+"journal-quests.png",5)
	journal.call("select_page","Skills")
	await _frame(prefix+"journal-skills.png",5)
	journal.call("select_page","Inventory")
	var panel: Control=journal.get("economy_panel")
	panel.call("_choose_mode","Bank")
	await _frame(prefix+"journal-bank.png",5)
	panel.call("_choose_mode","Equipment")
	await _frame(prefix+"journal-equipment.png",5)
	for button in panel.find_children("*","Button",true,false):
		if button.text=="Open rotatable 3D fitting preview":
			button.pressed.emit()
			break
	await _frame(prefix+"journal-fitting.png",8)
	panel.call("open_merchant","alderwick")
	await _frame(prefix+"journal-merchant.png",5)
	journal.call("select_page","Daily")
	await _frame(prefix+"journal-daily.png",5)
	journal.call("select_page","Bestiary")
	await _frame(prefix+"journal-bestiary.png",5)
	for page in ["Habits","Lore","World","Cottage"]:
		journal.call("select_page",page)
		await _frame(prefix+"journal-"+page.to_lower()+".png",5)
	world.call("_close_modal")
	await process_frame

func _navigation_review(world: Node3D,prefix: String) -> void:
	world.set("minimap_enabled",true)
	world.call("_set_waypoint",Vector2(1,1))
	world.call("_update_minimap",0.0,true)
	await _frame(prefix+"navigation-outdoor.png",5)
	world.call("_open_map")
	var map_panel: Control=world.get("modal")
	if is_instance_valid(map_panel):
		map_panel.call("_choose",Vector2(1,1),"Village waypoint")
		map_panel.get("bookmark_name").text="Village waypoint"
		map_panel.call("_save_bookmark")
		await _frame(prefix+"navigation-bookmarks.png",5)
		world.call("_close_modal")
		await process_frame
	var entries: Array=world.get("entrances")
	if not entries.is_empty():
		world.call("_enter_interior",entries[0])
		world.call("_update_minimap",0.0,true)
		await _frame(prefix+"navigation-interior.png",5)
		world.call("_leave_interior")
	for entry in entries:
		if entry.get("room",{}).get("id")!="player-home": continue
		var climate: Node3D=world.get("atmosphere")
		var prior_time: String=str(climate.get("time_mode"))
		var prior_weather: String=str(climate.get("weather"))
		climate.set("time_mode","day")
		climate.set("weather","clear")
		world.call("_enter_interior",entry)
		var cottage: Node3D=world.get("room")
		if not is_instance_valid(cottage): break
		for i in range(24): climate.call("update_frame",0.1,"alderwick",true)
		await _frame(prefix+"aaa10-cottage-day.png",16)
		climate.set("time_mode","night")
		for i in range(30): climate.call("update_frame",0.1,"alderwick",true)
		await _frame(prefix+"aaa10-cottage-night.png",16)
		var fires: Array=cottage.get("hearths")
		if not fires.is_empty():
			var camera: Camera3D=world.get("camera")
			var prior_pose: Transform3D=camera.global_transform
			var processing: bool=world.is_processing()
			world.set_process(false)
			var center: Vector3=fires[0].global_position+Vector3.UP*0.24
			# Face the hearth from the room centre rather than through a wall.
			var toward: Vector3=cottage.global_position-center
			toward.y=0.0
			camera.global_position=center+toward.normalized()*1.7+Vector3.UP*0.55
			camera.look_at(center)
			await _frame(prefix+"aaa10-hearth-close.png",12)
			camera.global_transform=prior_pose
			world.set_process(processing)
		world.call("_leave_interior")
		climate.set("time_mode",prior_time)
		climate.set("weather",prior_weather)
		break
	world.call("_open_controls")
	await _frame(prefix+"navigation-controls.png",5)
	world.call("_close_modal")
	world.call("_open_graphics")
	await _frame(prefix+"aaa9-graphics-settings.png",5)
	world.call("_close_modal")
	world.call("_set_waypoint",null)
	await process_frame

func _multiplayer_review(world: Node3D,prefix: String) -> void:
	# Two offline synthetic appearances; no sockets or account data.
	var layer: Node3D=preload("res://remote_adventurers.gd").new()
	world.add_child(layer)
	var player: Node3D=world.get("player")
	var point:=Vector2(player.position.x,player.position.z)
	var left: Vector2=world.call("_npc_spot",point+Vector2(-1.6,1.3))
	var right: Vector2=world.call("_npc_spot",point+Vector2(1.6,1.3))
	var now: int=Time.get_ticks_msec()
	var remote: Array=[{"id":"fixture_a","name":"riverwarden","room":null,"display":left,"angle":0.0,"seen":now,"walk":false,"run":false,"equip":{"weapon":"Iron sword","body":"Iron platebody","cape":"Black cape"}},{"id":"fixture_b","name":"copperleaf","room":null,"display":right,"angle":0.0,"seen":now,"walk":false,"run":false,"equip":{"weapon":"Bronze sword","body":"Bronze platebody"}}]
	layer.call("sync",remote,null,Vector3.ZERO,point,Callable(world,"_walkable"),Callable(world,"_walk_height"),"high",false,Vector2.ZERO,0.016,true,now)
	layer.call("sync",remote,null,Vector3.ZERO,point,Callable(world,"_walkable"),Callable(world,"_walk_height"),"high",false,Vector2.ZERO,0.016,true,now+400)
	if layer.get("actors").size()!=2: push_error("N5 review remote models missing")
	var old_yaw: float=world.get("yaw")
	var old_zoom: float=world.get("zoom_target")
	world.set("yaw",0.0)
	world.set("zoom",6.2)
	world.set("zoom_target",6.2)
	world.call("_update_camera",1.0)
	await _frame(prefix+"multiplayer-fixture.png",10)
	layer.call("clear")
	layer.queue_free()
	world.set("yaw",old_yaw)
	world.set("zoom",old_zoom)
	world.set("zoom_target",old_zoom)
	world.call("_update_camera",1.0)
	await process_frame

func _material_gallery() -> void:
	var pbr=preload("res://pbr_library.gd")
	var bundle: Dictionary=pbr.get_bundle()
	var stage:=Node3D.new()
	root.add_child(stage)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color("#20282c")
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#e2e8ef")
	environment.environment.ambient_light_energy=0.40
	stage.add_child(environment)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-35,-35,0)
	key.light_color=Color("#fff0db")
	key.light_energy=1.5
	stage.add_child(key)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-15,135,0)
	fill.light_color=Color("#a3c6e8")
	fill.light_energy=0.65
	stage.add_child(fill)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.4
	stage.add_child(camera)
	camera.position=Vector3(0,0,20)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	for entry in bundle["manifest"]["materials"]:
		var i: int=int(entry["layer"])
		var x: float=(float(i%4)-1.5)*3.1
		var y: float=(1.5-floorf(float(i)/4.0))*2.45
		var ball:=MeshInstance3D.new()
		var sphere:=SphereMesh.new()
		sphere.radius=0.86
		sphere.height=1.72
		sphere.radial_segments=48
		sphere.rings=24
		ball.mesh=sphere
		ball.material_override=pbr.material_for(str(entry["id"]),Color.WHITE,Vector2(2,1))
		stage.add_child(ball)
		ball.position=Vector3(x,y+0.18,0)
		var label:=Label3D.new()
		label.text=str(entry["id"]).replace("_"," ").capitalize()
		label.font_size=32
		label.pixel_size=0.009
		label.modulate=Color("#eee9da")
		label.no_depth_test=true
		stage.add_child(label)
		label.position=Vector3(x,y-0.98,0.9)
	await _frame("pbr-material-gallery.png",20)
	stage.queue_free()

func _equipment_gallery(quick: bool) -> void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#293038")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d5e0ec")
	env.environment.ambient_light_energy=0.52
	scene.add_child(env)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-36,-32,0)
	key.light_color=Color("#fff0d6")
	key.light_energy=1.6
	scene.add_child(key)
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-20,155,0)
	rim.light_color=Color("#a8cbea")
	rim.light_energy=0.85
	scene.add_child(rim)
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.15
	camera.position=Vector3(0,1.08,5)
	camera.look_at(Vector3(0,1.08,0))
	camera.current=true
	for i in range(3):
		var material_name: String=["Bronze","Iron","Rune"][i]
		var actor: Node3D=preload("res://modular_avatar.gd").new()
		scene.add_child(actor)
		actor.position.x=float(i-1)*1.0
		actor.rotation.y=0.12
		if not actor.call("build",{"head":material_name+" full helm","body":material_name+" platebody","legs":material_name+" platelegs","feet":material_name+" boots","weapon":material_name+" sword","shield":material_name+" kiteshield","cape":"Black cape"}):
			push_error("AAA6 equipment gallery rig failed")
			quit(1)
			return
	await _frame("forward-aaa6-equipment.png" if quick else "aaa6-equipment.png",12)
	camera.position=Vector3(0.35,1.24,2.7)
	camera.size=0.76
	camera.look_at(Vector3(0,1.24,0))
	await _frame("forward-aaa6-armour-detail.png" if quick else "aaa6-armour-detail.png",10)
	scene.queue_free()
	await process_frame

func _npc_gallery(quick: bool) -> void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#26302d")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#cfd8db")
	env.environment.ambient_light_energy=0.52
	scene.add_child(env)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-28,-20,0)
	light.light_energy=1.6
	light.light_color=Color("#fff0dc")
	scene.add_child(light)
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-18,145,0)
	rim.light_color=Color("#a3c4e3")
	rim.light_energy=0.65
	scene.add_child(rim)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.4
	scene.add_child(camera)
	camera.position=Vector3(0,1.55,6)
	camera.look_at(Vector3(0,1.42,0))
	camera.current=true
	var catalog: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var map: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	var ids: Array=["original-0","original-1","original-2","original-4","original-5"]
	var n: int=0
	for id in ids:
		for person in map.get("people",[]):
			if person.get("id")!=id: continue
			var outfit: Dictionary=preload("res://npc_appearance.gd").equipment(person,catalog)
			# Face comparison deliberately removes headgear; normal gameplay retains it.
			outfit.erase("head")
			var actor: Node3D=preload("res://modular_avatar.gd").new()
			scene.add_child(actor)
			actor.position.x=(float(n)-2.0)*0.68
			if not actor.call("build",outfit):
				push_error("NPC review rig failed: "+str(id))
				quit(1)
				return
			var label:=Label3D.new()
			label.text=str(person["name"])
			label.font_size=36
			label.pixel_size=0.004
			label.no_depth_test=true
			scene.add_child(label)
			label.position=Vector3(actor.position.x,2.01,0)
			n+=1
			break
	if n!=ids.size():
		push_error("Incomplete NPC review gallery")
		quit(1)
		return
	await _frame("forward-npc-gallery.png" if quick else "npc-gallery.png",20)
	camera.size=0.60
	camera.position=Vector3(-1.36,1.73,4)
	camera.look_at(Vector3(-1.36,1.73,0))
	await _frame("forward-face-detail.png" if quick else "face-detail.png",12)
	camera.size=0.48
	camera.position=Vector3(-0.88,1.73,2.5)
	camera.look_at(Vector3(-1.36,1.73,0))
	await _frame("forward-aaa5-face-oblique.png" if quick else "aaa5-face-oblique.png",10)
	scene.queue_free()

func _creature_gallery(catalog: Dictionary,quick: bool=false) -> void:
	var rules=preload("res://combat_rules.gd")
	var regions: Array=catalog["regions"]
	for region in regions:
		var id: String=str(region["id"])
		if quick and id!="alderwick": continue
		var stage:=Node3D.new()
		root.add_child(stage)
		var env:=WorldEnvironment.new()
		env.environment=Environment.new()
		env.environment.background_mode=Environment.BG_COLOR
		env.environment.background_color=Color("#27312f")
		env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color=Color("#d2dedb")
		env.environment.ambient_light_energy=0.50
		stage.add_child(env)
		for index in range(2):
			var light:=DirectionalLight3D.new()
			light.rotation_degrees=Vector3(-35,-30 if index==0 else 145,0)
			light.light_energy=1.55 if index==0 else 0.7
			light.light_color=Color("#fff0d9") if index==0 else Color("#bbd9ed")
			stage.add_child(light)
		var ground:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(20,12)
		ground.mesh=plane
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("#42524a")
		mat.roughness=0.9
		ground.material_override=mat
		stage.add_child(ground)
		var camera:=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=8.2
		stage.add_child(camera)
		camera.position=Vector3(0,4.0,12.0)
		camera.look_at(Vector3(0,1.15,0))
		camera.current=true
		var reference:=preload("res://modular_avatar.gd").new()
		stage.add_child(reference)
		reference.position.x=0.0
		if not reference.build({"body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots"}):
			push_error("HD8 size reference avatar unavailable")
			stage.queue_free()
			quit(1)
			return
		var labels: Array=[]
		var actors: Array=[]
		for index in range(4):
			var def_id: String=id+"-"+str(index) if index<3 else "alderstone" if id=="alderwick" else id+"-boss"
			var definition: Dictionary=rules.definition(catalog,def_id)
			var actor:=preload("res://combat_creature.gd").new()
			stage.add_child(actor)
			actor.position.x=[-5.3,-2.7,2.7,5.3][index]
			if definition.is_empty() or not actor.build(definition):
				push_error("HD8 creature gallery could not build "+def_id)
				stage.queue_free()
				quit(1)
				return
			actor.rotation.y=0.28
			actors.append(actor)
			var label:=Label3D.new()
			label.text=str(definition["name"])
			label.font_size=36
			label.pixel_size=0.005
			label.no_depth_test=true
			stage.add_child(label)
			label.position=actor.position+Vector3.UP*(actor.overhead()+0.13)
			labels.append(label)
		var ref_label:=Label3D.new()
		ref_label.text="Player"
		ref_label.font_size=36
		ref_label.pixel_size=0.005
		stage.add_child(ref_label)
		ref_label.position=Vector3(0,2.02,0)
		await _frame("forward-creatures.png" if quick else "creatures-"+id+".png",12)
		if id=="alderwick":
			for actor in actors: actor.call("locomote",float(actor.get("patrol_speed")),0.2,false)
			await _frame("forward-creatures-walk.png" if quick else "creatures-walk.png",16)
		stage.queue_free()
		await process_frame


# Frozen deterministic effects at representative camera scale; no real fight,
# account, progression, or damage call is made by this fixture.
func _combat_gallery(catalog: Dictionary,quick: bool) -> void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#24302e")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#e4e6dc")
	env.environment.ambient_light_energy=0.7
	stage.add_child(env)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-42,-30,0)
	light.light_energy=1.5
	stage.add_child(light)
	var ground:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(12,9)
	ground.mesh=plane
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#35483a")
	ground.material_override=mat
	stage.add_child(ground)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.2
	stage.add_child(camera)
	camera.position=Vector3(0,3.8,7.0)
	camera.look_at(Vector3(0,0.65,0))
	camera.current=true
	var hero:=preload("res://modular_avatar.gd").new()
	stage.add_child(hero)
	hero.position=Vector3(-1.25,0,0)
	hero.rotation.y=PI*0.5
	if not hero.build({"weapon":"Iron sword","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots"}):
		push_error("HD9 gallery hero unavailable")
		stage.queue_free()
		quit(1)
		return
	var foe:=preload("res://combat_creature.gd").new()
	stage.add_child(foe)
	foe.position=Vector3(1.25,0,0)
	foe.rotation.y=-PI*0.5
	if not foe.build(preload("res://combat_rules.gd").definition(catalog,"alderwick-0")):
		push_error("HD9 gallery creature unavailable")
		stage.queue_free()
		quit(1)
		return
	var mark:=MeshInstance3D.new()
	var warning_plane:=PlaneMesh.new()
	warning_plane.size=Vector2(2.4,2.4)
	mark.mesh=warning_plane
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var warning:=ShaderMaterial.new()
	warning.shader=preload("res://shaders/combat_telegraph.gdshader")
	warning.set_shader_parameter("warning_color",Color("#ff9768"))
	warning.set_shader_parameter("progress",0.67)
	mark.material_override=warning
	stage.add_child(mark)
	mark.position=Vector3(0.6,0.045,0)
	var fx:=preload("res://combat_feedback.gd").new()
	stage.add_child(fx)
	fx.set_process(false)
	var plan: Dictionary=preload("res://combat_timing.gd").plan("sword","heavy",1.2)
	hero.play_combat("heavy",plan["total"])
	for i in range(7):
		var elapsed: float=float(plan["release"])-0.10+float(i)*0.024
		hero.sync_attack(plan,elapsed)
		plan["elapsed"]=elapsed
		await process_frame
		fx.set_trail(hero,plan,false)
		fx.call("_process",0.024)
	var impact:=foe.position+Vector3.UP*float(foe.get("visual_height"))*0.55
	fx.emit_event({"kind":"hit","type":"sword","action":"heavy","damage":12,"source":"player","travel":0.0},hero.position+Vector3.UP,impact,false)
	fx.call("_process",0.10)
	await _frame("forward-combat-melee.png" if quick else "combat-melee.png",2)
	fx.clear_all()
	fx.emit_event({"kind":"release","type":"staff","action":"special","travel":0.28},hero.position+Vector3.UP,impact,false)
	fx.call("_process",0.12)
	await _frame("forward-combat-magic.png" if quick else "combat-magic.png",2)
	stage.queue_free()


# Real exported architectural detail, not synthetic substitutes. Freeze only
# the player's camera/movement during the short fixed-camera QA frames.
# Revisit the actual troublesome source props in the stable graphics path.
# These are review frames, not synthetic substitutes for world geometry.
func _aaa14_review(world: Node3D,prefix: String) -> void:
	var source: Node3D=world.get("source_map")
	var climate: Node3D=world.get("atmosphere")
	var camera: Camera3D=world.get("camera")
	var player: Node3D=world.get("player")
	var pose: Transform3D=camera.global_transform
	var was_processing: bool=world.is_processing()
	var original: Vector2=Vector2(player.position.x,player.position.z)
	world.set_process(false)
	climate.call("set_option","effect_mode","off")
	var center: Vector2=preload("res://aaa11_well.gd").site(float(source.get("scale_factor")))
	source.call("stream_at",center,true)
	var y: float=float(source.call("base_height",center.x,center.y))
	var focus:=Vector3(center.x,y,center.y)
	source.call("presentation",focus,0.0,false,"high",Vector2(0.35,0.12),1.0,0.0,climate.call("sky_state"))
	var liner: Node3D=source.find_child("AAA11WellLining",true,false) as Node3D
	if liner==null:
		push_error("AAA14 well lining missing from actual streamed source geometry")
	else:
		var aim: Vector3=liner.global_position+Vector3.UP*0.23
		camera.global_position=aim+Vector3(1.65,2.55,1.70)
		camera.look_at(aim)
		await _frame(prefix+"aaa14-well.png",8)
	var fence_point:=Vector3.ZERO
	var fence_normal:=Vector3.ZERO
	var closest: float=INF
	for entry in source.get("loaded").values():
		if entry.get("kind")!="objects": continue
		var node: MeshInstance3D=entry["node"]
		if node.mesh==null or node.mesh.get_surface_count()==0: continue
		var arrays: Array=node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var tags: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		for i in range(0,vertices.size()-2,3):
			if int(tags[i].x) not in [23,24,25] or absf(normals[i].y)>0.3: continue
			var point: Vector3=(vertices[i]+vertices[i+1]+vertices[i+2])/3.0
			var distance: float=point.distance_squared_to(focus)
			if distance<closest:
				closest=distance
				fence_point=point
				fence_normal=normals[i].normalized()
	if is_finite(closest):
		camera.global_position=fence_point+fence_normal*1.65+Vector3.UP*0.65+Vector3.UP.cross(fence_normal)*0.45
		camera.look_at(fence_point)
		await _frame(prefix+"aaa14-fence.png",8)
	else: push_error("AAA14 no tagged fence surface in review cells")
	var nature: Node3D=source.get("nature")
	var tree_point:=Vector3.ZERO
	var nearest_tree: float=INF
	for holder in nature.get("live").values():
		for batch in holder.find_children("*","MultiMeshInstance3D",true,false):
			var mm: MultiMesh=batch.multimesh
			if mm==null or mm.mesh==null or mm.mesh.get_surface_count()==0: continue
			var mat: ShaderMaterial=mm.mesh.surface_get_material(0) as ShaderMaterial
			if mat==null or int(mat.get_shader_parameter("material_kind"))!=1: continue
			for i in range(mini(mm.instance_count,32)):
				var origin: Vector3=batch.to_global(mm.get_instance_transform(i).origin)
				var distance: float=origin.distance_squared_to(focus)
				if distance<nearest_tree:
					nearest_tree=distance
					tree_point=origin
	if is_finite(nearest_tree):
		var aim: Vector3=tree_point+Vector3.UP*0.95
		camera.global_position=aim+Vector3(1.65,0.35,2.1)
		camera.look_at(aim)
		await _frame(prefix+"aaa14-bark.png",8)
	else: push_error("AAA14 no standard bark material in review cells")
	source.call("stream_at",original,true)
	camera.global_transform=pose
	world.set_process(was_processing)

func _feature_review(world: Node3D,quick: bool) -> void:
	var source: Node3D=world.get("source_map")
	var features: Node3D=source.get("features")
	var camera: Camera3D=world.get("camera")
	var previous: Transform3D=camera.global_transform
	var actor: Node3D=world.get("player")
	var old_focus:=Vector2(actor.position.x,actor.position.z)
	var was_processing: bool=world.is_processing()
	world.set_process(false)
	var chosen: Dictionary={}
	for entry in features.get("animated"):
		var kind: String=entry["kind"]
		if kind=="fountain" or (kind in ["awning","smoke"] and not chosen.has(kind)):
			chosen[kind]=entry["node"]
	for kind in ["fountain","awning","smoke"]:
		if not chosen.has(kind):
			push_error("Missing HD11 feature review: "+kind)
			continue
		var feature: Node3D=chosen[kind]
		var point: Vector3=feature.global_position
		var flat:=Vector2(point.x,point.z)
		source.call("stream_at",flat,true)
		features.call("set_focus",flat)
		var aim: Vector3=point+Vector3.UP*(1.1 if kind=="fountain" else 1.65 if kind=="awning" else 0.65)
		camera.global_position=aim+Vector3(2.2,1.2,3.8)
		camera.look_at(aim)
		features.call("present_effects",0.1,1.0,"high",false,false,Vector2(0.5,0.2))
		await _frame(("forward-hd11-" if quick else "hd11-")+kind+".png",5)
		if kind=="fountain" and quick:
			camera.global_position=point+Vector3(0.9,1.95,1.65)
			camera.look_at(point+Vector3.UP*0.62)
			await _frame("forward-aaa7-fountain-close.png",8)
	source.call("stream_at",old_focus,true)
	features.call("set_focus",old_focus)
	camera.global_transform=previous
	world.set_process(was_processing)

# R1.1: same real cottage glass, same camera, different shader outputs.
func _window_review(world: Node3D,prefix: String) -> void:
	var source: Node3D=world.get("source_map")
	var camera: Camera3D=world.get("camera")
	var previous: Transform3D=camera.global_transform
	var actor: Node3D=world.get("player")
	var old_focus:=Vector2(actor.position.x,actor.position.z)
	var was_processing: bool=world.is_processing()
	world.set_process(false)
	var material: ShaderMaterial=source.get("window_material")
	var cottage: Dictionary={}
	for room in source.get("data").get("rooms",[]):
		if room.get("id")=="player-home":
			cottage=room
			break
	if cottage.is_empty():
		push_error("R1 cottage missing from preview world")
		world.set_process(was_processing)
		return
	var focus:=Vector2(float(cottage["x"]),float(cottage["z"]))
	source.call("stream_at",focus,true)
	# Choose a large outward-facing triangle close to the cottage, not a thin
	# glass box edge or an unrelated building. Use its exported normal.
	var target: Vector3=Vector3.ZERO
	var facing: Vector3=Vector3.ZERO
	var best: float=-1.0
	for batch in source.find_children("ArchitecturalGlass","MeshInstance3D",true,false):
		var arrays: Array=batch.mesh.surface_get_arrays(0)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in range(0,points.size(),3):
			var p: Vector3=(points[i]+points[i+1]+points[i+2])/3.0
			var offset:=Vector2(p.x,p.z)-focus
			if absf(offset.x)>float(cottage["w"])*0.5+0.8 or absf(offset.y)>float(cottage["d"])*0.5+0.8: continue
			var n: Vector3=normals[i]
			if Vector2(n.x,n.z).dot(offset)<0.6: continue
			var area: float=(points[i+1]-points[i]).cross(points[i+2]-points[i]).length()
			if area>best:
				best=area
				target=p
				facing=Vector3(n.x,0,n.z).normalized()
	if best<=0.0:
		push_error("R1 no suitable outward cottage pane")
	else:
		var old_mode: int=int(material.get_shader_parameter("reflection_debug"))
		var tangent: Vector3=Vector3.UP.cross(facing)
		camera.global_position=target+facing*3.0+tangent*0.7+Vector3.UP*0.2
		camera.look_at(target)
		# Drive the capture engines explicitly while gameplay processing is frozen.
		var climate: Node3D=world.get("atmosphere")
		var env_cache: Node=source.get("window_environment")
		var planar: Node=source.get("planar_capture")
		env_cache.call("stop")
		env_cache.call("set_paused",false)
		planar.call("stop")
		planar.set("paused",false)
		planar.set("blocked_until",0)
		var sample: Array=[{"point":target,"normal":facing,"area":best}]
		env_cache.call("tick",sample,camera,target,"high",1.0)
		for frame in range(6): await process_frame
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			planar.call("tick",sample,camera,target,"high")
			for frame in range(6): await process_frame
		for index in range(11):
			material.set_shader_parameter("reflection_debug",index)
			var channel: String=["final","normal","coverage","atlas","direction","scenery","faces","planar","environment","wet","glow"][index]
			await _frame(prefix+"r1-cottage-"+channel+".png",5)
		camera.global_position=target+facing*2.0+tangent*2.0+Vector3.UP*0.3
		camera.look_at(target)
		material.set_shader_parameter("reflection_debug",0)
		await _frame(prefix+"r1-cottage-oblique.png",5)
		for conditions in [["day","rain","rain"],["night","clear","night"]]:
			climate.set("time_mode",conditions[0])
			climate.set("weather",conditions[1])
			for frame in range(35): climate.call("update_frame",0.1,"alderwick",false)
			var sky: Dictionary=climate.call("sky_state")
			var day: float=float(climate.get("daylight"))
			var wet: float=float(climate.get("wetness"))
			var rain: float=float(climate.get("precipitation_amount")) if conditions[1]=="rain" else 0.0
			planar.call("stop")
			env_cache.call("stop")
			source.call("presentation",target,wet,false,"high",climate.get("wind_vector"),day,rain,sky)
			for frame in range(6): await process_frame
			source.call("presentation",target,wet,false,"high",climate.get("wind_vector"),day,rain,sky)
			for frame in range(6): await process_frame
			await _frame(prefix+"r1-cottage-"+str(conditions[2])+".png",5)
		planar.call("stop")
		env_cache.call("stop")
		climate.set("time_mode","day")
		climate.set("weather","clear")
		for frame in range(35): climate.call("update_frame",0.1,"alderwick",false)
		material.set_shader_parameter("reflection_debug",old_mode)
	source.call("stream_at",old_focus,true)
	camera.global_transform=previous
	world.set_process(was_processing)

func _render() -> void:
	var quick: bool=OS.get_cmdline_user_args().has("--hd-quick")
	if OS.get_cmdline_user_args().has("--hd-creatures"):
		root.size=Vector2i(1280,720)
		var creature_catalog: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
		if not creature_catalog is Dictionary:
			quit(1)
			return
		await _creature_gallery(creature_catalog,false)
		quit(0)
		return
	if quick and RenderingServer.get_current_rendering_method()!="forward_plus":
		push_error("Forward+ review unexpectedly fell back to another renderer")
		quit(1)
		return
	root.size=Vector2i(960,540) if quick else Vector2i(1280,720)
	var gear: Dictionary = {"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"}
	var world: Node3D = load("res://landscape.tscn").instantiate()
	world.set("character_snapshot",{"username":"Preview adventurer","equipment":gear,"state":{"coins":0,"qp":0}})
	root.add_child(world)
	await process_frame
	var source_pbr: Node3D=world.get("source_map")
	if not is_instance_valid(source_pbr) or not source_pbr.get("photographic_materials_ready"):
		push_error("HD1 photographic material bundle not active in visual review")
		quit(1)
		return
	var preview_climate: Node3D=world.get("atmosphere")
	preview_climate.set("time_mode","day")
	preview_climate.set("weather","clear")
	preview_climate.set("adaptive",false)
	preview_climate.set("experimental_effects",false)
	preview_climate.set("profile","high")
	preview_climate.call("apply_quality")
	for i in range(25): preview_climate.call("update_frame",0.1,"alderwick",false)
	world.set("yaw",0.0)
	world.set("zoom",3.1)
	world.set("zoom_target",3.1)
	world.set("pitch",0.25)
	world.call("_update_camera",1.0)
	await _frame("forward-character.png" if quick else "character-front.png")
	world.set("yaw",PI)
	world.call("_update_camera",1.0)
	if not quick: await _frame("character-back.png")
	world.set("yaw",0.28)
	world.set("zoom",10.0)
	world.set("zoom_target",10.0)
	world.set("pitch",0.62)
	world.call("_update_camera",1.0)
	await _frame("forward-alderwick.png" if quick else "alderwick.png",24)
	if quick:
		var previous_look: String=str(preview_climate.get("colour_look"))
		preview_climate.set("colour_look","filmic")
		for i in range(20): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-aaa12-filmic.png",10)
		preview_climate.set("colour_look",previous_look)
		for i in range(20): preview_climate.call("update_frame",0.1,"alderwick",false)
	if quick:
		preview_climate.set("profile","classic")
		preview_climate.call("apply_quality")
		for i in range(10): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-aaa9-low.png",16)
		preview_climate.set("profile","ultra")
		preview_climate.call("apply_quality")
		for i in range(10): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-aaa9-ultra.png",28)
		preview_climate.set("profile","high")
		preview_climate.call("apply_quality")
	preview_climate.call("set_option","effect_mode","off")
	await _aaa14_review(world,"forward-" if quick else "")
	await _window_review(world,"forward-" if quick else "")
	preview_climate.call("set_option","effect_mode","water")
	for i in range(20): preview_climate.call("update_frame",0.1,"alderwick",false)
	await _feature_review(world,quick)
	# Fixed river viewpoint on the original map; no account or collision changes.
	var preview_player: Node3D=world.get("player")
	var saved_position: Vector3=preview_player.position
	var river_z: float=3.0
	var river_x: float=float(source_pbr.call("river_x",river_z))
	var bank:=Vector2(river_x-float(source_pbr.get("river_width"))-1.6,river_z)
	preview_player.position=Vector3(bank.x,world.call("_walk_height",bank),bank.y)
	source_pbr.call("stream_at",bank,true)
	world.set("yaw",-PI*0.5)
	world.set("zoom",5.5)
	world.set("zoom_target",5.5)
	world.set("pitch",0.72)
	world.call("_update_camera",1.0)
	await _frame("forward-river.png" if quick else "river-preview.png",18)
	if quick:
		var river_camera: Camera3D=world.get("camera")
		var river_pose: Transform3D=river_camera.global_transform
		var river_processing: bool=world.is_processing()
		world.set_process(false)
		var edge_x: float=river_x-float(source_pbr.get("river_width"))
		river_camera.global_position=Vector3(edge_x-0.8,float(source_pbr.call("height",edge_x-0.8,river_z))+1.35,river_z+1.6)
		river_camera.look_at(Vector3(edge_x+1.4,-0.16,river_z))
		await _frame("forward-aaa7-river-close.png",10)
		river_camera.global_transform=river_pose
		world.set_process(river_processing)
	preview_player.position=saved_position
	source_pbr.call("stream_at",Vector2(saved_position.x,saved_position.z),true)
	world.set("yaw",0.28)
	world.set("zoom",10.0)
	world.set("zoom_target",10.0)
	world.set("pitch",0.62)
	world.call("_update_camera",1.0)
	if quick:
		preview_climate.set("time_mode","dusk")
		for i in range(30): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-dusk.png",24)
		preview_climate.call("set_option","effect_mode","clouds")
		preview_climate.set("weather","cloudy")
		preview_climate.set("time_mode","day")
		for i in range(36): preview_climate.call("update_frame",0.1,"alderwick",false)
		var sky_camera: Camera3D=world.get("camera")
		var sky_pose: Transform3D=sky_camera.global_transform
		var sky_processing: bool=world.is_processing()
		world.set_process(false)
		sky_camera.look_at(sky_camera.global_position+Vector3(0,0.35,-1))
		await _frame("forward-aaa8-cloudscape.png",18)
		sky_camera.global_transform=sky_pose
		world.set_process(sky_processing)
		preview_climate.call("set_option","effect_mode","fog")
		preview_climate.set("weather","fog")
		preview_climate.set("time_mode","dawn")
		for i in range(36): preview_climate.call("update_frame",0.1,"alderwick",false)
		preview_climate.call("update_world_weather",preview_player.position)
		await _frame("forward-aaa8-morning-mist.png",18)
		preview_climate.set("profile","ultra")
		preview_climate.call("apply_quality")
		preview_climate.set("time_mode","night")
		preview_climate.set("weather","fog")
		for i in range(35): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-night-fog.png",20)
		world.call("_open_map")
		await _frame("forward-atlas.png",3)
		var forward_atlas: Control=world.get("modal")
		forward_atlas.call("_search_changed","Alderwick")
		forward_atlas.call("_focus_search","Alderwick")
		await _frame("forward-atlas-detail.png",3)
		world.call("_close_modal")
		await process_frame
		var forward_catalog: Dictionary=world.get("catalog")
		var forward_state: Dictionary=forward_catalog["base"].duplicate(true)
		world.call("apply_snapshot",{"username":"Preview adventurer","equipment":gear,"state":forward_state,"revision":"fixture"})
		await _interface_review(world,"forward-")
		await _navigation_review(world,"forward-")
		await _multiplayer_review(world,"forward-")
		world.queue_free()
		await process_frame
		await _npc_gallery(true)
		await _equipment_gallery(true)
		await process_frame
		var gallery_catalog: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
		await _creature_gallery(gallery_catalog,true)
		await process_frame
		await _combat_gallery(gallery_catalog,true)
		print("Forward+ review frames saved")
		quit(0)
		return
	var fixture_catalog: Dictionary=world.get("catalog")
	var fixture_state: Dictionary=fixture_catalog["base"].duplicate(true)
	world.call("apply_snapshot",{"username":"Preview adventurer","equipment":gear,"state":fixture_state,"revision":"fixture"})
	world.call("_open_journal","Skills")
	await _frame("skills-preview.png")
	world.call("_close_modal")
	await process_frame
	await _interface_review(world,"")
	await _navigation_review(world,"")
	await _multiplayer_review(world,"")
	world.call("_open_map")
	await _frame("atlas-preview.png")
	var atlas_panel: Control=world.get("modal")
	atlas_panel.call("_search_changed","Alderwick")
	atlas_panel.call("_focus_search","Alderwick")
	await _frame("atlas-detail-preview.png")
	world.call("_close_modal")
	await process_frame
	var entries: Array=world.get("entrances")
	if not entries.is_empty():
		world.call("_enter_interior",entries[0])
		await _frame("interior-preview.png")
		world.call("_leave_interior")
	var c: Dictionary=world.get("catalog")
	var source: Node3D=world.get("source_map")
	var climate: Node3D=world.get("atmosphere")
	climate.set("adaptive",false)
	climate.set("experimental_effects",false)
	climate.set("profile","high")
	climate.call("apply_quality")
	var synthetic: Dictionary=c["base"].duplicate(true)
	for skill in synthetic["xp"]: synthetic["xp"][skill]=200000000
	synthetic["qp"]=999
	synthetic["worldUnlocks"]={}
	for r in c["regions"]: synthetic["worldUnlocks"][r["id"]]=true
	world.call("apply_snapshot",{"username":"Preview adventurer","equipment":gear,"state":synthetic,"revision":"fixture"})
	for region in c["regions"]:
		var id: String=region["id"]
		var site: Dictionary={}
		for candidate in c["combat"]["sites"]:
			if candidate["gate"]==id and not candidate.get("rare",false): site=candidate; break
		if site.is_empty(): continue
		var point:=Vector2(site["x"],site["z"])
		world.get("player").position=Vector3(point.x,world.call("_walk_height",point),point.y)
		source.call("stream_at",point,true)
		world.call("_update_camera",1.0)
		climate.set("time_mode","day")
		climate.set("weather","clear")
		for i in range(30): climate.call("update_frame",0.1,id,false)
		await _frame("region-"+id+".png",36)
		var decor: Node3D=source.get("regional_environment")
		if is_instance_valid(decor):
			var detail_site: Dictionary={}
			for anchor in decor.get("anchor_points").get(id,[]):
				var center:=Vector2i(floori(anchor.x/16.0),floori(anchor.y/16.0))
				for z in range(-1,2):
					for x in range(-1,2):
						for detail in decor.call("points_for",center+Vector2i(x,z)):
							if detail["region"]!=id: continue
							detail_site=detail
							break
						if not detail_site.is_empty(): break
					if not detail_site.is_empty(): break
				if not detail_site.is_empty(): break
			if not detail_site.is_empty():
				var detail_p: Vector2=detail_site["point"]
				var camera_p: Vector2=detail_p+Vector2(0.6,0.8)
				if not source.call("walkable",camera_p): camera_p=detail_p
				var old_zoom: float=float(world.get("zoom_target"))
				world.get("player").position=Vector3(camera_p.x,world.call("_walk_height",camera_p),camera_p.y)
				source.call("stream_at",detail_p,true)
				world.set("zoom",4.8)
				world.set("zoom_target",4.8)
				world.call("_update_camera",1.0)
				await _frame("biome-"+id+".png",12)
				world.set("zoom",old_zoom)
				world.set("zoom_target",old_zoom)

	climate.set("time_mode","night")
	climate.set("weather","rain")
	for i in range(40): climate.call("update_frame",0.1,"crown",false)
	await _frame("night-rain.png",30)
	climate.set("weather","snow")
	climate.set("time_mode","day")
	for i in range(40): climate.call("update_frame",0.1,"frostpine",false)
	await _frame("snow-preview.png",20)
	world.queue_free()
	await process_frame
	await _material_gallery()
	await process_frame
	await _npc_gallery(false)
	await _equipment_gallery(false)
	await process_frame
	await _creature_gallery(c,false)
	await process_frame
	await _combat_gallery(c,false)
	print("Visual review frames saved")
	quit(0)

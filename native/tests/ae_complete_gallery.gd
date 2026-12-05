extends SceneTree
# CB4 actual streamed native architecture and actual room assembly. This is
# a deterministic software-rendered review fixture, not a hardware benchmark.
const SOURCE=preload("res://source_world.gd")
const ROOM=preload("res://interior.gd")
const GRID=preload("res://ae_complete_room_grid.gd")
const IV1_CASES=preload("res://tests/interior_visibility_cases.gd")
const OUTPUT="res://previews/cb4"
const SIZE=Vector2i(960,540)
var world: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var environment: Environment
var frames: Array[Dictionary]=[]
var errors: Array[String]=[]

func _initialize() -> void:
	call_deferred("_run")

func _light(day: bool,inside: bool=false) -> void:
	environment.background_color=Color("#b7c8d6") if day else Color("#26364f")
	environment.ambient_light_color=Color("#e4e6ef") if day else Color("#a7b3c9")
	environment.ambient_light_energy=0.46 if inside else (0.65 if day else 0.48)
	sun.rotation_degrees=Vector3(-42,-35,0) if day else Vector3(-16,-52,0)
	sun.light_energy=0.0 if inside else (1.25 if day else 0.48)
	sun.light_color=Color.WHITE if day else Color("#e6b18a")
	sun.visible=not inside

func _aim(position: Vector3,target: Vector3,fov: float=52.0) -> bool:
	if not position.is_finite() or not target.is_finite() or position.distance_to(target)<0.02: return false
	if absf((target-position).normalized().dot(Vector3.UP))>0.99999: return false
	camera.position=position
	camera.fov=fov
	camera.look_at(target)
	return true

func _frame(id: String,kind: String,subject: Node3D) -> bool:
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.get_width()<640 or image.get_height()<360:
		errors.append("capture unavailable "+id)
		return false
	var colors: Dictionary={}
	var low: float=1.0
	var high: float=0.0
	for z in range(0,image.get_height(),12):
		for x in range(0,image.get_width(),12):
			var c: Color=image.get_pixel(x,z)
			var luminance: float=c.get_luminance()
			low=minf(low,luminance)
			high=maxf(high,luminance)
			var key:=Vector3i(int(c.r*31),int(c.g*31),int(c.b*31))
			colors[key]=true
	if colors.size()<32 or high-low<0.08:
		errors.append("blank or low-information frame "+id)
		return false
	var meshes: int=0
	var triangles: int=0
	for mesh in subject.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null or not mesh.is_visible_in_tree(): continue
		meshes+=1
		# This is visible scene mesh inventory, not GPU triangles or FPS.
		triangles+=int(mesh.mesh.get_faces().size()/3)
	if meshes<1 or meshes>400 or triangles>600000:
		errors.append("architecture inventory outside bounded budget "+id+" "+str(meshes)+"/"+str(triangles))
		return false
	var draws: int=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var primitives: int=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	if draws>3000 or primitives>3000000:
		errors.append("software viewport exceeded provisional ceiling "+id)
		return false
	var filename: String=id+".png"
	if image.save_png(OUTPUT+"/"+filename)!=OK:
		errors.append("save failed "+filename)
		return false
	frames.append({"file":filename,"kind":kind,"width":image.get_width(),"height":image.get_height(),"color_bins":colors.size(),"visible_subject_meshes":meshes,"subject_mesh_triangles":triangles,"viewport_draw_calls":draws,"viewport_primitives":primitives,"camera":str(camera.global_transform)})
	print("CB4_FRAME ",id," meshes=",meshes," triangles=",triangles," draws=",draws," primitives=",primitives)
	return true

func _anchor(room: Node3D,wanted: Vector2,near_door: Vector2=Vector2.INF) -> Vector3:
	# Pick an actual safe player anchor, not an arbitrary camera in a wall.
	var half: Vector2=room.get("half")
	var origin:=Vector2(room.global_position.x,room.global_position.z)
	var best: Vector2=Vector2.INF
	var score: float=INF
	var nx: int=ceili(half.x*2.0/0.20)
	var nz: int=ceili(half.y*2.0/0.20)
	for z in range(nz):
		for x in range(nx):
			var p:=Vector2(-half.x+(float(x)+0.5)*0.20,-half.y+(float(z)+0.5)*0.20)
			if near_door.is_finite() and (p.distance_to(near_door)<0.9 or p.distance_to(near_door)>3.2): continue
			if not room.call("walkable",p+origin): continue
			var d: float=p.distance_squared_to(wanted)
			if d<score:
				score=d
				best=p
	if not best.is_finite(): return Vector3.INF
	var y: float=float(room.call("floor_height",best+origin))
	if not is_finite(y): return Vector3.INF
	return room.to_global(Vector3(best.x,y,best.y))

func _room_views(room: Node3D,id: String,complete: bool) -> bool:
	var door: Node3D=room.get_meta("iv1_exit",null)
	if not is_instance_valid(door) or door.find_children("IV1_ArtistDoorLeaf*","MeshInstance3D",true,false).size()!=2:
		errors.append("missing actual door "+id)
		return false
	_light(false,true)
	var local: Vector3=room.to_local(door.global_position)
	var direction:=Vector2(0,1)
	if complete: direction=room.get("room_source").cb3_normal
	var threshold:=Vector2(local.x,local.z)
	var p: Vector3=_anchor(room,threshold-direction*1.9,threshold)
	if not p.is_finite():
		errors.append("no eye-level exit anchor "+id)
		return false
	room.call("update_cutaway",p,true)
	if not _aim(p+Vector3.UP*1.62,door.global_position+Vector3.UP*1.18,65):
		errors.append("invalid eye-level camera "+id)
		return false
	if not await _frame(id+"-ground-exit","actual eye-level exit",room): return false
	var floor_count: int=2 if complete else 1
	for k in range(floor_count):
		var focus: Vector3=room.to_global(room.get("spawn_point"))
		if complete:
			var data: RefCounted=room.get("complete_room")
			var g: Dictionary=data.get("grids")[k]
			var q: Vector2=g.stair-data.get("source_center")
			var point: Vector3=room.to_global(Vector3(q.x,0,q.y))
			point.y=float(room.call("floor_height",Vector2(point.x,point.z)))
			if k==0:
				var interior: Vector3=_anchor(room,Vector2.ZERO)
				if interior.is_finite(): focus=interior
			else: focus=point
		else:
			var interior: Vector3=_anchor(room,Vector2.ZERO)
			if interior.is_finite(): focus=interior
		var target: Vector3=focus+Vector3.UP*0.9
		var desired: Vector3=focus+Vector3(3.0,5.2,3.8)
		var orbit: Vector3=room.call("indoor_camera",target,desired)
		room.call("update_cutaway",orbit,false)
		if not _aim(orbit,target,65):
			errors.append("invalid room orbit "+id)
			return false
		if not await _frame(id+"-floor-"+str(k)+"-orbit","actual indoor orbit",room): return false
		if complete and k==0:
			var data: RefCounted=room.get("complete_room")
			var g: Dictionary=data.get("grids")[0]
			var q: Vector2=g.stair-data.get("source_center")
			var stair: Vector3=room.to_global(Vector3(q.x,0,q.y))
			if not room.call("complete_stair",Vector2(stair.x,stair.z),1):
				errors.append("stair transition failed "+id)
				return false
		elif complete and k==1:
			var data: RefCounted=room.get("complete_room")
			var g: Dictionary=data.get("grids")[1]
			var q: Vector2=g.stair-data.get("source_center")
			var p2: Vector3=room.to_global(Vector3(q.x,float(GRID.height(g,g.stair))/100.0+0.02,q.y))
			var look: Vector3=_anchor(room,q+Vector2(-1.3,1.3))
			if not look.is_finite() or look.distance_to(p2)<0.3: look=_anchor(room,q+Vector2(1.3,-1.3))
			if not look.is_finite() or look.distance_to(p2)<0.3:
				errors.append("no upper eye-level view "+id)
				return false
			room.call("update_cutaway",p2,true)
			if not _aim(p2+Vector3.UP*1.62,look+Vector3.UP*1.1,65): return false
			if not await _frame(id+"-upper-eye","actual upper floor eye-level",room): return false
			if not room.call("complete_stair",Vector2(p2.x,p2.z),0):
				errors.append("return stair failed "+id)
				return false
	return true

func _run() -> void:
	root.size=SIZE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var stage:=Node3D.new()
	root.add_child(stage)
	var sky:=WorldEnvironment.new()
	environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment=environment
	stage.add_child(sky)
	sun=DirectionalLight3D.new()
	sun.shadow_enabled=true
	stage.add_child(sun)
	camera=Camera3D.new()
	camera.near=0.045
	camera.far=180.0
	stage.add_child(camera)
	camera.current=true
	world=SOURCE.new()
	stage.add_child(world)
	if not world.call("open",{"practice":true}):
		_finish("actual native world failed to open")
		return
	world.set_process(false)
	var buildings: RefCounted=world.get("annex_buildings")
	var complete: RefCounted=buildings.get("complete")
	if not complete.get("ready"):
		_finish("complete precinct unavailable "+str(complete.get("errors")))
		return
	for site in complete.get("records").values():
		var id: String=str(site.model)
		world.call("set_outdoor_active",true)
		world.call("stream_at",site.point,true)
		var center_cell:=Vector2i((Vector2(site.point)/16.0).floor())
		# Force the real nearby terrain and architecture chunks for this fixed
		# capture only; never change normal gameplay streaming policy.
		var cells: Dictionary=world.get("chunks_by_cell")
		for z in range(-1,2):
			for x in range(-1,2):
				for chunk in cells.get(center_cell+Vector2i(x,z),[]):
					if chunk.get("annex",false) or chunk.get("ae7",false) or chunk.get("ae4",false):
						world.call("_load_chunk",chunk)
		var loaded: Dictionary=world.get("loaded")
		var key: String="ae7_"+str(site.id)
		if not loaded.has(key):
			_finish("original exterior missing "+id)
			return
		var building: Node3D=loaded[key].node
		if not building.get_meta("cb2_complete_artist",false):
			_finish("placeholder exterior "+id)
			return
		var target:=Vector3(site.point.x,float(site.base)+float(site.source_bounds.size.y)*0.43,site.point.y)
		var direction:=Vector3(site.facing.x,0,site.facing.y)
		var right:=Vector3(site.right.x,0,site.right.y)
		var distance: float=maxf(float(site.size.length())*1.18,14.0)
		for day in [true,false]:
			_light(day)
			var position: Vector3=target+direction*distance+right*distance*(0.34 if day else -0.34)+Vector3.UP*distance*0.32
			if not _aim(position,target,52):
				_finish("invalid exterior camera "+id)
				return
			if not await _frame(id+("-outside-day" if day else "-outside-dusk"),"actual site exterior",building):
				_finish("exterior render "+id)
				return
		world.call("set_outdoor_active",false)
		var room:=ROOM.new()
		stage.add_child(room)
		room.position=Vector3(500,0,500)
		room.call("build",str(site.name),buildings.call("room_record",site.room))
		if not room.get_meta("cb3_original_room",false):
			_finish("actual source interior unavailable "+id)
			return
		if not await _room_views(room,id,true):
			_finish("source room render "+id)
			return
		room.free()
		await process_frame
	world.call("set_outdoor_active",false)
	var legacy: Dictionary={}
	for row in world.get("data").get("rooms",[]):
		if row.get("id")=="player-home":
			legacy=row
			break
	if legacy.is_empty():
		_finish("legacy player cottage unavailable")
		return
	var collegium: Dictionary=buildings.call("room_record","ae7:scholars_rise_01")
	for entry in [legacy,collegium]:
		var id: String="legacy-cottage" if entry==legacy else "collegium"
		if entry.is_empty():
			_finish("missing room record "+id)
			return
		var room:=ROOM.new()
		stage.add_child(room)
		room.position=Vector3(500,0,500)
		room.call("build",str(entry.get("name","The cottage")),entry)
		var validation: String=IV1_CASES.check_room(room)
		if not validation.is_empty():
			_finish("IV1 "+id+": "+validation)
			return
		if not await _room_views(room,id,false):
			_finish("legacy/prototype room render "+id)
			return
		room.free()
		await process_frame
	stage.free()
	if frames.size()!=16:
		_finish("unexpected gallery frame count "+str(frames.size()))
		return
	_finish("")

func _finish(reason: String) -> void:
	if not reason.is_empty(): errors.append(reason)
	var manifest: Dictionary={"schema":1,"commit":OS.get_environment("GITHUB_SHA"),"renderer":RenderingServer.get_current_rendering_method(),"engine":Engine.get_version_info().string,"mode":"software-render-review-not-RTX-benchmark","frames":frames,"errors":errors}
	var file: FileAccess=FileAccess.open(OUTPUT+"/manifest.json",FileAccess.WRITE)
	if file==null:
		push_error("CB4 manifest write failed")
		quit(1)
		return
	file.store_string(JSON.stringify(manifest,"  "))
	file.close()
	if not errors.is_empty():
		push_error("CB4: "+str(errors))
		quit(1)
		return
	print("AE7B_CB4_RENDER_OK ",frames.size())
	quit(0)

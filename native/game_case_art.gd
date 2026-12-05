extends RefCounted
# VG7: native collectible at approximate standard Blu-ray game-case dimensions.
# Private cover cache, no copyrighted art bundled or account mutations.
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const RENDER=preload("res://scholarly_render.gd")
const WIDTH=0.135
const HEIGHT=0.170
const DEPTH=0.015
const FACE_NAMES=["front","spine","back"]
# Actual retail scans; AU front and UK back have different region labels.
const SOURCE_URLS={
	"front":"https://cdn.mobygames.com/covers/7422709-red-dead-redemption-ii-playstation-4-front-cover.jpg",
	"back":"https://cdn.mobygames.com/covers/6389650-red-dead-redemption-ii-playstation-4-back-cover.jpg"
}
static var attempted: Dictionary={}
const MAX_BYTES=16*1024*1024
static var meshes: Dictionary={}
static var materials: Dictionary={}
static var textures: Dictionary={}
static var texture_keys: Dictionary={}
static var cache_owner: String=""
const DISPLAY_EDGE=512
const DISPLAY_SPINE_EDGE=384
static var path_revisions: Dictionary={}
static var import_revision: int=0

static func dimensions() -> Vector3:
	return Vector3(WIDTH,HEIGHT,DEPTH)

static func earned(s: Dictionary,id: String) -> bool:
	return id==C.RDR2 and P.case_earned(s,id)

static func owner_folder(s: Dictionary,id: String) -> String:
	if not earned(s,id): return ""
	return "user://game-covers/"+P.owner(s).sha256_text()+"/"+id

static func face_path(s: Dictionary,id: String,face: String) -> String:
	var folder: String=owner_folder(s,id)
	if folder.is_empty() or face not in FACE_NAMES: return ""
	return folder+"/"+face+".png"

static func default_path(id: String,face: String) -> String:
	if id!=C.RDR2 or face not in FACE_NAMES: return ""
	return "user://game-covers/defaults/"+id+"/"+face+".png"

static func resolved_path(s: Dictionary,id: String,face: String) -> String:
	var local: String=face_path(s,id,face)
	if local.is_empty(): return ""
	if FileAccess.file_exists(local): return local
	return default_path(id,face)

static func fetch_missing(parent: Node,s: Dictionary,id: String,changed: Callable) -> void:
	if not earned(s,id) or DisplayServer.get_name()=="headless" or not is_instance_valid(parent): return
	for face in SOURCE_URLS:
		var path: String=resolved_path(s,id,face)
		if FileAccess.file_exists(path) or attempted.has(face): continue
		var request:=HTTPRequest.new()
		request.timeout=12.0
		request.use_threads=true
		request.body_size_limit=MAX_BYTES
		parent.add_child(request)
		var selected: String=face
		var cache: String=default_path(id,face)
		attempted[selected]="inflight"
		request.tree_exiting.connect(func():
			if attempted.get(selected)=="inflight": attempted.erase(selected))
		request.request_completed.connect(func(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray):
			attempted[selected]="finished"
			if result==HTTPRequest.RESULT_SUCCESS and code==200 and body.size()<=MAX_BYTES and not FileAccess.file_exists(cache):
				var im:=Image.new()
				if im.load_jpg_from_buffer(body)==OK and valid_image(im,selected):
					if write_face(cache,im) and changed.is_valid(): changed.call_deferred()
			if is_instance_valid(request): request.queue_free())
		if request.request(SOURCE_URLS[face])!=OK: request.queue_free()

static func valid_image(im: Image,face: String) -> bool:
	if im==null or im.is_empty() or im.get_width()>4096 or im.get_height()>4096 or im.get_height()<128 or im.get_width()<12: return false
	var ratio: float=float(im.get_width())/float(im.get_height())
	if face=="spine": return ratio>=0.045 and ratio<=0.17
	if face in ["front","back"]: return ratio>=0.64 and ratio<=0.94 and im.get_width()>=96
	if face=="wrap": return ratio>=1.55 and ratio<=1.85 and im.get_width()>=256
	return false

static func read_image(path: String,face: String) -> Image:
	if path.is_empty() or not FileAccess.file_exists(path) or path.get_extension().to_lower() not in ["png","jpg","jpeg","webp"]: return null
	var file: FileAccess=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>MAX_BYTES: return null
	file.close()
	var im:=Image.new()
	if im.load(path)!=OK or not valid_image(im,face): return null
	return im

static func import_face(s: Dictionary,id: String,face: String,path: String) -> bool:
	var destination: String=face_path(s,id,face)
	if destination.is_empty(): return false
	var im: Image=read_image(path,face)
	if im==null: return false
	return write_face(destination,im)

static func write_face(destination: String,im: Image) -> bool:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination.get_base_dir()))!=OK: return false
	# Keep local files bounded too; original files remain untouched.
	var longest: int=maxi(im.get_width(),im.get_height())
	if longest>1536:
		var factor: float=1536.0/longest
		im.resize(maxi(1,roundi(im.get_width()*factor)),maxi(1,roundi(im.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	im.convert(Image.FORMAT_RGB8)
	if im.save_png(destination)!=OK: return false
	import_revision+=1
	path_revisions[destination]=import_revision
	return true

static func split_wrap(im: Image) -> Dictionary:
	if not valid_image(im,"wrap"): return {}
	var w: int=im.get_width()
	var h: int=im.get_height()
	var panel: int=roundi(float(w)*WIDTH/(2.0*WIDTH+DEPTH))
	var spine: int=w-2*panel
	if panel<1 or spine<1: return {}
	return {"back":im.get_region(Rect2i(0,0,panel,h)),"spine":im.get_region(Rect2i(panel,0,spine,h)),"front":im.get_region(Rect2i(panel+spine,0,panel,h))}

static func import_wrap(s: Dictionary,id: String,path: String) -> bool:
	if not earned(s,id): return false
	var im: Image=read_image(path,"wrap")
	if im==null: return false
	var faces: Dictionary=split_wrap(im)
	if faces.size()!=3: return false
	for face in FACE_NAMES:
		if not valid_image(faces[face],face): return false
	for face in FACE_NAMES:
		if not write_face(face_path(s,id,face),faces[face]): return false
	return true

static func path_signature(path: String) -> String:
	return path+":"+str(FileAccess.get_modified_time(path))+":"+str(path_revisions.get(path,0)) if FileAccess.file_exists(path) else path+":missing"

static func texture_signature(s: Dictionary,id: String) -> String:
	var folder: String=owner_folder(s,id)
	if folder.is_empty(): return ""
	var parts:=PackedStringArray([folder])
	for face in FACE_NAMES: parts.append(path_signature(resolved_path(s,id,face)))
	return ":".join(parts)

static func limit(face: String,display: bool) -> int:
	if display: return DISPLAY_SPINE_EDGE if face=="spine" else DISPLAY_EDGE
	return RENDER.SPINE_LONG_EDGE if face=="spine" else RENDER.COVER_LONG_EDGE

static func tier(face: String,display: bool) -> String:
	return ("display:" if display else "inspect:")+face

static func release_inspection() -> void:
	# Active scene nodes own their texture references; evicting the static
	# inspection cache does not invalidate another open inspector.
	for face in FACE_NAMES:
		var key: String=tier(face,false)
		textures.erase(key)
		texture_keys.erase(key)
		materials.erase("face:"+key)

static func texture(s: Dictionary,id: String,face: String,display: bool=false) -> Texture2D:
	var folder: String=owner_folder(s,id)
	if folder.is_empty() or face not in FACE_NAMES: return null
	if cache_owner!=folder:
		cache_owner=folder
		textures.clear()
		texture_keys.clear()
		for k in materials.keys():
			if str(k).begins_with("face:"): materials.erase(k)
	var path: String=resolved_path(s,id,face)
	var signature: String=path_signature(path)
	var key: String=tier(face,display)
	if texture_keys.get(key,"")!=signature:
		texture_keys[key]=signature
		textures.erase(key)
		materials.erase("face:"+key)
		var im: Image=read_image(path,face)
		if im!=null: textures[key]=RENDER.texture(im,limit(face,display))
	return textures.get(key)

static func mat(key: String,color: Color,rough: float,metal: float=0.0) -> StandardMaterial3D:
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=rough
		m.metallic=metal
		materials[key]=m
	return materials[key]

static func outline(w: float,h: float,r: float,z: float) -> PackedVector3Array:
	var result:=PackedVector3Array()
	for corner in range(4):
		var start: float=float(corner)*PI*0.5
		var center:=Vector2((w*0.5-r)*signf(cos(start+PI*0.25)),(h*0.5-r)*signf(sin(start+PI*0.25)))
		for j in range(7):
			var a: float=start+float(j)*PI/12.0
			result.append(Vector3(center.x+r*cos(a),center.y+r*sin(a)+HEIGHT*0.5,z))
	return result

static func vert(st: SurfaceTool,p: Vector3,n: Vector3,uv: Vector2=Vector2.ZERO) -> void:
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)

static func shell_mesh() -> ArrayMesh:
	if meshes.has("shell"): return meshes["shell"]
	var rings: Array=[]
	for row in [[0.003,-DEPTH*0.5],[0.0015,-DEPTH*0.5+0.0012],[0.0,-DEPTH*0.5+0.0024],[0.0,DEPTH*0.5-0.0024],[0.0015,DEPTH*0.5-0.0012],[0.003,DEPTH*0.5]]:
		rings.append(outline(WIDTH-float(row[0])*2.0,HEIGHT-float(row[0])*2.0,maxf(0.0015,0.004-float(row[0])),float(row[1])))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size()-1):
		var a: PackedVector3Array=rings[row]
		var b: PackedVector3Array=rings[row+1]
		for i in range(a.size()):
			var j: int=(i+1)%a.size()
			var n: Vector3=(a[j]-a[i]).cross(b[i]-a[i]).normalized()
			if n.length_squared()<0.5: continue
			for p in [a[i],b[i],b[j],a[i],b[j],a[j]]: vert(st,p,n)
	for side in [0,rings.size()-1]:
		var ring: PackedVector3Array=rings[side]
		var normal: Vector3=Vector3.BACK if side>0 else Vector3.FORWARD
		var center:=Vector3(0,HEIGHT*0.5,ring[0].z)
		for i in range(ring.size()):
			var j: int=(i+1)%ring.size()
			for p in ([center,ring[j],ring[i]] if side>0 else [center,ring[i],ring[j]]): vert(st,p,normal)
	meshes["shell"]=st.commit()
	return meshes["shell"]

static func part(root: Node3D,n: String,mesh: Mesh,m: Material,p: Vector3=Vector3.ZERO,rotation: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=n
	node.mesh=mesh
	node.material_override=m
	node.position=p
	node.rotation=rotation
	root.add_child(node)
	return node

static func box(root: Node3D,n: String,size: Vector3,p: Vector3,m: Material) -> MeshInstance3D:
	var key: String="box:"+str(size)
	if not meshes.has(key):
		var shape:=BoxMesh.new()
		shape.size=size
		meshes[key]=shape
	return part(root,n,meshes[key],m,p)

static func quad(root: Node3D,n: String,size: Vector2,p: Vector3,rotation: Vector3,m: Material) -> void:
	var key: String="quad:"+str(size)
	if not meshes.has(key):
		var shape:=QuadMesh.new()
		shape.size=size
		meshes[key]=shape
	part(root,n,meshes[key],m,p,rotation)

static func label(root: Node3D,n: String,caption: String,p: Vector3,rotation: Vector3,pixel: float,color: Color=Color("#f4e3bf")) -> void:
	var node:=Label3D.new()
	node.name=n
	node.text=caption
	node.font_size=42
	node.outline_size=0
	node.pixel_size=pixel
	node.modulate=color
	node.position=p
	node.rotation=rotation
	root.add_child(node)

static func face_material(s: Dictionary,id: String,face: String,display: bool=false) -> StandardMaterial3D:
	var tex: Texture2D=texture(s,id,face,display)
	var key: String="face:"+tier(face,display)
	if not materials.has(key):
		var m: StandardMaterial3D=mat(key,Color.WHITE if tex!=null else Color("#452b26"),0.35)
		m.albedo_texture=tex
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.clearcoat_enabled=true
		m.clearcoat=0.25
		m.clearcoat_roughness=0.30
	return materials[key]

static func build(s: Dictionary,id: String=C.RDR2,display: bool=false) -> Node3D:
	var root:=Node3D.new()
	root.name="RedDeadRedemption2Case"
	if not earned(s,id): return root
	var plastic: StandardMaterial3D=mat("plastic",Color("#23262a"),0.42)
	# Opposing bevelled panels, closure seam and raised hinges. Shared static resources.
	part(root,"MouldedShell",shell_mesh(),plastic)
	var seam: StandardMaterial3D=mat("seam",Color("#0d1013"),0.82)
	box(root,"ClosureSeam",Vector3(0.0007,HEIGHT-0.012,0.0011),Vector3(WIDTH*0.5-0.00015,HEIGHT*0.5,0),seam)
	for y in [0.026,HEIGHT-0.026]:
		box(root,"Hinge",Vector3(0.0025,0.014,0.009),Vector3(-WIDTH*0.5+0.0018,y,0),plastic)
	var front: StandardMaterial3D=face_material(s,id,"front",display)
	var back: StandardMaterial3D=face_material(s,id,"back",display)
	var spine: StandardMaterial3D=face_material(s,id,"spine",display)
	var face_size:=Vector2(WIDTH-0.006,HEIGHT-0.008)
	var z: float=DEPTH*0.5+0.00012
	quad(root,"FrontSleeve",face_size,Vector3(0,HEIGHT*0.5,z),Vector3.ZERO,front)
	quad(root,"BackSleeve",face_size,Vector3(0,HEIGHT*0.5,-z),Vector3(0,PI,0),back)
	quad(root,"SpineSleeve",Vector2(DEPTH-0.003,HEIGHT-0.008),Vector3(-WIDTH*0.5-0.00012,HEIGHT*0.5,0),Vector3(0,-PI*0.5,0),spine)
	if front.albedo_texture==null:
		var artwork: Material=mat("fallback_art",Color("#a77c52"),0.7)
		quad(root,"OriginalSleeveBand",Vector2(face_size.x,0.032),Vector3(0,0.041,z+0.00008),Vector3.ZERO,artwork)
		label(root,"Title","RED DEAD\nREDEMPTION 2",Vector3(0,0.108,z+0.0003),Vector3.ZERO,0.00019)
		label(root,"Collection","THE LAST FRONTIER",Vector3(0,0.041,z+0.0003),Vector3.ZERO,0.000095,Color("#241b17"))
	if back.albedo_texture==null:
		label(root,"BackTitle","GAMING CHRONICLES\n\nRED DEAD REDEMPTION 2\n\nADVENTURE COMPLETE",Vector3(0,HEIGHT*0.53,-z-0.0003),Vector3(0,PI,0),0.000097)
	if spine.albedo_texture==null:
		label(root,"SpineTitle","RED DEAD REDEMPTION 2",Vector3(-WIDTH*0.5-0.0003,HEIGHT*0.5,0),Vector3(0,-PI*0.5,PI*0.5),0.00011)
	if display:
		# The moulded shell casts the entire case shadow, not every paper plane or hinge.
		for node in root.get_children():
			if node is GeometryInstance3D and node.name!="MouldedShell": node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

static func inspector(parent: Control,s: Dictionary,id: String=C.RDR2) -> void:
	if not earned(s,id): return
	var container:=VBoxContainer.new()
	parent.add_child(container)
	container.tree_exiting.connect(release_inspection)
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(260,270)
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	host.stretch=true
	container.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var pivot:=Node3D.new()
	vp.add_child(pivot)
	var model: Node3D=build(s,id)
	pivot.add_child(model)
	model.position.y=-HEIGHT*0.5
	pivot.rotation_degrees=Vector3(-5,18,0)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#24262c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e6e5df")
	env.ambient_light_energy=0.7
	world.environment=env
	vp.add_child(world)
	for spec in [[Vector3(-35,-35,0),1.2,Color("#fff0df")],[Vector3(-20,145,0),0.45,Color("#dce8ff")]]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=spec[0]
		light.light_energy=spec[1]
		light.light_color=spec[2]
		vp.add_child(light)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0,0,0.55)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.225
	camera.current=true
	var redraw: Callable=RENDER.attach(host,vp)
	var rotate:=HSlider.new()
	rotate.min_value=-180
	rotate.max_value=180
	rotate.step=1
	rotate.value=18
	rotate.tooltip_text="Rotate to see front, spine and back"
	container.add_child(rotate)
	rotate.value_changed.connect(func(value: float): pivot.rotation_degrees.y=value; redraw.call())
	var zoom:=HSlider.new()
	zoom.min_value=0.7
	zoom.max_value=1.6
	zoom.step=0.05
	zoom.value=1.0
	zoom.tooltip_text="Zoom"
	container.add_child(zoom)
	zoom.value_changed.connect(func(value: float): camera.size=0.225/value; redraw.call())
	var status:=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	container.add_child(status)
	var update:=func():
		var present:=PackedStringArray()
		for face in FACE_NAMES:
			if texture(s,id,face)!=null: present.append(face)
		status.text="Authentic artwork: "+(", ".join(present) if not present.is_empty() else "not cached yet")+". Missing faces use original identification; imports override default scans."
	update.call()
	fetch_missing(container,s,id,func():
		if not is_instance_valid(pivot): return
		for child in pivot.get_children():
			pivot.remove_child(child)
			child.queue_free()
		var replacement: Node3D=build(s,id)
		pivot.add_child(replacement)
		replacement.position.y=-HEIGHT*0.5
		update.call()
		redraw.call())
	var import_row:=HFlowContainer.new()
	container.add_child(import_row)
	for face in ["front","spine","back","wrap"]:
		var button:=Button.new()
		button.text="Import "+face
		import_row.add_child(button)
		var selected: String=face
		button.pressed.connect(func():
			var dialog:=FileDialog.new()
			dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
			dialog.access=FileDialog.ACCESS_FILESYSTEM
			dialog.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; Image files"])
			container.add_child(dialog)
			dialog.file_selected.connect(func(path: String):
				var ok: bool=import_wrap(s,id,path) if selected=="wrap" else import_face(s,id,selected,path)
				if ok:
					for child in pivot.get_children():
						pivot.remove_child(child)
						child.queue_free()
					var replacement: Node3D=build(s,id)
					pivot.add_child(replacement)
					replacement.position.y=-HEIGHT*0.5
					update.call()
					redraw.call()
				else: status.text="Image import failed. Check file size, proportions and format. Wrap order: back, spine, front."
				dialog.queue_free())
			dialog.canceled.connect(dialog.queue_free)
			dialog.popup_centered_ratio(0.7))

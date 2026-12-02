extends Node3D
# Bounded pilot architecture. Source geometry is removed only after a fully
# constructed replacement is ready; gameplay collisions remain authoritative.
const HD=preload("res://architecture_hd.gd")
const HOME=preload("res://home_rules.gd")
const HF2=preload("res://hf2_architecture_mesh.gd")
const HF2_ART=preload("res://hf2_modular_architecture.gd")
var hf2_status: Dictionary={}
var hf2_installed: int=0
const HF_ARTIST=preload("res://hf_artist_models.gd")
var relief_meshes: Dictionary={}
var style_index: int=0
var buildings: Dictionary={}
var materials: Dictionary={}
var batches: Dictionary={}
var glass: StandardMaterial3D
var building_lights: Dictionary={}

static func valid_spans(data: Dictionary) -> Dictionary:
	var declared: Dictionary=data.get("aaa2Owners",{})
	var counts: Dictionary={}
	var invalid: Dictionary={}
	for chunk in data.get("chunks",[]):
		var last: int=0
		for span in chunk.get("aaa2Owners",[]):
			if not span is Array or span.size()!=3: return {}
			var id: String=str(span[0])
			var start: int=int(span[1])
			var count: int=int(span[2])
			if chunk.get("kind")!="objects" or start<last or count<=0 or start+count>int(chunk["triangles"]): return {}
			last=start+count
			counts[id]=int(counts.get(id,0))+count
	for id in counts:
		if int(declared.get(id,0))!=int(counts[id]) or int(counts[id])<12: invalid[id]=true
	for id in invalid: counts.erase(id)
	return counts

static func removal_mask(chunk: Dictionary,active: Dictionary) -> PackedByteArray:
	var mask:=PackedByteArray()
	if chunk.get("aaa2Owners",[]).is_empty() or active.is_empty(): return mask
	mask.resize(int(chunk["triangles"]))
	for span in chunk["aaa2Owners"]:
		if not active.has(str(span[0])): continue
		for i in range(int(span[1]),int(span[1])+int(span[2])): mask[i]=1
	return mask

func _material(id: String,tint: Color,rough: float) -> Material:
	var key: String=id+":"+tint.to_html()
	if materials.has(key): return materials[key]
	var result: Material=HD.surface_material(id,tint,rough)
	if result==null:
		var fallback:=StandardMaterial3D.new()
		fallback.albedo_color=tint
		fallback.roughness=rough
		result=fallback
	materials[key]=result
	return result

func _batch(group: String,position_value: Vector3,size_value: Vector3,rotation_value: Basis=Basis.IDENTITY) -> void:
	if minf(size_value.x,minf(size_value.y,size_value.z))<=0.005: return
	if not batches.has(group): batches[group]=[]
	batches[group].append(Transform3D(rotation_value.scaled_local(size_value),position_value))

func _beam(group: String,a: Vector3,b: Vector3,width: float,depth: float) -> void:
	var direction: Vector3=b-a
	if direction.length()<0.01: return
	var y: Vector3=direction.normalized()
	var x: Vector3=y.cross(Vector3.BACK).normalized()
	if x.length_squared()<0.5: x=y.cross(Vector3.RIGHT).normalized()
	var z: Vector3=x.cross(y).normalized()
	_batch(group,(a+b)*0.5,Vector3(width,direction.length(),depth),Basis(x,y,z))

func _flush(root: Node3D,palette: Dictionary) -> void:
	for key in batches:
		var shape: String="box"
		if str(key).begins_with("stone") or key=="sill": shape="stone"
		elif key in ["oak","door","iron"]: shape="trim"
		elif str(key).begins_with("tile"): shape="tile"
		if not relief_meshes.has(shape):
			if shape=="box":
				var cube:=BoxMesh.new()
				cube.size=Vector3.ONE
				relief_meshes[shape]=cube
			else:
				relief_meshes[shape]=HF2.chamfer(0.09 if shape=="stone" else 0.045 if shape=="trim" else 0.065)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=relief_meshes[shape]
		var instances: Array=batches[key]
		mm.instance_count=instances.size()
		for i in range(instances.size()): mm.set_instance_transform(i,instances[i])
		var node:=MultiMeshInstance3D.new()
		node.name="AAA2_"+str(key)
		node.multimesh=mm
		node.material_override=palette[key]
		root.add_child(node)
	batches.clear()

static func openings(width: float,front: bool) -> Array[Rect2]:
	var windows: Array[Rect2]=[]
	if front:
		windows.append(Rect2(-0.49,0.0,0.98,1.98))
		for sign_value in [-1.0,1.0]:
			windows.append(Rect2(float(sign_value)*width*0.30-0.42,1.02,0.84,0.98))
	else:
		windows.append(Rect2(-0.46,1.02,0.92,0.98))
	return windows

static func wall_cells(width: float,height: float,holes: Array[Rect2]) -> Array[Rect2]:
	# A complete partition by every aperture edge: no hidden wall behind glass.
	var xs: Array[float]=[-width*0.5,width*0.5]
	var ys: Array[float]=[0.0,height]
	for hole in holes:
		xs.append(clampf(hole.position.x,-width*0.5,width*0.5))
		xs.append(clampf(hole.end.x,-width*0.5,width*0.5))
		ys.append(clampf(hole.position.y,0.0,height))
		ys.append(clampf(hole.end.y,0.0,height))
	xs.sort()
	ys.sort()
	var result: Array[Rect2]=[]
	for i in range(xs.size()-1):
		for j in range(ys.size()-1):
			var cell:=Rect2(xs[i],ys[j],xs[i+1]-xs[i],ys[j+1]-ys[j])
			if cell.size.x<0.005 or cell.size.y<0.005: continue
			var blocked: bool=false
			for hole in holes:
				if hole.has_point(cell.get_center()): blocked=true
			if not blocked: result.append(cell)
	return result

func _pane(root: Node3D,p: Vector3,size_value: Vector2,turn: Basis) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(size_value.x,size_value.y,0.018)
	var node:=MeshInstance3D.new()
	node.name="AAA2_TransparentPane_"+str(root.get_child_count())
	node.set_meta("real_glazing",true)
	node.mesh=mesh
	node.material_override=glass
	node.transform=Transform3D(turn,p)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func _face(root: Node3D,width: float,depth: float,height: float,angle: float,front: bool,rng: RandomNumberGenerator) -> void:
	var turn:=Basis(Vector3.UP,angle)
	var origin: Vector3=turn*Vector3(0,0,depth*0.5)
	var holes: Array[Rect2]=openings(width,front)
	for cell in wall_cells(width,height,holes):
		# Thick mortar backing segmented around actual holes. Individual irregular
		# masonry pieces have geometric relief and never bridge an aperture.
		_batch("mortar",origin+turn*Vector3(cell.get_center().x,cell.get_center().y,-0.13),Vector3(cell.size.x,cell.size.y,0.26),turn)
		# Plastered half-timber bays on one cottage type. The partition still
		# owns every opening; no beam or decoration can cross the glazing.
		if style_index==1 and cell.position.y>=0.95:
			_batch("plaster",origin+turn*Vector3(cell.get_center().x,cell.get_center().y,0.014),Vector3(cell.size.x,cell.size.y,0.07),turn)
			continue
		var rows: int=maxi(1,ceili(cell.size.y/0.28))
		var row_height: float=cell.size.y/float(rows)
		for j in range(rows):
			var left: float=cell.position.x
			var end: float=cell.end.x
			while left<end-0.012:
				var length: float=minf(end-left,rng.randf_range(0.23,0.62))
				if end-left-length<0.13: length=end-left
				var tint: String="stone"+str(rng.randi_range(0,3))
				_batch(tint,origin+turn*Vector3(left+length*0.5,cell.position.y+(j+0.5)*row_height,rng.randf_range(0.015,0.043)),Vector3(length-0.014,row_height-0.013,rng.randf_range(0.065,0.10)),turn)
				left+=length
	# Structural posts and top plate, all offset away from window holes.
	for side in [-1.0,1.0]:
		_batch("oak",origin+turn*Vector3(float(side)*(width*0.5-0.09),height*0.5,0.055),Vector3(0.19,height,0.21),turn)
	_batch("oak",origin+turn*Vector3(0,height-0.10,0.055),Vector3(width,0.20,0.20),turn)
	for hole in holes:
		var c: Vector2=hole.get_center()
		var door: bool=hole.position.y<0.01
		var frame: float=0.105
		for side in [-1.0,1.0]:
			_batch("oak",origin+turn*Vector3(c.x+float(side)*hole.size.x*0.5,c.y,0.065),Vector3(frame,hole.size.y+frame,0.22),turn)
		_batch("oak",origin+turn*Vector3(c.x,hole.end.y,0.065),Vector3(hole.size.x+frame,frame,0.22),turn)
		if door:
			for i in range(6):
				_batch("door",origin+turn*Vector3(hole.position.x+(float(i)+0.5)*hole.size.x/6.0,c.y,-0.04),Vector3(hole.size.x/6.0-0.006,hole.size.y,0.10),turn)
			for y in [0.42,1.47]: _batch("iron",origin+turn*Vector3(c.x,float(y),0.025),Vector3(hole.size.x*0.85,0.068,0.04),turn)
			_batch("iron",origin+turn*Vector3(c.x+0.29,1.02,0.046),Vector3(0.07,0.07,0.06),turn)
			continue
		_batch("sill",origin+turn*Vector3(c.x,hole.position.y-0.025,0.09),Vector3(hole.size.x+0.19,0.10,0.36),turn)
		# Weather hood and carved stone corbels remain wholly outside the aperture.
		_batch("oak",origin+turn*Vector3(c.x,hole.end.y+0.095,0.115),Vector3(hole.size.x+0.24,0.09,0.31),turn)
		for s in [-1.0,1.0]:
			_batch("sill",origin+turn*Vector3(c.x+float(s)*hole.size.x*0.33,hole.position.y-0.115,0.095),Vector3(0.12,0.12,0.22),turn)
		_batch("oak",origin+turn*Vector3(c.x,c.y,-0.015),Vector3(0.055,hole.size.y,0.09),turn)
		_batch("oak",origin+turn*Vector3(c.x,c.y,-0.015),Vector3(hole.size.x,0.055,0.09),turn)
		_pane(root,origin+turn*Vector3(c.x,c.y,-0.065),hole.size-Vector2(0.045,0.045),turn)

func _roof(root: Node3D,w: float,d: float,h: float,rise: float,rng: RandomNumberGenerator) -> void:
	var span: float=w*0.5+0.22
	var slope: float=atan(rise/(w*0.5))
	var length: float=span/cos(slope)
	for side in [-1.0,1.0]:
		var sign_value: float=float(side)
		var turn:=Basis(Vector3.BACK,-sign_value*slope)
		var origin:=Vector3(sign_value*span*0.5,h+rise-span*0.5*tan(slope),0)
		_batch("roofbase",origin,Vector3(length,0.10,d+0.48),turn)
		var rows: int=ceili(length/0.21)
		var cols: int=ceili((d+0.48)/(0.35 if style_index==2 else 0.31))
		for j in range(rows):
			for i in range(cols):
				var u: float=-length*0.5+(float(j)+0.5)*length/float(rows)
				var pitch: float=(d+0.48)/float(cols)
				var v: float=-(d+0.48)*0.5+(float(i)+0.5)*pitch
				# Alternating half-course joints, with trimmed end tiles.
				var offset: float=pitch*0.5 if j%2==1 else 0.0
				var left: float=v-pitch*0.5+offset
				var right: float=minf(v+pitch*0.5+offset,(d+0.48)*0.5)
				var tile_span: float=right-left
				if tile_span>0.02:
					_batch("tile"+str(rng.randi_range(0,2)),origin+turn*Vector3(u,0.071,(left+right)*0.5),Vector3(length/float(rows)+0.035,0.045,tile_span-0.011),turn)
				if i==0 and offset>0.0:
					_batch("tile1",origin+turn*Vector3(u,0.071,-(d+0.48)*0.5+offset*0.5),Vector3(length/float(rows)+0.035,0.045,offset-0.011),turn)
		_batch("oak",Vector3(sign_value*span,h+rise-span*tan(slope),0),Vector3(0.13,0.19,d+0.51))
	# Closed gables with actual triangular surfaces, not floating roof boards.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-d*0.5,d*0.5]:
		var points: Array[Vector3]=[Vector3(-w*0.5,h,z),Vector3(w*0.5,h,z),Vector3(0,h+rise,z)]
		if z>0: points.reverse()
		for point in points:
			st.set_uv(Vector2(point.x,point.y))
			st.add_vertex(point)
	st.generate_normals()
	var gable:=MeshInstance3D.new()
	gable.mesh=st.commit()
	gable.material_override=_material("plaster",Color("#b9a78b"),0.91)
	root.add_child(gable)
	_batch("oak",Vector3(0,h+rise+0.04,0),Vector3(0.18,0.16,d+0.50))
	for z in [-d*0.5-0.015,d*0.5+0.015]:
		_beam("oak",Vector3(-w*0.5,h,z),Vector3(0,h+rise,z),0.14,0.15)
		_beam("oak",Vector3(w*0.5,h,z),Vector3(0,h+rise,z),0.14,0.15)
		# Gable framing adds a distinct, readable silhouette without changing
		# wall or roof footprint. Keep it in front of the plaster surface.
		var front_z: float=z+signf(z)*0.065
		_beam("oak",Vector3(0,h+0.055,front_z),Vector3(0,h+rise-0.07,front_z),0.12,0.13)
		if style_index!=2:
			for side in [-1.0,1.0]:
				_beam("oak",Vector3(float(side)*w*0.26,h+0.07,front_z),Vector3(0,h+rise*0.60,front_z),0.10,0.12)

func _load_model(path: String) -> Node3D:
	if not FileAccess.file_exists(path): return null
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(path).decompress_dynamic(100*1024*1024,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	return doc.generate_scene(state) as Node3D

func _strip_shell(model: Node3D) -> void:
	for child in model.find_children("*","Node3D",true,false):
		var label: String=str(child.name).to_lower().replace("_","-")
		if label in ["wall-north","wall-south","wall-east","wall-west","ceiling"]:
			child.hide()

func _slots(model: Node3D,tier: int,groups: Dictionary) -> void:
	for child in model.find_children("*","Node3D",true,false):
		var label: String=str(child.name).to_lower().replace("_","-")
		if not label.begins_with("home-slot-"): continue
		var slot: String=label.trim_prefix("home-slot-")
		if not groups.has(slot): groups[slot]={}
		groups[slot][tier]=child

func _room(root: Node3D,row: Dictionary,catalog: Dictionary,state: Dictionary,w: float,d: float,h: float) -> bool:
	var plans: Array=row.get("plans",[])
	if plans.is_empty(): return false
	var plan: Dictionary=plans[0]
	var file: String="res://assets/world/"+str(plan.get("file",""))
	var variants: Dictionary=catalog.get("home",{}).get("variants",{})
	var files: Array=[]
	if row.get("type")=="player-home" and variants.get("room")==row.get("id") and not variants.get("floors",[]).is_empty():
		files=variants["floors"][0]
		if files.size()==4: file="res://data/"+str(files[0]["file"])
	var model: Node3D=_load_model(file)
	if model==null: return false
	var contents:=Node3D.new()
	contents.name="AAA2_ActualRoom"
	root.add_child(contents)
	contents.position.y=0.055
	contents.scale=Vector3((w-0.38)/maxf(0.5,float(plan["w"])),h/3.2,(d-0.38)/maxf(0.5,float(plan["d"])))
	contents.add_child(model)
	_strip_shell(model)
	HD.dress_interior(model)
	HF_ARTIST.replace_tagged(model)
	if files.size()==4:
		var groups: Dictionary={}
		_slots(model,0,groups)
		var equipped: Dictionary=HOME.state(catalog,state).get("equipped",{})
		var tiers: Dictionary={}
		for key in groups:
			var tier: int=clampi(int(equipped.get(key,0)),0,3)
			if tier>0: tiers[tier]=true
		for tier in tiers:
			var variant: Node3D=_load_model("res://data/"+str(files[int(tier)]["file"]))
			if variant==null: continue
			contents.add_child(variant)
			_strip_shell(variant)
			HD.dress_interior(variant)
			_slots(variant,int(tier),groups)
		for key in groups:
			var selected: int=clampi(int(equipped.get(key,0)),0,3)
			if not groups[key].has(selected): selected=0
			for tier in groups[key]: groups[key][tier].visible=int(tier)==selected
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,h-0.25,0)
	lamp.light_color=Color("#ffd5a1")
	lamp.light_energy=0.5
	lamp.omni_range=maxf(w,d)*0.85
	lamp.shadow_enabled=false
	lamp.omni_attenuation=1.9
	lamp.shadow_bias=0.04
	lamp.shadow_normal_bias=0.30
	root.add_child(lamp)
	building_lights[str(row["id"])]=lamp
	return true

func build(world: Node3D,data: Dictionary,catalog: Dictionary,state: Dictionary) -> void:
	var owners: Dictionary=valid_spans(data)
	if owners.is_empty(): return
	glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(0.78,0.88,0.92,0.105)
	glass.metallic=0.0
	glass.roughness=0.09
	glass.metallic_specular=0.45
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	for row in data.get("rooms",[]):
		var id: String=str(row["id"])
		if not owners.has(id):
			hf2_status[id]="no exact owned source range"
			continue
		var w: float=float(row["w"])
		var d: float=float(row["d"])
		var inventory: Dictionary=data.get("hf2Inventory",{}).get(id,{})
		var artist_shell: Node3D=HF2_ART.build(row,inventory)
		if artist_shell!=null:
			var replacement:=Node3D.new()
			replacement.name="HF2_"+id.replace(":","_")
			replacement.position=Vector3(float(row["x"]),float(world.call("base_height",float(row["x"]),float(row["z"]))),float(row["z"]))
			replacement.add_child(artist_shell)
			var chimney_ok: bool=true
			for chimney in data.get("chimneys",[]):
				var local:=Vector3(float(chimney["x"]),float(chimney["y"]),float(chimney["z"]))-replacement.position
				if absf(local.x)<=w*0.5 and absf(local.z)<=d*0.5 and local.y>1.8:
					if not HF2_ART.add_chimney(artist_shell,local): chimney_ok=false
			if chimney_ok and _room(replacement,row,catalog,state,w,d,float(artist_shell.get_meta("hf2_wall_height",2.62))):
				add_child(replacement,true)
				buildings[id]=replacement
				hf2_status[id]="artist"
				hf2_installed+=1
				continue
			replacement.free()
		hf2_status[id]="unconverted"
		# The original pilot remains playable during migration. Do not expand
		# its generated shell to the other rooms merely because we own them.
		if data.has("aaa2Pilot") and id not in data["aaa2Pilot"]: continue
		if w<3.6 or d<3.0 or w>9.0 or d>9.0: continue
		var root:=Node3D.new()
		root.name="AAA2_"+id.replace(":","_")
		root.position=Vector3(float(row["x"]),float(world.call("base_height",float(row["x"]),float(row["z"]))),float(row["z"]))
		var h: float=2.65
		if not _room(root,row,catalog,state,w,d,h):
			root.free()
			continue
		style_index=HF2.style(id)
		var rng:=RandomNumberGenerator.new()
		rng.seed=absi(id.hash())
		var palette: Dictionary={"mortar":_material("stone_wall",Color("#7e786a"),0.94),"oak":_material("timber",Color("#6f5138"),0.86),"door":_material("floorboards",Color("#8b6744"),0.82),"iron":_material("iron",Color("#484541"),0.73),"sill":_material("stone_wall",Color("#a39b89"),0.93),"roofbase":_material("timber",Color("#65533e"),0.87)}
		for i in range(4): palette["stone"+str(i)]=_material("stone_wall",Color(["#969087","#a8a095","#89877d","#b0a698"][i]),0.92)
		palette["plaster"]=_material("plaster",Color("#c5b79e"),0.94)
		for i in range(3):
			var roof_id: String="clay_roof" if style_index==2 else "slate"
			var colors: Array=["#99664d","#ae7756","#855741"] if style_index==2 else ["#6b6d69","#77786e","#62665f"]
			palette["tile"+str(i)]=_material(roof_id,Color(colors[i]),0.88)
		for face in range(4):
			var angle: float=float(face)*PI*0.5
			_face(root,w if face%2==0 else d,d if face%2==0 else w,h,angle,face==(0 if int(row.get("door",1))>=0 else 2),rng)
		_roof(root,w,d,h,1.13,rng)
		if row.get("type")=="player-home":
			_batch("oak",Vector3(0,2.24,d*0.5+0.16),Vector3(0.82,0.22,0.065))
			_batch("iron",Vector3(0,2.24,d*0.5+0.20),Vector3(0.13,0.13,0.025))
		# Keep chimney under the original smoke anchor when available.
		for ch in data.get("chimneys",[]):
			var rel:=Vector3(float(ch["x"]),float(ch["y"]),float(ch["z"]))-root.position
			if absf(rel.x)>w*0.5 or absf(rel.z)>d*0.5 or rel.y<h+0.4: continue
			var chimney_height: float=rel.y-(h-0.1)
			_batch("stone1",Vector3(rel.x,h-0.1+chimney_height*0.5,rel.z),Vector3(0.48,chimney_height,0.47))
			_batch("sill",Vector3(rel.x,rel.y-0.07,rel.z),Vector3(0.62,0.13,0.61))
		_flush(root,palette)
		add_child(root)
		buildings[id]=root

func presentation(player: Vector3,day: float,quality: String="high") -> void:
	var nearest: String=""
	var closest: float=14.0
	for id in buildings:
		var building: Node3D=buildings[id]
		var d: float=Vector2(building.position.x,building.position.z).distance_to(Vector2(player.x,player.z))
		if d<closest:
			closest=d
			nearest=id
	for id in buildings:
		var node: Node3D=buildings[id]
		var distance: float=Vector2(node.position.x,node.position.z).distance_to(Vector2(player.x,player.z))
		# The original shell has been removed from the exported chunks, so
		# hiding the replacement at distance would leave a hole in the town.
		node.visible=true
		var room: Node3D=node.get_node_or_null("AAA2_ActualRoom") as Node3D
		if is_instance_valid(room): room.visible=distance<26.0
		var lamp: OmniLight3D=building_lights.get(id)
		if is_instance_valid(lamp):
			lamp.visible=distance<15.0
			lamp.light_energy=lerpf(1.35,0.18,day)
			lamp.shadow_enabled=id==nearest and day<0.82 and quality in ["high","ultra","cinematic"]

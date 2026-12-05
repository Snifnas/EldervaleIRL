extends RefCounted
## CB3: original artist scene at 1:1, two bounded walkable floors.
## The stair flights remain original visible geometry. Interaction changes
## floors only at surveyed landings; no unverified continuous tread solver.
const GRID=preload("res://ae_complete_room_grid.gd")
const IV1=preload("res://interior_visibility.gd")
const A=preload("res://hf2_architecture_assets.gd")
const HF=preload("res://hf_artist_models.gd")
const MODELS={
	"tavern":{"required":["Floor","WallsLevel1","WallsLevel2","UpperFloorMain","UpperFloorRoom","StairsLower","StairsUpper","StairsLanding","ChimneyHearth"],"roof":["Roof","RoofWood","RoofFrame","RoofFrameLogEdges","Level3","Level3Frames","RoofWall","PantryRoof","PantryRoofWood","PantryRoofFrame"],"upper":["WallsLevel2","UpperFloorMain","UpperFloorRoom","UpperRailing","Level2Frame"],"door_height":2.14},
	"forge":{"required":["Floor","FloorUpper","WallsBrickLevel1","WallsPlasterLevel2","Stairs","Forge","Anvil","Bellow","WorkBench"],"roof":["Roof","RoofFrame","WallsPlasterLevel3","Window1Level3","WindowFrames"],"upper":["WallsPlasterLevel2","Window1Level2","Window2Level2","Window3Level2","FloorUpper","Railing"],"door_height":2.06}
}
var model_id: String=""
var grids: Array[Dictionary]=[]
var source_center:=Vector2.ZERO
var source_model: Node3D
var holder: Node3D
var roof_nodes: Array[Node3D]=[]
var upper_nodes: Array[Node3D]=[]
var landing_labels: Array[Label3D]=[]
var exit_label: Label3D
var exit_root: Node3D
var floor_index: int=0
var view_key: int=-1
var furniture_counts: Array[int]=[0,0]
var upper_furniture: Array[Node3D]=[]
var ready: bool=false

static func record_for(site: Dictionary,geometry: Dictionary) -> Dictionary:
	var id: String=str(site.model)
	if not MODELS.has(id) or not ResourceLoader.exists("res://assets/ae7b_complete/"+id+".glb"): return {}
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(GRID.CLEARANCE))
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("step")!=GRID.STEP or not raw.get("models",{}).has(id): return {}
	var decoded: Array[Dictionary]=GRID.decode(geometry,raw.models[id])
	if decoded.size()!=2: return {}
	var c: Vector2=site.source_center
	var size: Vector3=site.source_bounds.size
	var plans: Array[Dictionary]=[]
	for k in range(2):
		var g: Dictionary=decoded[k]
		var q: Vector2=(g.entry if k==0 else g.stair)-c
		plans.append({"w":size.x,"d":size.z,"spawn":{"x":q.x,"z":q.y},"blocks":[],"doors":[],"spots":[],"lights":[],"items":[]})
	return {"id":site.room,"name":site.name,"type":"inn" if id=="tavern" else "forge","ae7_interior":true,"cb3_complete":true,"cb3_model":id,"cb3_grids":decoded,"cb3_center":c,"cb3_entry":GRID.point(geometry.entry),"cb3_normal":GRID.point(geometry.normal),"w":size.x,"d":size.z,"plans":plans}

func setup(room: Node3D,record: Dictionary) -> bool:
	if ready: return true
	model_id=str(record.get("cb3_model",""))
	if not MODELS.has(model_id): return false
	grids.assign(record.get("cb3_grids",[]))
	if grids.size()!=2: return false
	source_center=record.cb3_center
	var packed: PackedScene=load("res://assets/ae7b_complete/"+model_id+".glb") as PackedScene
	if packed==null: return false
	source_model=packed.instantiate() as Node3D
	if source_model==null: return false
	holder=Node3D.new()
	holder.name="CB3_OriginalArtistInterior"
	holder.position=Vector3(-source_center.x,0,-source_center.y)
	room.add_child(holder)
	holder.add_child(source_model)
	var spec: Dictionary=MODELS[model_id]
	for part in spec.required:
		if source_model.find_child(part,true,false)==null:
			push_warning("CB3 required source part unavailable: "+str(part))
			return false
	for mesh in source_model.find_children("*","MeshInstance3D",true,false):
		var key: String=str(mesh.name)
		if key in spec.roof: roof_nodes.append(mesh)
		elif key in spec.upper: upper_nodes.append(mesh)
		# Opaque originals retain texture, normals and roughness. Never make
		# legitimate glazing opaque or change the shared imported material.
		if "Wall" in key or "Floor" in key or "Roof" in key or "Frame" in key or "Beam" in key or "Railing" in key or "Stairs" in key: IV1._opaque(mesh)
	if roof_nodes.is_empty() or upper_nodes.is_empty(): return false
	if not _door(room,record,float(spec.door_height)): return false
	_furnish(room)
	for k in range(2):
		if not GRID.connected(grids[k]): return false
		var g: Dictionary=grids[k]
		var q: Vector2=g.stair-source_center
		var label:=Label3D.new()
		label.name="CB3_StairLanding_"+str(k)
		label.text="Stairs to upper floor" if k==0 else "Stairs to ground floor"
		label.font_size=28
		label.pixel_size=0.004
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color("#e6d3ac")
		label.outline_size=5
		room.add_child(label)
		label.position=Vector3(q.x,float(GRID.height(g,g.stair))/100.0+1.35,q.y)
		landing_labels.append(label)
	_lights(room)
	ready=true
	room.set_meta("cb3_original_room",true)
	room.set_meta("ae7_furnished",true)
	return activate(room,0,false)

func _door(room: Node3D,record: Dictionary,h: float) -> bool:
	# Measured clear opening ~1.23 m in both originals. Preserve source jambs,
	# place original wooden leaves on the true doorway plane, not a south wall.
	var q: Vector2=record.cb3_entry-source_center
	var normal: Vector2=record.cb3_normal
	exit_root=Node3D.new()
	exit_root.name="IV1_AuthoredExit"
	room.add_child(exit_root)
	exit_root.position=Vector3(q.x,grids[0].reference_y,q.y)
	exit_root.rotation.y=atan2(normal.x,normal.y)
	var frame: MeshInstance3D=A.fitted(A.source("castle_door","large_castle_door_frame"),AABB(Vector3(-0.56,0,-0.085),Vector3(1.12,h,0.17)))
	if frame==null: return false
	exit_root.add_child(frame)
	IV1._opaque(frame)
	for k in range(2):
		var id: String="large_castle_door_left" if k==0 else "large_castle_door_right"
		var leaf: MeshInstance3D=A.fitted(A.source("castle_door",id),AABB(Vector3(-0.52+float(k)*0.52,0.02,-0.045),Vector3(0.52,h-0.09,0.09)))
		if leaf==null: return false
		leaf.name="IV1_ArtistDoorLeaf_"+str(k)
		exit_root.add_child(leaf)
		IV1._opaque(leaf)
	exit_label=Label3D.new()
	exit_label.name="IV1_ExitLabel"
	exit_label.text="Exit"
	exit_label.font_size=28
	exit_label.pixel_size=0.004
	exit_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	exit_label.modulate=Color("#e6d3ac")
	exit_label.outline_size=5
	room.add_child(exit_label)
	exit_label.position=exit_root.position+Vector3(-normal.x*0.16,h+0.15,-normal.y*0.16)
	room.set_meta("iv1_exit",exit_root)
	return true

func _furnish(room: Node3D) -> void:
	# Original smithy tools, workbench, forge, bellows and anvil stay untouched.
	# Only deliberately fitted original CC0 furniture is added; reject unsafe
	# placements instead of overriding the source geometry or walking mask.
	if model_id=="tavern":
		_place(room,0,"table",Vector3(1.30,0.86,0.84),[Vector2(-3.2,-8.5),Vector2(-2.9,-7.3),Vector2(-3.0,-3.0)])
		_place(room,0,"bench",Vector3(1.22,0.88,0.56),[Vector2(-3.2,-9.6),Vector2(-3.2,-7.3),Vector2(-2.8,-5.7)])
		_place(room,0,"table_b",Vector3(1.25,0.86,0.82),[Vector2(3.2,-2.8),Vector2(2.8,-3.0),Vector2(5.5,-2.9)])
		_place(room,0,"chair",Vector3(0.63,1.0,0.65),[Vector2(3.2,-1.7),Vector2(2.4,-1.6),Vector2(-3.2,-7.3)])
		_place(room,0,"chair_b",Vector3(0.63,1.0,0.65),[Vector2(2.0,-2.8),Vector2(4.5,-2.8),Vector2(-3.4,-6.0)])
		_place(room,1,"bed",Vector3(1.20,1.2,1.90),[Vector2(-3.0,-8.0),Vector2(-3.4,-7.5),Vector2(2.2,-2.0)])
		_place(room,1,"chest",Vector3(0.94,0.66,0.62),[Vector2(-3.0,-9.6),Vector2(-3.2,-5.7),Vector2(3.6,-2.8)])
	else:
		_place(room,1,"chest",Vector3(0.88,0.65,0.56),[Vector2(-0.9,-2.5),Vector2(0.5,0.8),Vector2(-0.8,0.3)])
		_place(room,1,"stool",Vector3(0.44,0.56,0.44),[Vector2(-0.7,-1.9),Vector2(0.7,1.0),Vector2(-0.8,-0.5)])

func _place(room: Node3D,k: int,id: String,cap: Vector3,candidates: Array) -> bool:
	var packed: PackedScene=HF.scene_for(id)
	if packed==null: return false
	var model: Node3D=packed.instantiate() as Node3D
	if model==null: return false
	var bounds: AABB=HF.bounds(model,true)
	if not HF.valid_box(bounds):
		model.free()
		return false
	var scale_value: float=minf(cap.x/bounds.size.x,minf(cap.y/bounds.size.y,cap.z/bounds.size.z))
	if not is_finite(scale_value) or scale_value<=0.01 or scale_value>100.0:
		model.free()
		return false
	var size: Vector3=bounds.size*scale_value
	for p in candidates:
		var q: Vector2=p
		var h: int=GRID.height(grids[k],q)
		if h==GRID.VOID: continue
		var rect:=Rect2(q-Vector2(size.x,size.z)*0.5,Vector2(size.x,size.z))
		var next: Dictionary=GRID.reserve(grids[k],rect)
		if next.is_empty(): continue
		var center: Vector3=bounds.get_center()*scale_value
		var wrap:=Node3D.new()
		wrap.name="CB3_Artist_"+str(k)+"_"+id
		wrap.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_value),Vector3(q.x-source_center.x-center.x,float(h)/100.0-bounds.position.y*scale_value,q.y-source_center.y-center.z))
		wrap.add_child(model)
		room.add_child(wrap,true)
		grids[k]=next
		furniture_counts[k]+=1
		if k==1: upper_furniture.append(wrap)
		wrap.set_meta("cb3_artist_furniture",true)
		return true
	model.free()
	return false

func _lights(room: Node3D) -> void:
	if model_id=="tavern":
		for q in [Vector3(-3.1,2.38,-8.6),Vector3(-3.0,2.38,-2.5),Vector3(4.1,2.38,-2.8),Vector3(-3.0,5.1,-7.0),Vector3(4.1,5.1,-2.4)]:
			room.call("_lamp",q-Vector3(source_center.x,0,source_center.y),Color("#ffddb0"),1.05,5.6)
	else:
		for q in [Vector3(-4.3,2.75,-1.4),Vector3(-0.3,2.8,-1.8),Vector3(-0.3,5.6,-1.1)]:
			room.call("_lamp",q-Vector3(source_center.x,0,source_center.y),Color("#ffd0a1"),1.15,5.2)

func activate(room: Node3D,index: int,stair_arrival: bool) -> bool:
	if not ready or index<0 or index>=grids.size(): return false
	var g: Dictionary=grids[index]
	var q: Vector2=g.stair if stair_arrival or index==1 else g.entry
	var h: int=GRID.height(g,q)
	if h==GRID.VOID: return false
	var p: Vector2=q-source_center
	floor_index=index
	room.set("floor_index",index)
	room.set("half",Vector2(float(room.get("room_source").w),float(room.get("room_source").d))*0.5)
	room.set("spawn_point",Vector3(p.x,float(h)/100.0+0.02,p.y))
	var plan: Dictionary=room.get("source_plans")[index].duplicate(true)
	plan["spawn"]={"x":p.x,"z":p.y}
	var stair: Vector2=g.stair-source_center
	plan["spots"]=[{"x":stair.x,"z":stair.y,"label":"Ascend stairs" if index==0 else "Descend stairs","action":"floor","target":1-index}]
	room.set("plan",plan)
	exit_label.visible=index==0
	for k in range(landing_labels.size()): landing_labels[k].visible=k==index
	view_key=-1
	return true

func walkable(local: Vector2) -> bool:
	return ready and GRID.height(grids[floor_index],local+source_center)!=GRID.VOID

func floor_y(local: Vector2) -> float:
	if not ready: return NAN
	var h: int=GRID.height(grids[floor_index],local+source_center)
	return float(h)/100.0+0.02 if h!=GRID.VOID else NAN

func step_allowed(a: Vector2,b: Vector2) -> bool:
	return ready and GRID.allowed_step(grids[floor_index],a+source_center,b+source_center)

func stair_near(local: Vector2,target: int) -> bool:
	return ready and target==1-floor_index and walkable(local) and (local+source_center).distance_to(grids[floor_index].stair)<=0.85

func presentation(first_person: bool) -> void:
	var key: int=floor_index*2+int(first_person)
	if key==view_key: return
	view_key=key
	# Only inactive overhead storeys are removed from third-person view.
	# The original walls of the occupied floor and its threshold remain solid.
	for node in roof_nodes:
		if is_instance_valid(node): node.visible=first_person
	for node in upper_nodes:
		if is_instance_valid(node): node.visible=first_person or floor_index==1
	for node in upper_furniture:
		if is_instance_valid(node): node.visible=first_person or floor_index==1

func camera(room: Node3D,target_world: Vector3,desired_world: Vector3) -> Vector3:
	var t: Vector3=room.to_local(target_world)
	var d: Vector3=room.to_local(desired_world)
	var start:=Vector2(t.x,t.z)
	var delta:=Vector2(d.x-t.x,d.z-t.z)
	delta=delta.limit_length(3.0)
	var pos: Vector2=start
	var n: int=maxi(1,ceili(delta.length()/0.15))
	for j in range(1,n+1):
		var q: Vector2=start+delta*float(j)/n
		if not step_allowed(pos,q): break
		pos=q
	if pos.distance_squared_to(start)<0.0025:
		for off in [Vector2(0.12,0),Vector2(-0.12,0),Vector2(0,0.12),Vector2(0,-0.12)]:
			if step_allowed(start,start+off):
				pos=start+off
				break
		if pos.distance_squared_to(start)<0.0001: pos=start+Vector2(0.015,0)
	var y: float=t.y+clampf(d.y-t.y,3.15,4.2)
	return room.to_global(Vector3(pos.x,y,pos.y))

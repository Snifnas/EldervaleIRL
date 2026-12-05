extends RefCounted
## AE7B: purpose-built masonry Collegium, assembled from selected original
## Pedram Ashoori masonry/floor components, Poly Haven doors, and HF2 roof.
## The source's skeleton, props, display floor sheet and unreviewed meshes
## are never added to the world. Solid relief panels are NOT open windows.
const A=preload("res://hf2_architecture_assets.gd")
const HD=preload("res://architecture_hd.gd")
const WALL_HEIGHT: float=3.45
const WALL_DEPTH: float=0.36
const PORTAL: float=1.42
const BAY="Plane002_01 - Default_0"
const RELIEF="Plane004_02 - Default_0"
const TILE="Plane003_03 - Default_0"
const INLAY="Plane010_08 - Default_0"

static func _part(root: Node3D,id: String,center: Vector3,size: Vector3,angle: float=0.0) -> bool:
	var mesh: ArrayMesh=A.source("stone_hall_kit",id)
	var node: MeshInstance3D=A.fitted(mesh,AABB(center-size*0.5,size),angle)
	if node==null: return false
	node.name="AE7B_Masonry"
	node.set_meta("ae7b_source_part",id)
	root.add_child(node,true)
	return true

static func _stone_lintel(root: Node3D,center: Vector3,size: Vector3) -> bool:
	var mat: Material=HD.surface_material("stone_wall",Color("#817a70"),0.93)
	if mat==null: return false
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	node.position=center
	node.name="AE7B_StructuralLintel"
	root.add_child(node)
	return true

# Separate side groups serve both the outdoor shell and the isolated cutaway.
# Inner surfaces and relief use the same actual source modules, not painted
# cubes with unrelated facade texture.
static func walls(root: Node3D,w: float,d: float) -> Array[Node3D]:
	var groups: Array[Node3D]=[]
	if w<5.5 or d<4.2: return groups
	for side in range(4):
		var group:=Node3D.new()
		group.name=["NorthMasonry","SouthEntrance","WestMasonry","EastMasonry"][side]
		root.add_child(group)
		groups.append(group)
		var along_x: bool=side<2
		var length: float=w if along_x else d
		group.position=Vector3(0,0,(-1.0 if side==0 else 1.0)*(d-WALL_DEPTH)*0.5) if along_x else Vector3((-1.0 if side==2 else 1.0)*(w-WALL_DEPTH)*0.5,0,0)
		group.rotation.y=0.0 if side==1 else PI if side==0 else -PI*0.5 if side==2 else PI*0.5
		if side==1:
			var width: float=(length-PORTAL)*0.5
			for sign_value in [-1.0,1.0]:
				if not _part(group,RELIEF,Vector3(float(sign_value)*(PORTAL+width)*0.5,WALL_HEIGHT*0.5,0),Vector3(width,WALL_HEIGHT,WALL_DEPTH)): return []
			if not _stone_lintel(group,Vector3(0,(WALL_HEIGHT+2.35)*0.5,0),Vector3(PORTAL,WALL_HEIGHT-2.35,WALL_DEPTH)): return []
			var frame: MeshInstance3D=A.fitted(A.source("castle_door","large_castle_door_frame"),AABB(Vector3(-0.77,0,-0.23),Vector3(1.54,2.38,0.46)))
			if frame==null: return []
			var exit_group:=Node3D.new()
			exit_group.name="IV1_AuthoredExit"
			group.add_child(exit_group)
			exit_group.add_child(frame)
			for index in range(2):
				var id: String="large_castle_door_left" if index==0 else "large_castle_door_right"
				var leaf: MeshInstance3D=A.fitted(A.source("castle_door",id),AABB(Vector3(-0.68+0.68*index,0.03,0.10),Vector3(0.68,2.25,0.13)))
				if leaf==null: return []
				leaf.name="IV1_ArtistDoorLeaf_"+str(index)
				exit_group.add_child(leaf)
		else:
			var bays: int=3 if along_x else 2
			var width: float=(length- (WALL_DEPTH if not along_x else 0.0))/bays
			for bay in range(bays):
				var x: float=(float(bay)+0.5-float(bays)*0.5)*width
				if not _part(group,BAY if bay%2==0 else RELIEF,Vector3(x,WALL_HEIGHT*0.5,0),Vector3(width,WALL_HEIGHT,WALL_DEPTH)): return []
	return groups

static func shell(w: float,d: float) -> Node3D:
	var root:=Node3D.new()
	root.name="AE7B_StoneCollegium"
	if walls(root,w,d).size()!=4:
		root.free()
		return null
	# Original coherent roof/gable/frame kit. Full height, no timber lower
	# storey, so this is a high-ceiling institutional hall rather than a house.
	var upper: ArrayMesh=A.source("medium_housemediumwallsupper2brick")
	if upper==null:
		root.free()
		return null
	var box:=AABB(Vector3(-w*0.525,WALL_HEIGHT-0.035,-d*0.525),Vector3(w*1.05,2.05,d*1.05))
	for id in ["medium_housemediumwallsupper2brick","medium_housemediumroof2","medium_housemediumroofframe2","medium_housemediumbeamsupper2"]:
		var part: MeshInstance3D=A.relative(A.source(id),upper.get_aabb(),box)
		if part==null:
			root.free()
			return null
		part.name="AE7B_ArtistRoof"
		root.add_child(part,true)
	root.set_meta("hf2_artist_shell",true)
	root.set_meta("hf2_wall_source","ae7b:stone_hall_kit")
	root.set_meta("hf2_wall_height",WALL_HEIGHT)
	root.set_meta("hf2_entry_centered",true)
	root.set_meta("ae7b_masonry",true)
	return root

# The source floor mesh is authored in XY; rotate it to XZ and keep its
# original UVs. Four repeated pieces limit texture stretch, with a different
# central source material at the far end of the reading room.
static func floor_panel(id: String,center: Vector3,width: float,depth: float,ceiling: bool=false) -> MeshInstance3D:
	var mesh: ArrayMesh=A.source("stone_hall_kit",id)
	if mesh==null: return null
	var turn:=Basis(Vector3.RIGHT,-PI*0.5)
	var box: AABB=Transform3D(turn,Vector3.ZERO)*mesh.get_aabb()
	if box.size.x<0.001 or box.size.z<0.001: return null
	var scale_value:=Vector3(width/box.size.x,1.0,depth/box.size.z)
	var basis: Basis=turn.scaled(scale_value)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(basis,center-basis*mesh.get_aabb().get_center())
	node.name="AE7B_ArtistTile"
	node.set_meta("ae7b_source_part",id)
	if ceiling: node.name="AE7B_ArtistCeiling"
	return node

static func interior_shell(room: Node3D,half: Vector2) -> bool:
	# The interior is an isolated scaled-to-exterior ground level with a
	# real central aisle and no fictional upstairs. Keep solid wall margins.
	var groups: Array[Node3D]=walls(room,half.x*2.0,half.y*2.0)
	if groups.size()!=4: return false
	var existing: Array=room.get("wall_groups")
	existing.assign(groups)
	for z in [-1.0,1.0]:
		for x in [-1.0,1.0]:
			var panel: MeshInstance3D=floor_panel(INLAY if z<0.0 else TILE,Vector3(float(x)*half.x*0.5,0.0,float(z)*half.y*0.5),half.x,half.y)
			if panel==null: return false
			room.add_child(panel,true)
	# Ceiling is a separate technical architectural plane with photographic
	# stone material. It is hidden in third person by the existing cutaway.
	var stone: Material=HD.surface_material("stone_wall",Color("#736e65"),0.95)
	if stone==null: return false
	var ceiling: MeshInstance3D=room.call("_box",room,Vector3(0,WALL_HEIGHT+0.05,0),Vector3(half.x*2.0,0.12,half.y*2.0),stone)
	ceiling.hide()
	room.set("frontier_ceiling",ceiling)
	room.get("cutaway_nodes").append(ceiling)
	room.set_meta("ae7b_masonry_interior",true)
	return true

extends Node3D
# Separate, walkable indoor spaces. Deliberately isolated from cloud writes.
const ART=preload("res://world_art.gd")
var room_title: String=""
var spawn_point: Vector3=Vector3(0,0.02,2.4)
var half: Vector2=Vector2(4.5,3.8)
var furniture: Array[Rect2]=[]
var wall_groups: Array[Node3D]=[]
var wood: Material
var plaster: Material
var stone: Material
var floor_mat: Material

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

func _walls() -> void:
	for i in range(4):
		var group:=Node3D.new()
		add_child(group)
		wall_groups.append(group)
		var along_x: bool=i<2
		var length: float=half.x*2.0 if along_x else half.y*2.0
		group.position=Vector3(0,0,-half.y if i==0 else half.y) if along_x else Vector3(-half.x if i==2 else half.x,0,0)
		if not along_x: group.rotation.y=PI/2.0
		_box(group,Vector3(0,0.22,0),Vector3(length,0.44,0.22),stone)
		_box(group,Vector3(0,1.65,0),Vector3(length,2.45,0.20),plaster)
		_box(group,Vector3(0,2.92,0),Vector3(length,0.16,0.27),wood)
		for j in range(5):
			var x: float=-length*0.5+length*float(j)/4.0
			_box(group,Vector3(x,1.63,0),Vector3(0.16,2.54,0.29),wood)
		# Interior timber frame braces on each wall.
		for j in [-1,1]:
			var brace:=_box(group,Vector3(float(j)*length*0.25,2.43,0),Vector3(length*0.23,0.11,0.28),wood)
			brace.rotation.z=float(j)*0.43
	# Keep a low outline when a wall is cut away to preserve room readability.
	for i in [-1,1]:
		_box(self,Vector3(float(i)*half.x,0.05,0),Vector3(0.12,0.10,half.y*2.0),wood)
		_box(self,Vector3(0,0.05,float(i)*half.y),Vector3(half.x*2.0,0.10,0.12),wood)

func _lamp(p: Vector3,color: Color,energy: float,radius: float) -> void:
	var l:=OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=color
	l.light_energy=energy
	l.omni_range=radius
	l.shadow_enabled=false

func _prop(id: String,p: Vector3,width: float,angle: float,block: bool=true) -> Node3D:
	var node: Node3D=ART.place(self,id,p,width,angle,Color.WHITE)
	if block:
		var size: Vector2=Vector2.ONE*(width+0.28)
		furniture.append(Rect2(Vector2(p.x,p.z)-size*0.5,size))
	return node

func _hearth(p: Vector3) -> void:
	_prop("Fireplace",p,1.75,0)
	_prop("Bonfire_Lit",p+Vector3(0,0.12,0.25),0.60,0,false)
	_lamp(p+Vector3(0,0.8,0.45),Color("#ff9d47"),2.4,5.0)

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
	if absf(p.x)>half.x-0.38 or absf(p.y)>half.y-0.38: return false
	for rect in furniture:
		if rect.has_point(p): return false
	return true

func update_cutaway(world_camera: Vector3) -> void:
	var p: Vector3=to_local(world_camera)
	if wall_groups.size()!=4: return
	wall_groups[0].visible=p.z>=-0.1
	wall_groups[1].visible=p.z<=0.1
	wall_groups[2].visible=p.x>=-0.1
	wall_groups[3].visible=p.x<=0.1

func _study() -> void:
	_prop("Bookshelf",Vector3(-2.8,0,-2.5),1.6,0)
	_prop("Bookshelf",Vector3(2.8,0,-2.5),1.6,0)
	_table(Vector3(0,0,-0.5))
	_prop("Parchment",Vector3(-0.2,0.78,-0.55),0.38,0.4,false)
	_prop("Carpet_1",Vector3(0,0.01,1.6),2.1,0,false)
	_hearth(Vector3(-3.3,0,1.0))

extends Node3D
# Small bespoke carved trade signs, anchored to existing building facades.
# No collision, map/quest changes or new entrances. Both faces are readable.
const HD=preload("res://architecture_hd.gd")
const DESIGNS={
	"original-0":["KITCHEN","hearth","#b77742"],
	"original-1":["CLOTHIER","shield","#775a87"],
	"original-4":["TOOLSMITH","shield","#a48654"],
	"original-5":["SMITHY","hearth","#a05b3e"],
	"craft":["OAK & IRON","shield","#71835d"],
	"healer":["WILLOW","arch","#759985"],
	"paper-theatre":["MOONPAPER","arch","#77749a"],
	"clockwork":["COG & LANTERN","octagon","#b99558"],
	"oddments":["ODDMENTS","octagon","#927554"],
	"deadletters":["DEAD LETTERS","shield","#72677a"],
	"brass-ear":["BRASS EAR","arch","#b08a51"],
	"map-folly":["CARTOGRAPHER","octagon","#748b87"],
	"fox-fig":["FOX & FIG","hearth","#a66946"],
	"detective":["CROOKED LANTERN","shield","#6b787c"],
	"pantry-lab":["SALT & EMBER","octagon","#b7785b"],
	"star-watch":["STARFALL","arch","#667ea2"],
	"salvage":["RAG & RIVET","shield","#8c7557"],
	"original-13":["BRICKWRIGHT","hearth","#ab704e"],
	"original-12":["FOOD MERCHANT","octagon","#aa8454"],
	"market":["COPPERLEAF","shield","#a67c49"],
	"mill":["GOLDEN SICKLE","hearth","#b9a057"],
	"woodcarve":["WHISPERBARK","arch","#6f8955"],
	"pottery":["SALT & CLAY","octagon","#b38066"],
	"herb":["MOONREED","arch","#70876d"],
	"clock":["CLOCKWORK","octagon","#9da3a0"],
	"amberart":["AUTUMNLEAF","shield","#b68046"],
	"grow":["SUNROOT","arch","#9d995e"],
	"sea":["TIDEMARK","octagon","#64898e"],
	"frost":["ASTRAL","arch","#8eabc0"],
	"crownlab":["PRISM","octagon","#829cb9"],
	"verdantgarden":["EMERALD","arch","#668c60"]
}
var signs: Array[Node3D]=[]
var focus:=Vector2(INF,INF)
static func contour(kind: String) -> PackedVector2Array:
	match kind:
		"shield": return PackedVector2Array([Vector2(-0.49,0.27),Vector2(-0.29,0.36),Vector2(0.29,0.36),Vector2(0.49,0.27),Vector2(0.45,-0.13),Vector2(0,-0.36),Vector2(-0.45,-0.13)])
		"arch": return PackedVector2Array([Vector2(-0.49,-0.28),Vector2(-0.49,0.09),Vector2(-0.35,0.26),Vector2(0,0.36),Vector2(0.35,0.26),Vector2(0.49,0.09),Vector2(0.49,-0.28)])
		"hearth": return PackedVector2Array([Vector2(-0.50,-0.23),Vector2(-0.50,0.17),Vector2(-0.33,0.31),Vector2(0.33,0.31),Vector2(0.50,0.17),Vector2(0.50,-0.23),Vector2(0.33,-0.32),Vector2(-0.33,-0.32)])
		_: return PackedVector2Array([Vector2(-0.50,-0.16),Vector2(-0.33,-0.32),Vector2(0.33,-0.32),Vector2(0.50,-0.16),Vector2(0.50,0.16),Vector2(0.33,0.32),Vector2(-0.33,0.32),Vector2(-0.50,0.16)])

static func _face(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	for point in [a,b,c]:
		tool.set_uv(Vector2(point.x,point.y)+Vector2(0.5,0.5))
		tool.add_vertex(point)

static func plaque(kind: String,scale_factor: float=1.0,depth: float=0.075) -> ArrayMesh:
	var points: PackedVector2Array=contour(kind)
	var indices: PackedInt32Array=Geometry2D.triangulate_polygon(points)
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,indices.size(),3):
		var a: Vector2=points[indices[i]]*scale_factor
		var b: Vector2=points[indices[i+1]]*scale_factor
		var c: Vector2=points[indices[i+2]]*scale_factor
		_face(s,Vector3(a.x,a.y,depth),Vector3(c.x,c.y,depth),Vector3(b.x,b.y,depth))
		_face(s,Vector3(a.x,a.y,-depth),Vector3(b.x,b.y,-depth),Vector3(c.x,c.y,-depth))
	for i in range(points.size()):
		var a: Vector2=points[i]*scale_factor
		var b: Vector2=points[(i+1)%points.size()]*scale_factor
		var ap:=Vector3(a.x,a.y,depth)
		var bp:=Vector3(b.x,b.y,depth)
		var an:=Vector3(a.x,a.y,-depth)
		var bn:=Vector3(b.x,b.y,-depth)
		# Consistent clockwise facing on the perimeter for either contour winding.
		if Geometry2D.is_polygon_clockwise(points):
			_face(s,ap,an,bp)
			_face(s,bp,an,bn)
		else:
			_face(s,ap,bp,an)
			_face(s,bp,bn,an)
	s.generate_normals()
	return s.commit()

func _material(id: String,color: Color,metal: bool=false) -> Material:
	var m: Material=HD.surface_material(id,color,0.48 if metal else 0.8)
	if m!=null: return m
	var fallback:=StandardMaterial3D.new()
	fallback.albedo_color=color
	fallback.metallic=0.5 if metal else 0.0
	fallback.roughness=0.65
	return fallback

func _mesh(parent: Node3D,shape: Mesh,material: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.material_override=material
	parent.add_child(node)
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return node

func _rod(parent: Node3D,a: Vector3,b: Vector3,r: float,mat: Material) -> void:
	var shape:=CylinderMesh.new()
	shape.top_radius=r
	shape.bottom_radius=r
	shape.height=a.distance_to(b)
	shape.radial_segments=12
	var mesh:=_mesh(parent,shape,mat,(a+b)*0.5)
	mesh.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func build(source: Node3D,rooms: Array) -> void:
	for room in rooms:
		var id: String=str(room.get("id",""))
		if not DESIGNS.has(id) or float(room.get("w",0))<2.0: continue
		var design: Array=DESIGNS[id]
		var x: float=float(room["x"])
		var z: float=float(room["z"])
		var w: float=float(room["w"])
		var d: float=float(room["d"])
		var side: float=1.0 if float(room.get("door",1))>=0 else -1.0
		var building_y: float=float(source.call("height",x,z))
		var sign_root:=Node3D.new()
		sign_root.name="TradeSign_"+id.replace("-","_")
		add_child(sign_root)
		sign_root.position=Vector3(x+w*0.32,building_y+(1.75 if w<3.0 else 2.10),z+side*(d*0.5+(0.26 if w<3.0 else 0.38)))
		sign_root.rotation.y=side*PI*0.5
		sign_root.scale=Vector3.ONE*(0.56 if w<3.0 else 0.78)
		var iron: Material=_material("iron",Color("#6c6250"),true)
		var wood: Material=_material("timber",Color("#695039"))
		var inset:=StandardMaterial3D.new()
		inset.albedo_color=Color(design[2]).darkened(0.22)
		inset.roughness=0.76
		_mesh(sign_root,plaque(str(design[1]),1.0,0.075),wood)
		_mesh(sign_root,plaque(str(design[1]),0.86,0.083),inset)
		_rod(sign_root,Vector3(-0.96,0.53,0),Vector3(0.49,0.53,0),0.025,iron)
		_rod(sign_root,Vector3(0.29,0.53,0),Vector3(0.29,0.29,0),0.013,iron)
		_rod(sign_root,Vector3(-0.29,0.53,0),Vector3(-0.29,0.29,0),0.013,iron)
		_rod(sign_root,Vector3(0.22,0.53,0),Vector3(0.56,0.81,0),0.016,iron)
		for face in [-1,1]:
			var label:=Label3D.new()
			label.text=str(design[0])
			label.font_size=42
			label.pixel_size=0.0032
			label.modulate=Color("#f1dab0")
			label.outline_size=3
			label.outline_modulate=Color("#33271b")
			label.position=Vector3(0,0.015,float(face)*0.087)
			label.rotation.y=PI if face<0 else 0.0
			sign_root.add_child(label)
		signs.append(sign_root)
		sign_root.hide()

func update_focus(p: Vector2) -> void:
	if focus.is_finite() and focus.distance_to(p)<1.5: return
	focus=p
	for sign in signs:
		sign.visible=p.distance_to(Vector2(sign.position.x,sign.position.z))<30.0

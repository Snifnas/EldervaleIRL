extends Node3D
# Live native counterparts of the source world's animated architectural details.
var world: Node3D
var focus:=Vector2.ZERO
var gates: Array=[]
var restoration_nodes: Array=[]
const LORE=preload("res://lore_rules.gd")
var animated: Array=[]
var elapsed: float=0.0
var mats: Dictionary={}
var lantern_positions: Array[Vector3]=[]
var lantern_pool: Array[OmniLight3D]=[]
var lamp_clock: float=0.5
var last_lamp_focus:=Vector2(9999,9999)
var lamp_selection: Array[Vector3]=[]

func _mat(c: String) -> StandardMaterial3D:
	if not mats.has(c):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(c)
		m.roughness=0.83
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if c=="#b3c9c1": m.metallic=0.15
		if c=="#b0aaa080":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[c]=m
	return mats[c]

func _mesh(parent: Node3D,shape: Mesh,p: Vector3,mat: Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=mat
	parent.add_child(n)
	n.position=p
	return n

func _box(parent: Node3D,p: Vector3,size: Vector3,c: String) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	return _mesh(parent,m,p,_mat(c))

func _beam(parent: Node3D,a: Vector3,b: Vector3,width: float,c: String) -> MeshInstance3D:
	var n:=_box(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),c)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n

func _sphere(parent: Node3D,p: Vector3,r: float,c: String) -> MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=r
	m.height=r*2
	m.radial_segments=8
	m.rings=4
	return _mesh(parent,m,p,_mat(c))

func _root(x: float,y: float,z: float) -> Node3D:
	var n:=Node3D.new()
	add_child(n)
	n.position=Vector3(x,y,z)
	return n

func build(source: Node3D,data: Dictionary) -> void:
	world=source
	for g in data.get("accessGates",[]):
		var x: float=g[1]
		var z: float=g[2]
		var n:=_root(x,float(world.call("height",x,z)),z)
		n.rotation.y=-float(g[3])
		var length: float=2.04*float(data["scale"])
		for y in [0.46,1.02]: _box(n,Vector3(0,y,0),Vector3(length,0.13,0.14),"#745633")
		_beam(n,Vector3(-length*0.47,0.43,0),Vector3(length*0.47,1.03,0),0.09,"#947044")
		_beam(n,Vector3(length*0.47,0.43,0),Vector3(-length*0.47,1.03,0),0.09,"#947044")
		_box(n,Vector3(0,0.80,0),Vector3(0.24,0.19,0.24),"#514f45")
		gates.append({"id":str(g[0]),"node":n})
	for f in data.get("fountains",[]):
		var n:=_root(f["x"],f["y"],f["z"])
		var pool:=ShaderMaterial.new()
		pool.shader=preload("res://fountain.gdshader")
		for pair in [[0.303,float(f["r"])*0.925],[0.969,0.458]]:
			var disc:=CylinderMesh.new()
			disc.top_radius=pair[1]
			disc.bottom_radius=pair[1]
			disc.height=0.004
			disc.radial_segments=48
			_mesh(n,disc,Vector3(0,pair[0],0),pool)
		var drops: Array=[]
		for i in range(16): drops.append(_sphere(n,Vector3.ZERO,0.015,"#b3c9c1"))
		animated.append({"kind":"fountain","node":n,"parts":drops})
	for s in data.get("artisanSites",[]):
		var factor: float=float(data["scale"]) if s.get("pre",false) else 1.0
		var n:=_root(float(s["x"])*factor,float(s["y"]),float(s["z"])*factor)
		var kind: String=s["kind"]
		var size: float=float(s.get("s",1.0))
		n.scale=Vector3.ONE*size
		var pieces: Array=[]
		match kind:
			"awning":
				var width: float=s["w"]
				for i in range(8):
					var strip:=_root_local(n,Vector3(-width*0.49+(i+0.5)*width/8.0,float(s["roof"])-0.13,float(s["d"])*0.48+0.075))
					_box(strip,Vector3(0,-0.07,0),Vector3(width/8.0,0.14,0.016),str(s["col"]) if i%2 else "#d6c6a2")
					pieces.append(strip)
			"orrery":
				for i in range(3): pieces.append(_sphere(n,Vector3.ZERO,0.054,["#86a9af","#b97c5b","#9ca66f"][i]))
			"clock":
				for i in range(2):
					var arm:=_root_local(n,Vector3(0,1.98,0.31+i*0.003))
					_box(arm,Vector3(0,0.10 if i==0 else 0.075,0),Vector3(0.024,0.21 if i==0 else 0.15,0.02),"#4f4a3c")
					pieces.append(arm)
				var pendulum:=_root_local(n,Vector3(0,1.24,0.28))
				_box(pendulum,Vector3(0,-0.36,0),Vector3(0.02,0.72,0.015),"#b6a06b")
				_sphere(pendulum,Vector3(0,-0.72,0),0.06,"#baa06a")
				pieces.append(pendulum)
			"vane":
				var vane:=_root_local(n,Vector3(0,1.68,0))
				_box(vane,Vector3(0.04,0,0),Vector3(0.28,0.035,0.045),"#94744f")
				_sphere(vane,Vector3(-0.02,0.055,0),0.06,"#c0aa76")
				pieces.append(vane)
			"kite":
				for i in range(5): pieces.append(_box(n,Vector3(0,1.11-float(i+1)*0.105,float(i+1)*0.035),Vector3(0.11,0.05,0.015),"#a67257" if i%2 else "#6d8b8a"))
		if not pieces.is_empty(): animated.append({"kind":kind,"node":n,"parts":pieces})
	for a in data.get("artisanBunting",[]):
		var ax: float=a["ax"]
		var bx: float=a["bx"]
		var n:=_root(ax,0,a["z"])
		var pieces: Array=[]
		for i in range(12):
			var u: float=float(i)/12
			var v: float=float(i+1)/12
			var p:=Vector3((bx-ax)*u,lerpf(a["ay"],a["by"],u)-0.13*sin(u*PI),0)
			var q:=Vector3((bx-ax)*v,lerpf(a["ay"],a["by"],v)-0.13*sin(v*PI),0)
			_beam(n,p,q,0.014,"#a48e65")
			if i%2==0:
				var flag:=_root_local(n,(p+q)*0.5)
				var surface:=SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				surface.add_vertex(Vector3(-0.075,0,0))
				surface.add_vertex(Vector3(0.075,0,0))
				surface.add_vertex(Vector3(0,-0.20,0))
				surface.generate_normals()
				_mesh(flag,surface.commit(),Vector3.ZERO,_mat(["#ab735b","#7b9185","#d0b779"][i%3]))
				pieces.append(flag)
		animated.append({"kind":"bunting","node":n,"parts":pieces})
	for ch in data.get("chimneys",[]):
		var n:=_root(ch["x"],ch["y"],ch["z"])
		var pieces: Array=[]
		for i in range(4):
			var puff:=_sphere(n,Vector3.ZERO,0.12,"#b0aaa080")
			puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pieces.append(puff)
		animated.append({"kind":"smoke","node":n,"parts":pieces})
	for lamp in data.get("lanterns",[]):
		if not lamp is Dictionary or not lamp.has("x") or not lamp.has("y") or not lamp.has("z"): continue
		var point:=Vector3(float(lamp["x"]),float(lamp["y"]),float(lamp["z"]))
		if point.is_finite(): lantern_positions.append(point)
	for i in range(8):
		var light:=OmniLight3D.new()
		light.light_color=Color("#ffd095")
		light.light_energy=0.0
		light.omni_range=6.8
		light.omni_attenuation=1.45
		light.light_volumetric_fog_energy=0.35
		light.shadow_enabled=false
		light.hide()
		add_child(light)
		lantern_pool.append(light)
	refresh_gates()
	_build_restorations()

func _root_local(parent: Node3D,p: Vector3) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n

func refresh_gates() -> void:
	for g in gates: g["node"].visible=not bool(world.call("unlocked",g["id"]))

func _build_restorations() -> void:
	var c: Dictionary=world.get("gameplay_catalog")
	for item in c.get("lore",{}).get("restorations",[]):
		var raw: Array=item.get("vertices",[])
		if raw.is_empty() or raw.size()%18!=0: continue
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,raw.size(),18):
			for j in [0,12,6]:
				surface.set_color(Color(float(raw[i+j+3]),float(raw[i+j+4]),float(raw[i+j+5])))
				surface.add_vertex(Vector3(float(raw[i+j]),float(raw[i+j+1]),float(raw[i+j+2])))
		surface.generate_normals()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=0.88
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var n:=_mesh(self,surface.commit(),Vector3.ZERO,mat)
		n.visible=false
		restoration_nodes.append({"gate":item["gate"],"final":item["final"],"point":Vector2(item["x"],item["z"]),"node":n})

func refresh_restorations() -> void:
	var c: Dictionary=world.get("gameplay_catalog")
	var s: Dictionary=world.get("state")
	var ending: bool=not LORE.ending(s).is_empty()
	for item in restoration_nodes:
		var eligible: bool=LORE.resolved(c,s,item["gate"]) and (item["gate"]!="alderwick" or item["final"]==ending)
		item["eligible"]=eligible
		item["node"].visible=eligible and focus.distance_to(item["point"])<24

func set_focus(p: Vector2) -> void:
	focus=p
	for item in restoration_nodes:
		item["node"].visible=item.get("eligible",false) and focus.distance_to(item["point"])<24

func _update_lanterns(delta: float,day: float,quality: String,inside: bool,reduce: bool) -> void:
	var night: float=clampf((0.72-day)/0.55,0.0,1.0)
	if inside or night<0.02:
		for light in lantern_pool: light.hide()
		return
	lamp_clock+=delta
	if lamp_clock>=0.5 or last_lamp_focus.distance_to(focus)>2.0:
		lamp_clock=0.0
		last_lamp_focus=focus
		lamp_selection.clear()
		for position in lantern_positions:
			if focus.distance_to(Vector2(position.x,position.z))<22.0: lamp_selection.append(position)
		lamp_selection.sort_custom(func(a: Vector3,b: Vector3): return focus.distance_squared_to(Vector2(a.x,a.z))<focus.distance_squared_to(Vector2(b.x,b.z)))
	var limit: int=2 if quality=="classic" else 4 if quality=="balanced" else 8
	for i in range(lantern_pool.size()):
		var light: OmniLight3D=lantern_pool[i]
		var active: bool=i<limit and i<lamp_selection.size()
		light.visible=active
		if not active: continue
		light.position=lamp_selection[i]
		light.light_energy=night*(1.35+(0.055*sin(elapsed*3.2+i*2.7)+0.025*sin(elapsed*7.7+i) if not reduce else 0.0))
		light.shadow_enabled=i<(2 if quality=="cinematic" else 1) and quality in ["ultra","cinematic"]

func _process(delta: float) -> void:
	var day: float=1.0
	var quality: String="high"
	var reduced: bool=false
	var inside: bool=false
	var wind:=Vector2(0.35,0.12)
	var landscape: Node=world.get_parent() if is_instance_valid(world) else null
	if is_instance_valid(landscape) and landscape.get("atmosphere")!=null:
		var climate: Node=landscape.get("atmosphere")
		day=float(climate.get("daylight"))
		quality=str(climate.get("profile"))
		reduced=bool(climate.get("reduced_motion"))
		inside=is_instance_valid(landscape.get("room"))
		wind=climate.get("wind_vector")
	if not reduced: elapsed+=delta
	_update_lanterns(delta,day,quality,inside,reduced)
	for a in animated:
		var n: Node3D=a["node"]
		n.visible=Vector2(n.position.x,n.position.z).distance_to(focus)<24.0
		if not n.visible: continue
		var pieces: Array=a["parts"]
		match str(a["kind"]):
			"fountain":
				for i in range(pieces.size()):
					var f: float=fposmod(elapsed*0.73+float(i)/16,1.0)
					var angle: float=float(i%6)*TAU/6
					var r: float=0.065+0.34*f
					pieces[i].position=Vector3(cos(angle)*r,1.32+0.33*f-0.695*f*f,sin(angle)*r)
			"awning","bunting":
				for i in range(pieces.size()): pieces[i].rotation.x=(0.08+minf(wind.length(),2.0)*0.26)*sin(elapsed*2.6+i*0.6)
			"orrery":
				for i in range(pieces.size()):
					var r: float=0.27+i*0.105
					var t: float=elapsed*(0.65-i*0.14)+i*2.1
					var tilt: float=i*0.55-0.55
					pieces[i].position=Vector3(r*cos(t),1.13+r*sin(t)*sin(tilt),r*sin(t)*cos(tilt))
			"clock":
				pieces[0].rotation.z=-elapsed*0.13
				pieces[1].rotation.z=-elapsed*0.13/12
				pieces[2].rotation.z=0.13*sin(elapsed*1.65)
			"vane": pieces[0].rotation.y=elapsed*0.32+sin(elapsed*0.8)*0.25
			"kite":
				for i in range(pieces.size()): pieces[i].position.x=sin(float(i+1)*0.62+elapsed*2.0)*float(i+1)*0.052
			"smoke":
				for i in range(pieces.size()):
					var f: float=fposmod(elapsed*0.36+float(i)/4,1.0)
					pieces[i].position=Vector3(f*f*wind.x*1.4,0.035+f*1.1,f*f*wind.y*1.4)
					pieces[i].scale=Vector3.ONE*(0.36+f*0.94)

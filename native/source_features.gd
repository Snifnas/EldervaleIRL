extends Node3D
# Live native counterparts of the source world's animated architectural details.
var world: Node3D
var focus:=Vector2.ZERO
var gates: Array=[]
var restoration_nodes: Array=[]
const LORE=preload("res://lore_rules.gd")
const DETAIL=preload("res://feature_detail.gd")
var pool_material: ShaderMaterial
var pool_premium: ShaderMaterial
var jet_material: ShaderMaterial
const WATER_AAA=preload("res://aaa7_water.gd")
var fountain_sky: Dictionary={}
var fabric_materials: Array[ShaderMaterial]=[]
var water_drop_material: StandardMaterial3D
var visible_effects: int=0
var previous_effect_quality: String=""
const AAA8=preload("res://aaa8_atmosphere.gd")
const AAA9=preload("res://aaa9_lighting.gd")
var smoke_pool: Array[FogVolume]=[]
var smoke_anchors: Array[Node3D]=[]
var smoke_assignments: Dictionary={}
var smoke_clock: float=1.0
var smoke_focus:=Vector2(INF,INF)
var smoke_quality: String=""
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

func _fabric(parent: Node3D,width: float,height: float,tint: Color,triangle: bool=false) -> MeshInstance3D:
	var material: ShaderMaterial
	for existing in fabric_materials:
		if existing.get_shader_parameter("tint")==tint:
			material=existing
			break
	if material==null:
		material=DETAIL.fabric(tint).duplicate() as ShaderMaterial
		fabric_materials.append(material)
	var n:=_mesh(parent,DETAIL.cloth(width,height,triangle),Vector3.ZERO,material)
	n.extra_cull_margin=0.12
	return n

func build(source: Node3D,data: Dictionary) -> void:
	world=source
	pool_material=ShaderMaterial.new()
	pool_material.shader=preload("res://fountain.gdshader")
	pool_premium=ShaderMaterial.new()
	pool_premium.shader=preload("res://fountain_optics.gdshader")
	jet_material=ShaderMaterial.new()
	jet_material.shader=preload("res://fountain_jet.gdshader")
	jet_material.render_priority=1
	water_drop_material=StandardMaterial3D.new()
	water_drop_material.albedo_color=Color(0.74,0.84,0.86,0.30)
	water_drop_material.render_priority=2
	water_drop_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	water_drop_material.roughness=0.18
	water_drop_material.metallic=0.0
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
	var jet_mesh: ArrayMesh=WATER_AAA.jets()
	for f in data.get("fountains",[]):
		var n:=_root(f["x"],f["y"],f["z"])
		var basins: Array=[]
		for pair in [[0.303,float(f["r"])*0.925,0.18,float(f["r"])*0.76],[0.969,0.458,0.915,0.30]]:
			var disc:=CylinderMesh.new()
			disc.top_radius=pair[1]
			disc.bottom_radius=pair[1]
			disc.height=0.004
			disc.radial_segments=96
			var surface:=_mesh(n,disc,Vector3(0,pair[0],0),pool_material)
			surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var basin: ShaderMaterial=pool_material.duplicate() as ShaderMaterial
			var premium: ShaderMaterial=pool_premium.duplicate() as ShaderMaterial
			for mat in [basin,premium]: mat.set_shader_parameter("basin_radius",float(pair[1]))
			premium.set_shader_parameter("upper",float(pair[0])>0.5)
			surface.material_override=basin
			basins.append({"node":surface,"fallback":basin,"premium":premium})
			# The old flat coloured water disk was removed from the world chunk.
			# Supply a submerged stone floor within the original vessel profile.
			var bottom:=CylinderMesh.new()
			bottom.top_radius=float(pair[3])
			bottom.bottom_radius=float(pair[3])
			bottom.height=0.012
			bottom.radial_segments=64
			var stone: Material=preload("res://pbr_library.gd").material_for("stone_wall",Color("#a59d89"),Vector2(2,2))
			_mesh(n,bottom,Vector3(0,float(pair[2]),0),stone)
		var jets:=_mesh(n,jet_mesh,Vector3.ZERO,jet_material)
		jets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drops: Array=[]
		for i in range(24):
			var drop:=_mesh(n,DETAIL.droplet(),Vector3.ZERO,water_drop_material)
			drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drops.append(drop)
		animated.append({"kind":"fountain","node":n,"parts":drops,"basins":basins,"jets":jets})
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
					_fabric(strip,width/8.0,0.14,Color(str(s["col"])) if i%2 else Color("#d6c6a2"))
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
				_fabric(flag,0.15,0.20,Color(["#ab735b","#7b9185","#d0b779"][i%3]),true)
				pieces.append(flag)
		animated.append({"kind":"bunting","node":n,"parts":pieces})
	for ch in data.get("chimneys",[]):
		var n:=_root(ch["x"],ch["y"],ch["z"])
		var pieces: Array=[]
		for i in range(8):
			var puff:=Sprite3D.new()
			puff.texture=DETAIL.smoke()
			puff.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			puff.shaded=false
			puff.pixel_size=0.0065
			puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(puff)
			pieces.append(puff)
		animated.append({"kind":"smoke","node":n,"parts":pieces})
		smoke_anchors.append(n)
	if not smoke_anchors.is_empty() and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless":
		var noise: ImageTexture3D=AAA8.texture()
		if noise!=null:
			for i in range(AAA8.smoke_budget("cinematic")):
				var volume:=FogVolume.new()
				volume.name="AAA8ChimneyVolume"+str(i)
				volume.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
				volume.size=Vector3(5.2,2.9,5.2)
				var material:=ShaderMaterial.new()
				material.shader=preload("res://shaders/aaa8_chimney.gdshader")
				material.set_shader_parameter("density_tex",noise)
				volume.material=material
				add_child(volume)
				volume.hide()
				smoke_pool.append(volume)
	for lamp in data.get("lanterns",[]):
		if not lamp is Dictionary or not lamp.has("x") or not lamp.has("y") or not lamp.has("z"): continue
		var point:=Vector3(float(lamp["x"]),float(lamp["y"]),float(lamp["z"]))
		if point.is_finite(): lantern_positions.append(point)
	for i in range(8):
		var light:=OmniLight3D.new()
		light.light_color=Color("#ffd095")
		light.light_energy=0.0
		light.omni_range=6.8
		light.omni_attenuation=1.85
		light.shadow_bias=0.045
		light.shadow_normal_bias=0.36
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
	var shadows: int=int(AAA9.budget(quality)["lamp_shadows"])
	for i in range(lantern_pool.size()):
		var light: OmniLight3D=lantern_pool[i]
		var active: bool=i<limit and i<lamp_selection.size()
		light.visible=active
		if not active: continue
		light.position=lamp_selection[i]
		light.light_energy=night*(1.35+(0.055*sin(elapsed*3.2+i*2.7)+0.025*sin(elapsed*7.7+i) if not reduce else 0.0))
		light.shadow_enabled=i<shadows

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
		var effect: String=str(climate.get("effect_mode"))
		if effect not in ["fog","water"] and quality!="classic": quality="balanced"
		reduced=bool(climate.get("reduced_motion"))
		inside=is_instance_valid(landscape.get("room"))
		wind=climate.get("wind_vector")
		var source_mat: ShaderMaterial=world.get("transparent_water")
		if source_mat!=null:
			for key in ["sky_zenith","sky_horizon","sun_dir","cloud_cover"]: fountain_sky[key]=source_mat.get_shader_parameter(key)
	present_effects(delta,day,quality,inside,reduced,wind,str(landscape.get("atmosphere").get("effect_mode")) if is_instance_valid(landscape) and is_instance_valid(landscape.get("atmosphere")) else "off")

# Explicit arguments keep the weather/presentation contract independently testable.
func _present_smoke(delta: float,day: float,quality: String,inside: bool,reduced: bool,wind: Vector2) -> void:
	var budget: int=mini(smoke_pool.size(),AAA8.smoke_budget(quality))
	if inside or reduced or budget==0:
		for volume in smoke_pool: volume.hide()
		smoke_assignments.clear()
		smoke_clock=1.0
		return
	smoke_clock+=delta
	if smoke_clock>=0.35 or not smoke_focus.is_finite() or smoke_focus.distance_to(focus)>2.0 or smoke_quality!=quality:
		smoke_clock=0.0
		smoke_focus=focus
		smoke_quality=quality
		var ranked: Array=[]
		for anchor in smoke_anchors:
			if not is_instance_valid(anchor): continue
			var distance: float=Vector2(anchor.position.x,anchor.position.z).distance_to(focus)
			if distance>22.0: continue
			# Retain a selected source unless another is meaningfully closer.
			ranked.append({"anchor":anchor,"distance":distance-(1.4 if smoke_assignments.has(anchor) else 0.0)})
		ranked.sort_custom(func(a: Dictionary,b: Dictionary): return float(a["distance"])<float(b["distance"]))
		var previous: Dictionary=smoke_assignments.duplicate()
		smoke_assignments.clear()
		var occupied: Dictionary={}
		var selected: Array=ranked.slice(0,mini(budget,ranked.size()))
		# Retained sources keep their slot even if their distance ranking changes.
		for row in selected:
			var anchor: Node3D=row["anchor"]
			var slot: int=int(previous.get(anchor,-1))
			if slot>=0 and slot<smoke_pool.size() and not occupied.has(slot):
				smoke_assignments[anchor]=slot
				occupied[slot]=true
		for row in selected:
			var anchor: Node3D=row["anchor"]
			if smoke_assignments.has(anchor): continue
			for i in range(smoke_pool.size()):
				if occupied.has(i): continue
				smoke_assignments[anchor]=i
				occupied[i]=true
				break
		for i in range(smoke_pool.size()):
			if not occupied.has(i): smoke_pool[i].hide()
		for anchor in smoke_assignments:
			var volume: FogVolume=smoke_pool[int(smoke_assignments[anchor])]
			volume.global_position=anchor.global_position+Vector3.UP*1.4
			volume.show()
	var flow: Vector2=wind.limit_length(1.7)
	for volume in smoke_pool:
		if not volume.visible: continue
		var material: ShaderMaterial=volume.material
		material.set_shader_parameter("clock",elapsed)
		material.set_shader_parameter("wind",flow)
		material.set_shader_parameter("tint",Color("#b9b6ad").lerp(Color("#84919f"),1.0-day))

func present_effects(delta: float,day: float,quality: String,inside: bool,reduced: bool,wind: Vector2,effect: String="off") -> void:
	if pool_material==null: return
	if not reduced: elapsed+=maxf(0.0,delta)
	_update_lanterns(delta,day,quality,inside,reduced)
	_present_smoke(delta,day,quality if effect=="fog" else "balanced",inside,reduced,wind)
	jet_material.set_shader_parameter("clock",elapsed)
	jet_material.set_shader_parameter("motion",0.0 if reduced else 1.0)
	jet_material.set_shader_parameter("daylight",day)
	var premium_enabled: bool=effect=="water" and quality in ["high","ultra","cinematic"] and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	for entry in animated:
		if entry["kind"]!="fountain": continue
		for pair in entry["basins"]:
			var basin: ShaderMaterial=pair["premium"] if premium_enabled else pair["fallback"]
			if pair["node"].material_override!=basin: pair["node"].material_override=basin
			basin.set_shader_parameter("clock",elapsed)
			basin.set_shader_parameter("daylight",day)
			basin.set_shader_parameter("motion",0.0 if reduced else 1.0)
			if premium_enabled:
				for key in fountain_sky: basin.set_shader_parameter(key,fountain_sky[key])
	for mat in fabric_materials:
		mat.set_shader_parameter("wind",wind)
		mat.set_shader_parameter("clock",elapsed)
		mat.set_shader_parameter("motion",0.0 if reduced else 1.0)
	visible_effects=0
	var distance: float=DETAIL.effect_distance(quality)
	var quality_changed: bool=quality!=previous_effect_quality
	previous_effect_quality=quality
	for a in animated:
		var n: Node3D=a["node"]
		# Hysteresis prevents effects flashing on/off at the exact budget edge.
		var threshold: float=distance+(1.0 if a.get("active",false) and not quality_changed else 0.0)
		var squared: float=Vector2(n.position.x,n.position.z).distance_squared_to(focus)
		var active: bool=not inside and squared<threshold*threshold
		a["active"]=active
		var kind: String=str(a["kind"])
		# The water surface and hanging fabric are scenery, not particles.
		# Keep them visible across the particle cutoff.
		n.visible=active or (not inside and kind in ["fountain","awning","bunting"] and squared<48.0*48.0)
		var pieces: Array=a["parts"]
		if kind=="fountain": a["jets"].visible=active
		if not active:
			if kind in ["fountain","smoke"]:
				for part in pieces: part.hide()
			continue
		visible_effects+=1
		match kind:
			"fountain":
				var count: int=12 if quality in ["classic","balanced"] else 24
				for i in range(pieces.size()):
					var drop: MeshInstance3D=pieces[i]
					drop.visible=not reduced and i<count
					if not drop.visible: continue
					var f: float=fposmod(elapsed*0.91+floorf(float(i)/6.0)/maxf(1.0,float(count)/6.0)+float(i%6)*0.137,1.0)
					var angle: float=float(i%6)*TAU/6
					drop.position=DETAIL.fountain_position(f,angle)
					var tangent:=Vector3(cos(angle)*0.34,0.33-1.39*f,sin(angle)*0.34)
					drop.quaternion=Quaternion(Vector3.UP,tangent.normalized())
					drop.scale=Vector3(0.28+0.12*f,0.55+0.58*f,0.28+0.12*f)
			"awning","bunting":
				pass # The shared fabric shader bends the subdivided cloth in place.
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
			"vane":
				if not reduced and wind.length_squared()>0.002:
					var direction: float=atan2(wind.x,wind.y)
					pieces[0].rotation.y=lerp_angle(pieces[0].rotation.y,direction,1.0-exp(-delta*2.0))
			"kite":
				for i in range(pieces.size()): pieces[i].position.x=sin(float(i+1)*0.62+elapsed*2.0)*float(i+1)*0.052
			"smoke":
				var count: int=4 if quality in ["classic","balanced"] else 8
				var volumetric: bool=smoke_assignments.has(n)
				for i in range(pieces.size()):
					var puff: Sprite3D=pieces[i]
					puff.visible=not reduced and not volumetric and i<count
					if not puff.visible: continue
					var f: float=fposmod(elapsed*0.21+float(i)/float(count),1.0)
					puff.position=DETAIL.smoke_position(f,wind)
					puff.scale=Vector3(0.30+f*1.75,0.44+f*2.05,0.30+f*1.75)
					puff.rotation.z=sin(float(i)*2.399+f*1.9)*0.7
					var tint: Color=Color("#d3d0c7").lerp(Color("#79838b"),1.0-day)
					tint.a=DETAIL.smoke_alpha(f)
					puff.modulate=tint

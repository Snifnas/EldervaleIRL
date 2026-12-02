extends Node3D
# All feedback is transient and presentation-only. Never changes simulation,
# collision, combat timing, rewards, or persistent player state.
const MAX_EFFECTS=96
const PC10=preload("res://pc_performance.gd")
var profile: String="high"
var effect_limit: int=48
var trail_debt: float=0.0
var ring_shape: TorusMesh
var projectile_shapes: Dictionary={}
const PC8=preload("res://creature_choreography.gd")
const POOL_LIMIT=64
var sprite_pool: Array[Sprite3D]=[]
var label_pool: Array[Label3D]=[]
var pooled_reuses: int=0
var effect_allocations: int=0
var retire_duration: float=0.72
const MAX_TRAIL=18
const TRAIL_LIFE=0.18
var effects: Array=[]
var rng:=RandomNumberGenerator.new()
var glow: GradientTexture2D
var trail_mesh: ImmediateMesh
var trail_node: MeshInstance3D
var trail_material: StandardMaterial3D
var trail_samples: Array=[]
var trail_actor: Node3D
var trail_on: bool=false
var trail_clock: float=0.0
var trail_color:=Color("#ffe3a3")
var reduced: bool=false
var retired: Node3D
var retire_left: float=0.0
var retire_origin:=Vector3.ZERO
var retire_fallback: bool=false

func _ready() -> void:
	process_priority=60
	rng.randomize()
	glow=GradientTexture2D.new()
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.22,0.54,1.0])
	gradient.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,0.85),Color(1,1,1,0.28),Color(1,1,1,0)])
	glow.gradient=gradient
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1,0.5)
	glow.width=64
	glow.height=64
	ring_shape=TorusMesh.new()
	ring_shape.inner_radius=0.93
	ring_shape.outer_radius=1.0
	ring_shape.rings=32
	ring_shape.ring_segments=6
	trail_mesh=ImmediateMesh.new()
	trail_material=StandardMaterial3D.new()
	trail_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	trail_material.vertex_color_use_as_albedo=true
	trail_node=MeshInstance3D.new()
	trail_node.mesh=trail_mesh
	trail_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_node)

static func spell_color(kind: String) -> Color:
	match kind:
		"poison","root","growth": return Color("#8ddd83")
		"frost","tide","bolt": return Color("#91d8ff")
		"stars","illusion","summon": return Color("#c7a6ff")
		"core","repair","armor": return Color("#ffcd84")
		_: return Color("#ff926a")

func set_budget(quality: String) -> void:
	profile=quality
	effect_limit=PC10.effect_limit(quality)

func _sprite(p: Vector3,color: Color,scale_factor: float) -> Sprite3D:
	var sprite: Sprite3D
	if sprite_pool.is_empty():
		sprite=Sprite3D.new()
		add_child(sprite)
		effect_allocations+=1
	else:
		sprite=sprite_pool.pop_back()
		pooled_reuses+=1
	sprite.show()
	sprite.texture=glow
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded=false
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.pixel_size=0.008*scale_factor
	sprite.modulate=color
	sprite.scale=Vector3.ONE
	sprite.global_position=p
	return sprite

func _mesh(p: Vector3,shape: Mesh,tint: Color) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=StandardMaterial3D.new()
	material.albedo_color=tint
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=material
	add_child(node)
	node.global_position=p
	return node

func _recycle(node: Node3D) -> void:
	if not is_instance_valid(node): return
	node.hide()
	if node is Sprite3D and sprite_pool.size()<POOL_LIMIT:
		sprite_pool.append(node)
	elif node is Label3D and label_pool.size()<12:
		label_pool.append(node)
	else: node.queue_free()

func _add(node: Node3D,start: Vector3,finish: Vector3,life: float,arc: float=0.0,fade: bool=true,kind: String="plain") -> void:
	var alpha: float=1.0
	if node is Sprite3D or node is Label3D: alpha=node.modulate.a
	elif node is MeshInstance3D and node.material_override is StandardMaterial3D: alpha=node.material_override.albedo_color.a
	effects.append({"node":node,"from":start,"to":finish,"life":maxf(0.05,life),"age":0.0,"arc":arc,"fade":fade,"kind":kind,"scale":node.scale,"alpha":alpha})
	while effects.size()>mini(MAX_EFFECTS,effect_limit):
		var old: Dictionary=effects.pop_front()
		_recycle(old["node"])

func _ring(p: Vector3,tint: Color,radius: float,life: float) -> void:
	var ring:=_mesh(p,ring_shape,tint)
	ring.scale=Vector3(radius,0.35,radius)
	_add(ring,p,p+Vector3.UP*0.03,life,0.0,true,"ring")

func _projectile(start: Vector3,finish: Vector3,travel: float,magic: bool) -> void:
	var tint:=Color("#9ddfff") if magic else Color("#ffdc99")
	if not projectile_shapes.has(magic):
		var cached:=CapsuleMesh.new()
		cached.radius=0.033 if magic else 0.014
		cached.height=0.22 if magic else 0.39
		cached.radial_segments=8
		cached.rings=3
		projectile_shapes[magic]=cached
	var shape: CapsuleMesh=projectile_shapes[magic]
	var bolt:=_mesh(start,shape,tint)
	var direction: Vector3=finish-start
	if direction.length_squared()>0.00001: bolt.quaternion=Quaternion(Vector3.UP,direction.normalized())
	_add(bolt,start,finish,travel,0.0 if magic else 0.20,false,"projectile")
	if magic:
		_add(_sprite(start,Color("#a3e4ff"),1.05),start,finish,travel,0.0,false)
		if not reduced:
			for i in range(3):
				var t: float=float(i+1)*0.07
				var side: Vector3=Vector3.UP.rotated(direction.normalized() if direction.length_squared()>0.001 else Vector3.FORWARD,t*30.0)*t
				_add(_sprite(start+side,tint,0.38),start+side,finish,travel+0.05,0.1,true)

func _impact(p: Vector3,tint: Color,strong: bool,direction: Vector3=Vector3.ZERO) -> void:
	_add(_sprite(p,tint,1.15 if strong else 0.72),p,p,0.16)
	if reduced: return
	for i in range(PC10.impact_count(profile,strong)):
		var angle: float=rng.randf_range(0,TAU)
		var offset:=Vector3(cos(angle),rng.randf_range(0.1,0.85),sin(angle))*rng.randf_range(0.25,0.85)+direction*0.25
		_add(_sprite(p,tint,0.24 if strong else 0.16),p,p+offset,0.25+rng.randf_range(0,0.15),0.14)

func _damage(p: Vector3,amount: int,tint: Color) -> void:
	if amount<=0: return
	var label: Label3D
	if label_pool.is_empty():
		label=Label3D.new()
		add_child(label)
		effect_allocations+=1
	else:
		label=label_pool.pop_back()
		pooled_reuses+=1
	label.show()
	label.scale=Vector3.ONE
	label.text="−"+str(amount)
	label.font_size=42
	label.outline_size=7
	label.pixel_size=0.009
	label.modulate=tint
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.global_position=p+Vector3.UP*0.42
	_add(label,label.global_position,label.global_position+Vector3.UP*(0.0 if reduced else 0.65),0.75)

func set_trail(actor: Node3D,plan: Dictionary,low_motion: bool) -> void:
	reduced=low_motion
	trail_actor=actor
	var type: String=plan.get("type","")
	var time: float=float(plan.get("elapsed",0.0))
	var release: float=float(plan.get("release",0.0))
	trail_on=not reduced and is_instance_valid(actor) and bool(actor.call("is_attack_pose")) and type in ["sword","axe","dagger"] and time>=maxf(0.0,release-0.11) and time<=release+0.12
	trail_color=Color("#bfe8ff") if plan.get("action")=="special" else Color("#ffbd71") if plan.get("action")=="heavy" else Color("#fff0c8")
	if reduced: clear_trail()

func finish_trail() -> void:
	trail_on=false
	trail_actor=null

func clear_trail() -> void:
	finish_trail()
	trail_samples.clear()
	if trail_mesh!=null: trail_mesh.clear_surfaces()

func _trail_vertex(sample: Dictionary,key: String,edge: float) -> void:
	var tint: Color=sample["color"]
	tint.a=clampf(1.0-(trail_clock-float(sample["time"]))/TRAIL_LIFE,0.0,1.0)*edge*0.78
	trail_mesh.surface_set_color(tint)
	trail_mesh.surface_add_vertex(to_local(sample[key]))

func _update_trail(delta: float) -> void:
	trail_clock+=delta
	while not trail_samples.is_empty() and trail_clock-float(trail_samples[0]["time"])>TRAIL_LIFE: trail_samples.pop_front()
	if trail_on and is_instance_valid(trail_actor):
		var points: PackedVector3Array=trail_actor.call("trail_points")
		if points.size()==2 and points[0].is_finite() and points[1].is_finite():
			if not trail_samples.is_empty() and points[1].distance_to(trail_samples[-1]["tip"])>1.8: trail_samples.clear()
			if trail_samples.is_empty() or points[1].distance_to(trail_samples[-1]["tip"])>0.015:
				trail_samples.append({"base":points[0],"tip":points[1],"time":trail_clock,"color":trail_color})
				if trail_samples.size()>MAX_TRAIL: trail_samples.pop_front()
	if trail_mesh.get_surface_count()>0: trail_mesh.clear_surfaces()
	if trail_samples.size()<2: return
	trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,trail_material)
	for i in range(1,trail_samples.size()):
		var a: Dictionary=trail_samples[i-1]
		var b: Dictionary=trail_samples[i]
		_trail_vertex(a,"base",0.12)
		_trail_vertex(a,"tip",1.0)
		_trail_vertex(b,"tip",1.0)
		_trail_vertex(a,"base",0.12)
		_trail_vertex(b,"tip",1.0)
		_trail_vertex(b,"base",0.12)
	trail_mesh.surface_end()

func retire_actor(actor: Node3D) -> void:
	if not is_instance_valid(actor): return
	if is_instance_valid(retired):
		retired.hide()
		retired.queue_free()
	retired=actor
	retired.reparent(self,true)
	retire_origin=actor.global_position
	retire_fallback=not actor.get("clips").has("death")
	retire_duration=0.72
	retire_left=retire_duration
	if not retire_fallback:
		actor.call("pose","death",1.0)
		var anim: AnimationPlayer=actor.get("controller")
		if anim!=null:
			retire_duration=PC8.death_time(anim.current_animation_length,not str(actor.get("boss_gate")).is_empty())
			retire_left=retire_duration
			anim.speed_scale=anim.current_animation_length/retire_duration

func clear_all() -> void:
	clear_trail()
	trail_actor=null
	for e in effects:
		_recycle(e["node"])
	effects.clear()
	if is_instance_valid(retired):
		retired.hide()
		retired.queue_free()
	retired=null
	retire_left=0.0

func emit_event(event: Dictionary,player: Vector3,enemy: Vector3,boss: bool=false,origin: Vector3=Vector3.INF) -> void:
	var kind: String=event["kind"]
	var type: String=event["type"]
	var source: String=event.get("source","player")
	var strong: bool=boss or event.get("action","") in ["heavy","special"]
	var muzzle: Vector3=origin if origin.is_finite() else player
	match kind:
		"release":
			if type in ["bow","staff"]:
				_projectile(muzzle,enemy,maxf(0.05,float(event["travel"])),type=="staff")
		"hit","block","take":
			var p: Vector3=player if kind=="take" or source=="enemy" else enemy
			var tint:=Color("#bde5ff") if kind=="block" else Color("#ffb8a5") if kind=="take" else Color("#ffe4ac")
			if source=="enemy" and kind=="take": tint=spell_color(event.get("intent",""))
			if source=="player" and kind=="hit": tint=PC8.impact_color(str(event.get("material","sword")))
			var direction: Vector3=(enemy-player).normalized() if source=="player" else (player-enemy).normalized()
			_impact(p,tint,strong,direction)
			_damage(p,int(event["damage"]),Color("#ffb8a5") if kind=="take" else Color("#ffe4ac"))
			if kind=="block": _ring(p-Vector3.UP*0.35,tint,0.32,0.25)
		"victory":
			_impact(enemy,Color("#ffe7a0"),true)
			_ring(enemy-Vector3.UP*0.35,Color("#ffd77c"),0.55,0.45)
			finish_trail()
		"miss":
			if source=="player": finish_trail()
		"evade":
			_add(_sprite(player,Color("#c5dcd9"),0.60),player,player+Vector3.UP*0.15,0.20)
		"ward","heal","guard","dodge":
			var tint:=Color("#8fe9b6") if kind=="heal" else Color("#b0ddff")
			_ring(player-Vector3.UP*0.82,tint,0.42,0.45)
			_add(_sprite(player,tint,1.2),player,player+Vector3.UP*0.28,0.35)
			if kind in ["guard","dodge"]: clear_trail()
		"windup":
			var tint: Color=spell_color(event.get("intent",""))
			_add(_sprite(enemy,tint,0.95),enemy,enemy+Vector3.UP*0.17,0.32)
		"phase":
			if boss:
				var tint: Color=spell_color(event.get("intent",""))
				_ring(enemy-Vector3.UP*0.40,tint,0.70,0.65)
				_add(_sprite(enemy,tint,1.30),enemy,enemy+Vector3.UP*0.24,0.45)
		"interrupt":
			if boss: _impact(enemy,Color("#dce8f6"),false)
		"enemy_release":
			if boss and not reduced:
				var tint: Color=spell_color(event.get("intent",""))
				_add(_sprite(enemy,tint,1.05),enemy,enemy+Vector3.UP*0.12,0.18)

func _process(delta: float) -> void:
	if trail_on or not trail_samples.is_empty() or trail_mesh.get_surface_count()>0:
		trail_debt+=delta
		if trail_debt>=1.0/PC10.trail_rate(profile):
			_update_trail(trail_debt)
			trail_debt=0.0
	else: trail_debt=0.0
	for i in range(effects.size()-1,-1,-1):
		var e: Dictionary=effects[i]
		var node: Node3D=e["node"]
		e["age"]+=delta
		var t: float=clampf(e["age"]/e["life"],0,1)
		if t>=1 or not is_instance_valid(node):
			_recycle(node)
			effects.remove_at(i)
			continue
		var displacement: Vector3=e["to"]-e["from"]
		node.global_position=e["from"].lerp(e["to"],t)+Vector3.UP*sin(t*PI)*float(e["arc"])
		if e["kind"]=="projectile":
			var tangent: Vector3=displacement+Vector3.UP*cos(t*PI)*PI*float(e["arc"])
			if tangent.length_squared()>0.00001: node.quaternion=Quaternion(Vector3.UP,tangent.normalized())
		if e["kind"]=="ring" and not reduced:
			node.scale=e["scale"]*(1.0+1.25*t)
		if e["fade"]:
			var alpha: float=float(e.get("alpha",1.0))*(1.0-t)
			if node is Sprite3D or node is Label3D: node.modulate.a=alpha
			elif node is MeshInstance3D and node.material_override is StandardMaterial3D:
				var material: StandardMaterial3D=node.material_override
				material.albedo_color.a=alpha
	if is_instance_valid(retired):
		retire_left-=delta
		if retire_fallback and not reduced:
			retired.global_position=retire_origin-Vector3.UP*0.30*clampf(1.0-retire_left/retire_duration,0.0,1.0)
		if retire_left<=0.0:
			retired.hide()
			retired.queue_free()
			retired=null

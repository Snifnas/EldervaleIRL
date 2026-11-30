extends Node3D
# Presentation only: short-lived world-space projectiles, impact sparks and
# floating damage. A bounded event queue cannot inflict or duplicate damage.
var effects: Array=[]
var rng:=RandomNumberGenerator.new()
var glow: GradientTexture2D
func _ready() -> void:
	rng.randomize()
	glow=GradientTexture2D.new()
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.28,0.62,1.0])
	gradient.colors=PackedColorArray([Color(1,1,1,1),Color(1,0.85,0.54,0.95),Color(1,0.49,0.15,0.35),Color(1,0.4,0.1,0)])
	glow.gradient=gradient
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1,0.5)
	glow.width=64
	glow.height=64

func _sprite(p: Vector3,color: Color,scale_factor: float) -> Sprite3D:
	var sprite:=Sprite3D.new()
	sprite.texture=glow
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded=false
	sprite.pixel_size=0.008*scale_factor
	sprite.modulate=color
	add_child(sprite)
	sprite.global_position=p
	return sprite

func _add(node: Node3D,from: Vector3,to: Vector3,life: float,arc: float=0.0,fade: bool=true) -> void:
	effects.append({"node":node,"from":from,"to":to,"life":maxf(0.05,life),"age":0.0,"arc":arc,"fade":fade})
	while effects.size()>120:
		var old: Dictionary=effects.pop_front()
		if is_instance_valid(old["node"]): old["node"].queue_free()

func emit_event(event: Dictionary,player: Vector3,enemy: Vector3,boss: bool=false) -> void:
	var kind: String=event["kind"]
	var type: String=event["type"]
	match kind:
		"release":
			if type in ["bow","staff"]:
				var tint:=Color("#a3e4ff") if type=="staff" else Color("#ffdb91")
				_add(_sprite(player,tint,0.55),player,enemy,maxf(0.15,float(event["travel"])),0.24 if type=="bow" else 0.0,false)
			else:
				var p: Vector3=player.lerp(enemy,0.5)
				var slash:=_sprite(p,Color("#fff0cb"),1.8 if event["action"]!="attack" else 1.2)
				_add(slash,p,p+Vector3(0,0.25,0),0.17)
		"hit","block","take","victory":
			var p: Vector3=player if kind=="take" else enemy
			var tint:=Color("#bddfff") if kind=="block" else Color("#ffcc83")
			var count: int=14 if boss or event["action"]!="attack" else 8
			for i in range(count):
				var angle: float=rng.randf_range(0,TAU)
				var offset:=Vector3(cos(angle),rng.randf_range(0.1,0.85),sin(angle))*rng.randf_range(0.35,1.0)
				_add(_sprite(p,tint,0.25),p,p+offset,0.35+rng.randf_range(0,0.12),0.1)
			if int(event["damage"])>0:
				var label:=Label3D.new()
				label.text="−"+str(event["damage"])
				label.font_size=42
				label.outline_size=7
				label.pixel_size=0.009
				label.modulate=Color("#ffb8a5") if kind=="take" else Color("#ffe4ac")
				label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
				add_child(label)
				label.global_position=p+Vector3.UP*0.45
				_add(label,label.global_position,label.global_position+Vector3.UP*0.85,0.85)
		"ward","heal","guard":
			var tint:=Color("#8fe9b6") if kind=="heal" else Color("#b0ddff")
			_add(_sprite(player,tint,2.4),player,player+Vector3.UP*0.45,0.45)
		"windup":
			_add(_sprite(enemy,Color("#ff8b64"),1.1),enemy,enemy+Vector3.UP*0.2,0.32)

func _process(delta: float) -> void:
	for i in range(effects.size()-1,-1,-1):
		var e: Dictionary=effects[i]
		var node: Node3D=e["node"]
		e["age"]+=delta
		var t: float=clampf(e["age"]/e["life"],0,1)
		if t>=1 or not is_instance_valid(node):
			if is_instance_valid(node): node.queue_free()
			effects.remove_at(i)
			continue
		node.global_position=e["from"].lerp(e["to"],t)+Vector3.UP*sin(t*PI)*float(e["arc"])
		if e["fade"] and (node is Sprite3D or node is Label3D):
			node.modulate.a=1.0-t

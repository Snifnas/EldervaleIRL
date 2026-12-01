extends RefCounted
# Local visual patrol, not combat AI or gameplay state. Plan stable segments
# once, follow them at continuous speed, and pause deliberately between circuits.
var origin:=Vector2.ZERO
var position:=Vector2.ZERO
var target:=Vector2.ZERO
var points: Array[Vector2]=[]
var cursor: int=0
var seed_value: int=0
var speed: float=0.0
var cruise: float=0.8
var actual_speed: float=0.0
var heading: float=0.0
var wait: float=0.0
var arrivals: int=0
var has_target: bool=false
var max_radius: float=1.65

static func line_clear(a: Vector2,b: Vector2,allowed: Callable) -> bool:
	var steps: int=maxi(1,ceili(a.distance_to(b)/0.20))
	for i in range(steps+1):
		if not bool(allowed.call(a.lerp(b,float(i)/steps))): return false
	return true

func setup(center: Vector2,id: String,pace: float,allowed: Callable,radius: float=1.65) -> Vector2:
	origin=center
	position=center
	target=center
	cruise=clampf(pace,0.35,1.35)
	max_radius=radius
	seed_value=posmod(hash(id),2147483647)
	points.clear()
	speed=0.0
	actual_speed=0.0
	wait=0.0
	arrivals=0
	has_target=false
	var phase: float=float(seed_value%628)*0.01
	# Ordered perimeter waypoints, with a second smaller ring for tight sites.
	for i in range(12):
		var angle: float=phase+float(i)*TAU/12.0
		for ratio in [0.86,0.55]:
			var p: Vector2=center+Vector2(cos(angle),sin(angle))*radius*float(ratio)
			if bool(allowed.call(p)):
				points.append(p)
				break
	if not bool(allowed.call(position)):
		if not points.is_empty():
			position=points[0]
		else:
			return position
	cursor=seed_value%maxi(points.size(),1)
	heading=phase
	_choose_target(allowed)
	return position

func _choose_target(allowed: Callable) -> void:
	has_target=false
	if points.is_empty():
		wait=1.5
		return
	for i in range(points.size()):
		var index: int=(cursor+i)%points.size()
		var p: Vector2=points[index]
		if p.distance_to(position)<0.48 or not line_clear(position,p,allowed): continue
		target=p
		cursor=(index+2)%points.size()
		has_target=true
		return
	wait=1.2

func step(dt: float,allowed: Callable) -> Vector2:
	var elapsed: float=clampf(dt,0.0,0.08)
	actual_speed=0.0
	if elapsed<=0.0: return position
	if wait>0.0:
		wait=maxf(0.0,wait-elapsed)
		speed=move_toward(speed,0.0,elapsed*3.0)
		return position
	if not has_target:
		_choose_target(allowed)
		if not has_target: return position
	var delta: Vector2=target-position
	if delta.length()<0.035:
		arrivals+=1
		has_target=false
		if arrivals%(4+seed_value%3)==0:
			wait=0.65+float(seed_value%60)*0.01
			speed=0.0
			return position
		_choose_target(allowed)
		if not has_target: return position
		delta=target-position
	var desired: float=cruise
	if (arrivals+1)%(4+seed_value%3)==0:
		desired=minf(cruise,sqrt(maxf(delta.length(),0.012)*4.0))
	speed=move_toward(speed,desired,elapsed*2.7)
	var next: Vector2=position.move_toward(target,speed*elapsed)
	if next.distance_to(origin)>max_radius+0.001 or not bool(allowed.call(next)):
		has_target=false
		speed=0.0
		wait=0.4
		return position
	var movement: Vector2=next-position
	position=next
	actual_speed=movement.length()/elapsed
	if movement.length_squared()>0.0000001:
		heading=lerp_angle(heading,atan2(movement.x,movement.y),1.0-exp(-elapsed*9.0))
	return position

extends RefCounted
# Port of cloth-v66.js: constrained local Verlet particles with fixed 60 Hz
# physics and a separately budgeted visual mesh. No global root movement.
const NX=11
const NY=15
const STEP=1.0/60.0
var rest:=PackedVector3Array()
var p:=PackedVector3Array()
var prev:=PackedVector3Array()
var links: Array=[]
var acc: float=0
var clock: float=0
var speed: float=0
var heading: float=0
var has_heading: bool=false
var render_acc: float=0
var heavy: bool=false

func _init(weight: bool=false) -> void:
	heavy=weight
	for y in range(NY):
		var v: float=float(y)/(NY-1)
		for x in range(NX):
			var u: float=float(x)/(NX-1)
			rest.append(Vector3((u-0.5)*lerpf(0.43,0.68,v),-0.94*v,-0.035-0.15*v+0.018*sin(u*PI*4)*v))
	p=rest.duplicate()
	prev=rest.duplicate()
	for y in range(NY):
		for x in range(NX):
			var i: int=y*NX+x
			if x+1<NX: _link(i,i+1,0.92)
			if y+1<NY: _link(i,i+NX,0.96)
			if x+1<NX and y+1<NY:
				_link(i,i+NX+1,0.66)
				_link(i+1,i+NX,0.66)
			if y+2<NY: _link(i,i+2*NX,0.22)

func _link(a: int,b: int,k: float) -> void:
	links.append([a,b,rest[a].distance_to(rest[b]),k])

func reset() -> void:
	p=rest.duplicate()
	prev=rest.duplicate()
	acc=0
	render_acc=0
	speed=0
	has_heading=false

static func push_behind_capsule(point: Vector3,a: Vector3,b: Vector3,radius: float) -> Vector3:
	var segment: Vector3=b-a
	var center: Vector3=a+segment*clampf((point-a).dot(segment)/maxf(segment.length_squared(),0.000001),0.0,1.0)
	var d: Vector3=point-center
	# Backward-only collision projection avoids pushing cloth through the body.
	var horizontal: float=d.x*d.x+d.y*d.y
	if horizontal<radius*radius:
		var back: float=sqrt(maxf(0.0,radius*radius-horizontal))
		if d.z> -back and d.z<radius:
			point.z=center.z-back
	return point

func advance(dt: float,pace: float,angle: float,reduce: bool=false,budget: float=30.0,colliders: Array=[],wind_vector: Vector2=Vector2.ZERO) -> bool:
	if reduce:
		if p==rest: return false
		reset()
		return true
	var elapsed: float=clampf(dt,0,0.08)
	clock+=elapsed
	var turn: float=clampf(wrapf(angle-heading,-PI,PI)*STEP/maxf(elapsed,0.001),-0.65,0.65) if has_heading else 0.0
	heading=angle
	has_heading=true
	var target: float=clampf(pace/5.6,0,1)
	var acceleration: float=target-speed
	speed+=acceleration*(1.0-pow(0.82,elapsed/STEP))
	acc=minf(0.09,acc+elapsed)
	var damping: float=0.86 if heavy else 0.92
	while acc>=STEP:
		acc-=STEP
		for i in range(NX,p.size()):
			var y: int=floori(float(i)/NX)
			var x: int=i%NX
			var v: float=float(y)/(NY-1)
			var wind: float=(0.26*sin(clock*2.7+x*0.48+y*0.28)+0.17*sin(clock*4.3+y*0.46))*v
			var old: Vector3=p[i]
			var force:=Vector3(turn*18*v+wind*0.8+wind_vector.x*0.75*v,-2.2+speed*0.7,-speed*3.5-acceleration*4+wind*(0.65 if heavy else 1.0)+wind_vector.y*0.65*v)
			p[i]=old+(old-prev[i])*damping+force*STEP*STEP
			prev[i]=old
			p[i]=p[i].lerp(rest[i],0.018+v*0.003)
		for iteration in range(4):
			for link in links:
				var a: int=link[0]
				var b: int=link[1]
				var diff: Vector3=p[b]-p[a]
				var distance: float=diff.length()
				if distance<0.0000001: continue
				var wa: float=0.0 if a<NX else 1.0
				var wb: float=0.0 if b<NX else 1.0
				if wa+wb==0: continue
				var correction: Vector3=diff*(distance-float(link[2]))/distance*float(link[3])*damping/(wa+wb)
				p[a]+=correction*wa
				p[b]-=correction*wb
			for i in range(NX,p.size()):
				var v: float=float(floori(float(i)/NX))/(NY-1)
				var q: Vector3=p[i]
				q.x=clampf(q.x,rest[i].x-0.24*v,rest[i].x+0.24*v)
				q.y=clampf(q.y,rest[i].y-0.12*v,rest[i].y+0.20*v)
				q.z=clampf(q.z,rest[i].z-0.42*v,minf(rest[i].z+0.025*v,-0.025-0.10*v))
				for collider in colliders:
					q=push_behind_capsule(q,collider[0],collider[1],float(collider[2]))
				p[i]=q
	render_acc+=elapsed
	if render_acc>=1.0/maxf(1,budget):
		render_acc=0
		return true
	return false

func mesh() -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(NY-1):
		for x in range(NX-1):
			var a: int=y*NX+x
			for i in [a,a+1,a+NX,a+1,a+NX+1,a+NX]:
				surface.set_uv(Vector2(float(i%NX)/(NX-1),float(floori(float(i)/NX))/(NY-1)))
				surface.add_vertex(p[i])
	surface.generate_normals()
	return surface.commit()

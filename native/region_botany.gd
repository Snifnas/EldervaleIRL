extends RefCounted
# Small, authored botanical and material meshes. All dimensions in metres.
# Vertex colours preserve the different parts (stems, petals, cap, veins, etc.).
static func tri(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var normal: Vector3=(c-a).cross(b-a).normalized()
	if normal.length_squared()<0.01: return
	for p in [a,b,c]:
		s.set_normal(normal)
		s.set_color(col)
		s.add_vertex(p)

static func quad(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(s,a,b,c,col)
	tri(s,a,c,d,col)

static func tube(s: SurfaceTool,a: Vector3,b: Vector3,r1: float,r2: float,col: Color,sides: int=7) -> void:
	var direction: Vector3=(b-a).normalized()
	if direction.length_squared()<0.01: return
	var right: Vector3=direction.cross(Vector3.FORWARD if absf(direction.z)<0.9 else Vector3.UP).normalized()
	var back: Vector3=right.cross(direction).normalized()
	for i in range(sides):
		var t: float=TAU*float(i)/sides
		var u: float=TAU*float(i+1)/sides
		var x: Vector3=right*cos(t)+back*sin(t)
		var y: Vector3=right*cos(u)+back*sin(u)
		quad(s,a+x*r1,a+y*r1,b+y*r2,b+x*r2,col.lightened(0.06*(cos(t)*0.5+0.5)))
		tri(s,b,b+x*r2,b+y*r2,col)

static func leaf(s: SurfaceTool,base: Vector3,tip: Vector3,width: float,col: Color,curl: float=0.035) -> void:
	var dir: Vector3=tip-base
	var side: Vector3=dir.cross(Vector3.UP).normalized()
	if side.length_squared()<0.01: side=Vector3.RIGHT
	var old_center: Vector3=base
	var old_left: Vector3=base
	var old_right: Vector3=base
	for i in range(1,5):
		var t: float=float(i)/4.0
		var center: Vector3=base+dir*t+Vector3.UP*sin(t*PI)*curl
		var span: float=sin(t*PI)*width*(1.0-0.18*t)
		var l: Vector3=center-side*span-Vector3.UP*span*0.25
		var r: Vector3=center+side*span-Vector3.UP*span*0.25
		quad(s,old_center,old_left,l,center,col.darkened(t*0.12))
		quad(s,old_right,old_center,center,r,col.lightened(0.06))
		old_center=center
		old_left=l
		old_right=r

static func lathe(s: SurfaceTool,origin: Vector3,rings: Array,col: Color,sides: int=12,rough: float=0.0) -> void:
	for j in range(rings.size()-1):
		var a: Vector2=rings[j]
		var b: Vector2=rings[j+1]
		for i in range(sides):
			var t: float=TAU*float(i)/sides
			var u: float=TAU*float(i+1)/sides
			var q: float=1.0+rough*sin(t*3.0+j*1.7)
			var v: float=1.0+rough*sin(u*3.0+j*1.7)
			var aa:=Vector3(cos(t)*a.x*q,a.y,sin(t)*a.x*q)
			var ab:=Vector3(cos(u)*a.x*v,a.y,sin(u)*a.x*v)
			var ba:=Vector3(cos(t)*b.x*q,b.y,sin(t)*b.x*q)
			var bb:=Vector3(cos(u)*b.x*v,b.y,sin(u)*b.x*v)
			quad(s,origin+aa,origin+ab,origin+bb,origin+ba,col.lightened(0.035*(cos(t)*0.5+0.5)).darkened(float(j%2)*0.07))

static func flower(s: SurfaceTool,base: Vector3,height: float,col: Color,petals: int,wide: float) -> void:
	var top: Vector3=base+Vector3(0.028,height,0.015)
	tube(s,base,top,0.009,0.005,Color("#65834a"))
	leaf(s,base+Vector3.UP*height*0.31,base+Vector3(0.09,height*0.53,0.04),0.018,Color("#63884c"))
	leaf(s,base+Vector3.UP*height*0.56,base+Vector3(-0.09,height*0.78,-0.025),0.019,Color("#75984f"))
	for i in range(petals):
		var a: float=TAU*float(i)/petals
		var rad:=Vector3(cos(a),0,sin(a))
		leaf(s,top,top+rad*wide+Vector3.UP*wide*0.20,wide*0.30,col,wide*0.22)
	lathe(s,top-Vector3.UP*0.005,[Vector2(0,0),Vector2(wide*0.25,0),Vector2(wide*0.23,0.018),Vector2(0,0.025)],Color("#d3a547"),10)

static func frond(s: SurfaceTool,base: Vector3,dir: Vector3,col: Color,length: float) -> void:
	var top: Vector3=base+dir*length+Vector3.UP*length*0.9
	tube(s,base,top,0.008,0.002,col.darkened(0.24),6)
	var side: Vector3=dir.cross(Vector3.UP).normalized()
	for i in range(1,6):
		var t: float=float(i)/6.0
		var center: Vector3=base.lerp(top,t)
		var width: float=sin(t*PI)*length*0.43
		for sign_value in [-1.0,1.0]:
			var tip: Vector3=center+side*width*sign_value+dir*length*0.13+Vector3.UP*length*0.08
			leaf(s,center,tip,width*0.22,col.lightened(t*0.12),0.014)
	leaf(s,base.lerp(top,0.83),top+dir*0.035,length*0.045,col)

static func shell(s: SurfaceTool,origin: Vector3,col: Color) -> void:
	var prev: Array[Vector3]=[]
	for j in range(6):
		var t: float=float(j)/5.0
		var ring: Array[Vector3]=[]
		for i in range(15):
			var angle: float=-1.05+2.10*float(i)/14.0
			var rib: float=1.0+0.07*cos(float(i)*PI)
			ring.append(origin+Vector3(sin(angle)*0.16*t,0.018+sin(t*PI)*0.055*rib,cos(angle)*0.19*t))
		if j>0:
			for i in range(14): quad(s,prev[i],ring[i],ring[i+1],prev[i+1],col.darkened(0.13*float(i%2)))
		prev=ring

static func is_plant(kind: String) -> bool:
	return kind in ["daisy","alpine","orchid","sorrel","fern","frostfern","wheat","stubble","reed","cattail"]

static func make(kind: String,col: Color,variant: int=0) -> ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var phase: float=float(variant)*0.73
	match kind:
		"daisy","alpine","orchid":
			var count: int=5 if kind=="daisy" else 4 if kind=="alpine" else 3
			for i in range(count):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*0.085,0,sin(a)*0.085)
				flower(s,p,0.19+float(i%3)*0.045 if kind!="orchid" else 0.30+float(i%3)*0.07,col.lightened(float(i%3)*0.08),8 if kind=="daisy" else 5,0.055 if kind!="orchid" else 0.085)
		"sorrel","fern","frostfern":
			for i in range(6):
				var a: float=float(i)*TAU/6.0+phase
				var d:=Vector3(cos(a),0,sin(a))
				if kind=="sorrel":
					var stem: Vector3=d*0.12+Vector3.UP*0.10
					tube(s,Vector3.ZERO,stem,0.004,0.003,col.darkened(0.2))
					for j in range(3):
						var angle: float=a+float(j)*TAU/3.0
						leaf(s,stem,stem+Vector3(cos(angle)*0.075,0.02,sin(angle)*0.075),0.039,col)
				else: frond(s,Vector3.ZERO,d,col,0.24+float(i%3)*0.06)
		"wheat","stubble","reed","cattail":
			for i in range(7):
				var a: float=float(i)*2.399+phase
				var origin:=Vector3(cos(a)*0.09,0,sin(a)*0.09)
				var height: float=(0.42 if kind!="stubble" else 0.13)+float(i%4)*0.035
				var top: Vector3=origin+Vector3(cos(a)*0.04,height,sin(a)*0.035)
				tube(s,origin,top,0.008,0.004,col.darkened(0.34),6)
				leaf(s,origin.lerp(top,0.28),origin.lerp(top,0.61)+Vector3(cos(a)*0.13,0,sin(a)*0.13),0.013,col.darkened(0.22))
				if kind=="wheat":
					for j in range(5):
						for side in [-1.0,1.0]:
							var q: Vector3=top+Vector3(side*0.009,float(j)*0.015,0)
							leaf(s,q,q+Vector3(side*0.028,0.026,0),0.012,col.lightened(float(j)*0.045))
				elif kind=="cattail":
					lathe(s,top,[Vector2(0,0),Vector2(0.021,0.012),Vector2(0.020,0.090),Vector2(0,0.105)],col,8)
				elif kind=="reed":
					leaf(s,top,top+Vector3(0.065,0.09,0.03),0.019,col.lightened(0.12))
		"mushroom":
			for i in range(4):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*0.11,0,sin(a)*0.11)
				var height: float=0.08+float(i)*0.026
				tube(s,p,p+Vector3.UP*height,0.018,0.013,Color("#d2c5a6"))
				lathe(s,p+Vector3.UP*height,[Vector2(0,0),Vector2(0.065+float(i)*0.008,0),Vector2(0.072+float(i)*0.008,0.022),Vector2(0.04,0.052),Vector2(0,0.063)],col,14,0.06)
		"moss","lichen","rubble":
			for i in range(9):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*(0.06+float(i%3)*0.065),0,sin(a)*(0.06+float(i%3)*0.065))
				var r: float=0.052+float(i%4)*0.014
				var y: float=0.045 if kind!="rubble" else 0.11+float(i%3)*0.04
				lathe(s,p,[Vector2(r*0.75,0),Vector2(r,y*0.35),Vector2(r*0.68,y*0.83),Vector2(0,y)],col.lightened(float(i%3)*0.07),8,0.18)
		"shell":
			shell(s,Vector3(-0.10,0,0),col)
			shell(s,Vector3(0.10,0,0.06),col.darkened(0.14))
		"autumn","shavings":
			for i in range(12):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*0.17,0.012,sin(a)*0.17)
				leaf(s,p,p+Vector3(cos(a)*0.12,0.017,sin(a)*0.12),0.045 if kind=="autumn" else 0.018,col.lightened(float(i%4)*0.06),0.02+float(i%3)*0.009)
		"pinecone":
			for i in range(2):
				var p:=Vector3(float(i)*0.13-0.06,0,0)
				lathe(s,p,[Vector2(0.035,0),Vector2(0.055,0.04),Vector2(0.042,0.10),Vector2(0.014,0.16),Vector2(0,0.17)],col.darkened(0.15),10)
				for j in range(4):
					for l in range(7):
						var a: float=float(l)*TAU/7.0+float(j)*0.45
						var d:=Vector3(cos(a),0,sin(a))
						leaf(s,p+d*0.022+Vector3.UP*(0.02+float(j)*0.028),p+d*(0.065-float(j)*0.006)+Vector3.UP*(0.045+float(j)*0.028),0.018,col)
		"quartz":
			for i in range(5):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*0.105,0,sin(a)*0.105)
				var radius: float=0.045+float(i%3)*0.012
				var height: float=0.17+float(i)*0.055
				lathe(s,p,[Vector2(radius*0.9,0),Vector2(radius,height*0.76),Vector2(0,height)],col.lightened(float(i%3)*0.1),6)
		"shards","terracotta","mosaic":
			for i in range(8):
				var a: float=float(i)*2.399+phase
				var p:=Vector3(cos(a)*0.14,0.014,sin(a)*0.14)
				var radial:=Vector3(cos(a),0,sin(a))
				var crosswise:=Vector3(-sin(a),0,cos(a))
				var size: float=0.045+float(i%3)*0.014
				var h: float=0.015+float(i%3)*0.012
				var x: Vector3=p+radial*size
				var y: Vector3=p+crosswise*size
				var z: Vector3=p-radial*size
				var w: Vector3=p-crosswise*size*0.8
				quad(s,x,y,z,w,col.lightened(float(i%3)*0.09))
				quad(s,x-Vector3.UP*h,y-Vector3.UP*h,y,x,col.darkened(0.25))
				quad(s,y-Vector3.UP*h,z-Vector3.UP*h,z,y,col.darkened(0.17))
		"driftwood":
			var a:=Vector3(-0.23,0.045,-0.06)
			var b:=Vector3(0.20,0.065,0.06)
			tube(s,a,b,0.049,0.033,col,9)
			tube(s,a.lerp(b,0.55),Vector3(0.10,0.12,-0.13),0.024,0.010,col.darkened(0.1),7)
			tube(s,a.lerp(b,0.24),Vector3(-0.12,0.10,0.11),0.020,0.007,col.lightened(0.1),7)
		_: leaf(s,Vector3.ZERO,Vector3(0.2,0.15,0),0.06,col)
	return s.commit()

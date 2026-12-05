extends RefCounted
## AE7: plot-owned artist architecture; staged in Practice until AE4 release.
const DATA="res://data/ae_buildings.json"
const SHELL=preload("res://hf2_modular_architecture.gd")
const HD=preload("res://architecture_hd.gd")
const MASONRY=preload("res://ae7b_masonry_hall.gd")
const COMPLETE=preload("res://ae_complete_exteriors.gd")
var complete:=COMPLETE.new()
const CELL: float=16.0
const BODY_MARGIN: float=0.24
const RAMP_HALF: float=0.62
var ready: bool=false
var records: Dictionary={}
var cells: Dictionary={}
var failed: Dictionary={}
var land: RefCounted
var stone: Material

func configure(terrain: RefCounted,districts: RefCounted,infra: RefCounted=null,practice: bool=false) -> bool:
	ready=false
	records.clear()
	cells.clear()
	failed.clear()
	land=terrain
	if land==null or districts==null or not districts.get("ready"): return false
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("state")!="staged": return false
	complete.ready=false
	if practice and infra!=null:
		if not complete.configure(terrain,districts,infra): push_warning("CB2 complete architecture not activated: "+str(complete.errors))
	if not raw.get("buildings") is Array or raw.buildings.is_empty() or raw.buildings.size()>40: return false
	var plots: Dictionary=districts.get("plots")
	var occupied: Dictionary={}
	for row in raw.get("buildings",[]):
		var id: String=str(row.get("id",""))
		var plot_id: String=str(row.get("plot",""))
		if id!="ae7:"+plot_id or not plots.has(plot_id) or occupied.has(plot_id): return false
		occupied[plot_id]=true
		if complete.ready and complete.records.has(id): continue
		var p: Dictionary=plots[plot_id]
		var item: Dictionary=_resolve(row,p)
		if item.is_empty(): return false
		records[id]=item
		_index(item)
	var replaced: int=0
	if complete.ready:
		for id in complete.records:
			var lot: String=str(id).trim_prefix("ae7:")
			if not plots.has(lot): return false
			if occupied.has(lot): replaced+=1
	if records.size()!=raw.buildings.size()-replaced:
		complete.ready=false
		return false
	if complete.ready and not districts.call("adopt_complete",complete.survey):
		complete.ready=false
		return false
	ready=true
	return true

func _resolve(row: Dictionary,plot: Dictionary) -> Dictionary:
	var p: Vector2=plot.point
	var facing: Vector2=plot.facing
	var right:=Vector2(facing.y,-facing.x)
	var size: Vector2=plot.size*0.88
	var lo: float=INF
	var hi: float=-INF
	var nx: int=ceili(size.x/0.25)
	var nz: int=ceili(size.y/0.25)
	for z in range(nz+1):
		for x in range(nx+1):
			var q: Vector2=p+right*lerpf(-size.x*0.5,size.x*0.5,float(x)/nx)+facing*lerpf(-size.y*0.5,size.y*0.5,float(z)/nz)
			var h: float=land.call("height",q)
			if not is_finite(h): return {}
			lo=minf(lo,h)
			hi=maxf(hi,h)
	var base: float=hi+0.035
	var threshold: Vector2=p+facing*(size.y*0.5)
	var max_length: float=minf(3.1,threshold.distance_to(plot.frontage)-0.85)
	var ramp_length: float=0.0
	var end_y: float=0.0
	for length in [1.4,1.8,2.2,2.6,3.0]:
		if float(length)>max_length: continue
		var end: Vector2=threshold+facing*float(length)
		var h: float=land.call("height",end)
		if not is_finite(h) or absf(base-h)/float(length)>0.30: continue
		var good: bool=true
		var count: int=ceili(float(length)/0.20)
		for j in range(count+1):
			var t: float=float(j)/count
			var q: Vector2=threshold+facing*float(length)*t
			for lateral in [-RAMP_HALF,0.0,RAMP_HALF]:
				var pos: Vector2=q+right*float(lateral)
				if not land.call("candidate_walkable",pos) or absf(maxf(base+(h-base)*t,float(land.call("height",pos)))-float(land.call("height",pos)))>0.72:
					good=false
		if good:
			ramp_length=float(length)
			end_y=h
			break
	if ramp_length<=0.0: return {}
	var record: Dictionary=row.duplicate(true)
	record.merge({"point":p,"facing":facing,"right":right,"yaw":atan2(facing.x,facing.y),"size":size,"base":base,"bottom":lo-0.18,"threshold":threshold,"ramp_length":ramp_length,"ramp_end":threshold+facing*ramp_length,"ramp_end_y":end_y,"entry":threshold+facing*maxf(0.65,ramp_length*0.45),"district":plot.district},true)
	return record

func _index(row: Dictionary) -> void:
	var p: Vector2=row.point
	var radius: float=row.size.length()*0.5+float(row.ramp_length)+1.0
	var margin:=Vector2.ONE*radius
	var lo:=Vector2i(((p-margin)/CELL).floor())
	var hi:=Vector2i(((p+margin)/CELL).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not cells.has(key): cells[key]=[]
			cells[key].append(row.id)

func nearby(p: Vector2) -> Array:
	if not ready or not p.is_finite(): return []
	return cells.get(Vector2i((p/CELL).floor()),[])

func blocked(p: Vector2) -> bool:
	if complete.ready and complete.blocked(p): return true
	for id in nearby(p):
		if failed.has(id): continue
		var row: Dictionary=records[id]
		var d: Vector2=p-row.point
		if absf(d.dot(row.right))<row.size.x*0.5+BODY_MARGIN and absf(d.dot(row.facing))<row.size.y*0.5+BODY_MARGIN: return true
	return false

func surface_height(p: Vector2) -> float:
	var ground: float=land.call("height",p)
	if complete.ready: ground=complete.surface_height(p,ground)
	for id in nearby(p):
		if failed.has(id): continue
		var row: Dictionary=records[id]
		var d: Vector2=p-row.threshold
		var along: float=d.dot(row.facing)
		if along>=0.0 and along<=float(row.ramp_length) and absf(d.dot(row.right))<=RAMP_HALF:
			return maxf(ground,lerpf(float(row.base),float(row.ramp_end_y),along/float(row.ramp_length)))
	return ground

func chunk_records() -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if not ready: return out
	for row in records.values():
		var cell:=Vector2i((row.point/CELL).floor())
		out.append({"key":"ae7_"+str(row.plot),"x":cell.x,"z":cell.y,"kind":"annex_building","ae7":true,"id":row.id})
	out.append_array(complete.chunk_records())
	return out

func _stone() -> Material:
	if stone==null:
		stone=HD.surface_material("stone_wall",Color("#81796a"),0.93)
		if stone==null:
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color("#81796a")
			mat.roughness=0.93
			stone=mat
	return stone

func _box(root: Node3D,center: Vector3,size: Vector3) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=_stone()
	node.position=center
	root.add_child(node)
	return node

func build(id: String) -> Node3D:
	if ready and complete.ready and complete.records.has(id): return complete.build(id)
	if not ready or not records.has(id) or failed.has(id): return null
	var row: Dictionary=records[id]
	var size: Vector2=row.size
	var shell_row: Dictionary={"id":id,"type":row.type,"w":size.x,"d":size.y,"door":1,"plans":[{}],"ae7_variant":row.variant,"ae7_large":row.large,"ae7_brick":row.brick}
	var shell: Node3D=MASONRY.shell(size.x,size.y) if row.get("architecture","")=="masonry_hall" else SHELL.build(shell_row,{})
	if shell==null or not shell.get_meta("hf2_artist_shell",false):
		if shell!=null: shell.free()
		failed[id]=true
		return null
	var root:=Node3D.new()
	root.name="AE7_"+str(row.plot)
	root.position=Vector3(row.point.x,float(row.base),row.point.y)
	root.rotation.y=row.yaw
	root.add_child(shell)
	var depth: float=float(row.base)-float(row.bottom)
	var footing: MeshInstance3D=_box(root,Vector3(0,-depth*0.5,0),Vector3(size.x+0.06,depth,size.y+0.06))
	footing.name="GradeAdaptedStoneFoundation"
	# One technical stone wedge matches the analytic ramp surface. The original
	# terrain clips the bottom; no new terrain grid or per-frame deformation.
	var length: float=row.ramp_length
	var end_y: float=float(row.ramp_end_y)-float(row.base)
	var near_z: float=size.y*0.5
	var far_z: float=near_z+length
	var bottom: float=minf(-depth,end_y-0.22)
	var vertices: Array[Vector3]=[Vector3(-RAMP_HALF,0,near_z),Vector3(RAMP_HALF,0,near_z),Vector3(RAMP_HALF,end_y,far_z),Vector3(-RAMP_HALF,end_y,far_z),Vector3(-RAMP_HALF,bottom,near_z),Vector3(RAMP_HALF,bottom,near_z),Vector3(RAMP_HALF,bottom,far_z),Vector3(-RAMP_HALF,bottom,far_z)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[0,1,2,3],[4,7,6,5],[0,4,5,1],[3,2,6,7],[0,3,7,4],[1,5,6,2]]:
		for i in [0,1,2,0,2,3]:
			var v: Vector3=vertices[face[i]]
			st.set_uv(Vector2(v.x+v.z,v.y+v.z)*0.7)
			st.add_vertex(v)
	st.generate_normals()
	var ramp:=MeshInstance3D.new()
	ramp.name="GradeAdaptedEntranceRamp"
	ramp.mesh=st.commit()
	ramp.material_override=_stone()
	root.add_child(ramp)
	root.set_meta("ae7_artist",true)
	root.set_meta("ae7_plot",row.plot)
	return root

func room_record(id: String) -> Dictionary:
	if ready and complete.ready and complete.records.has(id): return complete.room_record(id)
	if not ready or not records.has(id) or failed.has(id): return {}
	var row: Dictionary=records[id]
	var size: Vector2=row.size-Vector2.ONE*0.28
	return {"id":row.id,"name":row.name,"type":row.type,"ae7_interior":true,"architecture":row.get("architecture",""),"artist_furnishings":row.furnishings,"large":row.large,"w":size.x,"d":size.y,"plans":[{"w":size.x,"d":size.y,"spawn":{"x":0.0,"z":size.y*0.5-0.55},"blocks":[],"doors":[],"spots":[],"lights":[],"items":[]}]}

func nearest(p: Vector2,loaded: Dictionary) -> Dictionary:
	if ready and complete.ready:
		var authored: Dictionary=complete.nearest(p,loaded)
		if not authored.is_empty(): return authored
	var best: Dictionary={}
	var distance: float=1.65
	for id in nearby(p):
		if failed.has(id): continue
		var row: Dictionary=records[id]
		if not loaded.has("ae7_"+str(row.plot)): continue
		var d: float=p.distance_to(row.entry)
		if d<distance and not blocked(p):
			distance=d
			best={"name":row.name,"point":row.entry,"room":room_record(id)}
	return best

func pending_entry(p: Vector2,loaded: Dictionary) -> Dictionary:
	return complete.pending_entry(p,loaded) if ready and complete.ready else {}

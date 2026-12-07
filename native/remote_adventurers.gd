extends Node3D
# Remote avatars are visual only: no collider, combat, NPC or reward authority.
const AVATAR=preload("res://modular_avatar.gd")
const SKINS=preload("res://skin_rules.gd")
var skin_catalogue: Dictionary={}
const CAP=12
const RANGE=22.0
var actors: Dictionary={}
var failed: Dictionary={}
var build_at: int=0
var last_room: Variant="unset"
var built_this_frame: bool=false

func configure_skins(c: Dictionary) -> void:
	clear()
	skin_catalogue=c.duplicate(true)

func clear() -> void:
	for id in actors.keys(): _remove(id)
	failed.clear()
	last_room="unset"

func _remove(id: String) -> void:
	var node: Node3D=actors[id]["node"]
	if is_instance_valid(node):
		node.hide()
		node.queue_free()
	actors.erase(id)

func _create(p: Dictionary,dest: Vector3,quality: String,reduce: bool,wind: Vector2) -> Dictionary:
	var node:=Node3D.new()
	add_child(node)
	node.hide()
	node.position=dest
	var rig: Node3D=AVATAR.new()
	node.add_child(rig)
	var skin_id: Variant=p.get("skinId")
	var use_skin: bool=SKINS.is_approved(skin_catalogue,skin_id)
	var ok: bool=bool(rig.call("build_skin",skin_catalogue["skins"][skin_id])) if use_skin else bool(rig.call("build",p["equip"]))
	if not ok:
		node.queue_free()
		return {}
	rig.call("cloth_quality",quality,reduce,wind)
	var tag:=Label3D.new()
	tag.text=str(p["name"])
	tag.font_size=32
	tag.pixel_size=0.005
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate=Color("#b2efe3")
	tag.outline_size=7
	tag.position.y=2.06
	node.add_child(tag)
	node.rotation.y=float(p["angle"])
	node.show()
	return {"node":node,"rig":rig,"equip":p["equip"].duplicate(true),"skinId":p.get("skinId")}

func sync(peers: Array,room_key: Variant,origin: Vector3,local: Vector2,allowed: Callable,height: Callable,quality: String,reduce: bool,wind: Vector2,dt: float,allow_build: bool,now: int) -> void:
	built_this_frame=false
	if room_key=="private-home":
		clear()
		return
	if room_key!=last_room:
		clear()
		last_room=room_key
	var candidates: Array=[]
	for p in peers:
		if p["room"]!=room_key or local.distance_squared_to(p["display"])>RANGE*RANGE: continue
		var point: Vector2=p["display"]+Vector2(origin.x,origin.z)
		if not bool(allowed.call(point)): continue
		candidates.append(p)
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return local.distance_squared_to(a["display"])<local.distance_squared_to(b["display"]))
	var wanted: Dictionary={}
	for p in candidates.slice(0,CAP): wanted[p["id"]]=p
	for id in actors.keys():
		if not wanted.has(id): _remove(id)
	for id in failed.keys():
		if not wanted.has(id): failed.erase(id)
	for id in wanted:
		var p: Dictionary=wanted[id]
		var point: Vector2=p["display"]+Vector2(origin.x,origin.z)
		var dest:=Vector3(point.x,float(height.call(point)),point.y)
		var entry: Dictionary=actors.get(id,{})
		if (entry.is_empty() or entry["equip"]!=p["equip"] or entry.get("skinId")!=p.get("skinId")) and allow_build and not built_this_frame and now>=build_at and now>=int(failed.get(id,0)):
			built_this_frame=true
			build_at=now+350
			var replacement: Dictionary=_create(p,dest,quality,reduce,wind)
			if replacement.is_empty():
				failed[id]=now+10000
			else:
				if not entry.is_empty(): _remove(id)
				actors[id]=replacement
				entry=replacement
				failed.erase(id)
		if entry.is_empty(): continue
		var node: Node3D=entry["node"]
		var rig: Node3D=entry["rig"]
		var travel: float=Vector2(dest.x-node.position.x,dest.z-node.position.z).length()
		if travel>8.0: travel=0.0
		var speed: float=clampf(travel/maxf(dt,0.001),0.0,6.0)
		var moving: bool=travel>0.001 and speed>0.12 and now-int(p["seen"])<1800
		# Network interpolation changes instantaneous translation speed inside
		# each 250ms packet window. Use measured packet velocity for gait.
		var gait_speed: float=clampf(float(p.get("speed",speed)),0.0,6.0)
		if moving and gait_speed<0.15: gait_speed=speed
		node.position=dest
		node.rotation.y=float(p["angle"])
		rig.call("move_animation","run" if moving and p["run"] else "walk" if moving else "idle",gait_speed if moving else 0.0)
		rig.call("cloth_quality",quality,reduce,wind)
		rig.call("set_ground_query",height)

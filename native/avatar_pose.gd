extends SkeletonModifier3D
# Temporary pose corrections are applied after AnimationPlayer, then Godot
# restores its underlying animated pose. No cumulative rotation or root motion.
const TWO_HAND=["greatsword","spear","halberd","scythe","warhammer","crossbow"]
var avatar: Node3D
var floor_query: Callable
var feet_baseline: Dictionary={}
var foot_offsets: Dictionary={}
var last_foot_world: Dictionary={}
var planted: Dictionary={}
var stance_latched: Dictionary={}
const AAA11=preload("res://aaa11_motion.gd")
var last_root:=Vector3.INF
var active_speed: float=0.0
var corrections_enabled: bool=true
var last_grip_error: float=-1.0
var finger_count: int=0
var solved_feet: int=0

func configure(actor: Node3D) -> void:
	avatar=actor
	var skeleton: Skeleton3D=get_skeleton()
	if skeleton==null: return
	for side in ["l","r"]:
		var i: int=skeleton.find_bone("foot_"+side)
		if i>=0:
			feet_baseline[side]=skeleton.to_global(skeleton.get_bone_global_pose(i).origin).y-avatar.global_position.y
			foot_offsets[side]=0.0

func reset_feet() -> void:
	for key in foot_offsets: foot_offsets[key]=0.0
	last_root=Vector3.INF
	last_foot_world.clear()
	planted.clear()
	stance_latched.clear()

static func joint_solution(a: Vector3,b: Vector3,c: Vector3,goal: Vector3) -> Dictionary:
	var upper: float=a.distance_to(b)
	var lower: float=b.distance_to(c)
	var v: Vector3=goal-a
	if upper<0.0001 or lower<0.0001 or v.length()<0.0001: return {}
	var direction: Vector3=v.normalized()
	var distance: float=clampf(v.length(),absf(upper-lower)+0.0001,upper+lower-0.0001)
	var pole: Vector3=b-a-direction*(b-a).dot(direction)
	if pole.length_squared()<0.000001:
		var fallback: Vector3=Vector3.UP if absf(direction.dot(Vector3.UP))<0.95 else Vector3.RIGHT
		pole=fallback-direction*fallback.dot(direction)
	pole=pole.normalized()
	var along: float=(upper*upper-lower*lower+distance*distance)/(2.0*distance)
	var bend: float=sqrt(maxf(0.0,upper*upper-along*along))
	return {"middle":a+direction*along+pole*bend,"end":a+direction*distance}

func _point(s: Skeleton3D,i: int) -> Vector3:
	return s.get_bone_global_pose(i).origin

func _aim(s: Skeleton3D,bone: int,old_dir: Vector3,new_dir: Vector3,weight: float) -> void:
	if old_dir.length_squared()<0.000001 or new_dir.length_squared()<0.000001: return
	var rotation:=Quaternion(old_dir.normalized(),new_dir.normalized())
	var parent: int=s.get_bone_parent(bone)
	var frame: Quaternion=s.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
	var delta: Quaternion=frame.inverse()*rotation*frame
	var current: Quaternion=s.get_bone_pose_rotation(bone)
	s.set_bone_pose_rotation(bone,current.slerp((delta*current).normalized(),clampf(weight,0.0,1.0)))
	s.force_update_bone_child_transform(bone)

func _solve(s: Skeleton3D,upper: int,middle: int,end: int,goal: Vector3,weight: float) -> bool:
	if mini(upper,mini(middle,end))<0: return false
	if s.get_bone_parent(middle)!=upper or s.get_bone_parent(end)!=middle: return false
	var a: Vector3=_point(s,upper)
	var b: Vector3=_point(s,middle)
	var c: Vector3=_point(s,end)
	var wanted: Dictionary=joint_solution(a,b,c,goal)
	if wanted.is_empty(): return false
	var end_rotation: Quaternion=s.get_bone_global_pose(end).basis.orthonormalized().get_rotation_quaternion()
	_aim(s,upper,b-a,wanted["middle"]-a,weight)
	b=_point(s,middle)
	c=_point(s,end)
	_aim(s,middle,c-b,wanted["end"]-b,weight)
	# Keep the animated terminal orientation instead of twisting the wrist/boot.
	var parent_rotation: Quaternion=s.get_bone_global_pose(middle).basis.orthonormalized().get_rotation_quaternion()
	var q: Quaternion=(parent_rotation.inverse()*end_rotation).normalized()
	s.set_bone_pose_rotation(end,q)
	s.force_update_bone_child_transform(end)
	return true

func _curl(s: Skeleton3D,side: String,amount: float) -> void:
	var hand: int=s.find_bone("hand_"+side)
	if hand<0: return
	var normal: Vector3=s.get_bone_global_pose(hand).basis.x.normalized()*(1.0 if side=="l" else -1.0)
	for name in ["index","middle","ring","pinky"]:
		for j in range(1,4):
			var bone: int=s.find_bone("%s_0%d_%s" % [name,j,side])
			var next: int=s.find_bone("%s_0%d_%s" % [name,j+1,side])
			if next<0 and j==3: next=s.find_bone(name+"_04_leaf_"+side)
			if bone<0 or next<0: continue
			var direction: Vector3=_point(s,next)-_point(s,bone)
			if direction.length_squared()<0.000001: continue
			var desired: Vector3=direction.normalized()+normal*(0.43 if j==1 else 0.62)
			_aim(s,bone,direction,desired,amount)
			finger_count+=1
	# Gentle opposing thumb articulation, not a fully authored grip pose.
	var thumb: int=s.find_bone("thumb_01_"+side)
	var thumb_next: int=s.find_bone("thumb_02_"+side)
	var middle: int=s.find_bone("middle_01_"+side)
	if mini(thumb,mini(thumb_next,middle))>=0:
		var direction: Vector3=_point(s,thumb_next)-_point(s,thumb)
		var toward: Vector3=_point(s,middle)-_point(s,thumb)+normal*0.025
		_aim(s,thumb,direction,direction.normalized().lerp(toward.normalized(),0.45),amount)
		finger_count+=1

func _secondary_grip(s: Skeleton3D,design: String) -> void:
	last_grip_error=-1.0
	var weapon: Node3D=avatar.get("weapon")
	if not is_instance_valid(weapon): return
	# Weapon origin and its local +Y grip are defined by the original browser export.
	# Use the live animated primary hand transform, not last frame's displayed mesh.
	var attachment: Transform3D=Transform3D.IDENTITY
	var found: bool=false
	for binding in avatar.get("rigid_binds"):
		if binding["node"]==weapon:
			attachment=avatar.call("_bone_transform",int(binding["bone"]))*binding["offset"]
			found=true
			break
	if not found: return
	var secondary: String="r" if design=="longbow" else "l"
	var hand: int=s.find_bone("hand_"+secondary)
	if hand<0: return
	var palm: Vector3=avatar.call("_palm_point",secondary,true)
	var palm_skeleton: Vector3=s.to_local(avatar.to_global(palm))
	var wrist_delta: Vector3=palm_skeleton-_point(s,hand)
	var reach: Vector3=Vector3(0,0.27,0)
	# Bow string hand is constrained only in the authored bow attack.
	# No claim of dynamic string deformation: that is an asset/animation follow-up.
	if design=="longbow": reach=Vector3(0,0,-0.23)
	var grip: Vector3=s.to_local(avatar.to_global(attachment*reach))
	var shoulder: int=s.find_bone("upperarm_"+secondary)
	var elbow: int=s.find_bone("lowerarm_"+secondary)
	if shoulder<0 or elbow<0: return
	var desired: Vector3=grip-wrist_delta
	if _solve(s,shoulder,elbow,hand,desired,1.0):
		var final_palm: Vector3=avatar.call("_palm_point",secondary,true)
		last_grip_error=s.to_local(avatar.to_global(final_palm)).distance_to(grip)

func _feet(s: Skeleton3D) -> void:
	solved_feet=0
	if not floor_query.is_valid() or not corrections_enabled or not str(avatar.get("combat_pose")).is_empty():
		reset_feet()
		return
	var root_pos: Vector3=avatar.global_position
	if last_root.is_finite() and last_root.distance_to(root_pos)>0.8: reset_feet()
	last_root=root_pos
	var dt: float=clampf(get_process_delta_time(),0.001,0.05)
	for side in feet_baseline:
		var foot: int=s.find_bone("foot_"+side)
		var upper: int=s.find_bone("thigh_"+side)
		var lower: int=s.find_bone("calf_"+side)
		if mini(foot,mini(upper,lower))<0: continue
		var point: Vector3=s.to_global(_point(s,foot))
		var floor_y: float=float(floor_query.call(Vector2(point.x,point.z)))
		if not is_finite(floor_y): continue
		var relative: float=point.y-root_pos.y-float(feet_baseline[side])
		var stance: float=1.0-smoothstep(0.025,0.14,relative)
		if active_speed>4.0: stance*=0.75
		var offset: float=clampf(floor_y-root_pos.y,-0.18,0.18)*stance
		foot_offsets[side]=lerpf(float(foot_offsets[side]),offset,1.0-exp(-dt*18.0))
		var weight: float=AAA11.stance_weight(relative,active_speed)
		if weight>0.75 and not stance_latched.has(side):
			planted[side]=point
			stance_latched[side]=true
		elif weight<0.25:
			planted.erase(side)
			stance_latched.erase(side)
		var corrected: Vector3=point+Vector3.UP*float(foot_offsets[side])
		if planted.has(side):
			var anchor: Vector3=planted[side]
			if Vector2(point.x-anchor.x,point.z-anchor.z).length()>0.16:
				planted.erase(side)
			else: corrected=AAA11.planted_goal(corrected,anchor,weight*0.55)
		if corrected.distance_to(point)>0.001:
			var goal: Vector3=s.to_local(corrected)
			if _solve(s,upper,lower,foot,goal,1.0): solved_feet+=1
		last_foot_world[side]=s.to_global(_point(s,foot))

func _idle_head(s: Skeleton3D) -> void:
	# Bounded ambient NPC movement, in the same post-animation modifier
	# as accessories. Does not touch combat, locomotion or two-handed grips.
	if not bool(avatar.get("gear").get("_npc",false)) or bool(avatar.get("cloth_reduce")): return
	if str(avatar.get("locomotion_mode"))!="idle" or not str(avatar.get("combat_pose")).is_empty(): return
	var head: int=s.find_bone("head")
	if head<0: return
	var t: float=float(avatar.get("appearance_clock"))
	var phase: float=float(avatar.get("idle_phase"))*TAU
	var yaw: float=sin(t*0.47+phase)*0.048+sin(t*0.19+phase*2.0)*0.035
	var tilt: float=sin(t*0.34+phase)*0.021
	var parent: int=s.get_bone_parent(head)
	var parent_frame: Quaternion=s.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
	var delta: Quaternion=parent_frame.inverse()*Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,tilt)*parent_frame
	s.set_bone_pose_rotation(head,(delta*s.get_bone_pose_rotation(head)).normalized())
	s.force_update_bone_child_transform(head)

func _first_person_ready(s: Skeleton3D) -> void:
	if not bool(avatar.get("first_view_active")): return
	var weight: float=float(avatar.get("first_view_weight"))
	if weight<0.015 or bool(avatar.call("is_attack_pose")): return
	var view: Transform3D=avatar.get("first_view_transform")
	var f: String=avatar.call("visual_weapon_family",preload("res://combat_rules.gd").weapon(str(avatar.get("gear").get("weapon",""))))
	var guard: bool=str(avatar.get("combat_pose"))=="guard"
	for side in ["r","l"]:
		if side=="l" and not guard and f not in ["bow","crossbow","greatsword","polearm","hammer","scythe","unarmed"] and not is_instance_valid(avatar.get("shield")): continue
		var goal: Vector3=s.to_local(view*preload("res://pc_weapon_pose.gd").ready_offset(f,side,guard))
		var shoulder: int=s.find_bone("upperarm_"+side)
		var elbow: int=s.find_bone("lowerarm_"+side)
		var hand: int=s.find_bone("hand_"+side)
		_solve(s,shoulder,elbow,hand,goal,weight)

func _process_modification() -> void:
	var s: Skeleton3D=get_skeleton()
	if s==null or not is_instance_valid(avatar) or not avatar.is_visible_in_tree(): return
	# Blend only the local graph/attack boundary, before grip and foot IK.
	var remaining: float=float(avatar.get("graph_blend"))
	if remaining>0.0:
		var old: Dictionary=avatar.get("graph_pose")
		var weight: float=smoothstep(0.0,0.12,remaining)
		for index in old:
			var current: Quaternion=s.get_bone_pose_rotation(int(index))
			s.set_bone_pose_rotation(int(index),current.slerp(old[index],weight).normalized())
		s.force_update_all_bone_transforms()
	if not corrections_enabled:
		finger_count=0
		last_grip_error=-1.0
		solved_feet=0
		return
	var gear: Dictionary=avatar.get("gear")
	var index: Dictionary=avatar.get("source_index")
	var design: String=str(index.get(str(gear.get("weapon","")),{}).get("design",""))
	var two: bool=design in TWO_HAND and is_instance_valid(avatar.get("weapon"))
	var bow: bool=design=="longbow"
	var attack: String=str(avatar.get("combat_pose"))
	_first_person_ready(s)
	finger_count=0
	if is_instance_valid(avatar.get("weapon")) and (two or (bow and attack.begins_with("bow"))): _secondary_grip(s,design)
	else: last_grip_error=-1.0
	if is_instance_valid(avatar.get("weapon")) and (not bow or attack.begins_with("bow")): _curl(s,"r",0.9)
	if (bow and is_instance_valid(avatar.get("weapon"))) or two or is_instance_valid(avatar.get("shield")): _curl(s,"l",0.9)
	_idle_head(s)
	# Authored seated/resting poses must not be pulled back to standing by foot IK.
	if str(avatar.get("npc_activity_role")).is_empty(): _feet(s)
	else: solved_feet=0

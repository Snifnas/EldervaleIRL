extends RefCounted
const TIMING=preload("res://combat_timing.gd")
const SESSION=preload("res://combat_session.gd")
static func run(c: Dictionary) -> String:
	for type in ["sword","bow","staff","axe","dagger"]:
		for action in ["attack","heavy","special"]:
			var plan: Dictionary=TIMING.plan(type,action,1)
			var events: Array=[]
			for i in range(200): events.append_array(TIMING.advance(plan,1.0/30.0))
			if events!=["release","impact","end"] or not TIMING.advance(plan,1).is_empty(): return "Duplicate / missing contact "+type+" "+action
			var cancelled: Dictionary=TIMING.plan(type,action,1)
			cancelled["cancelled"]=true
			if not TIMING.advance(cancelled,10).is_empty(): return "Cancelled attack emitted damage"
	var before: Dictionary=c["base"].duplicate(true)
	for skill in before["xp"]: before["xp"][skill]=200000000
	var fight: RefCounted=SESSION.new()
	if not fight.call("start",c,before,"alderwick-0","story",1796040000000,"practice:0",1234): return "Live session unavailable"
	fight.call("begin_live")
	var p: Vector2=fight.call("enemy_position")
	var line:=func(_a: Vector2,_b: Vector2): return true
	var walk:=func(_a: Vector2): return true
	var safe:=func(_a: Vector2): return false
	var hp: int=int(fight.get("e")["hp"])
	if not fight.call("live_action","attack",p,line): return "Live attack rejected"
	fight.call("live_step",1.0/30.0,p,walk,line,safe,1796040000033)
	if fight.get("e")["hp"]!=hp: return "Hit before contact"
	fight.call("cancel_motion")
	for i in range(40): fight.call("live_step",1.0/30.0,p,walk,line,safe,1796040000100+i*33)
	if fight.get("e")["hp"]!=hp: return "Cancelled attack hit"
	if not fight.call("live_action","attack",p,line): return "Second attack rejected"
	for i in range(40): fight.call("live_step",1.0/30.0,p,walk,line,safe,1796040002000+i*33)
	if fight.get("outcome")!="Victory" or fight.get("s")["combatV56"]["ledger"].size()!=1: return "Live encounter did not record victory"
	var events: Array=fight.call("drain_events")
	var releases: int=0
	var victories: int=0
	for event in events:
		if event["kind"]=="release": releases+=1
		if event["kind"]=="victory": victories+=1
	if releases!=1 or victories!=1 or not fight.call("drain_events").is_empty(): return "Presentation events duplicated or lost"
	for i in range(40): fight.call("live_step",1.0/30.0,p,walk,line,safe,1796040004000+i*33)
	if fight.get("s")["combatV56"]["ledger"].size()!=1: return "Live victory repeated"
	return ""

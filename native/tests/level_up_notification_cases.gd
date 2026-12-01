extends RefCounted
const TOAST=preload("res://level_up_notification.gd")

static func run() -> String:
	var events: Array[Dictionary]=[]
	for i in range(24):
		events.append({"skill":"Skill "+str(i),"from_level":24,"to_level":26,"levels_gained":2,"xp_gained":1250,"next_level_progress":0.28,"milestones":[25]})
	var pages: Array[Dictionary]=TOAST.pages(events)
	if pages.size()!=8 or pages[0]["events"].size()!=3 or pages[-1]["index"]!=8 or pages[-1]["events"][-1]["skill"]!="Skill 23": return "LV3 pagination lost a skill"
	if not TOAST.pages([{"skill":"bad","from_level":2,"to_level":1}]).is_empty(): return "LV3 invalid event rendered"
	if TOAST.xp_text(1250)!="+1,250 XP" or TOAST.detail(events[0])!="Level 25 milestone reached": return "LV3 reward label"
	var cape: Dictionary={"to_level":99,"earned_cape":"Magic cape"}
	if TOAST.detail(cape)!="Cape of Accomplishment earned": return "LV3 mastery label"
	if TOAST.detail({"to_level":99})!="Skill mastery achieved": return "LV3 fabricated cape"
	if TOAST.detail({"unlocked_regions":["Briarwood","Amber Fields"]})!="Briarwood unlocked  +1 more": return "LV3 region detail"
	var early: Dictionary=TOAST.phase(0.5,false)
	var reveal: Dictionary=TOAST.phase(1.6,false)
	var reduced: Dictionary=TOAST.phase(0.5,true)
	if early["count"]!=0.0 or reveal["count"]!=1.0 or float(reveal["progress"])<=0.0 or float(reveal["progress"])>=1.0: return "LV3 reveal timing"
	if reduced["count"]!=1.0 or reduced["slide"]!=0.0 or reduced["shine"]!=0.0: return "LV3 reduced motion"
	if TOAST.card_size(Vector2(320,360),3).x>288.0 or TOAST.card_size(Vector2(1280,720),1).x!=376.0: return "LV3 responsive card width"
	return ""

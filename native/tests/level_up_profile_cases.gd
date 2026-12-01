extends RefCounted
const P=preload("res://level_up_profiles.gd")
const FX=preload("res://level_up_fireworks.gd")
const TOAST=preload("res://level_up_notification.gd")
const POLICY=preload("res://level_up_presentation.gd")

static func run(c: Dictionary) -> String:
	if POLICY.quality("high",0.70,4)!="classic" or POLICY.quality("ultra",1.0,0)!="ultra" or POLICY.visual("full",true)!="subtle" or POLICY.visual("off",true)!="off" or POLICY.mode("invalid")!="full": return "LV6 adaptive settings policy"
	var keys: Dictionary={}
	for skill in c["skills"]:
		if not P.SKILLS.has(skill): return "Missing skill signature: "+str(skill)
		var s: Dictionary=P.skill(skill)
		var key: String=str(s["primary"])+str(s["accent"])+str(s["marks"])+str(s["shape"])
		if keys.has(key): return "Duplicate skill signature"
		keys[key]=true
	if keys.size()!=24 or P.SKILLS.size()!=24: return "LV5 skill coverage"
	var events: Array[Dictionary]=[{"skill":"Strength","tier":"normal","from_level":1,"to_level":2},{"skill":"Magic","tier":"mastery","from_level":98,"to_level":99}]
	if P.tier(events)!="mastery" or P.lead(events)["skill"]!="Magic" or P.duration("mastery")!=9.5 or P.duration("normal")!=7.0: return "LV5 mastery precedence"
	var pages: Array[Dictionary]=TOAST.pages(events)
	if pages.size()!=2 or pages[0]["events"][0]["skill"]!="Magic": return "LV5 mastery notification order"
	for quality in ["classic","balanced","high","ultra","cinematic"]:
		var normal: Dictionary=FX.plan(quality,false,false,0.0)
		var mastery: Dictionary=FX.plan(quality,false,false,0.0,"mastery")
		var indoor: Dictionary=FX.plan(quality,true,false,0.0,"mastery")
		var reduced: Dictionary=FX.plan(quality,false,true,0.0,"mastery")
		if mastery["budget"]<=normal["budget"] or mastery["budget"]>800 or mastery["rockets"]>5 or not mastery["beam"]: return "LV5 mastery budget"
		if indoor["rockets"]!=2 or indoor["budget"]>144 or reduced["budget"]!=0 or reduced["beam"]: return "LV5 safe variant"
	return ""

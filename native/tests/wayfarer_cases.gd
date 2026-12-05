extends RefCounted
const V=preload("res://wayfarer_chronicler.gd")
const A=preload("res://npc_appearance.gd")
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run() -> String:
	var data: Dictionary=V.person()
	if not V.identity(data) or V.identity({"id":V.ID}) or data["gate"]!="alderwick": return "VG2 identity"
	var outfit: Dictionary=A.equipment(data,{})
	if not outfit.get("_wayfarer") or outfit.get("body")!=V.COAT or A.equipment({"name":"Other"},{}).has("_wayfarer"): return "VG2 outfit isolation"
	if V.site(func(_p: Vector2): return false)!=null: return "VG2 blocked site"
	if V.site(func(p: Vector2): return p==V.POINT)!=V.POINT: return "VG2 preferred site"
	var s: Dictionary={"name":"test"}
	if V.conversation(s)["mode"]!="offer" or s.has(P.FIELD): return "VG2 preview mutated"
	s[P.FIELD]={C.RDR2:P.fresh(C.RDR2,"test",2,STAMP)}
	var active: Dictionary=V.conversation(s)
	if active["mode"]!="active" or active["current"]["id"]!="ch3" or str(active).contains("ch4"): return "VG2 spoiler frontier"
	s[P.FIELD][C.RDR2]["owner"]="other"
	if V.conversation(s)["mode"]!="invalid": return "VG2 foreign record"
	s[P.FIELD][C.RDR2]["owner"]="test"
	for i in range(6):
		var current: Dictionary=P.projection(s,C.RDR2)["current"]
		if not P.append(s,C.RDR2,current["id"],STAMP): return "VG2 fixture progression"
	if V.conversation(s)["mode"]!="finished": return "VG2 completed dialogue"
	if not ResourceLoader.exists("res://assets/hud/silas-portrait.svg"): return "VG2 missing portrait"
	return ""

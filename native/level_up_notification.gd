extends Control
signal batch_started(events: Array[Dictionary])
# LV3: input-transparent, bounded, resolution-aware HUD. No gameplay writes.
# One page per three skills; use a larger medallion for the common single case.
const UI=preload("res://interface_style.gd")
const PROFILE=preload("res://level_up_profiles.gd")
const GOLD=Color("#e9c989")
const CREAM=Color("#f3e5c4")
const MUTED=Color("#b6ac95")
const DARK=Color("#181d19")
const MAX_PAGES: int=48
const PAGE_SIZE: int=3
const DURATION: float=7.0
const REVEAL: float=0.85
var _queue: Array[Dictionary]=[]
var _page: Dictionary={}
var _age: float=0.0
var _duration: float=7.0
var _page_tier: String="normal"
var _cape_art: Texture2D
var _reduced: bool=false
var _suppressed: bool=false
var _art: Dictionary={}
var _frame: StyleBoxFlat
var _inner: StyleBoxFlat
var _medal: StyleBoxFlat
var _bar: StyleBoxFlat
var _fill: StyleBoxFlat

static func pages(events: Array[Dictionary]) -> Array[Dictionary]:
	var valid: Array[Dictionary]=[]
	for e in events:
		if str(e.get("skill","")).is_empty(): continue
		var old: int=int(e.get("from_level",0))
		var next: int=int(e.get("to_level",0))
		if old<1 or next>99 or next<=old: continue
		valid.append(e.duplicate(true))
	# Mastery takes an individual page; put it first so the initial ceremony
	# and fanfare reveal the most important achievement together.
	var groups: Array=[]
	var remaining: Array[Dictionary]=[]
	for e in valid:
		if str(e.get("tier","normal"))=="mastery": groups.append([e])
		else: remaining.append(e)
	for j in range(0,remaining.size(),PAGE_SIZE): groups.append(remaining.slice(j,mini(remaining.size(),j+PAGE_SIZE)))
	var out: Array[Dictionary]=[]
	var total: int=groups.size()
	for i in range(total):
		out.append({"events":groups[i],"index":i+1,"total":total,"skills":valid.size()})
	return out

static func phase(age: float,reduced: bool,duration: float=DURATION) -> Dictionary:
	var t: float=clampf(age,0.0,duration)
	return {"opacity":smoothstep(0.0,0.27,t)*(1.0-smoothstep(duration-0.65,duration,t)),
		"slide":0.0 if reduced else -18.0*(1.0-smoothstep(0.0,0.40,t)),
		"count":1.0 if reduced else smoothstep(REVEAL,1.30,t),
		"progress":1.0 if reduced else smoothstep(1.20,1.95,t),
		"shine":0.0 if reduced else smoothstep(0.72,0.95,t)*(1.0-smoothstep(0.95,1.65,t))}

static func xp_text(xp: float) -> String:
	var raw: String=str(roundi(xp))
	var result: String=""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0: result+=","
		result+=raw.substr(i,1)
	return "+"+result+" XP"

static func detail(e: Dictionary) -> String:
	var cape: String=str(e.get("earned_cape",""))
	if not cape.is_empty(): return "Cape of Accomplishment earned"
	if int(e.get("to_level",0))==99: return "Skill mastery achieved"
	var regions: Array=e.get("unlocked_regions",[])
	if not regions.is_empty(): return str(regions[0])+" unlocked"+("  +%d more" % (regions.size()-1) if regions.size()>1 else "")
	var milestones: Array=e.get("milestones",[])
	if not milestones.is_empty(): return "Level %d milestone reached" % int(milestones[-1])
	var gained: int=int(e.get("levels_gained",1))
	return "%d levels gained" % gained if gained>1 else ""

static func card_size(viewport: Vector2,rows: int) -> Vector2:
	return Vector2(minf(maxf(1.0,viewport.x-32.0),376.0),226.0 if rows==1 else 58.0+float(rows)*76.0)

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=UI.THEME
	_cape_art=preload("res://assets/hud/mastery-cape.svg")
	resized.connect(queue_redraw)
	_frame=UI.surface(Color(0.068,0.085,0.067,0.97),Color("#c1a36a"),0.0)
	_frame.set_border_width_all(2)
	_frame.shadow_color=Color(0,0,0,0.48)
	_frame.shadow_size=8
	_frame.shadow_offset=Vector2(0,4)
	_inner=UI.surface(Color.TRANSPARENT,Color("#594b32"),0.0)
	_inner.draw_center=false
	_medal=UI.surface(Color("#29291e"),Color("#ae9059"),0.0)
	_medal.set_corner_radius_all(40)
	_bar=UI.surface(Color("#35382b"),Color("#615235"),0.0)
	_bar.set_corner_radius_all(3)
	_fill=UI.surface(Color("#d1a85f"),Color("#f0cc86"),0.0)
	_fill.set_corner_radius_all(3)
	set_process(false)
	hide()

func enqueue(events: Array[Dictionary],reduced: bool=false) -> void:
	_reduced=reduced
	var incoming: Array[Dictionary]=pages(events)
	if incoming.is_empty(): return
	# Only the first page starts world FX and musical audio.
	while not _queue.is_empty() and _queue.size()+incoming.size()>MAX_PAGES:
		_queue.pop_front()
		while not _queue.is_empty() and not _queue[0].has("batch_events"): _queue.pop_front()
	incoming[0]["batch_events"]=events.duplicate(true)
	_queue.append_array(incoming)
	if _page.is_empty() and not _suppressed: _next()

func set_context(reduced: bool,suppressed: bool) -> void:
	if reduced==_reduced and suppressed==_suppressed: return
	_reduced=reduced
	_suppressed=suppressed
	if not suppressed and _page.is_empty() and not _queue.is_empty(): _next()
	visible=not suppressed and not _page.is_empty()
	if visible: _refresh_draw()

func active() -> bool:
	return not _page.is_empty()

func cancel() -> void:
	_queue.clear()
	_page.clear()
	_age=0.0
	hide()
	set_process(false)

func _next() -> void:
	if _queue.is_empty():
		cancel()
		return
	_page=_queue.pop_front()
	_age=0.0
	var entries: Array[Dictionary]=[]
	for e in _page["events"]: entries.append(e)
	_page_tier=PROFILE.tier(entries)
	_duration=PROFILE.duration(_page_tier)
	var signature: Dictionary=PROFILE.skill(str(PROFILE.lead(entries).get("skill","")))
	_frame.border_color=GOLD if _page_tier=="mastery" else GOLD.lerp(signature["primary"],0.45)
	_medal.border_color=_frame.border_color
	_fill.bg_color=_frame.border_color
	for e in _page["events"]:
		var skill: String=str(e["skill"])
		if not _art.has(skill): _art[skill]=UI.skill_art(skill)
	visible=not _suppressed
	set_process(true)
	_refresh_draw()
	if _page.has("batch_events"):
		var batch: Array[Dictionary]=[]
		for event in _page["batch_events"]: batch.append(event)
		batch_started.emit(batch)

func _process(delta: float) -> void:
	if _page.is_empty() or _suppressed: return
	_age+=maxf(0.0,delta)
	if _age>=_duration:
		_next()
		return
	if _age<2.0 or _age-maxf(delta,0.0)<2.0 or _age>=_duration-0.65: _refresh_draw()

func _refresh_draw() -> void:
	self_modulate=Color(1,1,1,float(phase(_age,_reduced,_duration)["opacity"]))
	queue_redraw()

func _text(value: String,position: Vector2,width: float,font: Font,font_size: int,color: Color,center: bool=false) -> void:
	if width<=0.0: return
	var fit: String=value
	if font.get_string_size(fit,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
		while fit.length()>1 and font.get_string_size(fit+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
			fit=fit.left(fit.length()-1)
		fit+="…"
	draw_string(font,position,fit,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,font_size,color)

func _line(a: Vector2,b: Vector2,tint: Color=Color("#6b5838"),width: float=1.0) -> void:
	draw_line(a,b,tint,width,true)

func _diamond(p: Vector2,r: float,tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),tint)

func _icon(e: Dictionary,p: Vector2,extent: float,shine: float) -> void:
	var center: Vector2=p+Vector2.ONE*extent*0.5
	if shine>0.0: draw_circle(center,extent*0.56,Color(1.0,0.72,0.30,shine*0.12))
	draw_style_box(_medal,Rect2(p,Vector2.ONE*extent))
	draw_arc(center,extent*0.43,0,TAU,48,Color("#76613c"),1.0,true)
	var signature: Dictionary=PROFILE.skill(str(e["skill"]))
	var primary: Color=signature["primary"]
	draw_arc(center,extent*0.47,0,TAU,48,GOLD.lerp(primary,0.65),1.2,true)
	var art: Texture2D=_art.get(str(e["skill"]))
	if art!=null: draw_texture_rect(art,Rect2(p+Vector2.ONE*extent*0.19,Vector2.ONE*extent*0.62),false)
	_diamond(center+Vector2(0,extent*0.47),3.0,GOLD)

func _meter(p: Vector2,width: float,e: Dictionary,factor: float) -> void:
	if width<=0.0: return
	draw_style_box(_bar,Rect2(p,Vector2(width,7)))
	var fill_width: float=(width-2.0)*clampf(float(e.get("next_level_progress",0.0))*factor,0.0,1.0)
	if fill_width>=2.0: draw_style_box(_fill,Rect2(p+Vector2.ONE,Vector2(fill_width,5)))

func _single(e: Dictionary,r: Rect2,a: Dictionary) -> void:
	var cx: float=r.get_center().x
	var y: float=r.position.y
	var width: float=r.size.x-32.0
	_icon(e,Vector2(cx-28.0,y+35.0),56.0,float(a["shine"]))
	if str(e.get("tier",""))=="mastery" and not str(e.get("earned_cape","")).is_empty():
		if _cape_art!=null and float(a["count"])>0.0:
			draw_texture_rect(_cape_art,Rect2(Vector2(cx+40.0,y+40.0),Vector2(37,49)),false,Color(1,1,1,float(a["count"])))
	_text(str(e["skill"]),Vector2(r.position.x+16.0,y+111.0),width,UI.TITLE,23,CREAM,true)
	var lv: int=roundi(lerpf(float(e["from_level"]),float(e["to_level"]),float(a["count"])))
	_text(str(e["from_level"]),Vector2(cx-85.0,y+148.0),58.0,UI.BODY,24,MUTED,true)
	_line(Vector2(cx-14.0,y+138.0),Vector2(cx+12.0,y+138.0),GOLD,1.5)
	_line(Vector2(cx+5.0,y+132.0),Vector2(cx+12.0,y+138.0),GOLD,1.5)
	_line(Vector2(cx+5.0,y+144.0),Vector2(cx+12.0,y+138.0),GOLD,1.5)
	_text(str(lv),Vector2(cx+22.0,y+151.0),64.0,UI.TITLE,36,GOLD,true)
	_text(xp_text(float(e.get("xp_gained",0.0))),Vector2(r.position.x+16.0,y+171.0),width,UI.BOLD,16,CREAM,true)
	_meter(Vector2(r.position.x+27.0,y+180.0),r.size.x-54.0,e,float(a["progress"]))
	var next: String="Mastered" if int(e["to_level"])==99 else "Towards level %d" % (int(e["to_level"])+1)
	_text(next,Vector2(r.position.x+16.0,y+201.0),width,UI.BODY,12,MUTED,true)
	var extra: String=detail(e)
	if not extra.is_empty(): _text(extra,Vector2(r.position.x+12.0,y+216.0),r.size.x-24.0,UI.BOLD,13,GOLD,true)

func _multi_row(e: Dictionary,r: Rect2,a: Dictionary) -> void:
	var p: Vector2=r.position
	_icon(e,p+Vector2(8,9),44,float(a["shine"]))
	var x: float=p.x+62.0
	var text_width: float=r.size.x-72.0
	var lv: int=roundi(lerpf(float(e["from_level"]),float(e["to_level"]),float(a["count"])))
	_text(str(e["skill"]),Vector2(x,p.y+19.0),text_width*0.58,UI.TITLE,18,CREAM)
	_text("%d → %d" % [int(e["from_level"]),lv],Vector2(x+text_width*0.58,p.y+20.0),text_width*0.42,UI.BOLD,19,GOLD,true)
	_text(xp_text(float(e.get("xp_gained",0.0))),Vector2(x,p.y+37.0),text_width,UI.BODY,14,MUTED)
	_meter(Vector2(x,p.y+43.0),text_width,e,float(a["progress"]))
	var extra: String=detail(e)
	if extra.is_empty(): extra="Towards level %d" % (int(e["to_level"])+1) if int(e["to_level"])<99 else "Mastered"
	_text(extra,Vector2(x,p.y+64.0),text_width,UI.BODY,13,GOLD)

func _draw() -> void:
	if _page.is_empty() or _frame==null: return
	var a: Dictionary=phase(_age,_reduced,_duration)
	var events: Array=_page["events"]
	var extent: Vector2=card_size(size,events.size())
	var top: float=clampf(size.y-extent.y-12.0,8.0,50.0)
	var r:=Rect2(Vector2((size.x-extent.x)*0.5,top+float(a["slide"])),extent)
	draw_style_box(_frame,r)
	draw_style_box(_inner,r.grow(-5.0))
	for sign_x in [-1,1]:
		for sign_y in [-1,1]:
			var corner: Vector2=r.get_center()+Vector2(float(sign_x)*(r.size.x*0.5-9.0),float(sign_y)*(r.size.y*0.5-9.0))
			_diamond(corner,3.0,GOLD)
	var heading: String=PROFILE.heading(_page_tier) if events.size()==1 else "%d SKILLS LEVELLED UP" % int(_page["skills"])
	if _page_tier=="mastery" and str(events[0].get("earned_cape","")).is_empty(): heading="SKILL MASTERY"
	if int(_page["total"])>1: heading+="  %d/%d" % [int(_page["index"]),int(_page["total"])]
	_text(heading,Vector2(r.position.x+12.0,r.position.y+24.0),r.size.x-24.0,UI.TITLE,15,GOLD,true)
	_line(Vector2(r.position.x+20.0,r.position.y+31.0),Vector2(r.end.x-20.0,r.position.y+31.0))
	if events.size()==1: _single(events[0],r,a)
	else:
		for i in range(events.size()):
			var rr:=Rect2(r.position+Vector2(12,37+76*i),Vector2(r.size.x-24,72))
			_multi_row(events[i],rr,a)
			if i<events.size()-1: _line(Vector2(rr.position.x+4,rr.end.y),Vector2(rr.end.x-4,rr.end.y))

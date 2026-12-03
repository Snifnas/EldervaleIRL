extends SceneTree
const ROAD=preload("res://roadward_merchant.gd")
const CAL=preload("res://world_event_calendar.gd")
const PROG=preload("res://progress_commands.gd")
const ECON=preload("res://economy_commands.gd")
const SAVE=preload("res://save_contract.gd")
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	s["coins"]=10000
	var start: int=CAL.EPOCH
	var row: Dictionary=ROAD.active(start)
	assert(not row.is_empty() and ROAD.active(start+3*CAL.DAY).is_empty())
	var first: Array=ROAD.stock(c,row)
	assert(first.size()==5 and first==ROAD.stock(c,row))
	var second: Array=ROAD.stock(c,ROAD.active(start+7*CAL.DAY))
	assert(second.size()==5 and second!=first)
	assert(ROAD.stock(c,ROAD.active(start+21*CAL.DAY))==first)
	var third: Array=ROAD.stock(c,ROAD.active(start+14*CAL.DAY))
	assert(third.size()==5 and third!=first and third!=second)
	assert(ROAD.stock(c,{}).is_empty())
	var altered: Dictionary=row.duplicate(true)
	altered["start"]=start+7*CAL.DAY
	assert(ROAD.stock(c,altered).is_empty())
	assert(ROAD.person(row)["roadward"]==row["key"])
	var name: String=first[0]["name"]
	var price: int=ECON.price(c,s,name)
	var before: Dictionary=s.duplicate(true)
	var stamp: String=Time.get_datetime_string_from_unix_time(start)+".000Z"
	var cmd: Dictionary={"kind":"roadward_buy","item":name,"occurrence":row["key"]}
	var purchased: Dictionary=PROG.apply(c,s,cmd,stamp,start)
	assert(purchased.get("ok",false))
	assert(SAVE.same_json(before,s))
	var after: Dictionary=purchased["state"]
	assert(after["coins"]==before["coins"]-price)
	assert(after["inventory"].get(name,0)==before["inventory"].get(name,0)+1)
	assert(after["xp"]==before["xp"])
	assert(not PROG.apply(c,s,{"kind":"roadward_buy","item":"Steel axe","occurrence":row["key"]},stamp,start).get("ok",false))
	var expired: int=start+3*CAL.DAY
	assert(not PROG.apply(c,s,cmd,Time.get_datetime_string_from_unix_time(expired)+".000Z",expired).get("ok",false))
	var poor: Dictionary=s.duplicate(true)
	poor["coins"]=0
	assert(not PROG.apply(c,poor,cmd,stamp,start).get("ok",false))
	# Market item stays subject to its normal skill/region gate.
	var rare: Dictionary={"kind":"roadward_buy","item":"Engraved copper ring","occurrence":row["key"]}
	assert(not PROG.apply(c,s,rare,stamp,start).get("ok",false))
	assert(ResourceLoader.exists("res://assets/art/Cart.glb"))
	print("WE2_MERCHANT_OK")
	quit(0)

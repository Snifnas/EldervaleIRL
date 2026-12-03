extends RefCounted
# WE2: curated stock uses existing authored items, prices and eligibility.
const CAL=preload("res://world_event_calendar.gd")
const ECONOMY=preload("res://economy_commands.gd")
const QUEST=preload("res://quest_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const ID="roadward-trader"
const POOL=[
	"Wayfarer's hood","Canvas work vest","Traveler's walking staff","Ring of life","Engraved copper ring",
	"Leather gloves","Black cape","Staff of air","Oak shortbow","Merchant's velvet cape",
	"Leather boots","Red cape","Amulet of strength","Steel axe","Steel pickaxe"
]
const RUMORS=[
	"I have heard talk of lights beyond the road. Ask about them when the village has more to tell.",
	"Some old roads are better remembered by travellers than by maps. Keep your eyes open.",
	"Not every story sold in a market is true. Listen to the villagers before making up your mind."
]
static func active(now: int) -> Dictionary:
	for row in CAL.calendar(now,["alderwick"]):
		if row["id"]=="roadward_visit" and row["phase"]=="Active": return row
	return {}

static func rotation(row: Dictionary) -> int:
	return posmod(floori(float(int(row["start"])-CAL.EPOCH)/float(7*CAL.DAY)),3)

static func stock(c: Dictionary,row: Dictionary) -> Array:
	if row.is_empty() or row.get("id")!="roadward_visit": return []
	var canonical: Dictionary=CAL.lookup(str(row.get("key","")))
	if canonical.is_empty() or canonical.get("id")!="roadward_visit" or canonical.get("start")!=row.get("start"): return []
	var out: Array=[]
	var offset: int=rotation(canonical)*5
	for i in range(5):
		var name: String=POOL[offset+i]
		var item: Dictionary=c.get("items",{}).get(name,{})
		if item.is_empty() or item.get("rewardOnly",false) or item.get("cosmeticOnly",false) or int(item.get("level",99))>=99: continue
		var gate: String=ECONOMY.merchant_gate(item)
		if ECONOMY.merchant(c,gate).is_empty(): continue
		out.append({"name":name,"gate":gate,"level":int(item.get("level",1)),"skill":str(item.get("skill",""))})
	return out

static func rumor(row: Dictionary) -> String:
	return RUMORS[rotation(row)] if not row.is_empty() else ""

static func offer(c: Dictionary,s: Dictionary,row: Dictionary,entry: Dictionary) -> Dictionary:
	var name: String=str(entry.get("name",""))
	var gate: String=str(entry.get("gate",""))
	var cost: int=ECONOMY.price(c,s,name)
	var allowed: bool=not s.is_empty() and s.has("coins") and ECONOMY.buyable(c,s,name,gate)
	return {"name":name,"cost":cost,"allowed":allowed,"gate":gate}

static func buy(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String,now: int) -> String:
	var row: Dictionary=active(now)
	if row.is_empty() or row["key"]!=cmd.get("occurrence"): return "caravan_departed"
	var name: String=str(cmd.get("item",""))
	for entry in stock(c,row):
		if entry["name"]!=name: continue
		var view: Dictionary=offer(c,s,row,entry)
		if not view["allowed"]: return "purchase_unavailable"
		var cost: int=view["cost"]
		if not REWARD.give(c,s,name,stamp): return "purchase_unavailable"
		s["coins"]-=cost
		QUEST.message(s,"Bought "+name+" from Rowan Vale for "+REWARD.fmt(cost)+" gp.","system",stamp)
		return ""
	return "not_in_caravan_stock"

static func person(row: Dictionary) -> Dictionary:
	return {"id":ID,"name":"Rowan Vale","role":"Roadward trader","color":"#806c52","head":"Wayfarer's hood","body":"Canvas work vest","gate":"alderwick","roadward":row["key"]}

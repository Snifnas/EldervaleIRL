extends RefCounted
# EX6: authored, bounded environmental compositions. Existing discovery anchors
# remain authoritative. Supplemental models are cosmetic, never a new gate.
const SCENES={
	"wayfarers-cache":{"scene":"Abandoned travelling shelter","observation":"A rolled supply bag and a low stone mark a stopping place rather than a permanent dwelling.","props":[["Bag",0.32,0.2],["Rock_Moss_4",0.45,0.8]]},
	"willow-testament":{"scene":"Forgotten memorial","observation":"Small stones sit apart from the larger memorial, suggesting several visits rather than a single monument.","props":[["Rock_Moss_4",0.27,0.6],["Rock_Moss_4",0.35,1.9]]},
	"astronomers-deposit":{"scene":"Abandoned survey station","observation":"A small crate and a stone remain near the sealed container, traces of a temporary working station.","props":[["Crate",0.42,0.4],["Rock_Moss_4",0.29,1.2]]},
	"seed-tally":{"scene":"Separate harvest reserve","observation":"A second sack and a small crate suggest supplies were sorted rather than left at random.","props":[["Bag",0.35,0.7],["Crate",0.40,0.2]]},
	"merchant-counterseal":{"scene":"Quiet exchange point","observation":"A modest sack and container suggest a small delivery point away from the market's public stalls.","props":[["Bag",0.32,1.1],["Barrel",0.38,0.6]]},
	"foresters-boundary":{"scene":"Old woodland boundary","observation":"Two smaller stones mark the ground beside the surviving boundary sample.","props":[["Rock_Moss_4",0.35,0.9],["Rock_Moss_4",0.44,2.1]]},
	"ferrymans-account":{"scene":"Disused ferry cache","observation":"A small cargo box and sack suggest a landing supply cache rather than a passenger memorial.","props":[["Crate",0.42,1.2],["Bag",0.32,0.1]]},
	"reedward-votive":{"scene":"Wetland edge marker","observation":"Low stones gather around the marker, distinct from the ordinary route through the wetland.","props":[["Rock_Moss_4",0.32,1.2],["Rock_Moss_4",0.26,0.4]]},
	"winter-cache":{"scene":"Winter provisioning stop","observation":"A sack and a second sealed container surround the supply box, remnants of a modest reserve.","props":[["Bag",0.42,0.4],["Barrel",0.36,0.9]]},
	"watchmans-omission":{"scene":"Outlying watch station","observation":"A small chest and a low stone suggest a temporary position outside the keep.","props":[["Crate",0.40,0.8],["Rock_Moss_4",0.33,1.7]]},
	"builders-mark":{"scene":"Discarded masonry trial","observation":"The sample is modest and separate from the workshop's finished masonry.","props":[["Rock_Moss_4",0.18,1.4]]},
	"emberwood-inventory":{"scene":"Salvage sorting ground","observation":"A barrel and a sack stand near the inventory chest, suggesting material was sorted before removal.","props":[["Barrel",0.42,0.5],["Bag",0.34,1.4]]},
	"crystal-witness":{"scene":"Remote observation marker","observation":"Two low reference stones lie near the witness inscription, separate from the larger monument.","props":[["Rock_Moss_4",0.35,0.3],["Rock_Moss_4",0.30,1.8]]},
	"beacon-register":{"scene":"Beacon maintenance cache","observation":"A modest crate and sack suggest maintenance supplies were kept away from the signal itself.","props":[["Crate",0.40,0.7],["Bag",0.34,1.2]]},
	"menhir-testimony":{"scene":"Stewards' resting place","observation":"A pair of modest stones surrounds the testimony, dwarfed by the ceremonial menhirs.","props":[["Rock_Moss_4",0.32,0.6],["Rock_Moss_4",0.40,1.5]]},
	"pilgrims-hearth":{"scene":"The abandoned pilgrims' hearth","observation":"A standing masonry hearth, a bench and a small barrel frame a quiet stopping place.","props":[["FrontierHearth",1.25,0.2],["Bench_1",1.05,1.3],["Barrel",0.48,0.5]]},
	"ashward-wall":{"scene":"An isolated frontier ruin","observation":"A section of ancient stone fortification stands beside salvage supplies and a weathered marker.","props":[["FrontierWall",1.6,0.6],["Barrel",0.48,0.3],["Rock_Moss_4",0.55,0.8]]},
	"last-waystation":{"scene":"The deserted coastal waystation","observation":"A masonry arch, weathered seating and a supply sack remain beside the route.","props":[["FrontierGate",1.6,0.1],["Bench_1",1.05,1.4],["Bag",0.4,0.6]]},
	"garden-of-keepers":{"scene":"The secluded stewards' court","observation":"A stone boundary fragment and two benches form a secluded resting place.","props":[["FrontierWall",1.5,0.8],["Bench_1",1,0.2],["Bench_1",1,1.4]]}
}
static func definition(id: String) -> Dictionary:
	return SCENES.get(id,{})

# Resolve at world construction, not in the frame or streaming loop. A failed
# optional placement must not move or invalidate an established discovery.
static func dressing(world: Node3D,site: Dictionary) -> Array:
	var result: Array=[]
	var scene: Dictionary=definition(site["id"])
	var origin: Vector2=site["point"]
	var compact: bool=site["id"]=="builders-mark"
	var radius: float=2.0 if site.get("forgotten",false) else (0.46 if compact else 0.94)
	var start: float=float(str(site["id"]).hash()%360)*PI/180.0
	for prop in scene.get("props",[]):
		var width: float=float(prop[1])
		for i in range(12):
			var angle: float=start+TAU*float(i)/12.0
			var point: Vector2=origin+Vector2(cos(angle),sin(angle))*radius
			if not _safe(world,site,point,width,result): continue
			result.append({"model":prop[0],"point":point,"width":width,"angle":float(prop[2])+angle})
			start=angle+TAU/3.0
			break
	return result

static func _safe(world: Node3D,site: Dictionary,p: Vector2,width: float,prior: Array) -> bool:
	var half: float=width*0.72+0.08
	var origin: Vector2=site["point"]
	if p.distance_to(origin)<half+float(site["width"])*0.72+0.05: return false
	if world.call("gate",p)!=site["region"] or not world.call("physical_walkable",p): return false
	if bool(world.call("bridge",p)): return false
	if float(world.call("road_distance",p.x,p.y))<0.25+half: return false
	var y: float=float(world.call("walk_height",p))
	for i in range(8):
		var edge: Vector2=p+Vector2(cos(TAU*float(i)/8.0),sin(TAU*float(i)/8.0))*half
		if world.call("gate",edge)!=site["region"] or not world.call("physical_walkable",edge): return false
		if absf(float(world.call("walk_height",edge))-y)>0.18: return false
		if site.get("forgotten",false) and float(world.call("road_distance",edge.x,edge.y))<0.25: return false
	for other in prior:
		if p.distance_to(other["point"])<half+float(other["width"])*0.72+0.08: return false
	return true

# Use the same obstacle radius as source_world.walkable. At least one
# uninterrupted three-metre approach must exist before a ruin is accepted.
static func approachable(world: Node3D,site: Dictionary,props: Array) -> bool:
	var origin: Vector2=site["point"]
	for i in range(24):
		var direction:=Vector2(cos(TAU*float(i)/24.0),sin(TAU*float(i)/24.0))
		var clear: bool=true
		for distance in [0.5,1.0,1.5,2.0,2.5,3.0]:
			var p: Vector2=origin+direction*float(distance)
			if world.call("gate",p)!=site["region"] or not world.call("physical_walkable",p):
				clear=false
				break
			for prop in props:
				if p.distance_to(prop["point"])<float(prop["width"])*0.72+0.15:
					clear=false
					break
			if not clear: break
		if clear: return true
	return false

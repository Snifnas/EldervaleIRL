extends RefCounted
# Developer content contains spoilers. Only project a recap for a covered chapter.
# Mission references are optional landmarks, not a prescribed order or full checklist.
const CONTENT={
	"ch1":{"name":"Colter","missions":[["genesis","The Aftermath of Genesis"]],"intro":"Survival comes before ambition. Take your time learning the world.","recap":"After the Blackwater disaster, the gang shelters from the snow in an abandoned settlement. Arthur helps secure supplies and locate John. A train robbery provides resources, and the group heads down from the mountains.","reflection":"What holds a group together when survival becomes its only common purpose?"},
	"ch2":{"name":"Horseshoe Overlook","missions":[["valentine","Polite Society, Valentine Style"],["quiet","A Quiet Time"],["fisher","A Fisher of Men"]],"intro":"The world has opened up. Explore freely; the chronicle can wait.","recap":"The camp settles near Valentine. Arthur reconnects with companions, takes on jobs, helps collect debts and spends time with Jack. Conflict with Cornwall and increasing attention from the law force another relocation.","reflection":"Which ordinary moments tell you more about Arthur than the spectacular ones?"},
	"ch3":{"name":"Clemens Point","missions":[["south","The New South"],["distillation","American Distillation"],["mistake","An Honest Mistake"]],"intro":"Pay attention to loyalties and to the stories people tell about themselves.","recap":"Near Rhodes, the gang tries to exploit the rivalry between two wealthy families. Their schemes unravel, Sean is killed, and Jack is taken. After striking back, the gang moves to Shady Belle in search of him.","reflection":"When does cleverness become overconfidence?"},
	"ch4":{"name":"Shady Belle","missions":[["civilization","The Joys of Civilization"],["cage","The Gilded Cage"],["night","A Fine Night of Debauchery"]],"intro":"Notice what changes when people accustomed to the open country enter a city.","recap":"The gang retrieves Jack through dealings with Bronte in Saint Denis. Dutch pursues increasingly desperate schemes, culminating in a failed bank robbery. Hosea and Lenny are killed, John is captured, and several survivors escape by ship.","reflection":"How does the setting change the meaning of freedom?"},
	"ch5":{"name":"Guarma","missions":[["world","Welcome to the New World"],["fury","Hell Hath No Fury"]],"intro":"A change of scenery does not necessarily mean a change of fortune.","recap":"After becoming stranded on Guarma, Arthur and his companions become involved in a local rebellion and find passage home. Reunited with the remaining gang, Arthur learns that he is seriously ill, and the camp relocates again.","reflection":"What remains within a person's control when their circumstances narrow?"},
	"ch6":{"name":"Beaver Hollow","missions":[["icarus","Icarus and Friends"],["social","Just a Social Call"],["conversation","The Fine Art of Conversation"],["sons","Favored Sons"]],"intro":"Listen carefully to the characters. Their choices matter more than any checklist.","recap":"Arthur's illness and Dutch's worsening decisions force him to reconsider his loyalties. He helps John and his family seek a future outside the gang, while Micah's betrayal deepens the fracture. Arthur's final fate varies with the player's choices and honour, but his story ends here.","reflection":"Can a person change the meaning of a life through the choices made near its end?"},
	"ep1":{"name":"Pronghorn Ranch","missions":[["wheel","The Wheel"],["pleasures","Simple Pleasures"]],"intro":"A quieter chapter still deserves attention.","recap":"Years later, John attempts to live an ordinary working life with Abigail and Jack. Ranch work brings him into conflict with his old habits. With help from Sadie and a bank loan, he begins pursuing a home of his own.","reflection":"What is harder: escaping a former life or learning to live differently?"},
	"ep2":{"name":"Beecher's Hope","missions":[["friendships","Bare Knuckle Friendships"],["toolbox","The Tool Box"],["jerusalem","A New Jerusalem"]],"intro":"Think about what it means to build something that can last.","recap":"John builds a home with Charles and Uncle, reunites his family and proposes to Abigail. He joins Sadie and Charles in confronting Micah, with Dutch ultimately turning against Micah. John returns to the ranch, while the closing scenes hint at consequences still to come.","reflection":"Does closure mean resolving the past, or accepting that it cannot be undone?"}
}

static func missions(step: String) -> Array:
	return CONTENT.get(step,{}).get("missions",[]).duplicate(true)

static func has_mission(step: String,id: Variant) -> bool:
	for row in missions(step):
		if row[0]==id: return true
	return false

static func covered(step: String) -> Dictionary:
	var row: Dictionary=CONTENT.get(step,{})
	if row.is_empty(): return {}
	return {"name":row["name"],"recap":row["recap"],"reflection":row["reflection"]}

static func current(step: String,receipts: Array) -> Dictionary:
	var row: Dictionary=CONTENT.get(step,{})
	if row.is_empty(): return {}
	var markers: Array=[]
	for mission in row["missions"]:
		var marked: bool=false
		for receipt in receipts:
			if receipt["step"]==step and receipt["id"]==mission[0]: marked=true
		markers.append({"id":mission[0],"title":mission[1],"recorded":marked})
	return {"intro":row["intro"],"markers":markers}

extends RefCounted
# Brief original continuity notes, not full plot summaries.
# Sources: TVmaze episode guide; TV Guide seasons 5–7; NOW season 4.
# Raw entries are private; only expose through covered history or an explicitly
# opened skipped-episode section, never the current selected episode.
const NOTES: Dictionary={
	"s04e11": "Darcy revisits Panzer’s death while Jane investigates a divorce lawyer’s murder.",
	"s04e12": "Van Pelt confronts memories of O’Laughlin while protecting a witness.",
	"s04e13": "A fashion-industry murder unfolds while Darcy pursues the Red John investigation.",
	"s04e14": "Jane challenges a murder prosecution; Summer complicates Cho’s investigation.",
	"s04e15": "Erica Flynn bargains for temporary freedom; Rigsby anticipates fatherhood.",
	"s04e16": "A dead anti-cult campaigner brings Jane back into contact with Stiles.",
	"s04e17": "Darcy recruits Jane for a case; he distrusts her motives.",
	"s04e18": "A terminally ill victim’s murder coincides with Cho’s personal troubles.",
	"s04e19": "A casino killing reunites Jane with an illusionist from his past.",
	"s04e20": "The team investigates a teacher’s death; Rigsby welcomes a new arrival.",
	"s04e21": "A murder leads the team into a drag cabaret community.",
	"s04e22": "Lisbon encounters an old fiancé; Cho reconsiders his relationship.",
	"s04e23": "An anniversary message from Red John disrupts Jane’s investigation.",
	"s04e24": "Jane’s pursuit of Red John takes him to Las Vegas.",
	"s05e01": "The FBI and CBI reluctantly collaborate; Jane questions Lorelei’s loyalties.",
	"s05e02": "Jane encounters an apparent vision of his daughter.",
	"s05e03": "A bank killing strains cooperation between the FBI and CBI.",
	"s05e04": "Rigsby’s injured father draws him into a feud between bikers.",
	"s05e05": "A flashback shows Jane’s first investigation alongside Lisbon’s team.",
	"s05e06": "A mistaken-identity kidnapping runs alongside the search for Lorelei.",
	"s05e07": "A reporter’s murder puts Lisbon on Volker’s trail.",
	"s05e08": "Jane engineers Lorelei’s escape and investigates her past.",
	"s05e09": "Lorelei’s remark prompts Jane to reconsider people he has met.",
	"s05e10": "A botanist’s death leads to a medicinal-cannabis business.",
	"s05e11": "A rehabilitation clinic murder coincides with Lisbon’s pursuit of Volker.",
	"s05e12": "Jane searches for a child who witnessed a killing linked to Volker.",
	"s05e13": "An old barn connects the investigation to Visualize.",
	"s05e14": "Academic rivalries surface; Jane helps Bertram with poker.",
	"s05e15": "An heiress’s apparent death raises questions of identity and inheritance.",
	"s05e16": "Lorelei pursues her sister’s killers while Kirkland intervenes.",
	"s05e17": "A military medic’s death leads Jane to veterans with traumatic memories.",
	"s05e18": "A theatre murder unfolds as Jane awaits Lennon’s recovery.",
	"s05e19": "Kirkland’s men copy Jane’s investigative material.",
	"s05e20": "Rigsby and Van Pelt pose as troubled partners.",
	"s05e21": "LaRoche asks Jane to retrieve his stolen private container.",
	"s05e22": "Jane shares a narrowed suspect list with Lisbon.",
	"s06e01": "A remote murder investigation intersects with the leaked suspect list.",
	"s06e02": "A drone-related case accompanies discoveries about Jane’s former therapist.",
	"s06e03": "Jane scrutinises McAllister; Rigsby and Van Pelt discuss marriage.",
	"s06e04": "A decoy list exposes Kirkland’s pursuit of suspects.",
	"s06e05": "A Visualize member’s death yields an important clue.",
	"s06e06": "Jane gathers suspects to test the tattoo clue.",
	"s06e07": "A clandestine network emerges and the CBI is shut down.",
	"s06e08": "Jane pursues his final confrontation with Red John.",
	"s06e09": "An FBI job offer interrupts Jane’s life abroad.",
	"s06e10": "Jane insists on Lisbon’s involvement in an FBI investigation.",
	"s06e11": "The FBI investigates killings of DEA agents.",
	"s06e12": "A cartographer’s murder intersects with a threat to former colleagues.",
	"s06e13": "LaRoche assists Rigsby and Van Pelt’s investigation.",
	"s06e14": "Former CBI colleagues face escalating threats.",
	"s06e15": "Jane searches for the abducted Van Pelt.",
	"s06e16": "An undercover operation explores stolen art.",
	"s06e17": "Jane races to establish the innocence of a condemned prisoner.",
	"s06e18": "The death of a woman exposes secrets at an exclusive club.",
	"s06e19": "Jane discovers a case of trafficking involving missing girls.",
	"s06e20": "A staged hearing exposes corruption; Lisbon considers Pike’s offer.",
	"s06e21": "The trafficking case points towards illicit organ transplants.",
	"s06e22": "Jane confronts the prospect of Lisbon leaving.",
	"s07e01": "An undercover agent’s death revives a childhood mystery.",
	"s07e02": "Lisbon befriends a jailed suspect’s partner undercover.",
	"s07e03": "Erica Flynn draws Jane and Lisbon into an overseas case.",
	"s07e04": "Jane directs a counterfeit-diamond investigation while ill.",
	"s07e05": "Jane suspects a decorated officer murdered his wife.",
	"s07e06": "Peterson threatens Abbott over his past.",
	"s07e07": "Lisbon’s family becomes involved in a murder investigation.",
	"s07e08": "The FBI protects a witness against an organised threat.",
	"s07e09": "Jane’s team works to foil Peterson’s blackmail.",
	"s07e10": "A robbery investigation ends in devastating loss for the team.",
	"s07e11": "A supposed psychic approaches the FBI during a murder investigation.",
	"s07e12": "Jane publicly poses as a psychic to lure a killer.",
	"s07e13": "The team prepares for a wedding while confronting unfinished business."
}
static func covered(view: Dictionary) -> Array:
	var result: Array=[]
	if not view.get("ok"): return result
	var history: Array=view.get("history",[])
	if history.is_empty(): return result
	var last: Dictionary=history[-1]
	var id: String=last["id"]
	if NOTES.has(id): result.append({"id":id,"text":NOTES[id],"kind":"Last covered episode"})
	return result

static func skipped_before_current(view: Dictionary) -> Array:
	var result: Array=[]
	if not view.get("ok"): return result
	var history: Array=view.get("history",[])
	var current: Dictionary=view.get("current",{})
	if current.is_empty(): return result
	var season: int=0
	var episode: int=0
	if not history.is_empty():
		season=int(history[-1]["season"])
		episode=int(history[-1]["episode"])
	var lengths: Array=preload("res://media_catalog.gd").get_route("the-mentalist")["season_lengths"]
	for s in range(maxi(1,season),int(current["season"])+1):
		var start: int=episode+1 if s==season else 1
		var stop: int=int(current["episode"])-1 if s==int(current["season"]) else int(lengths[s-1])
		for e in range(start,stop+1):
			var id: String="s%02de%02d" % [s,e]
			result.append({"id":id,"text":str(NOTES.get(id,"Continuity note not yet available."))})
	return result

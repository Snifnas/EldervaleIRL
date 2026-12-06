extends RefCounted
# Canonical titles transcribed from the lens-court source in index.html.
# The contrasting lighting objective belongs to A Frame of Light.
const TITLES: Array[String] = [
	"A Frame of Light", "Ordinary Wonders", "The Invisible City",
	"A Portrait Without a Face", "The Last Light of Alderwick",
	"The Shadow's Second Portrait", "The Palette of a Single Street",
	"The Geometry of an Arch", "The Reflection Without Water",
	"The Weathered Alphabet", "The Framing of the Horizon",
	"The Portrait of a Season", "The Still Life of Negative Space",
	"The Lighting of an Unknown World", "The Perspective That Lies",
	"The World in Sixteen Colours", "The Camera That Never Existed",
	"The Poster of an Imaginary City", "The Material That Defies the Eye",
	"The Threshold Atlas", "The Plating of Three Kingdoms"
]
static func key_for(title: String) -> String:
	if title not in TITLES: return ""
	var slug := RegEx.new()
	slug.compile("[^a-z0-9]+")
	return slug.sub(title.to_lower(), "-", true)

static func title_for(key: String) -> String:
	for title in TITLES:
		if key_for(title) == key: return title
	return ""

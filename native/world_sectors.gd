extends RefCounted
## Coordinates are world metres. The frozen boundary model uses source units.
const MANIFEST = "res://data/ae_sectors.json"
const LEGACY_PRESENCE_EDGE = 93.1
const CELL = 8.0

var gate_ids: Dictionary = {}
var revision_key: String
var render_edge: float
var play_edge: float
var scale_factor: float
var cells: Dictionary = {}

# Compile the ordered rules once. Most cells have a single unconditional result.
# Scalar bounds retain the source precision on strict and inclusive edges.
class Boundary:
	var kind: String
	var gate: String
	var left: float = -INF
	var right: float = INF
	var bottom: float = -INF
	var top: float = INF
	var inclusive: String
	var radius: float
	var sides: Array
	var centre: float
	var amplitude: float
	var frequency: float
	var margin: float

	func matches_rect(x: float, z: float) -> bool:
		return (x > left or (x == left and "L" in inclusive)) and (x < right or (x == right and "R" in inclusive)) and (z > bottom or (z == bottom and "B" in inclusive)) and (z < top or (z == top and "T" in inclusive))

	func sample(x: float, z: float) -> String:
		match kind:
			"rect":
				if matches_rect(x, z): return gate
			"frontier":
				if maxf(absf(x), absf(z)) >= radius:
					if absf(x) > absf(z): return sides[0] if x < 0 else sides[1]
					return sides[2] if z < 0 else sides[3]
			"river_east":
				if x > centre + amplitude * sin(z * frequency) - margin: return gate
			"default":
				return gate
		return ""

static func legacy_presence_contains(p: Vector2) -> bool:
	return p.is_finite() and maxf(absf(p.x), absf(p.y)) <= LEGACY_PRESENCE_EDGE

func invalid(reason: String) -> bool:
	push_error("Native sector manifest: "+reason)
	return false

func configure(data: Dictionary) -> bool:
	cells.clear()
	gate_ids.clear()
	var raw := FileAccess.get_file_as_string(MANIFEST)
	var manifest: Variant = JSON.parse_string(raw)
	if not manifest is Dictionary or manifest.get("schema") != 1 or manifest.get("origin") != [0.0, 0.0]: return invalid("manifest version or origin")
	var legacy: Dictionary = {}
	var ids := {}
	for sector in manifest.get("sectors", []):
		if not sector is Dictionary or not sector.has("id") or ids.has(sector.id): return invalid("sector ID")
		ids[sector.id] = true
		if sector.get("state") == "reserved": continue
		if sector.get("state") != "active" or sector.id != "legacy_surface" or sector.get("layer") != "surface": return invalid("unsupported active sector")
		legacy = sector
	if legacy.is_empty(): return invalid("missing legacy sector")
	render_edge = float(data.get("edge", 0))
	play_edge = float(data.get("playEdge", 0))
	scale_factor = float(data.get("scale", 0))
	if legacy.get("renderBounds") != [-render_edge,-render_edge,render_edge,render_edge] or legacy.get("playBounds") != [-play_edge,-play_edge,play_edge,play_edge]: return invalid("bounds disagree with source")
	if legacy.get("sourceExportVersion") != data.get("exportVersion") or legacy.get("sourceScale") != scale_factor or legacy.get("sourceChunks") != data.get("chunkSize") or legacy.get("sourceGrid") != [data.get("gridSize"),data.get("gridStep")]: return invalid("geometry disagrees with source")
	if play_edge != LEGACY_PRESENCE_EDGE or scale_factor <= 0.0: return invalid("layout 29 mismatch")
	for region in data.get("regions", []): gate_ids[region.id] = true
	var rules: Array[Boundary] = []
	for record in manifest.get("legacyRules", []):
		var rule := Boundary.new()
		rule.kind = record.get("kind", "")
		rule.gate = record.get("gate", "")
		if rule.kind != "frontier" and not gate_ids.has(rule.gate): return false
		match rule.kind:
			"rect":
				if record.x[0] != null: rule.left = record.x[0]
				if record.x[1] != null: rule.right = record.x[1]
				if record.z[0] != null: rule.bottom = record.z[0]
				if record.z[1] != null: rule.top = record.z[1]
				rule.inclusive = record.inclusive
			"frontier":
				rule.radius = record.radius
				rule.sides = [record.west, record.east, record.north, record.south]
				for id in rule.sides:
					if not gate_ids.has(id): return false
			"river_east":
				rule.centre = record.centre
				rule.amplitude = record.amplitude
				rule.frequency = record.frequency
				rule.margin = record.margin
			"default": pass
			_: return false
		rules.append(rule)
	if rules.is_empty() or rules.back().kind != "default": return false
	var extent := ceili(render_edge / scale_factor / CELL)
	for j in range(-extent, extent+1):
		for i in range(-extent, extent+1):
			var candidates: Array[Boundary] = []
			var key := Vector2i(i,j)
			for rule in rules:
				if rule.kind == "rect":
					if rule.right < i*CELL or rule.left > (i+1)*CELL or rule.top < j*CELL or rule.bottom > (j+1)*CELL: continue
					if rule.matches_rect(i*CELL,j*CELL) and rule.matches_rect((i+1)*CELL,(j+1)*CELL):
						if candidates.is_empty(): cells[key] = rule.gate
						else: candidates.append(rule)
						break
				if rule.kind == "frontier" and maxf(maxf(absi(i),absi(i+1)),maxf(absi(j),absi(j+1)))*CELL < rule.radius: continue
				candidates.append(rule)
			if not cells.has(key): cells[key] = candidates
	revision_key = raw.sha256_text()
	return true

func contains_rendered(p: Vector2) -> bool:
	return p.is_finite() and maxf(absf(p.x),absf(p.y)) <= render_edge

func contains_playable(p: Vector2) -> bool:
	return p.is_finite() and maxf(absf(p.x),absf(p.y)) < play_edge

func gate_at(p: Vector2) -> String:
	if not contains_rendered(p) or cells.is_empty(): return ""
	var x := p.x / scale_factor
	var z := p.y / scale_factor
	var candidates: Variant = cells.get(Vector2i(floori(x/CELL),floori(z/CELL)))
	if candidates is String: return candidates
	if candidates is Array:
		for rule: Boundary in candidates:
			var id := rule.sample(x,z)
			if not id.is_empty(): return id
	return ""

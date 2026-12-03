extends RefCounted
# Local acknowledgements only; never part of cloud saves or reward eligibility.
const ENGINE=preload("res://world_event_calendar.gd")
const LIMIT=64
const MAX_BYTES=32768
var account_key: String=""
var practice: bool=false
var records: Dictionary={}
var writable: bool=false
var status: String=""

static func path(key: String) -> String:
	return "user://world-events-v1-"+key.sha256_text()+".json"

static func normalized(raw: Dictionary) -> Dictionary:
	var keys: Array=[]
	for key in raw:
		if key is String and raw[key] in ["noted","following"] and not ENGINE.lookup(key).is_empty(): keys.append(key)
	keys.sort_custom(func(a: String,b: String): return int(a.get_slice(":",1))>int(b.get_slice(":",1)) if a.get_slice(":",1)!=b.get_slice(":",1) else a<b)
	var result: Dictionary={}
	for i in range(mini(keys.size(),LIMIT)):
		result[keys[i]]=raw[keys[i]]
	return result

func configure(key: String,is_practice: bool) -> void:
	account_key=key
	practice=is_practice
	records={}
	writable=practice or not account_key.is_empty()
	status="Practice notes are session-only." if practice else "Event notes are stored on this device." if writable else "Guest calendar · read-only."
	if practice or not writable: return
	var target: String=path(account_key)
	if not FileAccess.file_exists(target): return
	var file:=FileAccess.open(target,FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:
		_block()
		return
	var parsed: Variant=JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or parsed.get("schema")!=1 or not parsed.get("records") is Dictionary:
		_block()
		return
	var clean: Dictionary=normalized(parsed["records"])
	if clean.size()!=parsed["records"].size():
		_block()
		return
	records=clean

func _block() -> void:
	writable=false
	status="Event notes could not be read. Original file retained; calendar remains available."

func mark(key: String,follow: bool,now: int) -> bool:
	if not writable: return false
	var row: Dictionary=ENGINE.lookup(key)
	if row.is_empty() or now<ENGINE.EPOCH or now>=ENGINE.END or ENGINE.phase(row,now)=="Ended" or row["start"]>now+ENGINE.HORIZON: return false
	var candidate: Dictionary=records.duplicate()
	candidate[key]="following" if follow else "noted"
	candidate=normalized(candidate)
	if not practice:
		# Read latest local records before replacing to avoid stale journal overwrites.
		var latest: RefCounted=load("res://world_event_book.gd").new()
		latest.configure(account_key,false)
		if not latest.writable:
			_block()
			return false
		candidate=latest.records.duplicate()
		candidate[key]="following" if follow else "noted"
		candidate=normalized(candidate)
		var target: String=path(account_key)
		var temp: String=target+"."+Crypto.new().generate_random_bytes(8).hex_encode()+".tmp"
		var file:=FileAccess.open(temp,FileAccess.WRITE)
		if file==null:
			status="Unable to save event notes."
			return false
		file.store_string(JSON.stringify({"schema":1,"records":candidate}))
		file.flush()
		var err: Error=file.get_error()
		file.close()
		if err!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(target))!=OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
			status="Unable to save event notes."
			return false
		status="Event notes saved on this device."
	records=candidate
	return true

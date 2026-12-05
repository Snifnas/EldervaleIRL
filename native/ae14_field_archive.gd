extends RefCounted
# Presentation records only. Never included in character snapshots or cloud saves.
const VERSION=1
const MAX_BYTES=16384
var owner_key: String=""
var practice: bool=true
var valid_sites: Dictionary={}
var valid_people: Dictionary={}
var sites: Dictionary={}
var people: Dictionary={}
var writable: bool=false
var status: String="Session only"

static func path(account: String) -> String:
	return "user://ae14-field-"+account.sha256_text()+".json"

func configure(account: String,offline: bool,site_catalog: Dictionary,people_catalog: Dictionary) -> void:
	owner_key=account
	practice=offline
	valid_sites=site_catalog.duplicate()
	valid_people=people_catalog.duplicate()
	sites.clear()
	people.clear()
	writable=not practice and not owner_key.is_empty()
	status="Saved on this device" if writable else "Session only"
	if not writable or not FileAccess.file_exists(path(owner_key)): return
	var file:=FileAccess.open(path(owner_key),FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:
		_preserve()
		return
	var raw: Variant=JSON.parse_string(file.get_as_text())
	file.close()
	if not raw is Dictionary or raw.get("version")!=VERSION or not raw.get("sites") is Array or not raw.get("people") is Array:
		_preserve()
		return
	if raw.sites.size()>32 or raw.people.size()>48:
		_preserve()
		return
	for id in raw.sites:
		if not id is String or not valid_sites.has(id) or sites.has(id):
			_preserve()
			return
		sites[id]=true
	for id in raw.people:
		if not id is String or not valid_people.has(id) or people.has(id):
			_preserve()
			return
		people[id]=true

func _preserve() -> void:
	writable=false
	sites.clear()
	people.clear()
	status="Local archive unreadable or incompatible; original preserved. Session only."

func record_site(id: String) -> bool:
	if not valid_sites.has(id): return false
	if sites.has(id): return true
	sites[id]=true
	_save()
	return true

func record_person(id: String) -> bool:
	if not valid_people.has(id): return false
	if people.has(id): return true
	people[id]=true
	_save()
	return true

func _save() -> void:
	if not writable: return
	var a: Array=sites.keys()
	var b: Array=people.keys()
	a.sort()
	b.sort()
	var payload: String=JSON.stringify({"version":VERSION,"sites":a,"people":b})
	var target: String=path(owner_key)
	var temp: String=target+".tmp"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		status="Local archive save failed; session only."
		return
	file.store_string(payload)
	file.flush()
	var error: Error=file.get_error()
	file.close()
	if error!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(target))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		status="Local archive save failed; session only."
		return
	status="Saved on this device"

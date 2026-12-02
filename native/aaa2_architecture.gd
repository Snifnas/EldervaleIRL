extends Node3D
# Artist-only enterable architecture. Original source triangles are masked only
# after a validated authored shell and room have both been assembled.
const HD=preload("res://architecture_hd.gd")
const HOME=preload("res://home_rules.gd")
const HF2_ART=preload("res://hf2_modular_architecture.gd")
var hf2_status: Dictionary={}
var hf2_installed: int=0
const HF_ARTIST=preload("res://hf_artist_models.gd")
var buildings: Dictionary={}
var building_lights: Dictionary={}
var last_view_position:=Vector2.INF
var last_day_step: int=-1
var last_lamp_shadows: bool=false

static func valid_spans(data: Dictionary) -> Dictionary:
	var declared: Dictionary=data.get("aaa2Owners",{})
	var counts: Dictionary={}
	var invalid: Dictionary={}
	for chunk in data.get("chunks",[]):
		var last: int=0
		for span in chunk.get("aaa2Owners",[]):
			if not span is Array or span.size()!=3: return {}
			if not span[1] is int and not span[1] is float: return {}
			if not span[2] is int and not span[2] is float: return {}
			if float(span[1])!=float(int(span[1])) or float(span[2])!=float(int(span[2])): return {}
			var id: String=str(span[0])
			var start: int=int(span[1])
			var count: int=int(span[2])
			if chunk.get("kind")!="objects" or start<last or count<=0 or start+count>int(chunk["triangles"]): return {}
			last=start+count
			counts[id]=int(counts.get(id,0))+count
	for id in counts:
		if int(declared.get(id,0))!=int(counts[id]) or int(counts[id])<12: invalid[id]=true
	for id in invalid: counts.erase(id)
	return counts

static func removal_mask(chunk: Dictionary,active: Dictionary) -> PackedByteArray:
	var mask:=PackedByteArray()
	if chunk.get("aaa2Owners",[]).is_empty() or active.is_empty(): return mask
	mask.resize(int(chunk["triangles"]))
	for span in chunk["aaa2Owners"]:
		if not active.has(str(span[0])): continue
		for i in range(int(span[1]),int(span[1])+int(span[2])): mask[i]=1
	return mask

func _load_model(path: String) -> Node3D:
	if not FileAccess.file_exists(path): return null
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(path).decompress_dynamic(100*1024*1024,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	return doc.generate_scene(state) as Node3D

func _strip_shell(model: Node3D) -> void:
	for child in model.find_children("*","Node3D",true,false):
		var label: String=str(child.name).to_lower().replace("_","-")
		if label in ["wall-north","wall-south","wall-east","wall-west","ceiling"]:
			child.hide()

func _slots(model: Node3D,tier: int,groups: Dictionary) -> void:
	for child in model.find_children("*","Node3D",true,false):
		var label: String=str(child.name).to_lower().replace("_","-")
		if not label.begins_with("home-slot-"): continue
		var slot: String=label.trim_prefix("home-slot-")
		if not groups.has(slot): groups[slot]={}
		groups[slot][tier]=child

func _room(root: Node3D,row: Dictionary,catalog: Dictionary,state: Dictionary,w: float,d: float,h: float) -> bool:
	var plans: Array=row.get("plans",[])
	if plans.is_empty(): return false
	var plan: Dictionary=plans[0]
	var file: String="res://assets/world/"+str(plan.get("file",""))
	var variants: Dictionary=catalog.get("home",{}).get("variants",{})
	var files: Array=[]
	if row.get("type")=="player-home" and variants.get("room")==row.get("id") and not variants.get("floors",[]).is_empty():
		files=variants["floors"][0]
		if files.size()==4: file="res://data/"+str(files[0]["file"])
	var model: Node3D=_load_model(file)
	if model==null: return false
	var contents:=Node3D.new()
	contents.name="AAA2_ActualRoom"
	root.add_child(contents)
	contents.position.y=0.055
	contents.scale=Vector3((w-0.38)/maxf(0.5,float(plan["w"])),h/3.2,(d-0.38)/maxf(0.5,float(plan["d"])))
	contents.add_child(model)
	_strip_shell(model)
	HD.dress_interior(model)
	HF_ARTIST.replace_tagged(model)
	if files.size()==4:
		var groups: Dictionary={}
		_slots(model,0,groups)
		var equipped: Dictionary=HOME.state(catalog,state).get("equipped",{})
		var tiers: Dictionary={}
		for key in groups:
			var tier: int=clampi(int(equipped.get(key,0)),0,3)
			if tier>0: tiers[tier]=true
		for tier in tiers:
			var variant: Node3D=_load_model("res://data/"+str(files[int(tier)]["file"]))
			if variant==null: continue
			contents.add_child(variant)
			_strip_shell(variant)
			HD.dress_interior(variant)
			HF_ARTIST.replace_tagged(variant)
			_slots(variant,int(tier),groups)
		for key in groups:
			var selected: int=clampi(int(equipped.get(key,0)),0,3)
			if not groups[key].has(selected): selected=0
			for tier in groups[key]: groups[key][tier].visible=int(tier)==selected
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,h-0.25,0)
	lamp.light_color=Color("#ffd5a1")
	lamp.light_energy=0.5
	lamp.omni_range=maxf(w,d)*0.85
	lamp.shadow_enabled=false
	lamp.omni_attenuation=1.9
	lamp.shadow_bias=0.04
	lamp.shadow_normal_bias=0.30
	root.add_child(lamp)
	building_lights[str(row["id"])]=lamp
	return true

func build(world: Node3D,data: Dictionary,catalog: Dictionary,state: Dictionary) -> void:
	last_view_position=Vector2.INF
	var owners: Dictionary=valid_spans(data)
	if owners.is_empty():
		for row in data.get("rooms",[]): hf2_status[str(row["id"])]="no exact owned source range"
		return
	for row in data.get("rooms",[]):
		var id: String=str(row["id"])
		if not owners.has(id):
			hf2_status[id]="no exact owned source range"
			continue
		var w: float=float(row["w"])
		var d: float=float(row["d"])
		var inventory: Dictionary=data.get("hf2Inventory",{}).get(id,{})
		var artist_shell: Node3D=HF2_ART.build(row,inventory)
		if artist_shell!=null:
			var replacement:=Node3D.new()
			replacement.name="HF2_"+id.replace(":","_")
			replacement.position=Vector3(float(row["x"]),float(world.call("base_height",float(row["x"]),float(row["z"]))),float(row["z"]))
			replacement.add_child(artist_shell)
			var chimney_ok: bool=true
			for chimney in data.get("chimneys",[]):
				var local:=Vector3(float(chimney["x"]),float(chimney["y"]),float(chimney["z"]))-replacement.position
				if absf(local.x)<=w*0.5 and absf(local.z)<=d*0.5 and local.y>1.8:
					if not HF2_ART.add_chimney(artist_shell,local): chimney_ok=false
			if chimney_ok and _room(replacement,row,catalog,state,w,d,float(artist_shell.get_meta("hf2_wall_height",2.62))):
				add_child(replacement,true)
				buildings[id]=replacement
				hf2_status[id]="artist"
				hf2_installed+=1
				continue
			replacement.free()
		hf2_status[id]="unconverted"

# A package may not pass validation with even one incomplete enterable building.
# If a development checkout lacks a model, preserve the authoritative source
# triangles rather than producing a new primitive substitute or deleting a house.
func coverage_errors(rows: Array) -> Array:
	var failures: Array=[]
	for row in rows:
		var id: String=str(row["id"])
		if hf2_status.get(id,"missing")!="artist" or not buildings.has(id):
			failures.append([id,hf2_status.get(id,"missing")])
	return failures

func presentation(player: Vector3,day: float,quality: String="high") -> void:
	var position_xz:=Vector2(player.x,player.z)
	var day_step: int=roundi(day*255.0)
	var lamp_shadows: bool=day<0.82 and quality in ["high","ultra","cinematic"]
	if day_step==last_day_step and lamp_shadows==last_lamp_shadows and last_view_position.distance_squared_to(position_xz)<0.0625:
		return
	last_view_position=position_xz
	last_day_step=day_step
	last_lamp_shadows=lamp_shadows
	var nearest: String=""
	var closest: float=14.0*14.0
	for id in buildings:
		var building: Node3D=buildings[id]
		var d: float=Vector2(building.position.x,building.position.z).distance_squared_to(position_xz)
		if d<closest:
			closest=d
			nearest=id
	for id in buildings:
		var node: Node3D=buildings[id]
		var distance_squared: float=Vector2(node.position.x,node.position.z).distance_squared_to(position_xz)
		# The original shell has been removed from the exported chunks, so
		# hiding the replacement at distance would leave a hole in the town.
		node.visible=true
		var room: Node3D=node.get_node_or_null("AAA2_ActualRoom") as Node3D
		if is_instance_valid(room): room.visible=distance_squared<26.0*26.0
		var lamp: OmniLight3D=building_lights.get(id)
		if is_instance_valid(lamp):
			lamp.visible=distance_squared<15.0*15.0
			lamp.light_energy=lerpf(1.35,0.18,day)
			lamp.shadow_enabled=id==nearest and lamp_shadows

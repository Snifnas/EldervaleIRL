extends Node
# PA2. Owner-bound private transport. No account snapshot or quest command writes.
const CATALOG=preload("res://photo_album_catalog.gd")
const TABLE="/rest/v1/photo_album"
const BUCKET="/storage/v1/object/"
const COLS="owner_id,id,quest_key,digest,title,caption,photographed_on,favourite,frame_slot,created_at,revision"
const MAX_IMAGE=4194304
var account_owner: String=""
var provider: Callable
var busy: bool=false

func configure(account: String,context: Callable) -> void:
	account_owner=account
	provider=context

static func valid_uuid(value: String) -> bool:
	var regex:=RegEx.new()
	regex.compile("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
	return regex.search(value)!=null

static func image_path(account: String,id: String,variant: String) -> String:
	if not valid_uuid(account) or not valid_uuid(id) or variant not in ["full","thumb"]: return ""
	return account+"/"+id+"/"+variant+".jpg"

static func valid_row(row: Variant,account: String,key: String) -> bool:
	if not row is Dictionary or row.get("owner_id")!=account or row.get("quest_key")!=key or not valid_uuid(str(row.get("id",""))) or int(row.get("revision",0))<1: return false
	var regex:=RegEx.new()
	regex.compile("^[a-f0-9]{64}$")
	return regex.search(str(row.get("digest","")))!=null

func _session() -> Dictionary:
	if not provider.is_valid() or not valid_uuid(account_owner): return {}
	var s: Variant=provider.call()
	if not s is Dictionary or s.get("owner")!=account_owner or str(s.get("token","")).is_empty() or float(s.get("expires_at",0))<=Time.get_unix_time_from_system(): return {}
	if not str(s.get("api","")).begins_with("https://") or str(s.get("public_key","")).is_empty(): return {}
	return s

func _request(path: String,method: HTTPClient.Method,payload: PackedByteArray=PackedByteArray(),mime: String="application/json",limit: int=524288,preference: String="") -> Dictionary:
	var s: Dictionary=_session()
	if busy or s.is_empty(): return {"ok":false,"code":0}
	busy=true
	var req:=HTTPRequest.new()
	req.timeout=25.0
	req.max_redirects=0
	req.body_size_limit=limit
	add_child(req)
	var headers:=PackedStringArray(["apikey: "+str(s["public_key"]),"Authorization: Bearer "+str(s["token"]),"Content-Type: "+mime])
	if not preference.is_empty(): headers.append("Prefer: "+preference)
	if mime=="image/jpeg":
		headers.append("x-upsert: false")
		headers.append("Cache-Control: max-age=0")
	var started: Error=req.request_raw(str(s["api"]).trim_suffix("/")+path,headers,method,payload)
	if started!=OK:
		req.queue_free()
		busy=false
		return {"ok":false,"code":0}
	var result: Array=await req.request_completed
	req.queue_free()
	busy=false
	if _session().is_empty(): return {"ok":false,"code":401}
	var code: int=int(result[1])
	return {"ok":int(result[0])==HTTPRequest.RESULT_SUCCESS and code>=200 and code<300,"code":code,"bytes":result[3]}

func _rows(reply: Dictionary,key: String) -> Dictionary:
	if not reply.get("ok",false): return {"ok":false,"code":reply.get("code",0)}
	var rows: Variant=JSON.parse_string(reply["bytes"].get_string_from_utf8())
	if not rows is Array: return {"ok":false}
	for row in rows:
		if not valid_row(row,account_owner,key): return {"ok":false}
	return {"ok":true,"rows":rows}

func list_entries(title: String,offset: int=0) -> Dictionary:
	var key: String=CATALOG.key_for(title)
	if key.is_empty() or offset<0: return {"ok":false}
	var r: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&quest_key=eq."+key+"&select="+COLS+"&order=created_at.desc,id.asc&limit=20&offset="+str(offset),HTTPClient.METHOD_GET)
	return _rows(r,key)

func _by_id(key: String,id: String) -> Dictionary:
	if not valid_uuid(id): return {"ok":false}
	var r: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&id=eq."+id+"&select="+COLS,HTTPClient.METHOD_GET)
	return _rows(r,key)

func fetch_image(row: Dictionary,variant: String) -> Image:
	if not valid_row(row,account_owner,str(row.get("quest_key",""))): return null
	var path: String=image_path(account_owner,row["id"],variant)
	if path.is_empty(): return null
	var r: Dictionary=await _request(BUCKET+"authenticated/quest-photos/"+path,HTTPClient.METHOD_GET,PackedByteArray(),"application/json",MAX_IMAGE)
	if not r.get("ok",false): return null
	var image:=Image.new()
	if image.load_jpg_from_buffer(r["bytes"])!=OK or image.is_empty() or maxi(image.get_width(),image.get_height())>2048: return null
	return image

static func prepare(path: String) -> Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<1 or f.get_length()>20*1024*1024: return {}
	var bytes: PackedByteArray=f.get_buffer(f.get_length())
	f.close()
	var image:=Image.new()
	var result: Error=ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"jpg","jpeg": result=image.load_jpg_from_buffer(bytes)
		"png": result=image.load_png_from_buffer(bytes)
		"webp": result=image.load_webp_from_buffer(bytes)
	if result!=OK or image.is_empty() or image.get_width()*image.get_height()>50000000: return {}
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var digest: String=hash.finish().hex_encode()
	image.convert(Image.FORMAT_RGB8)
	var full_ratio: float=minf(1.0,2048.0/float(maxi(image.get_width(),image.get_height())))
	image.resize(maxi(1,roundi(image.get_width()*full_ratio)),maxi(1,roundi(image.get_height()*full_ratio)),Image.INTERPOLATE_LANCZOS)
	var full: PackedByteArray=image.save_jpg_to_buffer(0.86)
	var thumb_ratio: float=minf(1.0,360.0/float(maxi(image.get_width(),image.get_height())))
	image.resize(maxi(1,roundi(image.get_width()*thumb_ratio)),maxi(1,roundi(image.get_height()*thumb_ratio)),Image.INTERPOLATE_LANCZOS)
	var thumb: PackedByteArray=image.save_jpg_to_buffer(0.76)
	if full.is_empty() or thumb.is_empty() or full.size()>MAX_IMAGE or thumb.size()>MAX_IMAGE: return {}
	return {"digest":digest,"full":full,"thumb":thumb}

static func new_id() -> String:
	var raw: PackedByteArray=Crypto.new().generate_random_bytes(16)
	if raw.size()!=16: return ""
	raw[6]=(raw[6]&15)|64
	raw[8]=(raw[8]&63)|128
	var s: String=raw.hex_encode()
	return s.substr(0,8)+"-"+s.substr(8,4)+"-"+s.substr(12,4)+"-"+s.substr(16,4)+"-"+s.substr(20,12)

func import_file(title: String,path: String) -> Dictionary:
	var key: String=CATALOG.key_for(title)
	if key.is_empty() or _session().is_empty(): return {"ok":false,"message":"Sign in and select a known photography quest."}
	var data: Dictionary=prepare(path)
	if data.is_empty(): return {"ok":false,"message":"Choose a valid JPEG, PNG or WebP under 20 MB."}
	var existing: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&quest_key=eq."+key+"&digest=eq."+data["digest"]+"&select="+COLS,HTTPClient.METHOD_GET)
	var checked: Dictionary=_rows(existing,key)
	if not checked.get("ok",false): return {"ok":false,"message":"Duplicate check unavailable."}
	if not checked["rows"].is_empty(): return {"ok":false,"message":"This photograph is already in your collection."}
	var id: String=new_id()
	if id.is_empty(): return {"ok":false,"message":"Could not create an image identifier."}
	for variant in ["full","thumb"]:
		var upload: Dictionary=await _request(BUCKET+"quest-photos/"+image_path(account_owner,id,variant),HTTPClient.METHOD_POST,data[variant],"image/jpeg")
		if not upload.get("ok",false): return {"ok":false,"message":"Image upload not confirmed. No quest progress changed."}
	var payload: Dictionary={"owner_id":account_owner,"id":id,"quest_key":key,"digest":data["digest"],"title":path.get_file().get_basename().left(120)}
	var inserted: Dictionary=await _request(TABLE,HTTPClient.METHOD_POST,JSON.stringify(payload).to_utf8_buffer(),"application/json",524288,"return=representation")
	var confirmed: Dictionary=_rows(inserted,key)
	if not confirmed.get("ok",false) or confirmed["rows"].size()!=1 or confirmed["rows"][0].get("id")!=id:
		confirmed=await _by_id(key,id)
	if not confirmed.get("ok",false) or confirmed["rows"].size()!=1: return {"ok":false,"message":"Save not confirmed. Reopen to check before retrying."}
	return {"ok":true,"message":"Photograph saved. Quest progress unchanged."}

func update_entry(row: Dictionary,changes: Dictionary) -> bool:
	var key: String=str(row.get("quest_key",""))
	if not valid_row(row,account_owner,key): return false
	var payload: Dictionary=changes.duplicate()
	payload["revision"]=int(row["revision"])+1
	var r: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&id=eq."+str(row["id"])+"&revision=eq."+str(int(row["revision"])),HTTPClient.METHOD_PATCH,JSON.stringify(payload).to_utf8_buffer(),"application/json",524288,"return=representation")
	var verified: Dictionary=_rows(r,key)
	return verified.get("ok",false) and verified["rows"].size()==1 and int(verified["rows"][0]["revision"])==payload["revision"]

func delete_entry(row: Dictionary) -> Dictionary:
	var key: String=str(row.get("quest_key",""))
	if not valid_row(row,account_owner,key): return {"ok":false}
	var r: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&id=eq."+str(row["id"])+"&revision=eq."+str(int(row["revision"])),HTTPClient.METHOD_DELETE,PackedByteArray(),"application/json",524288,"return=representation")
	var verified: Dictionary=_rows(r,key)
	if not verified.get("ok",false) or verified["rows"].size()!=1: return {"ok":false}
	var paths: Array=[image_path(account_owner,row["id"],"full"),image_path(account_owner,row["id"],"thumb")]
	var removed: Dictionary=await _request(BUCKET+"quest-photos",HTTPClient.METHOD_DELETE,JSON.stringify({"prefixes":paths}).to_utf8_buffer())
	return {"ok":true,"cleanup":removed.get("ok",false)}

func list_frames() -> Dictionary:
	var r: Dictionary=await _request(TABLE+"?owner_id=eq."+account_owner+"&frame_slot=not.is.null&select="+COLS+"&order=frame_slot.asc&limit=4",HTTPClient.METHOD_GET)
	if not r.get("ok",false): return {"ok":false}
	var rows: Variant=JSON.parse_string(r["bytes"].get_string_from_utf8())
	if not rows is Array or rows.size()>4: return {"ok":false}
	for row in rows:
		if not row is Dictionary or CATALOG.title_for(str(row.get("quest_key",""))).is_empty() or not valid_row(row,account_owner,str(row.get("quest_key",""))) or int(row.get("frame_slot",0)) not in [1,2,3,4]: return {"ok":false}
	return {"ok":true,"rows":rows}

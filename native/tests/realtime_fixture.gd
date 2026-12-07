extends SceneTree
# Actual loopback WebSocket handshake and protocol frames. No real account,
# credentials, Supabase endpoint, database, or external network needed.
const LIVE=preload("res://realtime_world.gd")
const PRESENCE=preload("res://live_presence.gd")
var tcp:=TCPServer.new()
var server: WebSocketPeer
var client: Node
var inbox: Array=[]
var context: Dictionary={"owner":"fixture-owner","token":"fixture-token"}
var fixture_error: String=""
var connections: int=0

func _initialize() -> void:
	call_deferred("_test")

func _require(ok: bool,reason: String) -> bool:
	if not ok:
		push_error("N5 fixture: "+reason)
		quit(1)
	return ok

func _reply(message: Dictionary,status: String="ok") -> void:
	server.send_text(JSON.stringify({"topic":message["topic"],"event":"phx_reply","payload":{"status":status,"response":{}},"ref":message["ref"],"join_ref":message.get("join_ref")}))

func _send(event: String,payload: Dictionary) -> void:
	server.send_text(JSON.stringify({"topic":LIVE.TOPIC,"event":event,"payload":payload,"ref":null,"join_ref":null}))

func _pump() -> void:
	if tcp.is_connection_available():
		server=WebSocketPeer.new()
		var stream: StreamPeerTCP=tcp.take_connection()
		if server.accept_stream(stream)!=OK: fixture_error="server handshake"
		connections+=1
	if server==null: return
	server.poll()
	if server.get_ready_state()!=WebSocketPeer.STATE_OPEN: return
	while server.get_available_packet_count()>0:
		var frame: Variant=JSON.parse_string(server.get_packet().get_string_from_utf8())
		if not frame is Dictionary:
			fixture_error="invalid JSON envelope"
			continue
		inbox.append(frame)
		match frame.get("event"):
			"phx_join":
				if frame.get("topic")!=LIVE.TOPIC or frame.get("payload",{}).get("access_token")!=context["token"] or frame["payload"]["config"].get("private")!=true or not frame["payload"]["config"].get("postgres_changes",[]).is_empty():
					fixture_error="wrong private join"
				_reply(frame)
			"presence":
				_reply(frame)
				if frame["payload"].get("event")=="track":
					_send("presence_state",{"remote":{"metas":[{"id":"remote","name":"remote_fixture","phx_ref":"server-ref"}]}})
			"heartbeat": _reply(frame)
			"phx_leave": _reply(frame)

func _until(check: Callable,timeout: int=5000) -> bool:
	var start: int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<timeout:
		_pump()
		if not fixture_error.is_empty(): return false
		if check.call(): return true
		await process_frame
	return false

func _count(event: String,subevent: String="") -> int:
	var count: int=0
	for frame in inbox:
		if frame.get("event")==event and (subevent.is_empty() or frame["payload"].get("event")==subevent): count+=1
	return count

func _move(point: Vector2,room: Variant=null) -> Dictionary:
	return {"id":"remote","name":"remote_fixture","layout":29,"x":point.x,"z":point.y,"h":3.10,"walk":true,"run":false,"room":room,"equip":{"weapon":"Iron sword","head":"Iron sword","_private":"discard"}}

func _test() -> void:
	var c: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var world: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	if not _require(tcp.listen(18765,"127.0.0.1")==OK,"loopback listen"): return
	client=LIVE.new()
	root.add_child(client)
	if not _require(client.call("configure","fixture-owner","local_fixture",c,world,func(): return context,true),"configure"): return
	if not _require(client.call("start"),"start"): return
	client.call("publish",Vector2(1,2),0.2,true,false,{"weapon":"Iron sword","_identity":"private","body":"~65:untrusted:Iron platebody"},null)
	if not _require(await _until(func(): return client.get("mode")=="Connected" and _count("broadcast","move")>0),"join, track or publish"): return
	var outgoing: Dictionary={}
	for frame in inbox:
		if frame.get("event")=="broadcast" and frame["payload"].get("event")=="move": outgoing=frame["payload"]["payload"]
	if not _require(outgoing.keys().size()==10 and outgoing["layout"]==29 and outgoing["equip"].get("weapon")=="Iron sword" and not outgoing["equip"].has("_identity") and not outgoing.has("token") and not outgoing.has("state"),"public payload contract"): return
	_send("broadcast",{"type":"broadcast","event":"move","payload":_move(Vector2(2,2))})
	if not _require(await _until(func(): return client.get("peers").size()==1),"remote move not accepted"): return
	var peer: Dictionary=client.get("peers")[0]
	if not _require(peer["equip"].size()==1 and peer["display"]==Vector2(2,2),"equipment filtering or first placement"): return
	var p: RefCounted=client.get("presence")
	var bad: Dictionary=_move(Vector2(200,2))
	if not _require(not p.call("accept",bad,100) and not p.call("accept",_move(Vector2.ZERO,"private-home"),100),"invalid or private packet accepted"): return
	bad=_move(Vector2.ZERO)
	bad["layout"]=28
	if not _require(not p.call("accept",bad,100),"wrong layout accepted"): return
	bad=_move(Vector2.ZERO)
	bad["name"]="another_name"
	if not _require(not p.call("accept",bad,100),"roster mismatch accepted"): return
	# Skin payloads are explicit, local-catalogue validated and visual only.
	var skins: Dictionary=preload("res://skin_rules.gd").load_catalog()
	var sim_skin=PRESENCE.new()
	sim_skin.configure(c,world,"local","local_fixture")
	sim_skin.configure_skins(skins)
	sim_skin.presence_state({"remote":{"metas":[{"id":"remote","name":"remote_fixture"}]}})
	var skin_packet: Dictionary=_move(Vector2.ZERO)
	skin_packet["skinId"]="base-male"
	skin_packet["modelUrl"]="https://example.invalid/untrusted.glb"
	if not _require(sim_skin.accept(skin_packet,1000),"skin move rejected"): return
	var skin_peer: Dictionary=sim_skin.advance(0,1000)[0]
	if not _require(skin_peer.get("skinId")=="base-male" and not skin_peer.has("modelUrl"),"skin ID or URL filtering"): return
	skin_packet["skinId"]="forged"
	if not _require(sim_skin.accept(skin_packet,1100) and not sim_skin.advance(0,1100)[0].has("skinId"),"unknown skin ID accepted"): return
	if not _require(sim_skin.outgoing(Vector2.ZERO,0,false,false,{},null,"base-male").get("skinId")=="base-male","outgoing skin omitted"): return
	if not _require(not sim_skin.outgoing(Vector2.ZERO,0,false,false,{},null,"forged").has("skinId"),"outgoing forged skin"): return
	var public_room: String=""
	for entry in world.get("rooms",[]):
		if entry.get("type")!="player-home" and not entry.get("plans",[]).is_empty():
			public_room=str(entry["id"])+"#0"
			break
	if not _require(not public_room.is_empty() and p.call("valid_room",public_room,Vector2.ZERO) and not p.call("valid_room",public_room.get_slice("#",0)+"#999",Vector2.ZERO) and not p.call("valid_room",public_room,Vector2(90,90)),"public room plan validation"): return
	var sim=PRESENCE.new()
	sim.configure(c,world,"local","local_fixture")
	sim.presence_state({"remote":{"metas":[{"id":"remote","name":"remote_fixture"}]}})
	sim.accept(_move(Vector2.ZERO),1000)
	var next: Dictionary=_move(Vector2(1,0))
	next["h"]=-3.10
	sim.accept(next,1100)
	var mid: Dictionary=sim.advance(0.05,1100)[0]
	if not _require(mid["display"].x>0 and mid["display"].x<1 and absf(mid["angle"])>3.0,"smooth position/heading interpolation"): return
	sim.accept(_move(Vector2(12,0)),1200)
	if not _require(sim.advance(0,1200)[0]["display"]==Vector2(12,0) and sim.advance(0,16201).is_empty(),"teleport/stale cleanup"): return
	client.call("publish",Vector2(7,8),0.0,false,false,{},"private-home")
	if not _require(await _until(func(): return _count("broadcast","leave")>0),"private room did not withdraw"): return
	var moves: int=_count("broadcast","move")
	client.set("heartbeat_at",Time.get_ticks_msec())
	if not _require(await _until(func(): return _count("heartbeat")>0 and str(client.get("heartbeat_ref")).is_empty()),"heartbeat acknowledgement"): return
	if not _require(_count("broadcast","move")==moves,"private room broadcast leaked"): return
	_send("presence_diff",{"joins":{},"leaves":{"remote":{"metas":[{"id":"remote","name":"remote_fixture"}]}}})
	if not _require(await _until(func(): return client.get("peers").is_empty()),"presence departure"): return
	server.close(1000,"fixture reconnect")
	if not _require(await _until(func(): return connections>=2 and client.get("mode")=="Connected",8000),"socket reconnect"): return
	context["token"]="renewed-fixture-token"
	if not _require(await _until(func(): return connections>=3 and client.get("mode")=="Connected",8000),"token renewal rejoin"): return
	context["owner"]="different-owner"
	if not _require(await _until(func(): return client.get("mode")=="Waiting for session" and client.get("peers").is_empty()),"account switch isolation"): return
	client.call("stop")
	if not _require(client.get("mode")=="Offline" and not client.get("enabled") and client.get("socket")==null,"disconnect cleanup"): return
	tcp.stop()
	print("N5_REALTIME_OK: loopback private join, presence, broadcast, privacy, interpolation, heartbeat, reconnect, token and owner isolation")
	quit(0)

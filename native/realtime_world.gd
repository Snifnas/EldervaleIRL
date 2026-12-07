extends Node
# Supabase Realtime protocol v1.0.0 JSON envelopes; same private topic as
# cloud-v15.js. No HTTP or character-save methods exist in this adapter.
const PRESENCE=preload("res://live_presence.gd")
const TOPIC="realtime:eldervale-world-15"
const ENDPOINT="wss://tdnyfdtmmlrcbdtbtcez.supabase.co/realtime/v1/websocket?apikey=sb_publishable_CxfW2exErWUHkiaiVdKtvw_pAmT_xXy&vsn=1.0.0"
const FIXTURE="ws://127.0.0.1:18765/socket/websocket?vsn=1.0.0"
const MAX_PACKET=65536
var presence=PRESENCE.new()
var socket: WebSocketPeer
var account_owner: String=""
var session: Callable
var enabled: bool=false
var mode: String="Offline"
var endpoint: String=ENDPOINT
var join_ref: String=""
var track_ref: String=""
var heartbeat_ref: String=""
var serial: int=0
var sent_token: String=""
var retry_at: int=0
var failures: int=0
var deadline: int=0
var heartbeat_at: int=0
var heartbeat_deadline: int=0
var last_sent: int=-10000
var last_signal: int=-10000
var last_signature: String=""
var advertised: bool=false
var advertised_layout: int=0
var advertised_room: Variant=null
var latest: Dictionary={}
var peers: Array=[]
var fixture_only: bool=false

func configure(account: String,username: String,catalog: Dictionary,world: Dictionary,context: Callable,fixture: bool=false) -> bool:
	if not account_owner.is_empty() or account.is_empty() or not PRESENCE.valid_name(username) or not context.is_valid(): return false
	account_owner=account
	session=context
	fixture_only=fixture
	endpoint=FIXTURE if fixture else ENDPOINT
	presence.configure(catalog,world,Crypto.new().generate_random_bytes(16).hex_encode(),username)
	return true

func _context() -> Dictionary:
	if not session.is_valid(): return {}
	var value: Variant=session.call()
	if not value is Dictionary or value.get("owner")!=account_owner or not value.get("token") is String or value["token"].is_empty() or value["token"].length()>8192: return {}
	if not fixture_only and float(value.get("expires_at",0.0))<=Time.get_unix_time_from_system()+5.0: return {}
	return value

func start() -> bool:
	if account_owner.is_empty() or _context().is_empty(): return false
	if enabled: return true
	enabled=true
	failures=0
	retry_at=0
	mode="Connecting"
	return true

func _reset() -> void:
	if socket!=null:
		socket.close()
		socket=null
	presence.clear()
	peers.clear()
	join_ref=""
	track_ref=""
	heartbeat_ref=""
	sent_token=""
	advertised=false
	advertised_layout=0
	advertised_room=null
	last_signature=""
	last_sent=-10000
	last_signal=-10000
	deadline=0
	heartbeat_deadline=0

func stop() -> void:
	if mode=="Connected" and socket!=null:
		_withdraw()
		if socket!=null:
			_send("presence",{"type":"presence","event":"untrack","payload":{}},_next())
			_send("phx_leave",{},_next())
			socket.poll()
	enabled=false
	_reset()
	latest.clear()
	mode="Offline"

func _exit_tree() -> void:
	stop()

func _retry(now: int) -> void:
	_reset()
	failures+=1
	retry_at=now+mini(30000,1200*int(pow(2.0,mini(failures-1,5))))+randi_range(0,350)
	mode="Reconnecting"

func _next() -> String:
	serial+=1
	return str(serial)

func envelope(event: String,payload: Dictionary,ref: String,topic: String=TOPIC) -> Dictionary:
	return {"topic":topic,"event":event,"payload":payload,"ref":ref,"join_ref":null if topic=="phoenix" else join_ref}

func _send(event: String,payload: Dictionary,ref: String,topic: String=TOPIC) -> bool:
	if socket==null or socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: return false
	return socket.send_text(JSON.stringify(envelope(event,payload,ref,topic)))==OK

func _connect(now: int) -> void:
	socket=WebSocketPeer.new()
	socket.inbound_buffer_size=262144
	socket.outbound_buffer_size=65536
	socket.max_queued_packets=128
	# Only the explicit disposable fixture may use plaintext loopback.
	var target: String=FIXTURE if fixture_only else ENDPOINT
	if endpoint!=target or socket.connect_to_url(target)!=OK:
		_retry(now)
		return
	deadline=now+12000
	mode="Connecting"

func _join(token: String,now: int) -> void:
	join_ref=_next()
	sent_token=token
	var config: Dictionary={"private":true,"broadcast":{"ack":false,"self":false},"presence":{"enabled":true,"key":presence.local_id},"postgres_changes":[]}
	if not _send("phx_join",{"config":config,"access_token":token},join_ref):
		_retry(now)
		return
	mode="Joining"
	deadline=now+12000

func _receive(raw: Variant,now: int) -> void:
	if not raw is Dictionary or not raw.get("payload") is Dictionary: return
	var topic: Variant=raw.get("topic")
	var event: Variant=raw.get("event")
	var ref: Variant=raw.get("ref")
	var payload: Dictionary=raw["payload"]
	if topic=="phoenix":
		if event=="phx_reply" and not heartbeat_ref.is_empty() and ref==heartbeat_ref and payload.get("status")=="ok":
			heartbeat_ref=""
			heartbeat_deadline=0
		return
	if topic!=TOPIC or join_ref.is_empty() or (raw.get("join_ref")!=null and raw["join_ref"]!=join_ref): return
	if event in ["phx_error","phx_close"]:
		_retry(now)
		return
	if event=="phx_reply":
		if mode=="Joining" and ref==join_ref:
			if payload.get("status")!="ok":
				_retry(now)
				return
			track_ref=_next()
			if not _send("presence",{"type":"presence","event":"track","payload":{"id":presence.local_id,"name":presence.local_name}},track_ref):
				_retry(now)
				return
			mode="Tracking"
			deadline=now+12000
		elif mode=="Tracking" and ref==track_ref:
			if payload.get("status")!="ok":
				_retry(now)
				return
			mode="Connected"
			failures=0
			deadline=0
			heartbeat_at=now+20000
		return
	# Presence can arrive immediately after the join, before the track
	# acknowledgement. Preserve that snapshot; do not accept moves early.
	if mode=="Joining" and event=="presence_state":
		presence.presence_state(payload)
		return
	if mode not in ["Tracking","Connected"]: return
	match event:
		"presence_state": presence.presence_state(payload)
		"presence_diff": presence.presence_diff(payload)
		"broadcast":
			if payload.get("event")=="move": presence.accept(payload.get("payload"),now)
			elif payload.get("event")=="leave": presence.leave(payload.get("payload"))

func configure_skins(c: Dictionary) -> void:
	presence.configure_skins(c)
	latest.clear()

func publish(point: Vector2,heading: float,walking: bool,running: bool,equip: Dictionary,room: Variant,skin_id: Variant=null) -> void:
	# A private cottage or unsupported interior clears the outgoing position
	# before serialization. No coordinates of private spaces reach the wire.
	latest=presence.outgoing(point,heading,walking,running,equip,room,skin_id) if enabled else {}

func _withdraw() -> void:
	if advertised and not _send("broadcast",{"type":"broadcast","event":"leave","payload":{"id":presence.local_id}},_next()):
		# A failed withdrawal must not leave the connection advertising
		# obsolete public coordinates. Reconnect without a position.
		_retry(Time.get_ticks_msec())
		return
	advertised=false
	advertised_layout=0
	advertised_room=null
	last_signature=""

func _broadcast(now: int) -> void:
	if latest.is_empty():
		_withdraw()
		return
	# Explicit leave is understood by layout-29 clients, which would otherwise
	# retain a ghost at the last legacy coordinate after a layout-30 packet.
	if advertised and (advertised_layout!=int(latest.get("layout",0)) or advertised_room!=latest.get("room")):
		_withdraw()
		if socket==null or mode!="Connected": return
		last_sent=-10000
	if now-last_sent<250: return
	# Backpressure: do not accumulate outdated position packets on a slow link.
	if socket!=null and socket.get_current_outbound_buffered_amount()>16384: return
	var signature: String=JSON.stringify(latest)
	if signature==last_signature and now-last_signal<3000: return
	if _send("broadcast",{"type":"broadcast","event":"move","payload":latest},_next()):
		last_sent=now
		last_signal=now
		last_signature=signature
		advertised=true
		advertised_layout=int(latest.get("layout",0))
		advertised_room=latest.get("room")

func _process(dt: float) -> void:
	if not enabled: return
	var now: int=Time.get_ticks_msec()
	var ctx: Dictionary=_context()
	if ctx.is_empty():
		if socket!=null: _reset()
		mode="Waiting for session"
		return
	if socket==null:
		if now>=retry_at: _connect(now)
		return
	socket.poll()
	var state: int=socket.get_ready_state()
	if state==WebSocketPeer.STATE_CLOSED or state==WebSocketPeer.STATE_CLOSING:
		_retry(now)
		return
	if deadline>0 and now>deadline or heartbeat_deadline>0 and now>heartbeat_deadline:
		_retry(now)
		return
	if state!=WebSocketPeer.STATE_OPEN: return
	if join_ref.is_empty(): _join(ctx["token"],now)
	if socket==null: return
	# A token change mid-join must not complete the previous authentication.
	if not sent_token.is_empty() and sent_token!=ctx["token"]:
		_retry(now)
		return
	for i in range(mini(socket.get_available_packet_count(),32)):
		var packet: PackedByteArray=socket.get_packet()
		if packet.size()>MAX_PACKET or not socket.was_string_packet(): continue
		var decoded: Variant=JSON.parse_string(packet.get_string_from_utf8())
		_receive(decoded,now)
		if socket==null: return
	if mode=="Connected":
		if now>=heartbeat_at and heartbeat_ref.is_empty():
			heartbeat_ref=_next()
			if not _send("heartbeat",{},heartbeat_ref,"phoenix"):
				_retry(now)
				return
			heartbeat_at=now+20000
			heartbeat_deadline=now+12000
		_broadcast(now)
		peers=presence.advance(dt,now)

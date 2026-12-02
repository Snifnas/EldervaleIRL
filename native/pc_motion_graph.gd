extends Node
# Single local-player animation graph. Combat retains its authoritative cursor.
# NPCs use the lightweight existing AnimationPlayer and no second mixer.
var tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var source: AnimationPlayer
var clips: Dictionary={}
var mode: String="idle"
var enabled: bool=false

func configure(player: AnimationPlayer, roles: Dictionary) -> bool:
	if not is_instance_valid(player) or not player.is_inside_tree(): return false
	for state in ["idle","walk","run"]:
		if not roles.has(state): return false
	source=player
	clips=roles.duplicate()
	var machine:=AnimationNodeStateMachine.new()
	var x: float=0.0
	for state in ["idle","walk","run"]:
		var animation:=AnimationNodeAnimation.new()
		animation.animation=clips[state]
		machine.add_node(state,animation,Vector2(x,0))
		x+=180.0
	for origin in ["idle","walk","run"]:
		for destination in ["idle","walk","run"]:
			if origin==destination: continue
			var transition:=AnimationNodeStateMachineTransition.new()
			transition.advance_mode=AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
			transition.xfade_time=0.17 if origin=="idle" or destination=="idle" else 0.21
			if origin!="idle" and destination!="idle": transition.switch_mode=AnimationNodeStateMachineTransition.SWITCH_MODE_SYNC
			machine.add_transition(origin,destination,transition)
	tree=AnimationTree.new()
	tree.active=false
	tree.name="PC4LocomotionTree"
	source.get_parent().add_child(tree)
	tree.anim_player=tree.get_path_to(source)
	tree.root_node=source.root_node
	tree.tree_root=machine
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	playback=tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if playback==null:
		tree.queue_free()
		return false
	return true

func begin(next: String) -> void:
	if not is_instance_valid(tree) or not is_instance_valid(source): return
	mode=next if clips.has(next) else "idle"
	source.stop(true)
	tree.active=true
	playback.start(mode)
	enabled=true
	tree.advance(0.0)

func stop() -> void:
	if not enabled: return
	enabled=false
	tree.active=false

func tick(next: String,rate: float,delta: float) -> void:
	if not enabled: begin(next)
	if not enabled: return
	if next!=mode and clips.has(next):
		mode=next
		playback.travel(mode)
	tree.advance(clampf(delta,0.0,0.05)*clampf(rate,0.0,1.5))

func cursor() -> Dictionary:
	if not enabled or playback==null: return {}
	var state: String=String(playback.get_current_node())
	if not clips.has(state): return {}
	return {"clip":clips[state],"position":playback.get_current_play_position()}

extends SceneTree
# Actual renderer fixture: bounded scene, no streamed world, no external assets.
const FX=preload("res://level_up_fireworks.gd")
func _initialize() -> void:
	call_deferred("_render")

func _require(ok: bool,reason: String) -> bool:
	if not ok:
		push_error("LV2 render: "+reason)
		quit(1)
	return ok

func _frame() -> Image:
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _render() -> void:
	root.size=Vector2i(640,360)
	var stage:=Node3D.new()
	root.add_child(stage)
	var environment:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#101820")
	environment.environment=env
	stage.add_child(environment)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(4.5,4.0,7.5)
	camera.look_at(Vector3(0,1.5,0))
	camera.current=true
	var actor:=Node3D.new()
	stage.add_child(actor)
	var fireworks=FX.new()
	stage.add_child(fireworks)
	var baseline: Image=await _frame()
	if not _require(baseline!=null and baseline.get_width()>=320,"baseline capture unavailable"): return
	var events: Array[Dictionary]=[{"skill":"Strength","tier":"normal"}]
	var starts: Array=[]
	var spatial: Array=[]
	fireworks.sequence_started.connect(func(batch: Array[Dictionary]): starts.append(batch.size()))
	fireworks.spatial_cue.connect(func(kind: String,_position: Vector3,_inside: bool,index: int): spatial.append([kind,index]))
	fireworks.celebrate(events,actor,"high",0,false,0.0)
	fireworks.set_process(false)
	if not _require(fireworks.get("_active") and fireworks.get("_heads").size()==5 and fireworks.get("_bursts").size()==5,"pool did not initialize"): return
	fireworks.call("_process",0.5)
	var frame: Image=await _frame()
	var changed: int=0
	for y in range(0,frame.get_height(),3):
		for x in range(0,frame.get_width(),3):
			var a: Color=baseline.get_pixel(x,y)
			var b: Color=frame.get_pixel(x,y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.08: changed+=1
	if not _require(changed>12,"ground ring and ignition not visibly rendered: "+str(changed)): return
	fireworks.call("_process",0.7)
	fireworks.call("_process",0.5)
	fireworks.call("_process",0.6)
	await _frame()
	if not _require(fireworks.get("_burst")[0] and fireworks.get("_burst")[1] and fireworks.get("_bursts")[0].visible,"burst phase missing"): return
	if not _require(starts==[1] and spatial.has(["launch",0]) and spatial.has(["burst",0]) and spatial.has(["burst",1]),"LV4 audio timing signals missing"): return
	fireworks.call("_process",1.0)
	fireworks.call("_process",0.4)
	if not _require(fireworks.active() and fireworks.get("_burst")[2],"extended third burst missing"): return
	fireworks.call("_process",2.0)
	if not _require(fireworks.active(),"celebration ended before its tail"): return
	fireworks.context(1,false)
	if not _require(not fireworks.get("_active") and not fireworks.get("_light").visible and not fireworks.get("_ring").visible,"room transition retained effect"): return
	fireworks.celebrate(events,actor,"high",1,true,1.0)
	fireworks.set_process(false)
	fireworks.call("_process",0.5)
	await _frame()
	if not _require(not fireworks.get("_light").visible and not fireworks.get("_rockets")[0].visible and fireworks.get("_ring").visible,"reduced-motion presentation invalid"): return
	fireworks.call("_process",2.0)
	if not _require(not fireworks.get("_ring").visible,"reduced-motion ring did not fade"): return
	fireworks.call("_process",2.1)
	if not _require(not fireworks.get("_active") and not fireworks.get("_ring").visible,"natural cleanup failed"): return
	if not _require(starts==[1,1],"LV4 reduced-motion musical event missing"): return
	print("LV2_RENDER_OK: ",RenderingServer.get_current_rendering_method()," ",changed," changed samples")
	var mastery: Array[Dictionary]=[{"skill":"Magic","tier":"mastery"}]
	fireworks.celebrate(mastery,actor,"high",0,false,0.0)
	fireworks.set_process(false)
	fireworks.call("_process",0.9)
	fireworks.call("_process",0.4)
	await _frame()
	if not _require(fireworks.get("_beam").visible and fireworks.get("_tier")=="mastery","LV5 beam missing"): return
	fireworks.call("_process",1.0)
	fireworks.call("_process",1.4)
	fireworks.call("_process",1.1)
	fireworks.call("_process",1.1)
	await _frame()
	if not _require(fireworks.get("_burst")[3] and fireworks.get("_burst")[4],"LV5 second wave missing"): return
	fireworks.call("_process",4.0)
	if not _require(not fireworks.get("_beam").visible and not fireworks.get("_active"),"LV5 mastery cleanup"): return
	print("LV5_RENDER_OK: ",RenderingServer.get_current_rendering_method())
	await _notification_fixture()


func _notification_fixture() -> void:
	var layer:=CanvasLayer.new()
	layer.layer=8
	root.add_child(layer)
	var toast=preload("res://level_up_notification.gd").new()
	layer.add_child(toast)
	var before: Image=await _frame()
	var entries: Array[Dictionary]=[{"skill":"Strength","from_level":24,"to_level":25,"xp_gained":1250,"next_level_progress":0.28,"milestones":[25]}]
	var started: Array=[]
	toast.batch_started.connect(func(batch: Array[Dictionary]): started.append(batch[0]["skill"]))
	toast.enqueue(entries,false)
	var next: Array[Dictionary]=[{"skill":"Magic","from_level":4,"to_level":5}]
	toast.enqueue(next,false)
	if not _require(started==["Strength"],"LV6 overlapping batch started early"): return
	toast.set_process(false)
	toast.call("_process",1.6)
	var after: Image=await _frame()
	var screenshot_dir: String=OS.get_environment("ELDERVALE_LV_PREVIEW")
	if not screenshot_dir.is_empty(): after.save_png(screenshot_dir.path_join(RenderingServer.get_current_rendering_method()+"-notification.png"))
	var changed: int=0
	for y in range(45,285,4):
		for x in range(125,515,4):
			var a: Color=before.get_pixel(x,y)
			var b: Color=after.get_pixel(x,y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.08: changed+=1
	if not _require(changed>100 and toast.mouse_filter==Control.MOUSE_FILTER_IGNORE and toast.focus_mode==Control.FOCUS_NONE,"LV3 notification pixels/input transparency"): return
	toast.set_context(true,true)
	if not _require(not toast.visible and toast.active(),"LV3 photo suppression"): return
	toast.set_context(true,false)
	if not _require(toast.visible,"LV3 photo resume"): return
	toast.call("_process",8.0)
	if not _require(started==["Strength","Magic"] and toast.active(),"LV6 queued batch did not synchronize"): return
	toast.set_process(false)
	toast.call("_process",8.0)
	if not _require(not toast.active() and not toast.visible,"LV3 notification cleanup"): return
	toast.set_context(false,true)
	toast.enqueue(entries,false)
	if not _require(started.size()==2 and not toast.visible,"LV6 suppressed batch started"): return
	toast.set_context(false,false)
	if not _require(started.size()==3 and toast.visible,"LV6 suppressed batch failed to resume"): return
	toast.cancel()
	print("LV3_RENDER_OK: ",RenderingServer.get_current_rendering_method()," ",changed," changed samples")
	print("LV6_RENDER_OK: synchronized queue and photo mode")
	quit()

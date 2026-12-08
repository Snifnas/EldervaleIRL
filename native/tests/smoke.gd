extends SceneTree
func _initialize() -> void:
	call_deferred("_test")

func _require(condition: bool,message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _test() -> void:
	var lv4_error: String=preload("res://tests/level_up_audio_cases.gd").run()
	if not _require(lv4_error.is_empty(),lv4_error): return
	var lv3_error: String=preload("res://tests/level_up_notification_cases.gd").run()
	if not _require(lv3_error.is_empty(),lv3_error): return
	var lv2_error: String=preload("res://tests/level_up_fx_cases.gd").run()
	if not _require(lv2_error.is_empty(),lv2_error): return
	var media_error: String=preload("res://tests/media_cases.gd").run()
	if not _require(media_error.is_empty(),media_error): return
	var archivist_error: String=preload("res://tests/archivist_cases.gd").run()
	if not _require(archivist_error.is_empty(),archivist_error): return
	var wayfarer_error: String=preload("res://tests/wayfarer_cases.gd").run()
	if not _require(wayfarer_error.is_empty(),wayfarer_error): return
	var archive_error: String=preload("res://tests/archive_site_cases.gd").run()
	if not _require(archive_error.is_empty(),archive_error): return
	var archive_interior_error: String=preload("res://tests/archive_interior_cases.gd").run()
	if not _require(archive_interior_error.is_empty(),archive_interior_error): return
	var wayfarer_site_error: String=preload("res://tests/wayfarer_site_cases.gd").run()
	if not _require(wayfarer_site_error.is_empty(),wayfarer_site_error): return
	var gaming_catalog: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not _require(gaming_catalog is Dictionary,"VG4 missing catalogue"): return
	var game_quest_error: String=preload("res://tests/game_quest_cases.gd").run(gaming_catalog)
	if not _require(game_quest_error.is_empty(),game_quest_error): return
	var game_story_error: String=preload("res://tests/game_story_cases.gd").run(gaming_catalog)
	if not _require(game_story_error.is_empty(),game_story_error): return
	var game_journal_error: String=preload("res://tests/game_journal_cases.gd").run(gaming_catalog)
	if not _require(game_journal_error.is_empty(),game_journal_error): return
	var game_cosmetic_error: String=preload("res://tests/game_cosmetic_cases.gd").run(gaming_catalog)
	if not _require(game_cosmetic_error.is_empty(),game_cosmetic_error): return
	var game_case_error: String=preload("res://tests/game_case_cases.gd").run()
	if not _require(game_case_error.is_empty(),game_case_error): return
	var game_collection_error: String=preload("res://tests/game_collection_cases.gd").run()
	if not _require(game_collection_error.is_empty(),game_collection_error): return
	var game_performance_error: String=preload("res://tests/game_performance_cases.gd").run()
	if not _require(game_performance_error.is_empty(),game_performance_error): return
	print("VG1_VG10_DOMAIN_OK")
	var hd12_budget=preload("res://frame_budget.gd")
	if not _require(hd12_budget.next_lane([true,true,true],0)==1 and hd12_budget.next_lane([true,true,true],1)==2 and hd12_budget.next_lane([true,true,true],2)==0 and hd12_budget.next_lane([true,true,true],2,true)==0 and hd12_budget.next_lane([false,false,false],1)==-1,"HD12 streaming scheduler invalid"): return
	if not _require(is_equal_approx(hd12_budget.resolution_step(1.0,1.0,0.024,60,2,0),0.95) and hd12_budget.resolution_step(0.7,1.0,0.024,60,3,0)==0.7 and hd12_budget.resolution_step(1.0,1.0,0.008,60,0,3)==1.0,"HD12 scale hysteresis invalid"): return
	var hd12_spikes: Dictionary=hd12_budget.summarize([10.0,10.0,10.0,40.0,60.0])
	if not _require(hd12_spikes["p50_ms"]==10.0 and hd12_spikes["p95_ms"]==60.0 and hd12_spikes["over_33ms"]==2 and hd12_spikes["over_50ms"]==1,"HD12 spike/percentile math invalid"): return
	var hd12_probe=preload("res://performance_probe.gd").new()
	hd12_probe.start({"profile":"fixture"},1000000)
	for i in range(1,101): hd12_probe.sample(1000000+i*10000,{"draw_calls":4})
	var hd12_report: Dictionary=hd12_probe.finish(2000000,"fixture",false)
	if not _require(hd12_report["summary"]["frames"]==100 and is_equal_approx(hd12_report["summary"]["fps"],100.0) and hd12_report["summary"]["p99_ms"]==10.0 and not hd12_probe.active,"HD12 capture statistics invalid"): return
	var hd11_detail=preload("res://feature_detail.gd")
	var hd11_smoke: ImageTexture=hd11_detail.smoke()
	if not _require(hd11_smoke.get_width()==128 and hd11_smoke.get_image().get_pixel(0,0).a==0.0 and hd11_smoke.get_image().get_pixel(64,64).a>0.05,"HD11 soft smoke texture invalid"): return
	if not _require(hd11_detail.smoke_alpha(0.0)==0.0 and hd11_detail.smoke_alpha(1.0)==0.0 and hd11_detail.smoke_alpha(0.35)>0.0,"HD11 smoke lifecycle invalid"): return
	if not _require(hd11_detail.smoke_position(1.0,Vector2(100,0)).length()<4.6 and hd11_detail.fountain_position(1.0,0.0).y<hd11_detail.fountain_position(0.5,0.0).y,"HD11 effect motion invalid"): return
	var hd11_cloth: ArrayMesh=hd11_detail.cloth(0.15,0.20,true)
	if not _require(hd11_cloth.get_surface_count()==1 and hd11_cloth.surface_get_array_len(0)==192 and hd11_cloth.get_aabb().size.y>0.19,"HD11 subdivided bunting invalid"): return
	var accessory=preload("res://accessory_fit.gd")
	var glasses: Node3D=accessory.eyewear(1.0,1.0,1.0,false)
	var glasses_mesh: MeshInstance3D=glasses.get_child(0) as MeshInstance3D
	var eyewear_bounds: AABB=glasses_mesh.mesh.get_aabb()
	if not _require(eyewear_bounds.size.x<0.16 and eyewear_bounds.size.x>0.10 and eyewear_bounds.position.z<0.0 and eyewear_bounds.end.z>0.09 and eyewear_bounds.position.y>1.65,"Native eyewear rest fit invalid"): return
	glasses.free()
	var pendant: Node3D=accessory.necklace(PackedVector3Array(),Color.BLUE,true)
	var chain_mesh: MeshInstance3D=pendant.get_child(0) as MeshInstance3D
	var chain_bounds: AABB=chain_mesh.mesh.get_aabb()
	if not _require(pendant.get_child_count()==3 and chain_bounds.size.x<0.19 and chain_bounds.size.x>0.16 and chain_bounds.position.z<0.0 and chain_bounds.end.z>0.16,"Native pendant geometry invalid"): return
	pendant.free()
	var windows=preload("res://window_reflections.gd")
	if not _require(windows.is_pane(14.0,Vector3.FORWARD) and not windows.is_pane(14.0,Vector3.UP) and not windows.is_pane(11.0,Vector3.FORWARD),"Window semantic filter invalid"): return
	var aaa2_failure: String=preload("res://tests/aaa2_cases.gd").run()
	if not _require(aaa2_failure.is_empty(),aaa2_failure): return
	var glass_failure: String=preload("res://tests/window_material_cases.gd").run()
	if not _require(preload("res://tests/window_interior_cases.gd").run().is_empty(),"Actual interior portal mapping failed"): return
	if not _require(glass_failure.is_empty(),glass_failure): return
	var planar_failure: String=preload("res://tests/planar_window_cases.gd").run()
	if not _require(planar_failure.is_empty(),planar_failure): return
	var scheduler_failure: String=preload("res://tests/window_budget_cases.gd").run()
	if not _require(scheduler_failure.is_empty(),scheduler_failure): return
	var environment_failure: String=preload("res://tests/window_environment_cases.gd").run()
	if not _require(environment_failure.is_empty(),environment_failure): return
	var glass_climate_failure: String=preload("res://tests/window_climate_cases.gd").run()
	if not _require(glass_climate_failure.is_empty(),glass_climate_failure): return
	var aaa6_failure: String=preload("res://tests/aaa6_cases.gd").run()
	if not _require(aaa6_failure.is_empty(),aaa6_failure): return
	var hd11_gear=preload("res://source_gear.gd")
	if not _require(hd11_gear.finish_profile("Iron sword","sword")["metal"] and not hd11_gear.finish_profile("Wooden sword","sword")["metal"] and hd11_gear.finish_profile("Crystal staff","crystalstaff")["crystal"],"HD11 equipment finish classifications invalid"): return
	var cart=preload("res://atlas_cartography.gd")
	for point in [Vector2.ZERO,Vector2(-98,98),Vector2(12.4,-8.7)]:
		var projected: Vector2=cart.project(point,Vector2(3,-4),Vector2(1024,500),1800.0,98.0)
		if not _require(cart.unproject(projected,Vector2(3,-4),Vector2(1024,500),1800.0,98.0).distance_to(point)<0.001,"HD10 atlas coordinate round-trip failed"): return
	var first_rect: Rect2=cart.label_rect(Vector2(100,100),Vector2(85,15),Vector2(350,250),[])
	var second_rect: Rect2=cart.label_rect(Vector2(100,100),Vector2(85,15),Vector2(350,250),[first_rect])
	if not _require(first_rect.has_area() and second_rect.has_area() and not first_rect.intersects(second_rect),"HD10 label deconfliction failed"): return
	if not _require(cart.nice_scale(47.0)==20.0 and absf(cart.nice_scale(0.8)-0.5)<0.00001,"HD10 scale bar invalid"): return
	var left_rect: Rect2=cart.label_rect(Vector2(160,100),Vector2(85,15),Vector2(350,250),[Rect2(167,0,180,250),Rect2(154,94,12,12)])
	if not _require(left_rect.has_area() and left_rect.end.x<154.0,"HD10 label cannot use left-side placement"): return
	var fx: Node3D=preload("res://combat_feedback.gd").new()
	root.add_child(fx)
	var fx_event: Dictionary={"kind":"hit","type":"sword","action":"heavy","damage":12,"source":"player","travel":0.0}
	for i in range(25): fx.call("emit_event",fx_event,Vector3.ZERO,Vector3.ONE,true)
	if not _require(fx.get("effects").size()<=int(fx.get("effect_limit")),"PC7 effects budget exceeded"): return
	if not _require(int(fx.get("pooled_reuses"))>0,"PC7 effects were not reused"): return
	fx.call("clear_all")
	if not _require(fx.get("effects").is_empty() and fx.get("trail_samples").is_empty(),"HD9 feedback cleanup failed"): return
	var allocations: int=int(fx.get("effect_allocations"))
	fx.call("emit_event",fx_event,Vector3.ZERO,Vector3.ONE,true)
	if not _require(int(fx.get("effect_allocations"))==allocations,"PC7 warm pool allocated new sprites"): return
	fx.call("clear_all")
	fx.queue_free()
	var aaa7_failure: String=preload("res://tests/aaa7_cases.gd").run()
	if not _require(aaa7_failure.is_empty(),aaa7_failure): return
	var river=preload("res://river_hd.gd")
	if not _require(river.depth(0.0,5.25,0.0)>1.0 and river.depth(5.25,5.25,0.0)<0.05 and river.depth(-5.25,5.25,0.0)<0.05 and river.depth(-2.0,5.25,0.0)>0.3 and river.depth(2.0,5.25,0.0)>0.3 and not is_equal_approx(river.depth(-2.0,5.25,0.0),river.depth(2.0,5.25,0.0)),"I3 asymmetric riverbed depth profile invalid"): return
	var test_bed: ArrayMesh=river.bed(PackedVector3Array([Vector3(0,-0.16,0),Vector3(0,-0.16,1),Vector3(1,-0.16,0)]),PackedVector2Array([Vector2.ZERO,Vector2(0,0.35),Vector2(0.35,0)]),5.25)
	if not _require(test_bed.get_surface_count()==1 and test_bed.get_aabb().end.y<-0.16,"Riverbed not below original water surface"): return
	var test_pebble: ArrayMesh=river.pebble_mesh()
	if not _require(test_pebble.get_surface_count()==1 and test_pebble.get_aabb().size.is_finite() and test_pebble.surface_get_array_len(0)==180,"Invalid river stone mesh"): return
	var se1=preload("res://seasonal_foliage.gd")
	var se1_summer: Vector4=se1.sample_date("2026-07-15")
	var se1_autumn: Vector4=se1.sample_date("2026-11-15")
	var se1_december: Vector4=se1.sample_date("2026-12-05")
	var se1_winter: Vector4=se1.sample_date("2027-01-15")
	if not _require(se1_summer==Vector4(0,1,0,0) and se1_autumn.y>se1_december.y and se1_december.y>se1_winter.y and se1_winter.y<0.05 and se1_december.w>0.9,"SE1 seasonal curve invalid"): return
	if not _require(se1.valid_date("2028-02-29") and not se1.valid_date("2026-02-29") and se1.sample_date("2026-12-31").distance_to(se1.sample_date("2027-01-01"))<0.01,"SE1 calendar boundary invalid"): return
	print("SE1 seasonal calendar passed")
	var nature_rules=preload("res://source_nature.gd")
	var aaa3_failure: String=preload("res://tests/aaa3_cases.gd").run()
	if not _require(aaa3_failure.is_empty(),aaa3_failure): return
	var lod_fixture: Array=[{"color":[1,1,1],"texture":"x","alpha":0.5}]
	if not _require(nature_rules.compatible_templates(lod_fixture,lod_fixture) and not nature_rules.compatible_templates(lod_fixture,[]) and nature_rules.far_distance("grass","ultra")>nature_rules.far_distance("grass","balanced") and nature_rules.visible_count(100,"grass","ultra")==100 and nature_rules.visible_count(100,"grass","balanced")==78,"Nature LOD contract invalid"): return
	var hd=preload("res://architecture_hd.gd")
	if not _require(hd.classify(Color("#9a7958"),"furniture","",0.0)=="timber" and hd.classify(Color("#af9579"),"floor","",0.0)=="floorboards" and hd.classify(Color("#9d5a4f"),"furniture","book",0.0)=="","Interior material classification invalid"): return
	if not _require(hd.room_profile("forge")["fire"]>hd.room_profile("library")["fire"],"Profession lighting profiles not distinct"): return
	var sign_rules=preload("res://alderwick_signs.gd")
	for shape in ["shield","arch","hearth","octagon"]:
		var sign_mesh: ArrayMesh=sign_rules.plaque(shape)
		if not _require(sign_mesh!=null and sign_mesh.get_surface_count()==1 and sign_mesh.get_aabb().size.z>0.1,"Invalid carved sign mesh"): return
	var solver=preload("res://avatar_pose.gd")
	var test_root:=Vector3.ZERO
	var test_elbow:=Vector3(0.3,0.4,0)
	var test_tip:=Vector3(0.6,0.0,0)
	for goal in [Vector3(0.5,0.2,0),Vector3(8,0,0),Vector3(0,0.001,0)]:
		var solution: Dictionary=solver.joint_solution(test_root,test_elbow,test_tip,goal)
		if not _require(not solution.is_empty() and solution["end"].is_finite(),"Invalid analytic limb solve"): return
		if not _require(absf(test_root.distance_to(solution["middle"])-test_root.distance_to(test_elbow))<0.001 and absf(solution["middle"].distance_to(solution["end"])-test_elbow.distance_to(test_tip))<0.001,"Limb solver stretched a bone"): return
	var cape_rules=preload("res://cape_cloth.gd")
	var projected: Vector3=cape_rules.push_behind_capsule(Vector3(0,0.5,0),Vector3.ZERO,Vector3.UP,0.15)
	if not _require(projected.z<=-0.149,"Cape did not clear body capsule"): return
	var model: Node3D = load("res://modular_avatar.gd").new()
	root.add_child(model)
	var equipment: Dictionary = {"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"}
	var ok: bool = model.call("build",equipment)
	await process_frame
	var custom_helm: Node3D=model.get("helmet")
	if not _require(custom_helm!=null and custom_helm.name=="UserIronFullHelm","Supplied iron helm did not replace fallback"): return
	var helm_bound: bool=false
	for binding in model.get("rigid_binds"):
		if binding["node"]==custom_helm: helm_bound=true
	if not _require(helm_bound,"Supplied helm missing Head binding"): return
	var helm_face: MeshInstance3D=model.call("_accessory_mesh","ev_face_superhero_male")
	if not _require(helm_face!=null and helm_face.visible,"Open helm face incorrectly hidden"): return
	if not _require(ok and str(model.get("model_status")).begins_with("Modular"),"Converted modular avatar failed to initialise"): return
	# EC5: real held mesh, grip origin and curved-blade trail endpoints.
	var ec5_avatar: Node3D=load("res://modular_avatar.gd").new()
	root.add_child(ec5_avatar)
	if not _require(ec5_avatar.call("build",{"weapon":"Dragon scimitar","shield":"Dragon kiteshield","tool":"Rune pickaxe"}),"EC5 weapon rig unavailable"): return
	await process_frame
	for ec5_slot in ["weapon","shield","tool"]:
		var ec5_part: Node3D=ec5_avatar.get(ec5_slot)
		if not _require(ec5_part!=null and str(ec5_part.name).begins_with("EC5_"),"EC5 gear fell back: "+ec5_slot): return
	var ec5_trail: PackedVector3Array=ec5_avatar.call("trail_points")
	if not _require(ec5_trail.size()==2 and ec5_trail[0].distance_to(ec5_trail[1])>0.4,"EC5 invalid scimitar trail"): return
	ec5_avatar.queue_free()
	await process_frame
	# EC4: complete armour builds use the new geometry and existing bones.
	for ec4_family in ["Rune","Dragon"]:
		var ec4_avatar: Node3D=load("res://modular_avatar.gd").new()
		root.add_child(ec4_avatar)
		var ec4_gear: Dictionary={"head":ec4_family+" full helm","body":ec4_family+" platebody","legs":ec4_family+" platelegs","feet":ec4_family+" boots"}
		if not _require(ec4_avatar.call("build",ec4_gear),"EC4 armour build failed"): return
		await process_frame
		var ec4_helmet: Node3D=ec4_avatar.get("helmet")
		var ec4_parts: Array=ec4_avatar.get("ec4_parts")
		if not _require(ec4_helmet!=null and str(ec4_helmet.name)=="EC4"+ec4_family+"Helm" and ec4_parts.size()>=10,"EC4 missing new rig geometry"): return
		for ec4_part in ec4_parts:
			var ec4_bound: bool=false
			for binding in ec4_avatar.get("rigid_binds"):
				if binding["node"]==ec4_part: ec4_bound=true
			if not _require(ec4_bound and ec4_part.position.is_finite(),"EC4 invalid attachment"): return
		ec4_avatar.queue_free()
		await process_frame
	# EC3: actual modular rig, not only isolated mesh bounds.
	for ec3_case in [
		[{"head":"Dustgroove headphones","neck":"Brickwright's mosaic pendant","ring":"Mossbound ring","body":"Iron platebody"},"EC3MosaicPendant","EC3MossboundRing"],
		[{"neck":"Copperleaf amulet","ring":"Merchant’s coin purse"},"EC3CopperleafAmulet","EC3MerchantPurse"],
		[{"ring":"Cutpurse buckle"},"","EC3CutpurseBuckle"],
		[{"ring":"Ring of Waking Threshold"},"","EC3ThresholdRing"]]:
		var ec3_avatar: Node3D=load("res://modular_avatar.gd").new()
		root.add_child(ec3_avatar)
		if not _require(ec3_avatar.call("build",ec3_case[0]),"EC3 modular build failed"): return
		await process_frame
		var ec3_ring: Node3D=ec3_avatar.get("ring_item")
		if not _require(ec3_ring!=null and str(ec3_ring.name)==ec3_case[2],"EC3 ring/waist fit fell back unexpectedly"): return
		var ec3_bound: bool=false
		for ec3_binding in ec3_avatar.get("rigid_binds"):
			if ec3_binding["node"]==ec3_ring: ec3_bound=true
		if not _require(ec3_bound and ec3_ring.position.is_finite(),"EC3 missing finite skeletal attachment"): return
		if not str(ec3_case[1]).is_empty():
			var ec3_neck: Node3D=ec3_avatar.get("neck_item")
			if not _require(ec3_neck!=null and str(ec3_neck.name)==ec3_case[1],"EC3 fitted pendant unavailable"): return
		if ec3_case[0].has("head"):
			var ec3_head: Node3D=ec3_avatar.get("helmet")
			if not _require(ec3_head!=null and str(ec3_head.name)=="EC3DustgrooveHeadphones","EC3 fitted headphones unavailable"): return
		ec3_avatar.queue_free()
		await process_frame
	var pose: SkeletonModifier3D=model.get("pose_modifier")
	if not _require(is_instance_valid(pose),"Native pose modifier missing"): return
	await process_frame
	if not _require(int(pose.get("finger_count"))>=20,"Missing articulated finger joints"): return
	var original_parts: Dictionary=model.get("source_parts")
	var hd11_weapon: MeshInstance3D=original_parts.get("weapon")
	var hd11_finish: ShaderMaterial=null
	if hd11_weapon!=null: hd11_finish=hd11_weapon.material_override as ShaderMaterial
	if not _require(hd11_finish!=null and bool(hd11_finish.get_shader_parameter("metal")),"HD11 equipped sword finish missing"): return
	var hd11_plain: ShaderMaterial=hd11_gear.finish("Iron sword","sword","")
	var hd11_dyed: ShaderMaterial=hd11_gear.finish("Iron sword","sword","#4488cc")
	if not _require(hd11_plain==hd11_finish and hd11_plain!=hd11_dyed and hd11_plain.get_shader_parameter("dye_tint")==Color.WHITE,"HD11 finish cache/dye isolation failed"): return
	if not _require(hd11_gear.finish_profile("Bronze sword","sword")["warm_metal"] and hd11_gear.finish_profile("Leather satchel","satchel")["layer"]=="leather","HD11 warm metal/leather material misclassification"): return
	if not _require(hd11_weapon.mesh==hd11_gear.mesh("Iron sword",model.get("source_index")),"HD11 replaced source weapon topology"): return
	if not _require(original_parts.has("weapon") and original_parts.has("shield") and original_parts.has("head"),"Original equipped sword/shield/helmet geometry missing"): return
	for key in ["weapon","shield","cape","helmet"]:
		if not _require(model.get(key)!=null,"Missing visual: "+key): return
	var hd9_timing=preload("res://combat_timing.gd")
	for hd9_type in ["sword","axe","dagger","staff","bow"]:
		for hd9_action in ["attack","heavy","special"]:
			var hd9_role: String=hd9_timing.attack_role(hd9_type,hd9_action)
			if not _require(model.get("clips").has(hd9_role),"Missing HD9 generated combat clip "+hd9_role): return
			var hd9_plan: Dictionary=hd9_timing.plan(hd9_type,hd9_action,1.3)
			if not _require(model.call("play_combat",hd9_role,hd9_plan["total"]),"Cannot play HD9 role "+hd9_role): return
			model.call("sync_attack",hd9_plan,hd9_plan["release"])
			var hd9_anim: AnimationPlayer=model.get("controller")
			if not _require(absf(hd9_anim.current_animation_position-hd9_anim.current_animation_length*0.45)<0.001,"HD9 release frame mismatch"): return
			model.call("sync_attack",{},0.0)
			if not _require(str(model.get("combat_pose")).is_empty(),"HD9 attack did not unlock"): return
	await process_frame
	var blade: PackedVector3Array=model.call("trail_points")
	if not _require(blade.size()==2 and blade[0].is_finite() and blade[1].is_finite() and blade[0].distance_to(blade[1])>0.05,"HD9 actual sword trail endpoints missing"): return
	var palm: Vector3=model.call("_palm_point","r",true)
	var weapon: Node3D=model.get("weapon")
	if not _require(palm.distance_to(weapon.position)<0.035,"Sword origin is not in the fitted palm"): return
	var n1_npc: Node3D=load("res://modular_avatar.gd").new()
	root.add_child(n1_npc)
	if not _require(n1_npc.call("build",{"_npc":true,"_identity":"n1-fixture","cape":"Black cape"}),"N1 NPC test rig unavailable"): return
	n1_npc.call("cloth_quality","high",true,Vector2.ZERO)
	var n1_cape: ShaderMaterial=n1_npc.get("cape_mat")
	var n1_controller: AnimationPlayer=n1_npc.get("controller")
	if not _require(n1_cape!=null and n1_cape.get_shader_parameter("motion_scale")==0.0 and n1_controller.speed_scale==0.0,"N1 NPC reduced motion not propagated"): return
	n1_npc.call("cloth_quality","high",false,Vector2.ZERO)
	if not _require(n1_cape.get_shader_parameter("motion_scale")==1.0 and n1_controller.speed_scale==1.0,"N1 NPC motion did not restore"): return
	n1_npc.queue_free()
	var face_count: int=0
	for mesh_node in model.find_children("ev_face_*","MeshInstance3D",true,false):
		if mesh_node.material_override is ShaderMaterial: face_count+=1
	if not _require(face_count>0,"Original face shading not applied"): return
	var appearance_failure: String=preload("res://tests/aaa5_cases.gd").run(model)
	if not _require(appearance_failure.is_empty(),appearance_failure): return
	var fitted: Dictionary=model.get("fitted_slots")
	if not _require(fitted.has("body") and fitted.has("legs") and fitted.has("feet"),"Original skinned armour materials not fitted"): return
	if not _require(model.get("rigid_binds").size()>=4,"Bone-local equipment bindings missing"): return
	var cloth: RefCounted=model.get("cloth_solver")
	if not _require(cloth!=null,"Constrained player cape unavailable"): return
	var original: PackedVector3Array=cloth.get("rest").duplicate()
	for i in range(90): cloth.call("advance",1.0/60.0,5.6,float(i)*0.02,false,30.0)
	var positions: PackedVector3Array=cloth.get("p")
	if not _require(positions[0]==original[0] and positions[10]==original[10] and positions[-1].distance_to(original[-1])>0.005,"Cape anchors or motion failed"): return
	for i in range(positions.size()):
		if not _require(positions[i].is_finite(),"Invalid cape particle"): return
	cloth.call("advance",0.016,0.0,0.0,true,30.0)
	if not _require(cloth.get("p")==original,"Reduced-motion cloth reset failed"): return
	for mode in ["idle","walk","run"]:
		model.call("move_animation",mode,3.0)
		await process_frame
	# Assert N1's speed reset during the existing attack fixture, not between
	# the process-frame pose update and the original palm/weapon assertion.
	pose.set("active_speed",3.0)
	if not _require(model.call("play_combat","sword",0.8) and float(pose.get("active_speed"))==0.0,"N1 attack retained locomotion IK speed"): return
	var animator: AnimationPlayer=model.get("controller")
	var skeleton: Skeleton3D=model.get("target")
	var hand_bone: int=skeleton.find_bone("hand_r")
	var before_swing: Transform3D=skeleton.get_bone_global_pose(hand_bone)
	var swing_plan: Dictionary=preload("res://combat_timing.gd").plan("sword","attack",0.92)
	model.call("sync_attack",swing_plan,float(swing_plan["release"]))
	if not _require(not skeleton.get_bone_global_pose(hand_bone).is_equal_approx(before_swing),"Attack contact pose did not move sword hand"): return
	animator.advance(0.32)
	model.get("target").force_update_all_bone_transforms()
	model.call("_update_attachments")
	for binding in model.get("rigid_binds"):
		var t: Transform3D=model.call("_bone_transform",binding["bone"])
		var expected: Transform3D=t*binding["offset"]
		if not _require(binding["node"].transform.is_equal_approx(expected),"Rigid item drifted from animated bone"): return
	model.call("cancel_combat")
	if not _require(float(pose.get("active_speed"))==0.0,"N1 combat cancellation retained locomotion IK speed"): return
	model.call("move_animation","idle",0.0)
	if not _require(str(model.get("combat_pose")).is_empty() and animator.current_animation==model.get("clips")["idle"],"Combat did not restore idle locomotion"): return
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/generated/avatar_manifest.json"))
	if not _require(manifest is Dictionary and int(manifest.get("schema",0))==2 and not manifest.get("head",[]).is_empty(),"HD2 mesh provenance missing"): return
	if OS.get_environment("ELDERVALE_REQUIRE_PC3")=="1":
		var authored: Dictionary=manifest.get("authoredCombat",{})
		if not _require(authored.get("license")=="CC0-1.0" and authored.get("clips",[]).size()>=8,"PC3 missing verified authored clips"): return
		for entry in authored["clips"]:
			if not _require(int(entry["channels"])>=36 and float(entry["seconds"])>0.1,"PC3 invalid retarget coverage"): return
		var authored_roles: Array=[]
		for entry in authored["clips"]: authored_roles.append(entry["role"])
		for required in ["Bow","Dagger","Axe","Greatsword","Hammer","Polearm","Crossbow","Unarmed","Scythe"]:
			if not _require(required in authored_roles,"PC5 missing core source role: "+required): return
	for entry in manifest["head"]:
		if not _require(int(entry["after"])==4*int(entry["before"]),"Head refinement ratio invalid"): return
	if OS.get_environment("ELDERVALE_REQUIRE_AAA5")=="1" or int(manifest.get("appearanceRevision",0))>=5:
		if not _require(int(manifest.get("appearanceRevision",0))==5 and not manifest.get("hair",[]).is_empty(),"AAA5 generated hair geometry missing"): return
		for entry in manifest["hair"]:
			if not _require(int(entry["after"])==4*int(entry["before"]) and int(entry["after"])<=12000,"AAA5 hair budget or topology invalid"): return
	var npc=preload("res://npc_appearance.gd")
	if not _require(npc.tables().get("styles",{}).size()>=25,"Original NPC wardrobe not exported"): return
	var fixture_items: Dictionary={"Chef's hat":{"slot":"head"},"Hearthkeeper's apron":{"slot":"body"},"Leather boots":{"slot":"feet"},"Copperleaf mixing spoon":{"slot":"tool"}}
	var cook: Dictionary={"id":"original-0","name":"Mara","role":"Cook","body":"Hearthkeeper's apron"}
	var cook_gear: Dictionary=npc.equipment(cook,{"items":fixture_items})
	if not _require(cook_gear.get("head")=="Chef's hat" and cook_gear.get("tool")=="Copperleaf mixing spoon" and cook_gear==npc.equipment(cook,{"items":fixture_items}),"NPC wardrobe identity not stable"): return
	var alternate: Dictionary=npc.profile({"id":"original-4","name":"Doric","role":"Toolsmith"},fixture_items)
	if not _require(alternate["width"]>1.0 and alternate["hash"]!=cook_gear["_look"]["hash"],"NPC proportions or identity lost"): return
	# Verify a real two-handed source item, not an invented model or slot.
	var source_gear: Dictionary=model.get("source_index")
	var heavy_name: String=""
	for item_name in source_gear:
		if source_gear[item_name].get("slot")=="weapon" and source_gear[item_name].get("design")=="greatsword":
			heavy_name=str(item_name)
			break
	if not _require(not heavy_name.is_empty(),"No original greatsword in source catalogue"): return
	var heavy_avatar: Node3D=load("res://modular_avatar.gd").new()
	root.add_child(heavy_avatar)
	if not _require(heavy_avatar.call("build",{"weapon":heavy_name}),"Two-hand avatar failed"): return
	await process_frame
	await process_frame
	var heavy_pose: SkeletonModifier3D=heavy_avatar.get("pose_modifier")
	if not _require(float(heavy_pose.get("last_grip_error"))>=0.0 and is_finite(float(heavy_pose.get("last_grip_error"))),"Two-hand constraint never evaluated"): return
	heavy_avatar.call("set_ground_query",func(_p: Vector2): return heavy_avatar.global_position.y+0.07)
	for i in range(6): await process_frame
	if not _require(int(heavy_pose.get("solved_feet"))>0,"Terrain foot correction did not evaluate"): return
	heavy_avatar.queue_free()
	model.queue_free()
	await process_frame
	var state: Dictionary = {"xp":{"Attack":120,"Strength":450,"Magic":0},"coins":111,"qp":3,"equip":equipment,"inventory":{"Iron sword":1},"quests":{"Cook's Assistant":1},"discoveredQuests":{"Cook's Assistant":true},"questCompletions":{},"milestones":{},"log":[{"name":"Cook","k":"Cooking","m":15,"xp":45,"t":"2026-11-29T12:00:00Z"}],"daily66":{"days":{"2026-11-29":[{"id":1,"name":"Read a chapter","k":"Magic","min":10}]}},"daily":{},"habitCompletions":{},"worldUnlocks":{}}
	var snapshot: Dictionary = {"username":"smoke_test","equipment":equipment,"state":state,"revision":"fixture"}
	var journal: Control = load("res://journal.gd").new()
	root.add_child(journal)
	journal.call("open_snapshot",snapshot,"Quests")
	await process_frame
	if not _require(journal.get("skill_icons").size()==24,"Original browser skill metadata missing"): return
	for skill_name in journal.get("skill_icons"):
		if not _require(ResourceLoader.exists("res://assets/skills/"+str(skill_name).to_lower()+".svg"),"Original browser skill artwork missing: "+str(skill_name)): return
	if not _require(journal.get("quest_keys").size()==1,"Known quest was not displayed"): return
	var i5_failure: String=preload("res://tests/interface_style_cases.gd").run(journal)
	if not _require(i5_failure.is_empty(),i5_failure): return
	var i6_failure: String=preload("res://tests/i6_interface_cases.gd").run(journal)
	if not _require(i6_failure.is_empty(),i6_failure): return
	var n3_nav: Dictionary=journal.get("navigation")
	var n3_tabs: TabContainer=journal.get("tabs")
	if not _require(n3_nav.size()==13 and n3_tabs.get_tab_count()==13 and n3_nav.has("Adventures") and n3_nav.has("Exploration") and not n3_tabs.tabs_visible and journal.get("populated").size()==1 and n3_nav["Quests"].button_pressed,"N3 grouped lazy navigation failed"): return
	journal.set("quest_filter","Tracked")
	journal.call("_filter_quests","")
	if not _require(journal.get("quest_keys").is_empty(),"N3 tracked filter revealed an unrelated quest"): return
	journal.set("quest_filter","All")
	journal.call("_filter_quests"," cook ")
	if not _require(journal.get("quest_keys").size()==1 and journal.get("quest_progress").max_value>=1,"N3 quest search/progress failed"): return
	journal.call("select_page","Skills")
	await process_frame
	if not _require(n3_tabs.get_tab_title(n3_tabs.current_tab)=="Skills" and n3_nav["Skills"].button_pressed and not n3_nav["Quests"].button_pressed and journal.get("skill_grid").get_child_count()==24,"N3 skill cards/navigation failed"): return
	journal.call("_open_lore_requirements","alderwick")
	if not _require(journal.get("quest_filter")=="Regional investigation" and journal.get("quest_keys").size()==preload("res://lore_rules.gd").region(journal.get("catalog"),"alderwick").get("q",[]).size(),"Lore region did not open its four required quests"): return
	journal.call("select_page","Skills")
	if not _require(journal.anchor_left==0.0 and journal.anchor_right==1.0,"Skills journal collapsed to a sidebar"): return
	journal.call("select_page","Inventory")
	var n3_bank: Control=journal.get("economy_panel")
	if not _require(n3_bank.get("items").size()==1 and not n3_bank.get("practice") and n3_bank.get("prev_button").disabled and n3_bank.get("next_button").disabled,"N3 read-only bank/pagination failed"): return
	n3_bank.call("_choose_mode","Equipment")
	if not _require(n3_bank.get("mode_buttons")["Equipment"].button_pressed and n3_bank.get("items").size()==preload("res://game_rules.gd").WEARABLE.size()+1,"N3 equipment slot coverage failed"): return
	for n3_index in range(n3_bank.get("items").size()):
		if n3_bank.get("items")[n3_index]["id"]=="equipped:weapon":
			n3_bank.call("_selected",n3_index)
			break
	if not _require(n3_bank.get("selected_key")=="equipped:weapon","N3 equipment detail selection failed"): return
	for n3_button in n3_bank.find_children("*","Button",true,false):
		if n3_button.text in ["Unequip","Equip"] or n3_button.text.begins_with("Sell one"):
			if not _require(n3_button.disabled,"N3 cloud action became writable"): return
	for n3_page in ["Overview","Adventures","Daily","Habits","History","Lore","World","Exploration","Cottage","Bestiary"]:
		journal.call("select_page",n3_page)
	if not _require(journal.get("populated").size()==13 and preload("res://save_contract.gd").same_json(journal.get("state"),state),"N3 page presentation changed character state"): return
	journal.queue_free()
	await process_frame
	var world: Node3D = load("res://landscape.tscn").instantiate()
	world.set("character_snapshot",snapshot)
	root.add_child(world)
	await process_frame
	if not _require(world.get("player")!=null,"World did not initialise"): return
	var i5_hud: Control=world.get("hud_root")
	if not _require(i5_hud!=null and i5_hud.theme==preload("res://interface_style.gd").THEME and i5_hud.get_theme_default_font()==preload("res://interface_style.gd").BODY,"I5 world HUD theme missing"): return
	if not _require(world.get("live_world")==null and not world.get("live_button").visible,"N5 guest presence was enabled"): return
	var n5_layer: Node3D=preload("res://remote_adventurers.gd").new()
	root.add_child(n5_layer)
	var n5_fixture: Dictionary={"id":"peer_1","name":"fixture_remote","room":null,"display":Vector2(1,1),"angle":0.0,"seen":1000,"walk":false,"run":false,"equip":{"weapon":"Iron sword"}}
	var n5_allowed:=func(_p: Vector2): return true
	var n5_height:=func(_p: Vector2): return 0.0
	n5_layer.call("sync",[n5_fixture],null,Vector3.ZERO,Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,1000)
	if not _require(n5_layer.get("actors").size()==1 and n5_layer.get("built_this_frame"),"N5 remote native equipment rig did not build"): return
	var n5_first: Node3D=n5_layer.get("actors")["peer_1"]["node"]
	n5_fixture["display"]=Vector2(1.05,1)
	n5_fixture["run"]=true
	n5_fixture["walk"]=true
	n5_layer.call("sync",[n5_fixture],null,Vector3.ZERO,Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,1100)
	if not _require(n5_first.position.is_equal_approx(Vector3(1.05,0,1)) and n5_layer.get("actors")["peer_1"]["node"]==n5_first,"N5 remote movement rebuilt or misplaced rig"): return
	n5_fixture["equip"]={"weapon":"Bronze sword"}
	n5_layer.call("sync",[n5_fixture],null,Vector3.ZERO,Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,1500)
	if not _require(n5_layer.get("actors")["peer_1"]["node"]!=n5_first and not n5_first.visible,"N5 remote equipment refresh left duplicate actor"): return
	n5_layer.call("sync",[n5_fixture],"private-home",Vector3.ZERO,Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,2000)
	if not _require(n5_layer.get("actors").is_empty(),"N5 private cottage leaked remote actor"): return
	n5_fixture["room"]="fixture-public#1"
	n5_layer.call("sync",[n5_fixture],"fixture-public#0",Vector3(500,0,500),Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,2500)
	if not _require(n5_layer.get("actors").is_empty(),"N5 public floor isolation failed"): return
	n5_layer.call("sync",[n5_fixture],"fixture-public#1",Vector3(500,0,500),Vector2.ZERO,n5_allowed,n5_height,"high",false,Vector2.ZERO,0.016,true,3000)
	if not _require(n5_layer.get("actors").size()==1 and n5_layer.get("actors")["peer_1"]["node"].position.x>500.0,"N5 public floor coordinate transform failed"): return
	n5_layer.queue_free()
	var score: Node=world.get("soundscape")
	var playlist: Array=score.get("playlist")
	if not _require(playlist.size()==49,"Original base soundtrack coverage mismatch"): return
	var ambient_count: int=0
	var ambient_families: Dictionary={}
	for track in playlist:
		if track.get("kind") in ["boss","combat"]:
			if not _require(track.get("arrangement")=="legacy","Combat music unexpectedly replaced"): return
			continue
		ambient_count+=1
		ambient_families[track.get("family","")]=true
		if not _require(track.get("arrangement")=="i2" and int(track.get("channels",0))==2 and float(track.get("duration",0))>=240.0 and float(track.get("duration",0))<=540.0,"I2 ambient manifest mismatch"): return
		var asset: AudioStream=load("res://assets/audio/"+str(track["file"])) as AudioStream
		if not _require(asset!=null and absf(asset.get_length()-float(track["duration"]))<1.0,"I2 rendered track length mismatch"): return
	if not _require(ambient_count==34 and ambient_families.size()>=11,"I2 ambient variety missing"): return
	var score_script=preload("res://world_audio.gd")
	if not _require(score_script.arrangement_weight({"family":"warm","form":"arc"},{"family":"warm","form":"arc"})<score_script.arrangement_weight({"family":"glass","form":"drone"},{"family":"warm","form":"arc"}),"I2 arrangement variety weighting missing"): return
	var n6_policy=preload("res://audio_policy.gd")
	var botanical_home=preload("res://home_rules.gd")
	var botanical_catalog: Dictionary={"brickwrightQuest":"Maple","questVariants":{"builder":{"Maple":{"steps":[["build"]]}}},"home":{}}
	var botanical_state: Dictionary={"name":"builder","home":{"claimed":true},"quests":{"Maple":1}}
	var botanical_before: Dictionary=botanical_state.duplicate(true)
	if not _require(not botanical_home.botanical_exhibit(botanical_catalog,botanical_state).is_empty() and botanical_state==botanical_before,"Retroactive botanical trophy mutated save or missing"): return
	botanical_state["quests"]["Maple"]=0
	if not _require(botanical_home.botanical_exhibit(botanical_catalog,botanical_state).is_empty(),"Unfinished botanical quest awarded trophy"): return
	var botanical_model: Node3D=preload("res://botanical_trophy.gd").build()
	if not _require(botanical_model.get_child_count()==4 and botanical_model.get_node("MouldedMapleLeaves").multimesh.instance_count==189,"Botanical instancing geometry missing"): return
	for batch in botanical_model.get_children():
		var geometry: Mesh=batch.multimesh.mesh
		if not _require(geometry.get_surface_count()==1 and not geometry.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].is_empty(),"Empty botanical mesh "+str(batch.name)): return
	botanical_model.free()
	var hearth_points:=PackedVector3Array([Vector3(2,0,0),Vector3(5,0,0)])
	if not _require(n6_policy.nearest_hearth(Vector3(3.6,0,0),hearth_points,Vector3(2,0,0))==Vector3(2,0,0) and not n6_policy.nearest_hearth(Vector3.ZERO,PackedVector3Array()).is_finite(),"Hearth audio anchor hysteresis"): return
	var hearth_parent:=Node3D.new()
	var hearth_art=preload("res://hearth_art.gd")
	var hearth_node: Node3D=hearth_art.build(hearth_parent,Vector3.ZERO,Vector3(0.55,0.55,0.38))
	if not _require(hearth_node.get_child_count()==9 and not hearth_node.get_node("Sparks").emitting and not hearth_node.get_node("AAA10FlameVolume").visible,"Layered hearth geometry or initial particle state"): return
	hearth_parent.free()
	var n6_day: Dictionary=n6_policy.ambience("briarwood",1.0,0.0,0.2,"")
	var n6_night: Dictionary=n6_policy.ambience("mossfen",0.0,0.0,0.2,"")
	var n6_cave: Dictionary=n6_policy.ambience("alderwick",1.0,0.7,0.2,"cave")
	if not _require(n6_day["birds"]>0.5 and n6_day["crickets"]==0.0 and n6_night["birds"]==0.0 and n6_night["crickets"]>0.5 and n6_cave["water"]<0.1 and n6_cave["cave"]>0.0,"N6 ambience policy mismatch"): return
	if not _require(n6_policy.room_profile("cave")["wet"]>n6_policy.room_profile("inn")["wet"] and n6_policy.room_profile("")["wet"]==0.0,"N6 acoustic profile mismatch"): return
	if not _require(n6_policy.surface("cave",false,2.0,"alderwick",0.0)=="stone" and n6_policy.surface("",true,0.0,"alderwick",0.0)=="wood" and n6_policy.surface("",false,2.0,"frostpine",0.0)=="snow" and n6_policy.surface("",false,2.0,"mossfen",0.9)=="mud","N6 surface selection mismatch"): return
	if not _require(score.get("ambient_field").get("voices").size()==6 and score.get("sound_buses").size()==7,"N6 generated ambience/mixer assets unavailable"): return
	for n6_surface in ["grass","dirt","wood","stone","snow","mud","gravel","water"]:
		if not _require(score.get("step_samples")[n6_surface].size()>=8,"N6 missing footstep variants"): return
	for n6_voice in score.get("ambient_field").get("voices").values():
		var n6_stream: AudioStreamWAV=n6_voice.get("stream")
		if not _require(n6_stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and n6_stream.loop_end>0 and n6_stream.get_length()>=12.0,"N6 ambience loop not configured"): return
	score.set("environment_clock",1.0)
	score.call("update_environment",0.2,"briarwood",1.0,0.0,0.3,"",Vector3.ZERO,Vector3(2,0,0),Vector3(3,0,0))
	var n6_targets: Dictionary=score.get("ambient_field").get("targets").duplicate()
	if not _require(not score.get("ambient_field").get("voices").has("birds") and not score.get("ambient_field").get("voices").has("crickets"),"Legacy synthetic wildlife loops still active"): return
	if not _require(n6_policy.wildlife_interval("birds",1.0,0.0)>=22.0 and n6_policy.wildlife_interval("owl",1.0,0.0)>=44.0,"Wildlife calls too frequent"): return
	if not _require(n6_policy.footstep_gain(5.0,0.0,1.0)>n6_policy.footstep_gain(1.0,0.0,0.0),"Footstep dynamics absent"): return
	var field: Node3D=score.get("ambient_field")
	if not _require(field.get("wildlife_clips").get("birds",[]).size()>=5 and field.get("wildlife_clips").get("owl",[]).size()>=1 and field.get("wildlife_clips").get("insects",[]).size()>=1,"I1 recorded wildlife assets missing"): return
	if not _require(n6_targets["river"]>0.3 and n6_targets["fountain"]>0.02 and n6_targets["fountain"]<=0.12 and n6_targets["birds"]>0.2,"N6 spatial environment targets missing"): return
	score.set("environment_clock",1.0)
	score.call("update_environment",0.2,"briarwood",1.0,0.0,0.3,"cave",Vector3.ZERO,Vector3(2,0,0),null)
	if not _require(score.get("ambient_field").get("targets")["river"]<n6_targets["river"]*0.1 and score.get("room_target")["wet"]>0.2,"N6 indoor attenuation not applied"): return
	score.call("transition_room","player-home")
	if not _require(field.get("room_kind")=="player-home" and field.get("targets")["river"]==0.0 and field.get("anchors").is_empty(),"Room transition left outdoor audio active"): return
	score.call("update_environment",0.2,"alderwick",1.0,0.0,0.1,"player-home",Vector3.ZERO,Vector3(2,0,0),null,PackedVector3Array(),hearth_points)
	if not _require(field.get("hearth_anchor")==Vector3(2,0,0) and field.get("targets")["hearth"]>0.0 and field.get("targets")["birds"]==0.0 and field.get("voices")["hearth"] is AudioStreamPlayer3D,"Spatial cottage hearth or wildlife isolation"): return
	score.call("transition_room","")
	if not _require(not field.get("hearth_anchor").is_finite() and field.get("targets")["hearth"]==0.0,"Hearth leaked after room exit"): return
	score.set("score_mode","dynamic")
	score.set("score_paused",false)
	score.set("score_silence",true)
	score.set("playback_mode","world")
	score.set("context",{"tags":["home"],"combat":false,"gate":"alderwick","discovered":{}})
	score.call("_track_ended",score.get("music"))
	if not _require(float(score.get("silence_remaining"))>=30.0 and float(score.get("silence_remaining"))<=150.0,"N6 natural silence interval invalid"): return
	score.call("set_context","crown","day",false,false,false,true,true)
	if not _require(score.get("current_id")=="boss-crown" and float(score.get("silence_remaining"))==0.0,"N6 boss music did not interrupt silence"): return
	var n6_fade: Tween=score.get("music_fade")
	score.call("_apply_levels")
	if not _require(score.get("music_fade")==n6_fade and n6_fade.is_running(),"N6 volume update killed crossfade"): return
	score.set("combat_volume",0.6)
	var n6_cues: int=score.get("audio_cue_serial")
	score.call("play_combat","metal",Vector3.ZERO,1.0,"n6-fixture-hit")
	score.call("play_combat","metal",Vector3.ZERO,1.0,"n6-fixture-hit")
	if not _require(int(score.get("audio_cue_serial"))==n6_cues+1,"N6 combat cue duplicated"): return
	score.set("reward_volume",0.6)
	score.set("reward_intensity","full")
	score.call("play_reward","boss")
	var n6_serial: int=score.get("reward_serial")
	score.call("play_reward","action")
	if not _require(score.get("reward_kind")=="boss" and score.get("reward_serial")==n6_serial,"N6 minor reward interrupted boss cue"): return
	score.get("reward_voice").stop()
	score.set("reward_priority",0)
	score.call("set_context","alderwick","day",false,false,false,false,false)
	if not _require(n6_policy.reward({"xp":{"Attack":0}},{"xp":{"Attack":1000}},"daily")=="level" and n6_policy.reward({},{},"quest",true)=="quest" and n6_policy.reward({},{},"equip")=="","N6 reward selection mismatch"): return
	var selection: Array=preload("res://world_audio.gd").candidates(playlist,{"combat":true,"boss":true,"gate":"crown"},[])
	if not _require(selection.size()==1 and selection[0]["id"]=="boss-crown","Regional boss soundtrack mismatch"): return
	var score_rules=preload("res://world_audio.gd")
	if not _require(score_rules.unlock_condition("morning",{"hour":5},{}) and not score_rules.unlock_condition("morning",{"hour":9},{}) and score_rules.unlock_condition("legend",{},{"legend":true}),"Original secret soundtrack unlock conditions failed"): return
	var ordinary: Array=score_rules.candidates(playlist,{"combat":false,"discovered":{}},[])
	if not _require(ordinary.size()==24,"Locked special music leaked into world playlist"): return
	var revealed: Array=score_rules.candidates(playlist,{"combat":false,"discovered":{"secret-rain":"fixture"}},[])
	if not _require(revealed.size()==25,"Discovered special music unavailable"): return
	var climate: Node3D=world.get("atmosphere")
	if not _require(climate.get("profiles").size()==13,"Original art profiles missing"): return
	climate.set("time_mode","night")
	climate.set("weather","rain")
	for i in range(50): climate.call("update_frame",0.1,"mossfen",false)
	if not _require(climate.get("daylight")<0.2 and climate.get("wetness")>0.9 and climate.get("moon_light").light_energy>0.0 and climate.get("sun").light_energy<0.05,"Night/rain preview not applied"): return
	climate.set("time_mode","day")
	climate.set("weather","clear")
	climate.call("update_frame",0.1,"alderwick",false)
	if not _require(not climate.get("env").fog_enabled and climate.get("env").fog_density==0.0,"Clear weather still has fog"): return
	var aaa8_failure: String=preload("res://tests/aaa8_cases.gd").run()
	if not _require(aaa8_failure.is_empty(),aaa8_failure): return
	var aaa14_failure: String=preload("res://tests/aaa14_cases.gd").run()
	if not _require(aaa14_failure.is_empty(),aaa14_failure): return
	var aaa13_failure: String=preload("res://tests/aaa13_cases.gd").run()
	if not _require(aaa13_failure.is_empty(),aaa13_failure): return
	var aaa12_failure: String=preload("res://tests/aaa12_cases.gd").run()
	if not _require(aaa12_failure.is_empty(),aaa12_failure): return
	var aaa11_failure: String=preload("res://tests/aaa11_cases.gd").run()
	if not _require(aaa11_failure.is_empty(),aaa11_failure): return
	var aaa10_failure: String=preload("res://tests/aaa10_cases.gd").run()
	if not _require(aaa10_failure.is_empty(),aaa10_failure): return
	var aaa9_failure: String=preload("res://tests/aaa9_cases.gd").run()
	if not _require(aaa9_failure.is_empty(),aaa9_failure): return
	var weather_rules=preload("res://atmosphere.gd")
	if not _require(weather_rules.lighting_budget("cinematic")["atlas"]==8192 and weather_rules.lighting_budget("classic")["atlas"]==2048 and weather_rules.lighting_budget("ultra")["ssr"]>weather_rules.lighting_budget("high")["ssr"],"HD6 quality tiers invalid"): return
	if not _require(weather_rules.sun_angles(0.5,1.0).x>50.0 and weather_rules.sun_angles(0.98,0.12).x<0.0 and weather_rules.fog_budget("clear",0.8,"cinematic",false)==0.0 and weather_rules.fog_budget("fog",0.0,"cinematic",true)==0.0 and weather_rules.fog_budget("fog",0.0,"ultra",false)>0.0,"HD6 solar or fog contract invalid"): return
	var n1_weather: Dictionary=weather_rules.safe_weather_sample({"weather_code":61,"cloud_cover":180,"temperature_2m":NAN,"wind_speed_10m":-10,"wind_direction_10m":-45,"precipitation":"invalid"})
	if not _require(n1_weather["cloud_cover"]==100.0 and n1_weather["wind_speed_10m"]==0.0 and n1_weather["wind_direction_10m"]==315.0 and not n1_weather.has("temperature_2m") and not n1_weather.has("precipitation"),"N1 invalid weather payload escaped sanitization"): return
	var weather_particles=preload("res://weather_volume.gd")
	if not _require(weather_particles.amount_for("classic",false)==0 and weather_particles.amount_for("cinematic",false)>weather_particles.amount_for("high",false),"HD6 world precipitation budget invalid"): return
	if not _require(weather_rules.classify_weather(0,5)=="clear" and weather_rules.classify_weather(3,90)=="cloudy" and weather_rules.classify_weather(45,100)=="fog" and weather_rules.classify_weather(61,90)=="rain" and weather_rules.classify_weather(73,95)=="snow","Porto weather mapping incorrect"): return
	climate.set("profile","high")
	climate.set("experimental_effects",false)
	climate.call("apply_quality")
	if not _require(not climate.get("env").sdfgi_enabled and not climate.get("env").ssr_enabled and not climate.get("env").volumetric_fog_enabled and not climate.get("env").ssil_enabled,"Stability mode left expensive environment effects active"): return
	if not _require(climate.get("sun").shadow_enabled and int(climate.get("lighting_tier")["atlas"])==4096,"High quality shadows not enabled"): return
	# Exercise the state machine without invoking risky GPU features in headless CI.
	var aaa13_real_renderer: bool=bool(climate.get("forward_plus"))
	climate.set("forward_plus",true)
	climate.call("set_option","effect_mode","trees")
	if not _require(climate.get("effect_mode")=="off" and climate.get("requested_effect")=="trees","AAA13 cooldown did not begin"): return
	for i in range(16): climate.call("_effect_tick",0.1)
	if not _require(climate.get("effect_mode")=="trees" and not climate.get("env").sdfgi_enabled and not climate.get("env").ssr_enabled,"AAA13 isolated tree activation failed"): return
	climate.call("set_option","effect_mode","terrain")
	if not _require(climate.get("effect_mode")=="off","AAA13 previous effect remained active"): return
	climate.call("set_option","experimental_effects",true)
	climate.set("forward_plus",aaa13_real_renderer)
	if not _require(climate.get("effect_mode")=="off" and climate.get("requested_effect")=="off","AAA13 legacy switch enabled effects"): return
	var source: Node3D=world.get("source_map")
	if not _require(is_instance_valid(source),"Full source map missing"): return
	var glass_batches: Array=source.find_children("ArchitecturalGlass","MeshInstance3D",true,false)
	if not _require(not glass_batches.is_empty(),"No streamed exterior windows"): return
	for pane in glass_batches:
		var atlas: Texture2D=pane.material_override.get_shader_parameter("street_atlas")
		if not _require(atlas!=null,"Missing street reflection atlas"): return
		var origins: PackedVector2Array=pane.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		for tile in origins:
			if not _require(tile.x>=0 and tile.y>=0 and tile.x+windows.TILE_SIZE.x<=atlas.get_width() and tile.y+windows.TILE_SIZE.y<=atlas.get_height(),"Window missing its baked street view"): return
	var map_data: Dictionary=source.get("data")
	if not map_data.get("aaa2Owners",{}).is_empty():
		var rebuilt: Node3D=source.get("aaa2_architecture")
		var buildings: Dictionary=rebuilt.get("buildings")
		if not _require(buildings.has("player-home"),"AAA2 cottage failed to instantiate from fresh export"): return
		var cottage: Node3D=buildings["player-home"]
		if not _require(cottage.find_children("AAA2_TransparentPane*","MeshInstance3D",true,false).size()>=(1 if rebuilt.get("hf2_status").get("player-home","")=="artist" else 5) and cottage.find_child("AAA2_ActualRoom",true,false)!=null,"AAA2 real glazing or interior missing"): return
	var terrain_failure: String=preload("res://tests/terrain_geometry_cases.gd").run(source)
	if not _require(terrain_failure.is_empty(),terrain_failure): return
	if OS.get_environment("ELDERVALE_REQUIRE_AAA4")=="1" or FileAccess.file_exists("res://assets/terrain_aaa/manifest.json"):
		var art: RefCounted=source.get("ground_art")
		art.call("set_premium_maps",true,true)
		if not _require(art.get("terrain_maps").size()==3 and bool(art.get("land_material").get_shader_parameter("has_aaa")),"AAA4 premium terrain bank failed to load: "+str(art.get("terrain_error"))): return
		var first_maps: Array=art.get("terrain_maps").duplicate()
		art.call("set_premium_maps",true,true)
		if not _require(art.get("terrain_maps")==first_maps,"PC10 loaded premium maps twice"): return
	var ground_art_failure: String=preload("res://tests/ground_art_cases.gd").run(source)
	if not _require(ground_art_failure.is_empty(),ground_art_failure): return
	var river_z: float=12.0
	var river_x: float=float(source.call("river_x",river_z))
	var river_point:=Vector2(river_x,river_z)
	if not _require(not source.call("walkable",river_point),"Visual riverbed changed collision"): return
	source.call("stream_at",river_point,true)
	if not _require(int(source.get("riverbed_count"))>0,"Original water chunks did not receive riverbeds"): return
	var initial_player: Node3D=world.get("player")
	source.call("stream_at",Vector2(initial_player.position.x,initial_player.position.z),true)
	var semantic_rules=preload("res://source_world.gd")
	if not _require(semantic_rules.surface_id(11,false,Color.WHITE,1.0)==11 and semantic_rules.surface_id(0,true,Color("#8baf63"),1.0)==0 and semantic_rules.surface_id(0,true,Color("#aa8055"),1.0)==1,"Material semantics lost"): return
	if int(map_data.get("exportVersion",0))>=3 and not _require(source.get("material_atlas_ready"),"Original surface atlases missing"): return
	if not _require(source.get("material_ids").size()>1,"World did not preserve distinct surfaces"): return
	if OS.get_environment("ELDERVALE_REQUIRE_PBR")=="1" or FileAccess.file_exists("res://assets/pbr/manifest.json"):
		if not _require(source.get("photographic_materials_ready"),"Photographic PBR texture arrays missing or invalid"): return
		var pbr: Dictionary=preload("res://pbr_library.gd").get_bundle()
		if not _require(pbr["textures"].size()==3 and pbr["layers"].size()==26 and pbr["layers"][9]==5.0 and pbr["layers"][14]==-1.0,"Photographic material layer contract broken"): return
	climate.set("weather","snow")
	for i in range(40): climate.call("update_frame",0.1,"frostpine",false)
	if not _require(climate.call("effective_weather")=="snow" and float(climate.get("precipitation_amount"))>0.9 and float(climate.get("snow_cover"))>0.55,"Snow preview failed"): return
	climate.set("weather","clear")
	var regional: Node3D=source.get("regional_environment")
	if not _require(is_instance_valid(regional) and regional.get("profiles").size()==13 and regional.get("field")!=null and regional.get("canopy_field")!=null,"Missing HD7 region field"): return
	var profiles_hd7: Dictionary=regional.get("profiles")
	var botany=preload("res://region_botany.gd")
	for id in profiles_hd7:
		var style: Dictionary=profiles_hd7[id]
		if not _require(not regional.get("anchor_points")[id].is_empty(),"HD7 source landmark missing: "+id): return
		for motif in range(2):
			var detail_mesh: ArrayMesh=botany.make(style["motifs"][motif],Color(style["colors"][motif]),motif)
			if not _require(detail_mesh!=null and detail_mesh.get_surface_count()>=1 and detail_mesh.get_aabb().size.is_finite() and detail_mesh.get_aabb().size.y<0.8 and detail_mesh.surface_get_array_len(0)<=6000000,"Invalid HD7 motif: "+id): return
	var counts: Dictionary=map_data["counts"]
	if not _require(int(counts["regions"])==13 and int(counts["rooms"])>=20 and int(counts["curiosities"])>=20,"Incomplete world catalogue"): return
	# Source data includes two validated native archive extensions; the Veiled
	# Archive is a separate runtime entrance registered with its NPC.
	if not _require(source.get("archive_installed") and source.get("wayfarer_installed"),"Native archive or wayfarer site not installed"): return
	var expected_rooms: Array[String]=[]
	for room in map_data["rooms"]:
		expected_rooms.append(str(room.get("id","")))
	var archive_room_id: String=preload("res://lantern_archive_site.gd").ID
	var wayfarer_room_id: String=preload("res://wayfarer_site.gd").ID
	if not _require(expected_rooms.size()==int(counts["rooms"])+2 and expected_rooms.count(archive_room_id)==1 and expected_rooms.count(wayfarer_room_id)==1,"Native source room inventory mismatch"): return
	var veiled_id: String=preload("res://veiled_archive_catalog.gd").ID
	var veiled_people: int=0
	for person in world.get("npc_entries"):
		if person.get("data",{}).get("id","")==veiled_id:
			veiled_people+=1
	if not _require(veiled_people<=1,"Duplicate Veiled Archive keeper"): return
	if veiled_people==1:
		expected_rooms.append(veiled_id)
	var actual_rooms: Array[String]=[]
	for entry in world.get("entrances"):
		actual_rooms.append(str(entry.get("room",{}).get("id","")))
	expected_rooms.sort()
	actual_rooms.sort()
	if not _require(actual_rooms==expected_rooms,"Native room inventory mismatch: expected "+str(expected_rooms)+" got "+str(actual_rooms)): return
	var expected_curiosities: Array[String]=[]
	for curiosity in map_data["curiosities"]:
		if curiosity.get("placed",false): expected_curiosities.append(str(curiosity.get("id","")))
	var actual_curiosities: Array[String]=[]
	for curiosity in world.get("curiosities"):
		actual_curiosities.append(str(curiosity.get("id","")))
	expected_curiosities.sort()
	actual_curiosities.sort()
	if not _require(expected_curiosities.size()==int(counts["placedCuriosities"]) and actual_curiosities==expected_curiosities,"Native original curiosity inventory mismatch"): return
	var archive_site=preload("res://lantern_archive_site.gd")
	if not _require(source.call("blocked",archive_site.CENTRE) and source.call("walkable",archive_site.DOOR) and source.call("walkable",archive_site.KEEPER),"Archive collision or entrance invalid"): return
	var archive_path: PackedVector2Array=source.call("route",Vector2(0,-13.6),archive_site.DOOR)
	if not _require(archive_path.size()>=2 and archive_path[-1].distance_to(archive_site.DOOR)<0.001,"Archive navigation unreachable"): return
	var wayfarer_site=preload("res://wayfarer_site.gd")
	if not _require(source.call("blocked",wayfarer_site.CENTRE) and source.call("walkable",wayfarer_site.DOOR) and source.call("walkable",wayfarer_site.KEEPER),"VG3 lodge collision"): return
	var wayfarer_route: PackedVector2Array=source.call("route",wayfarer_site.ROAD,wayfarer_site.DOOR)
	if not _require(wayfarer_route.size()>=2 and wayfarer_route[-1].distance_to(wayfarer_site.DOOR)<0.001,"VG3 lodge route"): return
	var archive_art: Node3D=source.get("archive_exterior")
	if not _require(is_instance_valid(archive_art) and archive_art.get("lights").size()==2 and archive_art.get("panes").size()==12,"Archive facade missing fixtures"): return
	var archive_reel: Node3D=archive_art.get("reel")
	var archive_angle: float=archive_reel.rotation.z
	archive_art.call("presentation",Vector3(archive_site.CENTRE.x,0,archive_site.CENTRE.y),0.0,"high",true,0.016)
	if not _require(is_equal_approx(archive_reel.rotation.z,archive_angle),"Archive reduced motion failed"): return
	if not _require(source.get("loaded").size()>0,"World geometry failed to load"): return
	var verified_regions: Dictionary={}
	for id in profiles_hd7:
		for anchor in regional.get("anchor_points")[id]:
			var cell:=Vector2i(floori(anchor.x/16.0),floori(anchor.y/16.0))
			for z in range(-1,2):
				for x in range(-1,2):
					var points: Array=regional.call("points_for",cell+Vector2i(x,z))
					if not _require(points.size()<=36 and points==regional.call("plan_cell",cell+Vector2i(x,z)),"HD7 scatter exceeds budget or is not deterministic"): return
					for detail in points:
						if detail["region"]!=id: continue
						if not _require(regional.call("safe",detail["point"]) and source.call("gate",detail["point"])==id,"HD7 detail violated source placement"): return
						verified_regions[id]=true
	if not _require(verified_regions.size()==13,"HD7 details missing in a region: "+str(verified_regions.keys())): return
	var hf1_result: String=preload("res://tests/hf1_completion_cases.gd").run(source)
	if not _require(hf1_result.is_empty(),hf1_result): return
	if not _require(int(counts.get("floors",0))>=int(counts["rooms"]) and int(counts.get("natureInstances",0))>1000,"Missing original interior or vegetation layer"): return
	if not _require(int(counts["curiosities"])==int(counts["placedCuriosities"]),"An original curiosity is missing"): return
	if not _require(source.get("features").get("gates").size()==map_data["accessGates"].size(),"Gate visuals missing"): return
	if not _require(source.get("nature").get("templates").size()==int(counts["natureTemplates"]),"Vegetation template count mismatch"): return
	if not _require(source.get("nature").get("managed_streaming") and source.get("regional_environment").get("managed_streaming"),"HD12 duplicate streaming owners"): return
	for hd12_index in range(3):
		var hd12_path: String="res://assets/world/nature_texture_"+str(hd12_index)+".png"
		var hd12_texture: Texture2D=load(hd12_path) as Texture2D
		var hd12_config:=ConfigFile.new()
		if not _require(hd12_texture!=null and hd12_texture.get_width()>0 and hd12_config.load(hd12_path+".import")==OK and bool(hd12_config.get_value("params","mipmaps/generate",false)),"HD12 imported foliage mipmaps missing"): return
	var hd12_before_jobs: int=source.get("stream_jobs")
	source.call("_process",0.016)
	if not _require(source.get("stream_jobs")-hd12_before_jobs<=1,"HD12 more than one stream job in a frame"): return
	source.call("set_outdoor_active",false)
	hd12_before_jobs=source.get("stream_jobs")
	source.call("_process",0.016)
	if not _require(not source.visible and source.get("stream_jobs")==hd12_before_jobs,"HD12 indoor stream pause failed"): return
	source.call("set_outdoor_active",true)
	if not _require(source.visible,"HD12 outdoor visibility not restored"): return
	source.set("defer_stream_frame",Engine.get_process_frames())
	hd12_before_jobs=source.get("stream_jobs")
	source.call("_process",0.016)
	if not _require(source.get("stream_jobs")==hd12_before_jobs,"HD12 NPC/geometry same-frame contention"): return
	source.set("defer_stream_frame",-1)
	var target:=Vector2(1.0,0.0)
	if source.call("walkable",Vector2.ZERO) and source.call("walkable",target):
		var route: PackedVector2Array=source.call("route",Vector2.ZERO,target)
		if not _require(route.size()>=2,"Walkable route not found"): return
	var hd11_features: Node3D=source.get("features")
	var hd11_counts: Dictionary={}
	for hd11_entry in hd11_features.get("animated"):
		var hd11_kind: String=hd11_entry["kind"]
		hd11_counts[hd11_kind]=int(hd11_counts.get(hd11_kind,0))+1
		if hd11_kind=="smoke":
			for hd11_puff in hd11_entry["parts"]:
				if not _require(hd11_puff is Sprite3D and hd11_puff.texture==hd11_smoke,"HD11 smoke did not reuse soft sprite"): return
		if hd11_kind=="fountain":
			for hd11_drop in hd11_entry["parts"]:
				if not _require(hd11_drop.mesh==hd11_detail.droplet(),"HD11 fountain did not reuse droplet mesh"): return
	if not _require(hd11_counts.get("smoke",0)==map_data.get("chimneys",[]).size() and hd11_counts.get("fountain",0)==map_data.get("fountains",[]).size(),"HD11 original feature coverage changed"): return
	var hd11_saved_focus: Vector2=hd11_features.get("focus")
	for hd11_entry in hd11_features.get("animated"):
		if hd11_entry["kind"]!="fountain": continue
		var hd11_root: Node3D=hd11_entry["node"]
		hd11_features.call("set_focus",Vector2(hd11_root.position.x,hd11_root.position.z))
		hd11_features.call("present_effects",0.1,0.8,"balanced",false,false,Vector2(0.3,0.1))
		var hd11_visible: int=0
		for hd11_drop in hd11_entry["parts"]:
			if hd11_drop.visible: hd11_visible+=1
		if not _require(hd11_root.visible and hd11_visible==12,"HD11 balanced fountain budget failed"): return
		hd11_features.call("set_focus",Vector2(hd11_root.position.x+30.0,hd11_root.position.z))
		hd11_features.call("present_effects",0.1,0.8,"balanced",false,false,Vector2(0.3,0.1))
		if not _require(hd11_root.visible and not hd11_entry["parts"][0].visible,"N1 fountain pool disappeared at particle cutoff"): return
		hd11_features.call("set_focus",Vector2(hd11_root.position.x,hd11_root.position.z))
		var hd11_clock: float=hd11_features.get("elapsed")
		hd11_features.call("present_effects",0.1,0.8,"ultra",false,true,Vector2(0.3,0.1))
		if not _require(hd11_features.get("elapsed")==hd11_clock and not hd11_entry["parts"][0].visible,"HD11 reduced-motion effect failed"): return
		hd11_features.call("present_effects",0.1,0.8,"ultra",true,false,Vector2(0.3,0.1))
		if not _require(not hd11_root.visible and hd11_features.get("visible_effects")==0,"HD11 indoor effect culling failed"): return
		break
	hd11_features.call("set_focus",hd11_saved_focus)
	hd11_features.call("present_effects",0.0,1.0,"high",false,false,Vector2(0.3,0.1))
	var restoration_nodes: Array=source.get("features").get("restoration_nodes")
	if not _require(restoration_nodes.size()==14,"Missing original regional restoration meshes"): return
	for monument in restoration_nodes:
		if not _require(not monument.get("eligible",false),"Unresolved region leaked restoration geometry"): return
	print("Map coverage ",counts)
	var gait: Node=world.get("gait")
	var phases: Dictionary=gait.get("phases")
	var graph: Node=world.get("modular").get("motion_graph")
	if not _require(is_instance_valid(graph) and is_instance_valid(graph.get("tree")),"PC4 local locomotion graph missing"): return
	if not _require(phases.size()==2,"Walk/run foot strikes not calibrated"): return
	for clip in phases:
		var events: Array=phases[clip]
		if not _require(events.size()==2 and events[0]["foot"]!=events[1]["foot"],"Expected one contact per foot per clip"): return
		if not _require(absf(float(events[0]["time"])-float(events[1]["time"]))>0.08,"Foot strikes are too close together"): return
		print("Foot strikes ",clip,": ",events)
	var sampler: Script=load("res://foot_contacts.gd")
	if not _require(sampler.crossed(0.9,0.12,0.05) and not sampler.crossed(0.9,0.12,0.5) and not sampler.crossed(0.3,0.3,0.3),"Foot cursor wrap / stationary tests failed"): return
	var position_rules=preload("res://local_position.gd")
	var original_position: Vector3=world.get("player").position
	var position_source: Node3D=world.get("source_map")
	var position_record: Dictionary={"version":1,"x":original_position.x,"z":original_position.z,"yaw":0.0,"heading":0.0,"pitch":0.63,"zoom":10.0}
	if not _require(position_rules.valid(position_record,position_source),"Valid outdoor position rejected"): return
	var invalid_position: Dictionary=position_record.duplicate(true)
	invalid_position["x"]=500.0
	if not _require(not position_rules.valid(invalid_position,position_source) and not position_rules.save_for("fixture",true,position_source,position_record) and position_rules.load_for("fixture",true,position_source).is_empty(),"Position validation or practice isolation failed"): return
	var resident_count: int=0
	var hd_dressed_floors: int=0
	var signs: Node3D=source.get("trade_signs")
	if not _require(is_instance_valid(signs) and signs.get("signs").size()>=31,"HD4/HD7 regional trade signs missing"): return
	for entry in world.get("entrances"):
		world.call("_enter_interior",entry)
		await process_frame
		var room: Node3D=world.get("room")
		if not _require(is_instance_valid(room) and room.get("room_title")==entry["name"],"Interior failed to load"): return
		if resident_count==0:
			world.call("_update_minimap",0.0,true)
			var n4_floor: Control=world.get("minimap")
			if not _require(not n4_floor.get("floor_plan").is_empty() and n4_floor.get("floor_plan").get("f")==room.get("plan").get("f") and n4_floor.get("target")==null,"N4 indoor minimap did not use the active floor"): return
		var p: Vector3=world.get("player").position
		if not _require(room.call("walkable",Vector2(p.x,p.z)),"Interior spawn blocked"): return
		if not _require(not room.call("walkable",Vector2(p.x+30,p.z)),"Interior boundary failed"): return
		if entry.get("room",{}).get("native_wayfarer",false):
			var gp=preload("res://game_progress.gd")
			var gc=preload("res://game_catalog.gd")
			var original_home: Dictionary=room.get("home_state").duplicate(true)
			var fixture: Dictionary={"name":"vg10-lazy"}
			fixture[gp.FIELD]={gc.RDR2:gp.fresh(gc.RDR2,"vg10-lazy",0,"2026-12-05T00:00:00.000Z")}
			room.call("refresh_home",fixture)
			if not _require(room.get("wayfarer_journals").is_empty(),"VG10 locked journals allocated"): return
			gp.append(fixture,gc.RDR2,"ch1","2026-12-05T00:00:00.000Z")
			room.call("refresh_home",fixture)
			if not _require(room.get("wayfarer_journals").size()==1,"VG10 earned journal missing"): return
			var first_journal: Node3D=room.get("wayfarer_journals")[0]
			room.call("refresh_home",fixture)
			if not _require(room.get("wayfarer_journals")[0]==first_journal,"VG10 journal recreated on unchanged snapshot"): return
			room.call("refresh_home",original_home)
		if entry.get("room",{}).get("type")=="player-home":
			var home_groups: Dictionary=room.get("home_groups")
			if not _require(is_instance_valid(room.get("room_details")) and int(room.get("room_trim_count"))>0,"AAA10 cottage detailing missing"): return
			if not _require(home_groups.has("rug") and home_groups.has("lamp"),"Source cottage variants missing"): return
			var furnished: Dictionary={"name":"nuninhooo","quests":{str(world.get("catalog").get("brickwrightQuest")):3},"home":{"claimed":true,"equipped":{"rug":3,"lamp":2},"owned":{"rug":[0,3],"lamp":[0,2]}}}
			room.call("refresh_home",furnished)
			if not _require(room.find_children("JapaneseMapleBonsai","",true,false).size()==1,"Completed botanical exhibit missing from furnished cottage"): return
			if not _require(home_groups["rug"].has(3) and home_groups["rug"][3].visible and not home_groups["rug"][0].visible and home_groups["lamp"][2].visible,"Independent cottage furniture swap failed"): return
			if not _require(int(room.get("room_details").get_meta("props",0))<=8,"AAA10 furniture detail budget"): return
		if entry.get("room",{}).get("native_archive",false):
			var archive_inside: Node3D=room.get("archive_art")
			if not _require(is_instance_valid(archive_inside) and archive_inside.get("reels").size()==2 and room.call("archive_projector_anchor").is_finite(),"Archive projector missing"): return
			var evidence_fixture: Array=[]
			for evidence_index in range(10):
				evidence_fixture.append({"id":"fixture-%d" % evidence_index,"topics":["Darcy"]})
			archive_inside.call("refresh_evidence",evidence_fixture)
			var evidence_nodes: Node3D=archive_inside.get("evidence_cards")
			if not _require(archive_inside.get("evidence_count")==10 and is_instance_valid(evidence_nodes),"Archive evidence display missing"): return
			archive_inside.call("refresh_evidence",evidence_fixture)
			if not _require(archive_inside.get("evidence_cards")==evidence_nodes,"Archive evidence unnecessarily rebuilt"): return
			archive_inside.call("refresh_evidence",[])
			if not _require(archive_inside.get("evidence_count")==0 and archive_inside.get("evidence_cards")!=evidence_nodes,"Archive evidence failed to clear"): return
			archive_inside.call("refresh_collectibles",[4,5,6,7])
			var media_canisters: Node3D=archive_inside.get("canisters")
			if not _require(is_instance_valid(media_canisters) and media_canisters.get_child_count()==4,"Archive collectible display missing"): return
			archive_inside.call("refresh_collectibles",[4,5,6,7])
			if not _require(archive_inside.get("canisters")==media_canisters,"Archive collectible display rebuilt unnecessarily"): return
			archive_inside.call("refresh_collectibles",[])
			if not _require(archive_inside.get("canisters").get_child_count()==0,"Archive collectible display not cleared"): return
			var reel_clock: float=archive_inside.get("clock")
			room.call("presentation",0.05,p,"high",true)
			if not _require(archive_inside.get("clock")==reel_clock,"Archive reduced motion ignored"): return
			if not _require(not room.call("toggle_archive_projector") and not room.call("archive_projector_anchor").is_finite(),"Projector stop failed"): return
			if not _require(room.call("toggle_archive_projector") and room.call("archive_projector_anchor").is_finite(),"Projector resume failed"): return
			var anchor: Vector3=room.call("archive_projector_anchor")
			score.call("archive_projector_sample",anchor,anchor)
			var projector_voice: AudioStreamPlayer3D=score.get("projector_voice")
			score.call("archive_projector_sample",anchor,anchor)
			if not _require(is_instance_valid(projector_voice) and score.get("projector_voice")==projector_voice and float(score.get("projector_target"))>0.0,"Projector audio voice duplicated or silent"): return
			score.call("transition_room","")
			if not _require(not projector_voice.playing and float(score.get("projector_target"))==0.0,"Projector leaked during transition"): return
		if entry.get("room",{}).get("id")=="fox-fig":
			room.call("_refresh_guests",int(Time.get_unix_time_from_datetime_string("2026-11-30T06:00:00")))
			var visitors: Array=room.get("guests")
			if not _require(visitors.size()==2,"Original scheduled tavern guests unavailable"): return
			room.call("presentation",0.016,p,"high",true)
			for visitor in visitors:
				var actor: Node3D=visitor["node"]
				if not _require(room.call("walkable",Vector2(actor.global_position.x,actor.global_position.z)),"Tavern guest obstructed"): return
				if not _require(visitor["rig"].get("cloth_reduce"),"N1 indoor guest reduced motion not applied"): return
			room.call("presentation",0.016,p,"high",false)
		var plans: Array=room.get("source_plans")
		if not _require(not plans.is_empty(),"Missing source building floor plans"): return
		for floor_index in range(plans.size()):
			if not _require(room.call("load_floor",floor_index),"Original floor geometry failed to load"): return
			var spawn: Vector3=room.to_global(room.get("spawn_point"))
			if not _require(room.call("walkable",Vector2(spawn.x,spawn.z)),"Original floor spawn obstructed"): return
			if int(room.get("hd_surface_count"))>0: hd_dressed_floors+=1
			if not _require(room.get("plan").get("spots",[]).size()>0,"Missing interior interaction points"): return
			if not _require(room.get("plan")["validation"]["unreachable"].is_empty(),"Source interior has inaccessible details"): return
			var resident: Node3D=room.get("resident")
			if is_instance_valid(resident):
				resident_count+=1
				if not _require(floor_index==0 and room.call("walkable",Vector2(resident.global_position.x,resident.global_position.z)),"Resident not at a valid ground floor point"): return
				if not _require(not room.call("nearest_resident",Vector2(resident.global_position.x,resident.global_position.z)).is_empty(),"Resident interaction failed"): return
		world.call("_leave_interior")
		await process_frame
		if not _require(world.get("player").position.distance_to(original_position)<0.001,"Interior exit did not restore position"): return
	if source.get("photographic_materials_ready") and not _require(hd_dressed_floors>0,"No imported floor received HD4 materials"): return
	if not _require(resident_count>0,"No authored indoor keepers spawned"): return
	if not _require(world.get("soundscape").get("playlist").size()==49,"Native soundtrack coverage changed during world interaction"): return
	world.call("_open_audio")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Audio controls missing"): return
	world.call("_close_modal")
	await process_frame
	if not _require(world.get("npc_entries").size()>=5,"NPC previews did not initialise"): return
	# Exercise the exact authored-world site without changing the device clock.
	var we2_epoch: int=preload("res://world_event_calendar.gd").EPOCH
	world.call("_refresh_roadward_at",we2_epoch+3*86400)
	if not _require(str(world.get("roadward_occurrence")).is_empty(),"WE2 expired caravan remained registered"): return
	world.call("_refresh_roadward_at",we2_epoch)
	var we2_entries: Array=[]
	for we2_entry in world.get("npc_entries"):
		if we2_entry["data"].has("roadward"): we2_entries.append(we2_entry)
	if not _require(we2_entries.size()==1,"WE2 no safe single caravan site in authored world"): return
	var we2_site: Dictionary=we2_entries[0]
	var we2_cached: Dictionary=world.call("_roadward_site")
	if not _require(we2_cached.get("cart")==we2_site["cart_point"] and we2_cached.get("point")==we2_site["point"],"VG10 caravan site cache drift"): return
	if not _require(source.call("walkable",we2_site["point"]) and source.call("walkable",we2_site["cart_point"]) and float(source.call("road_distance",we2_site["cart_point"].x,we2_site["cart_point"].y))>=1.6,"WE2 caravan obstructs an authored site"): return
	world.call("_refresh_roadward_at",we2_epoch)
	if not _require(world.get("npc_entries").filter(func(e: Dictionary): return e["data"].has("roadward")).size()==1,"WE2 duplicate caravan"): return
	world.call("_refresh_roadward_at",we2_epoch+3*86400)
	if not _require(world.get("npc_entries").filter(func(e: Dictionary): return e["data"].has("roadward")).is_empty(),"WE2 caravan failed to depart"): return
	world.call("_refresh_roadward")
	# Check that incident clue sites are in the starting region and approachable.
	for we3_case in preload("res://regional_incidents.gd").CASES:
		for we3_id in we3_case["sites"]:
			var we3_site: Dictionary={}
			for we3_item in world.get("curiosities"):
				if we3_item.get("id")==we3_id: we3_site=we3_item;break
			if not _require(not we3_site.is_empty(),"WE3 clue not present"): return
			var we3_point:=Vector2(float(we3_site["x"]),float(we3_site["z"]))
			if not _require(source.call("gate",we3_point)=="alderwick","WE3 clue unexpectedly region-locked"): return
			var we3_access: bool=false
			for we3_i in range(16):
				var we3_angle: float=TAU*float(we3_i)/16.0
				var we3_neighbor: Vector2=we3_point+Vector2(cos(we3_angle),sin(we3_angle))*2.5
				if source.call("gate",we3_neighbor)=="alderwick" and source.call("walkable",we3_neighbor): we3_access=true;break
			if not _require(we3_access,"WE3 clue has no accessible inspection point"): return
	# WE4: real-map fixture, without changing the user or system clock.
	var we4_start: int=we2_epoch+7*86400
	world.call("_refresh_festival_at",we4_start)
	world.call("_stream_festival",Vector2.ZERO)
	var we4_root: Node3D=world.get("festival_root")
	var we4_sites: Array=world.get("festival_sites")
	if not _require(is_instance_valid(we4_root) and we4_sites.size()>=1 and we4_sites.size()<=3,"WE4 festival decoration failed to stream"): return
	for we4_site in we4_sites:
		if not _require(source.call("gate",we4_site)=="alderwick" and source.call("walkable",we4_site) and float(source.call("road_distance",we4_site.x,we4_site.y))>=1.6,"WE4 unsafe decoration site"): return
	if not _require(we4_root.get_child_count()==we4_sites.size(),"WE4 incomplete decoration set"): return
	for we4_model in we4_root.get_children():
		if not _require(we4_model.get_child_count()>0,"WE4 missing authored decoration model"): return
	world.call("_stream_festival",Vector2.ZERO)
	if not _require(world.get("festival_root")==we4_root,"WE4 duplicate decoration rebuild"): return
	world.call("_stream_festival",Vector2(100,100))
	if not _require(world.get("festival_root")==null,"WE4 decoration did not unload at distance"): return
	world.call("_stream_festival",Vector2.ZERO)
	if not _require(is_instance_valid(world.get("festival_root")),"WE4 decoration failed to reload"): return
	world.call("_refresh_festival_at",we4_start+7*86400)
	if not _require(world.get("festival_root")==null and not world.get("festival_live"),"WE4 expired decorations retained"): return
	world.call("_refresh_festival")
	var we5_start: int=we2_epoch+12*86400
	world.call("_refresh_phenomenon_at",we5_start)
	var we5_site: Vector2=world.get("phenomenon_site")
	if not _require(we5_site.is_finite() and source.call("gate",we5_site)=="alderwick","WE5 missing or region-locked sighting"): return
	world.call("_stream_phenomenon",we5_site)
	var we5_root: Node3D=world.get("phenomenon_root")
	if not _require(is_instance_valid(we5_root) and we5_root.get_child_count()==3,"WE5 sighting did not instantiate"): return
	world.call("_stream_phenomenon",we5_site)
	if not _require(world.get("phenomenon_root")==we5_root,"WE5 duplicate effect rebuild"): return
	world.call("_stream_phenomenon",Vector2(100,100))
	if not _require(world.get("phenomenon_root")==null,"WE5 sighting retained at distance"): return
	world.call("_stream_phenomenon",we5_site)
	if not _require(is_instance_valid(world.get("phenomenon_root")),"WE5 sighting failed to reload"): return
	world.call("_refresh_phenomenon_at",we5_start+2*86400)
	if not _require(world.get("phenomenon_root")==null and not world.get("phenomenon_live"),"WE5 expired sighting retained"): return
	world.call("_refresh_phenomenon")
	# Both narrative evidence sites must remain accessible to a fresh character.
	for we5_step in preload("res://distant_lights.gd").STEPS:
		if we5_step[0]!="inspect": continue
		var we5_clue: Dictionary={}
		for we5_item in world.get("curiosities"):
			if we5_item.get("id")==we5_step[1]: we5_clue=we5_item;break
		if not _require(not we5_clue.is_empty(),"WE5 evidence missing from world"): return
		var we5_point:=Vector2(float(we5_clue["x"]),float(we5_clue["z"]))
		if not _require(source.call("gate",we5_point)=="alderwick","WE5 evidence region-locked"): return
		var we5_access: bool=false
		for we5_i in range(16):
			var we5_angle: float=TAU*float(we5_i)/16.0
			var we5_neighbor: Vector2=we5_point+Vector2(cos(we5_angle),sin(we5_angle))*2.5
			if source.call("gate",we5_neighbor)=="alderwick" and source.call("walkable",we5_neighbor): we5_access=true;break
		if not _require(we5_access,"WE5 evidence has no walkable inspection position"): return
	# EX1 physical sites and atlas share the same resolved data.
	var ex1_rules=preload("res://exploration_rules.gd")
	var ex1_sites: Array=source.get("exploration_sites")
	if not _require(ex1_sites.size()==ex1_rules.SITES.size() and ex1_sites==ex1_rules.layout(source),"EX1 missing or nondeterministic site layout"): return
	for ex1_site in ex1_sites:
		var ex1_point: Vector2=ex1_site["point"]
		if not _require(source.call("physical_walkable",ex1_point) and source.call("gate",ex1_point)==ex1_site["region"],"EX1/EX5 invalid site"): return
		world.call("_stream_exploration",ex1_point)
		if not source.call("unlocked",ex1_site["region"]):
			if not _require(not world.get("exploration_nodes").has(ex1_site["id"]),"EX5 locked site instantiated"): return
			continue
		var ex1_node: Node3D=world.get("exploration_nodes").get(ex1_site["id"])
		if not _require(is_instance_valid(ex1_node) and ex1_node.get_child_count()>0,"EX1 authored prop missing"): return
		world.call("_stream_exploration",ex1_point)
		if not _require(world.get("exploration_nodes").get(ex1_site["id"])==ex1_node,"EX1 duplicate prop"): return
	# Resolve all sites once, then verify every model with a temporary all-gates fixture.
	var ex5_original: Dictionary=world.get("character_snapshot")
	var ex5_fixture: Dictionary=ex5_original.duplicate(true)
	var ex5_state: Dictionary=ex5_fixture.get("state",{})
	ex5_state["worldUnlocks"]={}
	for ex5_region in source.get("data")["regions"]:
		ex5_state["worldUnlocks"][ex5_region["id"]]=true
	ex5_fixture["state"]=ex5_state
	source.call("update_state",ex5_fixture)
	if not _require(ex1_rules.layout(source)==ex1_sites,"EX5 layout changed after gate unlock"): return
	# EX10: compare indexed collision with the original exact predicate at
	# site centres and across cell boundaries and obstacle footprints.
	for ex10_site in ex1_sites:
		var ex10_origin: Vector2=ex10_site["point"]
		for ex10_x in range(-12,13):
			for ex10_z in range(-12,13):
				var ex10_p: Vector2=ex10_origin+Vector2(ex10_x,ex10_z)*0.25
				var ex10_expected: bool=source.call("physical_walkable",ex10_p) and source.call("unlocked",source.call("gate",ex10_p))
				if ex10_expected:
					for ex10_other in ex1_sites:
						if not ex10_other.get("forgotten",false): continue
						for ex10_prop in ex10_other.get("dressing",[]):
							if ex10_p.distance_to(ex10_prop["point"])<float(ex10_prop["width"])*0.72+0.15: ex10_expected=false
				if not _require(source.call("walkable",ex10_p)==ex10_expected,"EX10 indexed collision differs from reference"): return
		var ex10_near: Array=source.call("nearby_exploration",ex10_origin,16.0)
		var ex10_expected_sites: Array=ex1_sites.filter(func(site: Dictionary):return ex10_origin.distance_squared_to(site["point"])<=256.0)
		if not _require(ex10_near.size()==ex10_expected_sites.size() and ex10_near.all(func(site: Dictionary):return ex10_expected_sites.has(site)),"EX10 indexed discovery query differs from reference"): return
	world.call("_clear_exploration")
	var ex10_attempts: int=world.call("_stream_exploration",ex1_sites[0]["point"],1)
	if not _require(ex10_attempts<=1 and world.get("exploration_nodes").size()<=1,"EX10 spawn budget exceeded"): return
	world.call("_stream_exploration",ex1_sites[0]["point"])
	if not _require(not world.get("exploration_pending"),"EX10 pending exploration not drained"): return
	var ex6_total: int=0
	for ex5_site in ex1_sites:
		var ex5_point: Vector2=ex5_site["point"]
		if not _require(source.call("walkable",ex5_point),"EX5 unlocked site not walkable"): return
		world.call("_stream_exploration",ex5_point)
		var ex5_node: Node3D=world.get("exploration_nodes").get(ex5_site["id"])
		if not _require(is_instance_valid(ex5_node) and ex5_node.get_child_count()>0,"EX5 unlocked prop missing"): return
		var ex6_dressing: Array=ex5_site.get("dressing",[])
		ex6_total+=ex6_dressing.size()
		if not _require(ex5_node.get_meta("dressing_count",-1)==ex6_dressing.size(),"EX6 optional artist model failed to instantiate"): return
		if not _require(ex5_node.get_child_count()==1+ex6_dressing.size(),"EX6 group has unexpected children"): return
		for ex6_prop in ex6_dressing:
			var ex6_p: Vector2=ex6_prop["point"]
			if not _require(ex6_p.distance_to(ex5_point)<=(2.01 if ex5_site.get("forgotten",false) else 1.0) and source.call("gate",ex6_p)==ex5_site["region"] and source.call("physical_walkable",ex6_p),"EX6 decoration outside its safe site"): return
		if ex5_site.get("forgotten",false):
			if not _require(ex6_dressing.size()==3,"EX7 incomplete architecture composition"): return
			for ex7_prop in ex6_dressing:
				if not _require(not source.call("walkable",ex7_prop["point"]),"EX7 prop clipping allowed"): return
			var ex7_access: bool=false
			for ex7_i in range(24):
				var ex7_dir:=Vector2(cos(TAU*float(ex7_i)/24.0),sin(TAU*float(ex7_i)/24.0))
				var ex7_clear: bool=true
				for ex7_dist in [0.5,1.0,1.5,2.0,2.5,3.0]:
					if not source.call("walkable",ex5_point+ex7_dir*float(ex7_dist)): ex7_clear=false;break
				if ex7_clear: ex7_access=true;break
			if not _require(ex7_access,"EX7 no continuous approach to discovery"): return
		world.call("_stream_exploration",ex5_point)
		if not _require(world.get("exploration_nodes").get(ex5_site["id"])==ex5_node,"EX6 repeated streaming rebuilt a composition"): return
	if not _require(ex6_total>=1,"EX6 no safe decorative placements resolved"): return
	# EX9: resolve all three locations independently of the player's records.
	var ex9_rules=preload("res://rare_frontier.gd")
	var ex9_points: Dictionary=world.get("rare_points")
	if not _require(ex9_points.size()==ex9_rules.ENCOUNTERS.size(),"EX9 rare locations missing"): return
	for ex9_row in ex9_rules.ENCOUNTERS:
		var ex9_point: Vector2=ex9_points[ex9_row["id"]]
		var ex9_site: Dictionary=ex1_rules.definition(ex9_row["site"])
		if not _require(source.call("gate",ex9_point)==ex9_site["region"] and source.call("walkable",ex9_point),"EX9 encounter position invalid"): return
	var ex9_atmosphere: Node=world.get("atmosphere")
	var ex9_weather: String=str(ex9_atmosphere.get("weather"))
	var ex9_time: String=str(ex9_atmosphere.get("time_mode"))
	ex9_atmosphere.set("weather","clear")
	ex9_atmosphere.set("time_mode","night")
	var ex9_fixture: Dictionary=ex5_fixture.duplicate(true)
	var ex9_state: Dictionary=ex9_fixture["state"]
	if not ex9_state.has("milestones"): ex9_state["milestones"]={}
	ex9_state["milestones"].erase(ex1_rules.key("reedward-votive"))
	world.set("character_snapshot",ex9_fixture)
	var ex9_light_point: Vector2=ex9_points["reed-lights"]
	world.call("_stream_rare",ex9_light_point)
	if not _require(not world.get("rare_nodes").has("reed-lights"),"EX9 undiscovered site leaked"): return
	ex9_state["milestones"][ex1_rules.key("reedward-votive")]={"kind":"exploration"}
	world.set("character_snapshot",ex9_fixture)
	world.call("_stream_rare",ex9_light_point)
	var ex9_root: Node3D=world.get("rare_nodes").get("reed-lights")
	if not _require(is_instance_valid(ex9_root) and ex9_root.get_child_count()==1,"EX9 lights missing"): return
	world.call("_stream_rare",ex9_light_point)
	if not _require(world.get("rare_nodes").get("reed-lights")==ex9_root,"EX9 duplicate encounter"): return
	ex9_atmosphere.set("time_mode","day")
	world.call("_stream_rare",ex9_light_point)
	if not _require(not world.get("rare_nodes").has("reed-lights"),"EX9 daylight encounter retained"): return
	ex9_atmosphere.set("time_mode",ex9_time)
	ex9_atmosphere.set("weather",ex9_weather)
	world.call("_clear_rare")
	world.set("character_snapshot",ex5_original)
	source.call("update_state",ex5_original)
	world.call("_stream_exploration",Vector2(150,150))
	if not _require(world.get("exploration_nodes").is_empty(),"EX1 distance unload failed"): return
	world.call("_stream_exploration",Vector2(world.get("player").position.x,world.get("player").position.z))
	# Test actual descent, hidden room gating and restoration of the outdoor position.
	var ex2_rules=preload("res://hidden_interiors.gd")
	var ex2_site: Dictionary=ex1_sites[0]
	var ex2_hidden: Dictionary=ex2_rules.for_site(ex2_site["id"])
	var ex2_player: Node3D=world.get("player")
	var ex2_original_pos: Vector3=ex2_player.position
	var ex2_original_snapshot: Dictionary=world.get("character_snapshot")
	var ex2_original_perspective: Dictionary=world.get("perspective").duplicate(true)
	var ex2_third: Dictionary=ex2_original_perspective.duplicate(true)
	ex2_third["first"]=false
	world.set("perspective",ex2_third)
	var ex2_point: Vector2=ex2_site["point"]
	ex2_player.position=Vector3(ex2_point.x,world.call("_walk_height",ex2_point),ex2_point.y)
	var ex2_return: Vector3=ex2_player.position
	world.call("_stream_exploration",ex2_point)
	var ex2_entry: Dictionary={"name":ex2_hidden["name"],"point":ex2_point,"room":ex2_rules.room_record(ex2_hidden)}
	if not ex1_rules.discovered(ex2_original_snapshot.get("state",{}),ex2_site["id"]):
		world.call("_enter_interior",ex2_entry)
		if not _require(not is_instance_valid(world.get("room")),"EX2 entered before discovery"): return
	var ex2_fixture: Dictionary=ex2_original_snapshot.duplicate(true)
	var ex2_state: Dictionary=ex2_fixture.get("state",{})
	if not ex2_state.has("milestones"): ex2_state["milestones"]={}
	ex2_state["milestones"][ex1_rules.key(ex2_site["id"])]={"kind":"exploration"}
	ex2_fixture["state"]=ex2_state
	world.set("character_snapshot",ex2_fixture)
	world.call("_enter_interior",ex2_entry)
	if not _require(is_instance_valid(world.get("room")) and world.get("room").get("room_source").get("frontier_hidden",false),"EX2 descent failed"): return
	world.call("_leave_interior")
	if not _require(not is_instance_valid(world.get("room")) and ex2_player.position.distance_to(ex2_return)<0.02,"EX2 return position failed"): return
	# EX8: real corridor traversal must land at the destination surface,
	# while an undiscovered or unrecorded chamber cannot be used as a shortcut.
	world.call("_stream_exploration",ex2_point)
	world.call("_enter_interior",ex2_entry)
	if not _require(is_instance_valid(world.get("room")),"EX8 source chamber missing"): return
	var ex8_link: Dictionary=ex2_rules.PASSAGES[0]
	var ex8_source_room: Node3D=world.get("room")
	var ex8_point: Array=ex8_link["a_point"]
	ex2_player.position=ex8_source_room.to_global(Vector3(float(ex8_point[0]),0.02,float(ex8_point[1])))
	var ex8_detail: Dictionary=ex8_source_room.call("nearest_detail",Vector2(ex2_player.position.x,ex2_player.position.z))
	if not _require(ex8_detail.get("action")=="frontier_passage","EX8 source threshold missing"): return
	world.call("_travel_frontier_passage",ex8_detail)
	if not _require(world.get("room")==ex8_source_room,"EX8 sealed passage bypassed"): return
	for ex8_chamber in ex2_rules.ROOMS:
		ex2_state["milestones"][ex1_rules.key(ex8_chamber["site"])]={"kind":"exploration"}
		ex2_state["milestones"][ex2_rules.key(ex8_chamber["id"])]={"kind":"exploration"}
	ex2_fixture["state"]=ex2_state
	world.set("character_snapshot",ex2_fixture)
	world.call("_travel_frontier_passage",ex8_detail)
	var ex8_corridor: Node3D=world.get("room")
	if not _require(is_instance_valid(ex8_corridor) and ex8_corridor.get("room_source").get("frontier_passage",false),"EX8 corridor entry failed"): return
	var ex8_far: Dictionary=ex8_corridor.get("plan")["spots"][1]
	for ex8_z in range(-4,5):
		var ex8_step: Vector3=ex8_corridor.to_global(Vector3(0,0.02,float(ex8_z)))
		if not _require(ex8_corridor.call("walkable",Vector2(ex8_step.x,ex8_step.z)),"EX8 corridor centre blocked"): return
	# Reject a distant exit interaction before walking to the far threshold.
	world.call("_travel_frontier_passage",ex8_far)
	if not _require(world.get("room")==ex8_corridor,"EX8 distant exit accepted"): return
	ex2_player.position=ex8_corridor.to_global(Vector3(float(ex8_far["x"]),0.02,float(ex8_far["z"])))
	world.call("_travel_frontier_passage",ex8_far)
	var ex8_dest: Node3D=world.get("room")
	if not _require(is_instance_valid(ex8_dest) and ex8_dest.get("room_source").get("id")==ex8_link["b"],"EX8 destination chamber failed"): return
	var ex8_surface: Vector3=world.call("_frontier_surface",ex8_link["b"])
	world.call("_leave_interior")
	if not _require(not is_instance_valid(world.get("room")) and ex2_player.position.distance_to(ex8_surface)<0.02,"EX8 incorrect surface arrival"): return
	world.set("character_snapshot",ex2_original_snapshot)
	world.set("perspective",ex2_original_perspective)
	ex2_player.position=ex2_original_pos
	world.call("_update_people",Vector2(ex2_original_pos.x,ex2_original_pos.z),true)
	world.call("_open_journal","Exploration")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"EX1 exploration journal failed"): return
	world.call("_close_modal")
	world.call("_open_journal","Skills")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Journal did not open"): return
	world.call("_close_modal")
	await process_frame
	world.call("_open_map")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Map did not open"): return
	var hd10_map: Control=world.get("modal")
	for ex1_site in source.get("exploration_sites"):
		if not ex1_rules.discovered(world.get("character_snapshot").get("state",{}),ex1_site["id"]):
			if not _require(not hd10_map.get("markers").any(func(m: Dictionary):return m["name"]==ex1_site["name"]),"EX1 undiscovered marker leaked"): return
	# Confirmed discovery must add a marker, and swapping to a clean snapshot must remove it.
	var ex1_original: Dictionary=hd10_map.get("snapshot")
	var ex1_fixture: Dictionary=ex1_original.duplicate(true)
	var ex1_first: Dictionary=source.get("exploration_sites")[0]
	var ex1_state: Dictionary=ex1_fixture.get("state",{})
	if not ex1_state.has("milestones"): ex1_state["milestones"]={}
	ex1_state["milestones"][ex1_rules.key(ex1_first["id"])]={"kind":"exploration"}
	ex1_fixture["state"]=ex1_state
	hd10_map.set("snapshot",ex1_fixture)
	hd10_map.call("_build_markers")
	if not _require(hd10_map.get("markers").any(func(m: Dictionary):return m["name"]==ex1_first["name"] and m["point"]==ex1_first["point"] and m["kind"]=="Discoveries"),"EX1 confirmed discovery marker missing"): return
	hd10_map.set("snapshot",ex1_original)
	hd10_map.call("_build_markers")
	if not ex1_rules.discovered(ex1_original.get("state",{}),ex1_first["id"]):
		if not _require(not hd10_map.get("markers").any(func(m: Dictionary):return m["name"]==ex1_first["name"]),"EX1 marker leaked between snapshots"): return
	var hd10_atlas: Texture2D=hd10_map.get("atlas")
	if not _require(hd10_atlas!=null and hd10_atlas.get_width()==2048 and hd10_atlas.get_height()==2048,"HD10 generated atlas unavailable or wrong dimensions"): return
	# All quest-name markers must be discovered in this exact snapshot.
	for hd10_entry in hd10_map.get("markers"):
		if hd10_entry["kind"]=="Quest sites" and not _require(world.get("character_snapshot").get("state",{}).get("discoveredQuests",{}).get(hd10_entry["name"],false)==true,"HD10 undiscovered quest leaked to map"): return
	var marker_fixture: Array=hd10_map.get("markers")
	if not marker_fixture.is_empty():
		var before_hover: Dictionary=marker_fixture[0].duplicate(true)
		hd10_map.set("hovered",marker_fixture[0])
		hd10_map.call("_search_changed","")
		if not _require(marker_fixture[0]==before_hover,"Map hover reset mutated the shared marker record"): return
	hd10_map.call("_search_changed","Alderwick")
	if not _require(not hd10_map.get("visible_markers").is_empty(),"HD10 atlas search failed"): return
	for hd10_marker in hd10_map.get("visible_markers"):
		if not _require(cart.match_marker(hd10_marker,"Alderwick"),"HD10 unrelated map search marker"): return
	hd10_map.call("_search_changed","__nonexistent_map_fixture__")
	if not _require(hd10_map.get("visible_markers").is_empty(),"HD10 empty search failed"): return
	hd10_map.call("_search_changed","")
	var n4_nav=preload("res://navigation_preferences.gd")
	var n4_mini_script=preload("res://minimap.gd")
	var n4_keys: Dictionary=n4_nav.DEFAULTS.duplicate()
	n4_keys["Map"]=KEY_O
	if not _require(n4_nav.bindings(n4_keys)["Map"]==KEY_O and not KEY_W in n4_nav.available("Map",n4_keys) and not KEY_J in n4_nav.available("Map",n4_keys),"N4 shortcut validation failed"): return
	n4_keys["Map"]=KEY_J
	if not _require(n4_nav.bindings(n4_keys)==n4_nav.DEFAULTS,"N4 duplicate shortcut not rejected"): return
	var n4_valid: Array=n4_nav.valid_bookmarks([{"name":" Test ","point":Vector2(1,1)},{"name":"Duplicate","point":Vector2(1.1,1.1)},{"name":"Invalid","point":Vector2.INF},{"name":"Outside","point":Vector2(1000,1000)}],93.1)
	if not _require(n4_valid.size()==1 and n4_valid[0]["name"]=="Test" and not n4_nav.save_bookmarks("fixture",true,93.1,n4_valid),"N4 bookmark validation or practice persistence guard failed"): return
	var n4_owner: String="n4-fixture-"+str(Time.get_ticks_usec())
	var n4_other: String=n4_owner+"-other"
	var n4_saved: bool=n4_nav.save_bookmarks(n4_owner,false,93.1,n4_valid)
	var n4_restored: Array=n4_nav.load_bookmarks(n4_owner,false,93.1)
	var n4_isolated: bool=n4_nav.load_bookmarks(n4_other,false,93.1).is_empty() and n4_nav.load_bookmarks(n4_owner,true,93.1).is_empty()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(n4_nav.path(n4_owner)))
	if not _require(n4_saved and n4_restored==n4_valid and n4_isolated,"N4 account-scoped bookmark persistence failed"): return
	var circle_clip: PackedVector2Array=n4_mini_script.clip_disk(Vector2(-4,0),Vector2(4,0),Vector2.ZERO,2.0)
	if not _require(circle_clip.size()==2 and circle_clip[0].is_equal_approx(Vector2(-2,0)) and circle_clip[1].is_equal_approx(Vector2(2,0)),"Circular minimap clipping failed"): return
	var n4_clip: PackedVector2Array=n4_mini_script.clip_segment(Vector2(-4,5),Vector2(14,5),Rect2(0,0,10,10))
	if not _require(n4_clip.size()==2 and n4_clip[0].is_equal_approx(Vector2(0,5)) and n4_clip[1].is_equal_approx(Vector2(10,5)) and n4_mini_script.clip_segment(Vector2(-3,-4),Vector2(-1,14),Rect2(0,0,10,10)).is_empty(),"N4 route segment clipping failed"): return
	var n4_goal: Variant=n4_nav.destination(world.get("source_map"),Vector2(1,1),93.1)
	if not _require(n4_goal is Vector2 and n4_nav.destination(world.get("source_map"),Vector2.INF,93.1)==null,"N4 route target validation failed"): return
	hd10_map.call("_choose",n4_goal,"Fixture destination")
	if not _require(hd10_map.get("route_supplied") and hd10_map.get("route_points")==world.get("waypoint_route"),"Atlas must reuse the world route rather than repeat pathfinding"): return
	hd10_map.get("bookmark_name").text="Fixture bookmark"
	hd10_map.call("_save_bookmark")
	if not _require(world.get("bookmarks").size()==1 and world.get("waypoint_title")=="Fixture destination","N4 atlas bookmark or named waypoint failed"): return
	hd10_map.call("_save_bookmark")
	if not _require(world.get("bookmarks").size()==1,"N4 duplicate bookmark accepted"): return
	hd10_map.get("bookmark_picker").select(1)
	hd10_map.call("_remove_bookmark")
	if not _require(world.get("bookmarks").is_empty(),"N4 bookmark removal failed"): return
	world.call("_set_waypoint",Vector2(1,1))
	await process_frame
	if not _require(is_instance_valid(world.get("marker")),"Waypoint was not created"): return
	var nav_source: Node3D=world.get("source_map")
	var nav_grid: AStarGrid2D=nav_source.get("navigation")
	if not _require(nav_grid!=null,"Waypoint did not build navigation grid"): return
	var nav_path: PackedVector2Array=world.get("waypoint_route")
	for i in range(1,nav_path.size()):
		if not _require(nav_source.call("_route_clear",nav_path[i-1],nav_path[i]),"Waypoint route has blocked segment"): return
	nav_source.call("update_state",world.get("character_snapshot"))
	if not _require(nav_source.get("navigation")==nav_grid,"Unchanged gate state discarded navigation cache"): return
	world.call("_close_modal")
	world.set("minimap_enabled",true)
	world.get("diagnostic_label").hide()
	world.call("_update_minimap",0.0,true)
	var n4_mini: Control=world.get("minimap")
	if not _require(n4_mini.get("atlas")==hd10_atlas and n4_mini.visible and n4_mini.get("floor_plan").is_empty(),"N4 minimap shared atlas or outdoor view failed"): return
	var n4_p: Vector2=n4_mini.get("focus")+Vector2(3,-2)
	var n4_screen: Vector2=n4_mini.call("project",n4_p)
	if not _require(n4_mini.call("unproject",n4_screen).distance_to(n4_p)<0.001,"N4 minimap transform mismatch"): return
	var n4_revision: int=n4_mini.get("revision")
	world.call("_update_minimap",0.01)
	if not _require(n4_mini.get("revision")==n4_revision,"N4 minimap update was not throttled"): return
	world.call("_open_controls")
	world.call("_update_minimap",0.0,true)
	if not _require(is_instance_valid(world.get("modal")) and not n4_mini.visible,"N4 controls modal did not suppress minimap"): return
	var quality_choice: OptionButton=world.get("modal").find_child("GraphicsQuality",true,false) as OptionButton
	if not _require(quality_choice!=null and quality_choice.item_count==5 and quality_choice.get_item_metadata(quality_choice.selected)==climate.get("profile"),"AAA9 Settings quality selector missing or unsynchronized"): return
	var advanced: Button=world.get("modal").find_child("GraphicsSettings",true,false) as Button
	if not _require(advanced!=null,"AAA9 Advanced graphics link missing"): return
	var original_quality: String=str(climate.get("profile"))
	var original_index: int=quality_choice.selected
	var test_index: int=1 if original_index==0 else 0
	quality_choice.select(test_index)
	quality_choice.item_selected.emit(test_index)
	var saved_quality:=ConfigFile.new()
	if not _require(str(climate.get("profile"))==str(quality_choice.get_item_metadata(test_index)) and saved_quality.load("user://graphics.cfg")==OK and str(saved_quality.get_value("graphics","profile",""))==str(climate.get("profile")),"AAA9 live preset or persistent preference failed"): return
	if test_index==0 and not _require(not climate.get("sun").shadow_enabled and not climate.get("env").sdfgi_enabled,"AAA9 Low preset failed to disable costly lighting"): return
	quality_choice.select(original_index)
	quality_choice.item_selected.emit(original_index)
	if not _require(climate.get("profile")==original_quality,"AAA9 preset restoration failed"): return
	advanced.pressed.emit()
	var detailed: OptionButton=world.get("modal").find_child("GraphicsQuality",true,false) as OptionButton
	if not _require(detailed!=null and detailed.get_item_metadata(detailed.selected)==original_quality,"AAA9 advanced quality synchronization"): return
	var grade_choice: OptionButton=world.get("modal").find_child("ColourGrading",true,false) as OptionButton
	if not _require(grade_choice!=null and grade_choice.item_count==3,"AAA12 colour grading selector"): return
	world.call("_close_modal")
	world.call("_open_controls")
	var mixer_link: Button
	for button in world.get("modal").find_children("*","Button",true,false):
		if button.text=="Audio mixer": mixer_link=button
	if not _require(is_instance_valid(mixer_link),"Options missing audio mixer"): return
	mixer_link.pressed.emit()
	var sliders: Array=world.get("modal").find_children("*","HSlider",true,false)
	if not _require(sliders.size()==7,"Options did not open the seven-channel mixer"): return
	var music_slider: HSlider=world.get("modal").find_child("music_volume",true,false)
	var world_score: Node=world.get("soundscape")
	var old_music: float=world_score.get("music_volume")
	music_slider.value=0.0
	var music_bus: int=AudioServer.get_bus_index(world_score.get("sound_buses")["music"])
	if not _require(AudioServer.is_bus_mute(music_bus),"Music fader did not mute the music bus"): return
	music_slider.value=100*old_music
	world.call("_close_modal")
	var n4_original_keys: Dictionary=world.get("key_bindings").duplicate()
	var n4_custom_keys: Dictionary=n4_nav.DEFAULTS.duplicate()
	n4_custom_keys["Map"]=KEY_O
	world.set("key_bindings",n4_custom_keys)
	world.call("_refresh_shortcut_labels")
	var n4_key:=InputEventKey.new()
	n4_key.physical_keycode=KEY_O
	n4_key.pressed=true
	world.call("_unhandled_input",n4_key)
	if not _require(is_instance_valid(world.get("modal")) and world.get("modal").get_script()==load("res://map_view.gd") and world.get("shortcut_buttons")["Map"].tooltip_text.ends_with("(O)") and world.get("shortcut_buttons")["Map"].text.is_empty(),"N4 remapped shortcut dispatch failed"): return
	world.call("_close_modal")
	world.set("key_bindings",n4_original_keys)
	world.call("_refresh_shortcut_labels")
	var n1_previous_avatar: Node3D=world.get("avatar")
	var n1_visual_equipment: Dictionary=world.get("character_snapshot").get("equipment",{})
	if not _require(world.call("_replace_avatar",n1_visual_equipment),"N1 equipment rig replacement failed"): return
	if not _require(world.get("avatar")!=n1_previous_avatar and not n1_previous_avatar.is_inside_tree() and world.get("gait").get("animation")==world.get("modular").get("controller"),"N1 replacement left old rig or stale gait binding"): return
	var n1_route_here:=Vector2(world.get("player").position.x,world.get("player").position.z)
	world.set("waypoint",Vector2(1000,1000))
	world.set("waypoint_route",PackedVector2Array([n1_route_here,Vector2(1000,1000)]))
	world.set("route_index",1)
	world.set("route_clock",0.0)
	world.set("route_checked_from",Vector2.INF)
	world.set("route_origin",n1_route_here)
	world.call("_update_waypoint_route",n1_route_here,0.016)
	var n1_route_checks: int=world.get("route_checks")
	world.call("_update_waypoint_route",n1_route_here,0.016)
	if not _require(not world.get("route_segment_clear") and world.get("route_checks")==n1_route_checks and "no accessible route" in world.get("waypoint_label").text,"N1 invalid route displayed or repeated stationary collision checks"): return
	world.call("_set_waypoint",null)
	# Actual practice UI path: a fresh synthetic adventurer, a daily form and
	# the command emitted through the journal. Nothing touches cloud transport.
	var c: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not _require(c.get("itemIcons",{}).size()==c["items"].size(),"Missing original item artwork mapping"): return
	var icon_sheet: Texture2D=load("res://data/item-icons.png") as Texture2D
	if not _require(icon_sheet!=null and icon_sheet.get_width()==2048,"Missing source item artwork atlas"): return
	var media_quest_error: String=preload("res://tests/media_quest_cases.gd").run(c)
	if not _require(media_quest_error.is_empty(),media_quest_error): return
	var media_investigation_error: String=preload("res://tests/media_investigation_cases.gd").run(c)
	if not _require(media_investigation_error.is_empty(),media_investigation_error): return
	var media_collectible_error: String=preload("res://tests/media_collectible_cases.gd").run(c)
	if not _require(media_collectible_error.is_empty(),media_collectible_error): return
	var media_integration_error: String=preload("res://tests/media_integration_cases.gd").run(c)
	if not _require(media_integration_error.is_empty(),media_integration_error): return
	var fixture: Dictionary=c["base"].duplicate(true)
	# This fixture reuses one world across rehearsal and its in-memory save writer.
	fixture["name"]=snapshot["username"]
	fixture["discoveredQuests"]={}
	fixture["worldUnlocks"]={}
	world.set("practice_mode",true)
	world.call("apply_snapshot",{"username":fixture["name"],"state":fixture,"equipment":fixture["equip"],"practice":true,"revision":"practice:0"})
	world.call("_open_journal","Daily")
	await process_frame
	var practice_journal: Control=world.get("modal")
	if not _require(practice_journal.get("practice_mode"),"Practice controls not enabled"): return
	var today: String=preload("res://game_rules.gd").lisbon_day(int(Time.get_unix_time_from_system()))
	var board: Array=preload("res://game_rules.gd").daily_board(c,fixture,today)
	var d: Dictionary=board[0]
	practice_journal.emit_signal("command_requested",{"kind":"daily","id":d["id"],"key":d["key"],"day":today,"minutes":d["min"],"effort":2,"_revision":"practice:0","_tab":"Daily"})
	await process_frame
	await process_frame
	var next: Dictionary=world.get("character_snapshot")
	if not _require(next["revision"]=="practice:1" and next["state"]["daily"].has(today+":"+str(int(d["id"]))) and fixture["daily"].is_empty(),"Practice daily did not update isolated state"): return
	practice_journal.emit_signal("command_requested",{"kind":"daily","id":d["id"],"key":d["key"],"day":today,"minutes":d["min"],"effort":2,"_revision":"practice:0","_tab":"Daily"})
	await process_frame
	if not _require(world.get("character_snapshot")["revision"]=="practice:1","Stale practice command was accepted"): return
	world.call("_close_modal")
	await process_frame
	world.call("_open_journal","Inventory")
	await process_frame
	var inv_journal: Control=world.get("modal")
	var econ_panel: Control=inv_journal.get("economy_panel")
	if not _require(is_instance_valid(econ_panel) and econ_panel.get("items").size()>0,"Economy panel missing inventory"): return
	econ_panel.call("_choose_mode","Equipment")
	for n3_index in range(econ_panel.get("items").size()):
		if econ_panel.get("items")[n3_index]["id"]=="equipped:weapon":
			econ_panel.call("_selected",n3_index)
			break
	var n3_unequip: Button
	for n3_button in econ_panel.find_children("*","Button",true,false):
		if n3_button.text=="Unequip": n3_unequip=n3_button; break
	if not _require(is_instance_valid(n3_unequip) and not n3_unequip.disabled,"N3 practice equipment action not available"): return
	n3_unequip.pressed.emit()
	n3_unequip.pressed.emit()
	await process_frame
	await process_frame
	var updated: Dictionary=world.get("character_snapshot")
	if not _require(updated["revision"]=="practice:2" and not updated["state"]["equip"].has("weapon"),"Practice equipment command did not update avatar state"): return
	if not _require(inv_journal.get("economy_panel").get("mode")=="Equipment" and inv_journal.get("economy_panel").get("selected_key")=="equipped:weapon","N3 gear refresh lost selected page/slot"): return
	world.call("_close_modal")
	await process_frame
	var npc_quest: String=""
	var quest_rules=preload("res://quest_rules.gd")
	for site in c["questSites"]:
		var name: String=str(site["q"])
		if site.get("gate","alderwick")=="alderwick" and quest_rules.active(c,updated["state"],site) and not quest_rules.locked(c,updated["state"],name) and not quest_rules.known(updated["state"],name):
			npc_quest=name
			break
	if not _require(not npc_quest.is_empty(),"No eligible NPC quest fixture"): return
	await world.call("_accept_npc_quest",npc_quest,true)
	if not _require(quest_rules.known(world.get("character_snapshot")["state"],npc_quest) and is_instance_valid(world.get("modal")) and npc_quest in world.get("modal").get("quest_keys"),"Opening eligible NPC quest did not discover and list it"): return
	world.call("_close_modal")
	await process_frame
	if not _require(world.get("tracked_label").is_visible_in_tree() and world.get("tracked_label").text==npc_quest and not world.get("tracked_objective").text.is_empty(),"Tracked quest and current step missing on walking HUD"): return
	var fighter: Node3D=world.get("modular")
	for role in ["sword","heavy","cast","bow","guard","dodge","hit","ward"]:
		if not _require(fighter.call("play_combat",role,0.8),"Missing native combat pose "+role): return
		fighter.call("cancel_combat")
		fighter.call("move_animation","idle",0.0)
		if not _require(str(fighter.get("combat_pose")).is_empty(),"Combat pose failed to reset"): return
	var creature_manifest: Dictionary=preload("res://combat_creature.gd").read_manifest()
	var art_rules=preload("res://creature_style.gd")
	var art_profiles: Dictionary=art_rules.read_profiles()
	if not _require(art_profiles.size()==52,"HD8 species profile coverage missing"): return
	for family in ["fur","wood","cloth","scale","metal","organic"]:
		var detail_normal: Texture2D=art_rules.micro_normal(family)
		if not _require(detail_normal!=null and detail_normal.get_width()==128 and detail_normal.get_height()==128,"HD8 prebaked material normal missing: "+family): return
	var patrol_rules=preload("res://creature_patrol.gd")
	var allowed:=func(p: Vector2) -> bool: return p.length()<1.8 and not (p.x>0.25 and p.x<0.7 and absf(p.y)<0.3)
	var test_patrol: RefCounted=patrol_rules.new()
	var patrol_start: Vector2=test_patrol.call("setup",Vector2.ZERO,"walk-fixture",0.85,allowed)
	var last_point: Vector2=patrol_start
	var distance_walked: float=0.0
	var motion_frames: int=0
	for i in range(360):
		var next_point: Vector2=test_patrol.call("step",1.0/60.0,allowed)
		var step_distance: float=next_point.distance_to(last_point)
		if not _require(allowed.call(next_point) and step_distance<0.03,"HD8 patrol crossed obstacle or jumped"): return
		if step_distance>0.001: motion_frames+=1
		distance_walked+=step_distance
		last_point=next_point
	if not _require(distance_walked>2.0 and motion_frames>240,"HD8 patrol stutters or remains stationary"): return
	if not _require(creature_manifest.get("coverage",{}).size()==52,"Creature source coverage missing"): return
	for id in creature_manifest["coverage"]:
		var creature_model: Node3D=preload("res://combat_creature.gd").new()
		world.add_child(creature_model)
		var def: Dictionary=preload("res://combat_rules.gd").definition(c,id)
		if not _require(creature_model.call("build",def),"Imported creature could not fit: "+id): return
		if not _require(creature_model.get("clips").has("idle") and creature_model.get("clips").has("walk"),"HD8 creature idle/walk clip missing: "+id): return
		var size: Vector3=creature_model.get("visual_size")
		var art: Dictionary=art_profiles[id]
		if not _require(size.y<=float(art["height"])+0.01 and maxf(size.x,size.z)<=float(art["span"])+0.01 and int(creature_model.get("material_count"))>0,"HD8 creature bounds/materials invalid: "+id): return
		var rare_factor: float=art_rules.envelope(art,Vector3(10,10,10),true)
		if not _require(rare_factor*10.0<=2.481 and rare_factor*10.0<=3.201,"HD8 rare size cap broken: "+id): return
		var creature_anim: AnimationPlayer=creature_model.get("controller")
		var idle_clip: Animation=creature_anim.get_animation(creature_model.get("clips")["idle"])
		var walk_clip: Animation=creature_anim.get_animation(creature_model.get("clips")["walk"])
		if not _require(idle_clip.loop_mode==Animation.LOOP_LINEAR and walk_clip.loop_mode==Animation.LOOP_LINEAR,"HD8 isolated locomotion loop missing: "+id): return
		creature_model.call("locomote",float(art["speed"]),0.2,false)
		if not _require(creature_model.get("active")=="walk" and creature_anim.speed_scale>0.0,"HD8 locomotion playback failed: "+id): return
		if not _require(float(creature_model.get("visual_height"))>0.1 and creature_model.get("visual_size").is_finite(),"Invalid visible creature scale: "+id): return
		if id=="market-2" and not _require(creature_model.get("clips").has("attack") and creature_model.get("clips").has("hit"),"Merchant source gestures missing"): return
		creature_model.free()
	print("All 52 creature art envelopes, materials, idle/walk loops and patrol fixture validated")
	var test_site: Dictionary={}
	for site in c["combat"]["sites"]:
		if site["id"]=="alderwick-0": test_site=site; break
	if not _require(not test_site.is_empty(),"Missing first habitat"): return
	var point:=Vector2(test_site["x"],test_site["z"])
	for encounter in world.get("encounter_markers"):
		if encounter["site"]["id"]==test_site["id"] and is_instance_valid(encounter["creature"]) and encounter["creature"].visible:
			var habitat_position: Vector3=encounter["creature"].position
			point=Vector2(habitat_position.x,habitat_position.z)
			break
	world.get("player").position=Vector3(point.x,world.call("_walk_height",point),point.y)
	world.call("_open_encounter")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Native encounter panel failed"): return
	world.call("_start_battle",test_site["id"],"story",true)
	await process_frame
	if not _require(world.get("battle_live") and is_instance_valid(world.get("battle_actor")),"Live encounter UI failed"): return
	var hd10_hud: Control=world.get("battle_hud")
	if not _require(hd10_hud.get("action_buttons").size()==8 and is_instance_valid(world.get("action_dock")),"Clickable real-time action bar missing"): return
	if not _require(world.get("vitality_text").autowrap_mode==TextServer.AUTOWRAP_OFF and world.get("health_dock").visible,"Health bar overlay missing or wrapping"): return
	var hd10_bars: Dictionary=hd10_hud.get("bars")
	var hd10_session: RefCounted=world.get("battle")
	if not _require(hd10_hud.visible and hd10_bars.size()==6,"HD10 encounter meters missing"): return
	var hd10_hp: ProgressBar=hd10_bars["Enemy HP"]
	if not _require(int(hd10_hp.value)==int(hd10_session.get("e")["hp"]) and int(hd10_hp.max_value)==int(hd10_session.get("e")["max"]),"HD10 HUD health disagrees with combat state"): return
	world.call("_open_map")
	world.call("_open_journal","Skills")
	world.call("_open_audio")
	world.call("_open_controls")
	world.call("_enter_interior",world.get("entrances")[0])
	if not _require(world.get("battle_live") and world.get("battle")==hd10_session and not is_instance_valid(world.get("modal")) and not is_instance_valid(world.get("room")),"N1 live encounter interrupted by unrelated panels or interior"): return
	world.call("_stop_live","Fixture retreat")
	if not _require(not hd10_hud.visible,"HD10 encounter HUD not hidden on retreat"): return
	if not _require(world.get("skill_buttons").size()==24,"Persistent skill dock missing original skills"): return
	if not _require(not world.get("battle_live") and world.get("battle")==null,"Live retreat failed to release actor"): return
	var rehearsal_snapshot: Dictionary=world.get("character_snapshot").duplicate(true)
	world.set("practice_mode",false)
	# Install one deterministic streamed actor without waiting for asynchronous
	# asset prefetch. The direct attack still uses the real world selection,
	# range, line-of-sight, combat session and actor-transfer code.
	var direct_entry: Dictionary={}
	for entry in world.get("encounter_markers"):
		if entry["site"]["id"]==test_site["id"]:
			direct_entry=entry
			break
	if not _require(not direct_entry.is_empty(),"Direct combat habitat absent"): return
	if is_instance_valid(direct_entry["creature"]):
		direct_entry["creature"].hide()
		direct_entry["creature"].queue_free()
	var direct_actor: Node3D=preload("res://combat_creature.gd").new()
	world.add_child(direct_actor)
	if not _require(direct_actor.call("build",direct_entry["def"],false),"Direct combat model missing"): return
	if not world.call("_walkable",point): point=world.call("_npc_spot",point)
	direct_actor.position=Vector3(point.x,world.call("_walk_height",point),point.y)
	direct_entry["creature"]=direct_actor
	direct_actor.show()
	world.get("player").position=direct_actor.position
	world.call("_combat_command","attack",test_site["id"])
	if not _require(world.get("battle_live") and world.get("battle_rehearsal") and not is_instance_valid(world.get("modal")) and world.get("battle_actor")==direct_actor,"Direct attack failed to start without encounter panel"): return
	var direct_session: RefCounted=world.get("battle")
	if not _require(direct_session.get("pending").get("action")=="attack","Direct opening attack was not executed"): return
	if not _require(world.call("_accept_battle_snapshot") and preload("res://save_contract.gd").same_json(rehearsal_snapshot,world.get("character_snapshot")),"Direct rehearsal changed cloud state"): return
	world.call("_combat_command","dodge")
	if not _require(float(world.get("dodge_remaining"))>0.0 and direct_session.get("pending").is_empty(),"Directional dodge did not cancel attack windup"): return
	world.call("_stop_live","Direct combat fixture retreat")
	if not _require(preload("res://save_contract.gd").same_json(rehearsal_snapshot,world.get("character_snapshot")),"Direct retreat changed cloud state"): return
	# Exercise the world/cloud boundary with an offline writer, not a real account.
	var cloud_before: Dictionary=world.get("character_snapshot").duplicate(true)
	cloud_before.erase("practice")
	cloud_before["cloud_play"]=true
	cloud_before["revision"]="fixture-cloud-revision"
	var other_owner: Dictionary=cloud_before.duplicate(true)
	other_owner["username"]="other_smoke_owner"
	other_owner["state"]["name"]="other_smoke_owner"
	world.call("apply_snapshot",other_owner)
	if not _require(preload("res://save_contract.gd").same_json(rehearsal_snapshot,world.get("character_snapshot")),"Foreign owner snapshot replaced the active character"): return
	world.call("apply_snapshot",cloud_before)
	var candidate_state: Dictionary=cloud_before["state"].duplicate(true)
	candidate_state["coins"]=int(candidate_state["coins"])+1
	var writer_calls: Array=[0]
	world.set("cloud_commit",func(candidate: Dictionary,revision: String) -> Dictionary:
		writer_calls[0]+=1
		if revision!="fixture-cloud-revision" or not preload("res://save_contract.gd").same_json(world.get("character_snapshot")["state"],cloud_before["state"]): return {"status":"invalid"}
		var confirmed: Dictionary=cloud_before.duplicate(true)
		confirmed["state"]=candidate.duplicate(true)
		confirmed["revision"]="fixture-cloud-confirmed"
		return {"status":"confirmed","snapshot":confirmed})
	if not _require(await world.call("_commit_cloud",candidate_state),"Cloud confirmation callback rejected"): return
	if not _require(writer_calls[0]==1 and world.get("character_snapshot")["revision"]=="fixture-cloud-confirmed" and world.get("character_snapshot")["state"]["coins"]==candidate_state["coins"],"Cloud confirmation not applied"): return
	world.set("cloud_commit",func(_candidate: Dictionary,_revision: String) -> Dictionary: return {"status":"conflict"})
	var denied_state: Dictionary=candidate_state.duplicate(true)
	denied_state["coins"]+=100
	if not _require(not await world.call("_commit_cloud",denied_state) and world.get("cloud_blocked") and world.get("character_snapshot")["state"]["coins"]==candidate_state["coins"],"Cloud conflict exposed unconfirmed progress"): return
	world.set("cloud_commit",Callable())
	world.set("cloud_blocked",false)
	world.set("practice_mode",true)
	world.set("velocity_flat",Vector2(4,4))
	world.call("_show_death_screen","Fixture creature","Fixture defeat")
	if not _require(is_instance_valid(world.get("modal")) and world.get("modal").has_meta("death_screen"),"Death screen was not displayed"): return
	world.call("_dismiss_death")
	var n1_respawn: Vector3=world.get("player").position
	if not _require(world.call("_walkable",Vector2(n1_respawn.x,n1_respawn.z)) and world.get("velocity_flat")==Vector2.ZERO and world.get("gait").get("active_speed")==0.0,"N1 respawn retained movement or blocked destination"): return
	world.queue_free()
	await process_frame
	print("Avatar, equipment, journal, village, NPC, map, foot contacts, all room entry and isolated practice UI tests passed")
	quit(0)

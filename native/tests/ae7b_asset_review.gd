extends SceneTree
# Original candidate preview only. Nothing here declares an asset installed
# or suitable for a real building footprint.
var rows: Array=[]
func _initialize() -> void:
	call_deferred("_review")

func _review() -> void:
	root.size=Vector2i(960,720)
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://candidates/manifest.json"))
	if not manifest is Dictionary:
		quit(1)
		return
	var scene:=Node3D.new()
	root.add_child(scene)
	var light:=DirectionalLight3D.new()
	scene.add_child(light)
	light.rotation_degrees=Vector3(-50,-35,0)
	light.light_energy=1.35
	var fill:=DirectionalLight3D.new()
	scene.add_child(fill)
	fill.rotation_degrees=Vector3(-30,150,0)
	fill.light_energy=0.45
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.current=true
	camera.fov=38.0
	var env:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#35404a")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#b8c5d5")
	environment.ambient_light_energy=0.65
	env.environment=environment
	scene.add_child(env)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://gallery"))
	for row in manifest.get("models",[]):
		var id: String=str(row.get("candidate_file",""))
		var packed: PackedScene=load("res://candidates/"+id+".glb") as PackedScene
		if packed==null:
			rows.append({"id":id,"error":"import failed"})
			continue
		var node: Node3D=packed.instantiate() as Node3D
		if node==null: continue
		var holder:=Node3D.new()
		scene.add_child(holder)
		holder.add_child(node)
		var parts: Array=node.find_children("*","MeshInstance3D",true,false)
		if node is MeshInstance3D: parts.append(node)
		var bounds:=AABB()
		var count: int=0
		var inventory: Array=[]
		var textured: int=0
		for part in parts:
			if part.mesh==null: continue
			var box: AABB=part.global_transform*part.get_aabb()
			if not box.size.is_finite() or not box.position.is_finite(): continue
			bounds=box if count==0 else bounds.merge(box)
			count+=1
			var materials: Array=[]
			for i in range(part.mesh.get_surface_count()):
				var mat: StandardMaterial3D=part.get_active_material(i) as StandardMaterial3D
				if mat==null: continue
				if mat.albedo_texture!=null: textured+=1
				materials.append({"name":mat.resource_name,"albedo":mat.albedo_texture!=null,"normal":mat.normal_enabled and mat.normal_texture!=null,"roughness":mat.roughness_texture!=null})
			inventory.append({"path":str(node.get_path_to(part)),"center":str(box.get_center()),"dimensions":str(box.size),"materials":materials})
		var longest: float=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
		if count==0 or longest<0.001 or textured==0:
			rows.append({"id":id,"error":"missing textured geometry"})
			holder.free()
			continue
		holder.position=-bounds.get_center()
		var distance: float=longest*2.15
		camera.near=maxf(0.001,longest*0.001)
		camera.far=maxf(10.0,longest*10.0)
		var views: Array[Vector3]=[Vector3(1,0.65,1),Vector3(-1,0.48,-1),Vector3(0.25,1.0,0.2)]
		var shots: Array[String]=[]
		for i in range(views.size()):
			camera.position=views[i].normalized()*distance
			camera.look_at(Vector3.ZERO)
			for frame in range(3): await process_frame
			await RenderingServer.frame_post_draw
			var picture: Image=root.get_texture().get_image()
			var filename: String=id+"_"+str(i)+".png"
			if picture!=null and picture.save_png("res://gallery/"+filename)==OK: shots.append(filename)
		rows.append({"id":id,"source":row.get("source",""),"author":row.get("author",""),"license":row.get("license",""),"sha256":row.get("sha256",""),"dimensions":str(bounds.size),"mesh_count":count,"textured_surfaces":textured,"parts":inventory,"screenshots":shots,"approved":false})
		holder.free()
	var file:=FileAccess.open("res://gallery/review.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"approved":false,"models":rows,"source_rejections":manifest.get("rejected",[])}, "  "))
	file.close()
	var success: int=0
	for row in rows:
		if row.get("screenshots",[]).size()==3: success+=1
	print("AE7B_REVIEW_OK ",success," candidates rendered; none approved automatically")
	quit(0 if success>0 else 1)

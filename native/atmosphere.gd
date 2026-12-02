extends Node3D
# Original v67 art palettes; local preview modes never change character state.
const SETTINGS="user://graphics.cfg"
var profiles: Dictionary={}
var profile: String="balanced"
var diagnostic_clock: float=0.0
# Expensive renderer paths are opt-in after the AAA stability regression.
var experimental_effects: bool=false # compatibility status, never an enable switch
var artist_vegetation: bool=true
const AAA13=preload("res://aaa13_budget.gd")
var effect_mode: String="off"
var requested_effect: String="off"
var effect_wait: float=0.0
var effect_overload: float=0.0
var effect_status: String="Off (stable)"
var forward_plus: bool=false
var previous_canopy_wind:=Vector2.INF
var wind_vector:=Vector2(0.35,0.12)
var precipitation_amount: float=0.0
var photo_exposure: float=1.0
const AAA12=preload("res://aaa12_camera.gd")
var colour_look: String="natural"
var photo_look: String=""
var camera_lead: bool=true
var last_inside: bool=false
var time_mode: String="live"
var weather: String="porto"
var live_weather: Dictionary={}
var weather_request: HTTPRequest
var weather_poll: float=0.0
var weather_interval: float=300.0
var weather_error: bool=false
const PORTO_URL="https://api.open-meteo.com/v1/forecast?latitude=41.1579&longitude=-8.6291&current=temperature_2m,weather_code,cloud_cover,precipitation,wind_speed_10m,wind_direction_10m&hourly=visibility&daily=sunrise,sunset&timezone=Europe%2FLisbon&forecast_days=1"
const WEATHER_MODES=["porto","clear","cloudy","rain","fog","snow"]
var reduced_motion: bool=false
var level_up_effects: String="full"
var adaptive: bool=false
const FRAME_BUDGET=preload("res://frame_budget.gd")
var target_fps: int=60
var slow_windows: int=0
var fast_windows: int=0
var adaptive_paused: bool=false
var exposure: float=1.0
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var sky_resource: Sky
var sky_update_clock: float=1.0
var sky_updates: int=0
var sky_frames: int=20
var last_sky_signature: String=""
var sky_motion: float=0.0
var sky_zenith:=Color("#417fb9")
var sky_horizon:=Color("#b8d7e9")
var snow_cover: float=0.0
var world_weather: Node3D
const AAA8=preload("res://aaa8_atmosphere.gd")
var mist: FogVolume
var mist_material: ShaderMaterial
var mist_strength: float=0.0
var mist_position:=Vector3.INF
var current_cloud: float=0.1
var solar_dir:=Vector3(0,1,0)
var moon_dir:=Vector3(0.35,0.65,-0.5).normalized()
var lighting_tier: Dictionary={}
var fill: DirectionalLight3D
var moon_light: DirectionalLight3D
var current_fog:=Color("#b9c9ad")
var current_sun:=Color("#e9cda6")
var current_ground:=Color("#9d9875")
var density: float=0.0
var daylight: float=1.0
var wetness: float=0.0
var elapsed: float=0.0
var frame_avg: float=0.0167
var scale_clock: float=0.0
var render_scale: float=1.0
var viewport: Viewport
var label: String="Day · Clear"
const AAA9=preload("res://aaa9_lighting.gd")
var illumination_tier: Dictionary={}
const BUDGET={"classic":[false,false,0.75,0.0],"balanced":[true,false,0.85,0.0],"high":[true,true,1.0,0.18],"ultra":[true,true,1.0,0.24],"cinematic":[true,true,1.0,0.28]}
# Separate hardware budgets, all verified against Godot 4.5.1.
const LIGHTING={
	"classic":{"atlas":2048,"distance":32.0,"ao":0,"ssr":24,"gi_rays":0,"fog_xy":48,"fog_z":48,"clouds":0.0},
	"balanced":{"atlas":2048,"distance":40.0,"ao":1,"ssr":32,"gi_rays":1,"fog_xy":48,"fog_z":48,"clouds":0.45},
	"high":{"atlas":4096,"distance":52.0,"ao":2,"ssr":64,"gi_rays":2,"fog_xy":64,"fog_z":64,"clouds":0.72},
	"ultra":{"atlas":4096,"distance":64.0,"ao":3,"ssr":96,"gi_rays":3,"fog_xy":80,"fog_z":96,"clouds":1.0},
	"cinematic":{"atlas":8192,"distance":78.0,"ao":3,"ssr":128,"gi_rays":4,"fog_xy":96,"fog_z":128,"clouds":1.0}
}
static func lighting_budget(quality: String) -> Dictionary:
	return LIGHTING.get(quality,LIGHTING["high"]).duplicate()

static func sun_angles(progress: float,day: float) -> Vector2:
	# Positive elevation is above the horizon. Twilight and night are distinct.
	var elevation: float=lerpf(2.0,56.0,sin(clampf(progress,0.0,1.0)*PI))
	if day<0.24: elevation=-lerpf(5.0,28.0,1.0-clampf(day/0.24,0.0,1.0))
	return Vector2(elevation,lerpf(-95.0,95.0,clampf(progress,0.0,1.0)))

static func fog_budget(kind: String,gold: float,quality: String,inside: bool) -> float:
	if inside or quality not in ["ultra","cinematic"] or kind=="clear": return 0.0
	match kind:
		"fog": return 0.0035
		"rain": return 0.0018
		"snow": return 0.002
		"cloudy": return 0.0007+gold*0.0005
		_: return 0.0
func _ready() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/art_profiles.json"))
	if parsed is Dictionary: profiles=parsed
	var cfg:=ConfigFile.new()
	if cfg.load(SETTINGS)==OK:
		profile=str(cfg.get_value("graphics","profile","high"))
		time_mode=str(cfg.get_value("graphics","time","live"))
		if int(cfg.get_value("graphics","visual_version",0))<2: time_mode="live"
		weather=str(cfg.get_value("graphics","weather","porto"))
		if int(cfg.get_value("graphics","visual_version",0))<1 and weather=="clear": weather="porto"
		reduced_motion=bool(cfg.get_value("graphics","reduce",false))
		artist_vegetation=bool(cfg.get_value("graphics","artist_vegetation",true))
		colour_look=AAA12.look_name(cfg.get_value("graphics","colour_look","natural"))
		camera_lead=bool(cfg.get_value("graphics","camera_lead",true))
		level_up_effects=preload("res://level_up_presentation.gd").mode(cfg.get_value("graphics","level_up_effects","full"))
		adaptive=bool(cfg.get_value("graphics","adaptive",false))
		experimental_effects=false
		# Previous all-effects settings are deliberately ignored, even after a crash.
		if bool(cfg.get_value("graphics","experimental_effects",false)):
			cfg.set_value("graphics","experimental_effects",false)
			cfg.save(SETTINGS)
		if int(cfg.get_value("graphics","stability_version",0))<1:
			profile="balanced"
			adaptive=false
			experimental_effects=false
			cfg.set_value("graphics","profile",profile)
			cfg.set_value("graphics","adaptive",adaptive)
			cfg.set_value("graphics","experimental_effects",false)
			cfg.set_value("graphics","stability_version",1)
			cfg.save(SETTINGS)
		target_fps=int(cfg.get_value("graphics","target_fps",60))
		if target_fps not in [60,90,120]: target_fps=60
		if not BUDGET.has(profile): profile="high"
		if time_mode not in ["day","dawn","dusk","night","live"]: time_mode="live"
		if weather not in WEATHER_MODES: weather="porto"
	viewport=get_viewport()
	forward_plus=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	var world:=WorldEnvironment.new()
	env=Environment.new()
	sky_resource=Sky.new()
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://native_sky.gdshader")
	sky_mat.set_shader_parameter("cloud_plate",preload("res://assets/atmosphere/highveld-clouds.webp"))
	var cloud_texture: ImageTexture3D=AAA8.texture()
	if cloud_texture!=null:
		sky_mat.set_shader_parameter("cloud_volume",cloud_texture)
		sky_mat.set_shader_parameter("has_cloud_volume",true)
	sky_resource.sky_material=sky_mat
	sky_resource.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky_resource.radiance_size=Sky.RADIANCE_SIZE_128
	env.background_mode=Environment.BG_SKY
	env.sky=sky_resource
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=0.30
	env.tonemap_mode=Environment.TONE_MAPPER_AGX if forward_plus else Environment.TONE_MAPPER_FILMIC
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled=false
	env.ssao_radius=0.85
	env.ssao_intensity=1.65
	env.adjustment_enabled=true
	env.adjustment_contrast=1.08
	env.adjustment_saturation=1.04
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.directional_shadow_max_distance=42.0
	sun.directional_shadow_split_1=0.10
	sun.directional_shadow_split_2=0.26
	sun.directional_shadow_split_3=0.55
	sun.directional_shadow_blend_splits=true
	sun.light_angular_distance=0.65
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias=0.035
	sun.shadow_normal_bias=0.45
	add_child(sun)
	moon_light=DirectionalLight3D.new()
	moon_light.name="MoonLight"
	moon_light.rotation_degrees=Vector3(-43.0,135.0,0)
	moon_light.light_color=Color("#9eb8ef")
	moon_light.light_angular_distance=0.48
	moon_light.light_energy=0.0
	moon_light.shadow_enabled=false
	moon_light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon_light.directional_shadow_blend_splits=true
	moon_light.shadow_bias=0.035
	moon_light.shadow_normal_bias=0.48
	add_child(moon_light)
	fill=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-58,120,0)
	fill.shadow_enabled=false
	fill.light_color=Color("#b4c9f1")
	fill.light_volumetric_fog_energy=0.0
	add_child(fill)
	if forward_plus:
		world_weather=preload("res://weather_volume.gd").new()
		add_child(world_weather)
		if cloud_texture!=null:
			mist=FogVolume.new()
			mist.name="AAA8GroundMist"
			mist.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
			mist.size=Vector3(46,4.0,46)
			mist_material=ShaderMaterial.new()
			mist_material.shader=preload("res://shaders/aaa8_local_mist.gdshader")
			mist_material.set_shader_parameter("density_tex",cloud_texture)
			mist.material=mist_material
			add_child(mist)
			mist.hide()
	apply_quality()
	daylight=float(clock()["day"])
	update_frame(1.0,"alderwick",false)
	# Fixed CI previews and package smoke do not make weather requests.
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_args().has("--script"):
		weather_request=HTTPRequest.new()
		weather_request.timeout=9.0
		add_child(weather_request)
		weather_request.request_completed.connect(_weather_completed)
		if weather=="porto": _poll_weather()

func set_option(key: String,value: Variant) -> void:
	match key:
		"profile":
			if not BUDGET.has(value) or profile==value: return
			_request_effect("off")
			profile=value
			apply_quality()
		"time":
			if value not in ["day","dawn","dusk","night","live"]: return
			time_mode=value
		"weather":
			if value not in WEATHER_MODES: return
			weather=value
			if weather=="porto": _poll_weather()
		"reduce": reduced_motion=bool(value)
		"colour_look": colour_look=AAA12.look_name(value)
		"artist_vegetation": artist_vegetation=bool(value)
		"camera_lead": camera_lead=bool(value)
		"level_up_effects": level_up_effects=preload("res://level_up_presentation.gd").mode(value)
		"effect_mode":
			_request_effect(str(value))
			return
		"experimental_effects":
			# Legacy caller: never arm an all-effects rendering path.
			_request_effect("off")
			return
		"adaptive":
			adaptive=bool(value)
			apply_quality()
		"target_fps":
			if int(value) not in [60,90,120]: return
			target_fps=int(value)
			slow_windows=0
			fast_windows=0
			scale_clock=0.0
		_: return
	var cfg:=ConfigFile.new()
	cfg.set_value("graphics","visual_version",2)
	cfg.set_value("graphics","stability_version",1)
	cfg.set_value("graphics","experimental_effects",false)
	cfg.set_value("graphics","profile",profile)
	cfg.set_value("graphics","time",time_mode)
	cfg.set_value("graphics","weather",weather)
	cfg.set_value("graphics","reduce",reduced_motion)
	cfg.set_value("graphics","colour_look",colour_look)
	cfg.set_value("graphics","artist_vegetation",artist_vegetation)
	cfg.set_value("graphics","camera_lead",camera_lead)
	cfg.set_value("graphics","level_up_effects",level_up_effects)
	cfg.set_value("graphics","adaptive",adaptive)
	cfg.set_value("graphics","target_fps",target_fps)
	cfg.save(SETTINGS)

func effect_enabled(name: String) -> bool:
	return effect_mode==name and AAA13.permitted(name,profile,forward_plus)==name

func _request_effect(value: String) -> void:
	var next: String=AAA13.permitted(value,profile,forward_plus)
	if next==requested_effect and next==effect_mode: return
	requested_effect=next
	effect_mode="off"
	effect_overload=0.0
	effect_status="Off (stable)" if next=="off" else "Preparing "+str(AAA13.LABELS[next])+"…"
	experimental_effects=false
	effect_wait=AAA13.WAIT_SECONDS if next!="off" else 0.0
	_apply_effect_flags()
	print("AAA13_EFFECT_REQUEST: ",next," (session only)")

func _apply_effect_flags() -> void:
	if not is_instance_valid(env): return
	env.ssil_enabled=effect_enabled("ssil")
	env.ssr_enabled=effect_enabled("ssr")
	env.sdfgi_enabled=effect_enabled("gi") and not last_inside
	if not effect_enabled("fog"):
		env.volumetric_fog_enabled=false
		mist_strength=0.0
		if is_instance_valid(mist): mist.hide()
	last_sky_signature=""
	sky_update_clock=2.0

func _effect_tick(dt: float) -> void:
	if AAA13.permitted(requested_effect,profile,forward_plus)!=requested_effect:
		_request_effect("off")
		return
	if requested_effect==effect_mode: return
	effect_wait=maxf(0.0,effect_wait-minf(maxf(dt,0.0),0.10))
	if effect_wait>0.0: return
	effect_mode=AAA13.permitted(requested_effect,profile,forward_plus)
	requested_effect=effect_mode
	experimental_effects=effect_mode!="off"
	effect_status="Active: "+str(AAA13.LABELS[effect_mode])
	print("AAA13_EFFECT_ACTIVATE: ",effect_mode)
	_apply_effect_flags()

func apply_quality() -> void:
	var b: Array=BUDGET[profile]
	lighting_tier=lighting_budget(profile)
	illumination_tier=AAA9.budget(profile)
	var premium: bool=profile in ["ultra","cinematic"]
	sun.shadow_enabled=b[0]
	sun.directional_shadow_max_distance=float(lighting_tier["distance"])
	moon_light.directional_shadow_max_distance=minf(float(lighting_tier["distance"]),56.0)
	moon_light.shadow_enabled=false
	sun.directional_shadow_split_1=0.09 if premium else 0.13
	sun.directional_shadow_split_2=0.24 if premium else 0.30
	sun.directional_shadow_split_3=0.52 if premium else 0.60
	sun.directional_shadow_fade_start=0.82
	sun.shadow_bias=float(illumination_tier["bias"])
	sun.shadow_normal_bias=float(illumination_tier["normal_bias"])
	moon_light.shadow_bias=sun.shadow_bias
	moon_light.shadow_normal_bias=sun.shadow_normal_bias
	env.ssao_enabled=forward_plus and b[1]
	env.ssao_radius=float(illumination_tier["ao_radius"])
	env.ssao_intensity=float(illumination_tier["ao"])
	env.ssao_light_affect=0.08
	env.ssao_ao_channel_affect=0.40
	env.ssao_detail=0.78
	env.ssil_enabled=effect_enabled("ssil")
	env.ssil_radius=float(illumination_tier["ssil_radius"])
	env.ssil_intensity=float(illumination_tier["ssil"])
	env.ssr_enabled=effect_enabled("ssr")
	env.ssr_max_steps=int(lighting_tier["ssr"])
	env.ssr_depth_tolerance=0.15 if premium else 0.2
	env.ssr_fade_in=0.10
	env.ssr_fade_out=2.0
	env.sdfgi_use_occlusion=true
	env.sdfgi_cascades=3
	env.sdfgi_min_cell_size=0.65
	env.sdfgi_read_sky_light=true
	env.sdfgi_energy=0.96
	env.sdfgi_bounce_feedback=0.55
	env.sdfgi_enabled=effect_enabled("gi") and not last_inside
	if not effect_enabled("fog"): env.volumetric_fog_enabled=false
	env.glow_enabled=forward_plus and float(b[3])>0
	env.glow_intensity=float(b[3])*0.52
	env.glow_hdr_threshold=1.15
	env.glow_bloom=0.035 if premium else 0.0
	env.glow_normalized=true
	env.volumetric_fog_length=56.0 if profile=="cinematic" else 42.0
	env.volumetric_fog_anisotropy=0.68
	env.volumetric_fog_ambient_inject=0.18
	env.volumetric_fog_gi_inject=0.45
	env.volumetric_fog_sky_affect=0.18
	env.volumetric_fog_temporal_reprojection_enabled=true
	env.volumetric_fog_temporal_reprojection_amount=0.78
	# Global renderer budgets apply only to the actual desktop renderer.
	if forward_plus:
		RenderingServer.directional_shadow_atlas_set_size(AAA13.atlas(int(lighting_tier["atlas"])),false)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if premium else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		RenderingServer.environment_set_ssao_quality(int(lighting_tier["ao"]),not premium,0.55,3 if premium else 2,35.0,65.0)
		RenderingServer.environment_set_ssil_quality(int(lighting_tier["ao"]),not premium,0.55,3 if premium else 2,30.0,58.0)
		RenderingServer.environment_set_sdfgi_ray_count(int(lighting_tier["gi_rays"]))
		RenderingServer.environment_set_volumetric_fog_volume_size(mini(64,int(lighting_tier["fog_xy"])),mini(64,int(lighting_tier["fog_z"])))
	sky_resource.radiance_size=Sky.RADIANCE_SIZE_128
	sky_update_clock=1.0
	sky_frames=20
	last_sky_signature=""
	viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	viewport.use_taa=false
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA if forward_plus and profile=="cinematic" else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.msaa_3d=Viewport.MSAA_2X if not forward_plus and profile in ["high","ultra","cinematic"] else Viewport.MSAA_DISABLED
	render_scale=AAA13.scale(float(b[2]))
	viewport.scaling_3d_scale=render_scale
	scale_clock=0
	slow_windows=0
	fast_windows=0
	frame_avg=1.0/float(target_fps)
	print("AAA_RENDER_PROFILE: ",profile," effect=",effect_mode," adaptive=",adaptive," renderer=",RenderingServer.get_current_rendering_method())

func update_world_weather(position: Vector3) -> bool:
	if is_instance_valid(mist):
		mist.visible=not last_inside and mist_strength>0.0001
		if mist.visible:
			if not mist_position.is_finite() or mist_position.distance_to(position)>3.0:
				mist_position=position
				mist.global_position=position+Vector3(0,0.5,0)
			mist_material.set_shader_parameter("clock",sky_motion)
			mist_material.set_shader_parameter("wind",wind_vector)
			mist_material.set_shader_parameter("strength",mist_strength)
			mist_material.set_shader_parameter("tint",sky_horizon.lerp(Color("#b9c9c4"),0.40))
	if not is_instance_valid(world_weather): return false
	var kind: String=effective_weather()
	return bool(world_weather.call("present",position,precipitation_amount,kind,wind_vector,profile,reduced_motion,last_inside,daylight))

func sky_state() -> Dictionary:
	return {"zenith":sky_zenith,"horizon":sky_horizon,"sun_dir":solar_dir,"moon_dir":moon_dir,"cloud":current_cloud,"snow":snow_cover,"sun_color":sun.light_color if is_instance_valid(sun) else Color("#fff4e5"),"moon_color":moon_light.light_color if is_instance_valid(moon_light) else Color("#9eb8ef"),"fog":density,"experimental_effects":experimental_effects,"effect_mode":effect_mode,"artist_vegetation":artist_vegetation}

static func classify_weather(code: int,cloud: float) -> String:
	if code in [45,48]: return "fog"
	if (code>=51 and code<=67) or (code>=80 and code<=82) or code>=95: return "rain"
	if (code>=71 and code<=77) or code in [85,86]: return "snow"
	return "cloudy" if code>=2 or cloud>=60.0 else "clear"

func _poll_weather() -> void:
	weather_poll=0.0
	if not is_instance_valid(weather_request) or weather_request.get_http_client_status()!=HTTPClient.STATUS_DISCONNECTED: return
	if weather_request.request(PORTO_URL)!=OK: weather_error=true

func _weather_completed(result: int,status: int,_headers: PackedStringArray,body: PackedByteArray) -> void:
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		weather_error=true
		weather_interval=45.0
		return
	var parsed: Variant=JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.get("current") is Dictionary:
		weather_error=true
		return
	var sample: Dictionary=parsed["current"]
	var code: Variant=sample.get("weather_code")
	if not (code is int or code is float) or not is_finite(float(code)):
		weather_error=true
		return
	live_weather=safe_weather_sample(sample)
	var hourly: Variant=parsed.get("hourly",{})
	if hourly is Dictionary:
		var times: Array=hourly.get("time",[])
		var vis: Array=hourly.get("visibility",[])
		var index: int=times.find(str(sample.get("time","")).left(13)+":00")
		if index>=0 and index<vis.size():
			var value: Variant=vis[index]
			if (value is float or value is int) and is_finite(float(value)): live_weather["visibility"]=maxf(0.0,float(value))
	weather_interval=300.0
	live_weather["received"]=Time.get_unix_time_from_system()
	weather_error=false

# Keep malformed optional forecast fields out of shader and light uniforms.
static func safe_weather_sample(sample: Dictionary) -> Dictionary:
	var clean: Dictionary={}
	for key in ["weather_code","temperature_2m","cloud_cover","wind_speed_10m","wind_direction_10m","precipitation"]:
		var value: Variant=sample.get(key)
		if not (value is int or value is float) or not is_finite(float(value)): continue
		var number: float=float(value)
		match key:
			"cloud_cover": number=clampf(number,0.0,100.0)
			"wind_speed_10m": number=clampf(number,0.0,75.0)
			"wind_direction_10m": number=fposmod(number,360.0)
			"precipitation": number=maxf(number,0.0)
		clean[key]=number
	return clean

func effective_weather() -> String:
	if weather!="porto": return weather
	if live_weather.is_empty(): return "clear"
	if Time.get_unix_time_from_system()-float(live_weather.get("received",0))>1800.0: return "clear"
	var code: int=int(live_weather["weather_code"])
	var cloud: float=float(live_weather.get("cloud_cover",35.0))
	if code in [45,48] and float(live_weather.get("visibility",0))>=3500.0: return "cloudy" if cloud>=60.0 else "clear"
	return classify_weather(code,cloud)

func clock() -> Dictionary:
	if time_mode=="live":
		# Europe/Lisbon approximation using the same solar latitude and DST rules.
		var now: int=int(Time.get_unix_time_from_system())
		var day: String=preload("res://game_rules.gd").lisbon_day(now)
		var d: Dictionary=Time.get_datetime_dict_from_unix_time(now)
		var year: int=d["year"]
		var n: float=(Time.get_unix_time_from_datetime_string(day+"T00:00:00")-Time.get_unix_time_from_datetime_string(str(year)+"-01-01T00:00:00"))/86400.0
		var decl: float=0.409*sin(TAU*(n-80)/365.0)
		var half: float=acos(clampf(-tan(deg_to_rad(41.1579))*tan(decl),-1,1))*12/PI
		var hour: float=float(d["hour"])+float(d["minute"])/60.0
		# Source Lisbon summer-time rules (UTC+1 between final March/October Sundays).
		var march: int=int(Time.get_unix_time_from_datetime_string(str(year)+"-03-31T01:00:00"))
		var october: int=int(Time.get_unix_time_from_datetime_string(str(year)+"-10-31T01:00:00"))
		march-=int(Time.get_datetime_dict_from_unix_time(march)["weekday"])*86400
		october-=int(Time.get_datetime_dict_from_unix_time(october)["weekday"])*86400
		if now>=march and now<october: hour=fposmod(hour+1.0,24.0)
		var midpoint: float=13.575 if now>=march and now<october else 12.575
		var rise: float=midpoint-half
		var setting: float=midpoint+half
		var light: float=clampf(minf((hour-rise+0.6)/1.2,(setting+0.6-hour)/1.2),0,1)
		var progress: float=clampf((hour-rise)/(setting-rise),0,1)
		var latitude: float=deg_to_rad(41.1579)
		var hour_angle: float=(hour-midpoint)*PI/12.0
		var east: float=-cos(decl)*sin(hour_angle)
		var north: float=cos(latitude)*sin(decl)-sin(latitude)*cos(decl)*cos(hour_angle)
		var up: float=sin(latitude)*sin(decl)+cos(latitude)*cos(decl)*cos(hour_angle)
		var solar: Vector2=Vector2(rad_to_deg(asin(clampf(up,-1.0,1.0))),rad_to_deg(atan2(east,-north)))
		return {"day":light,"gold":light*maxf(0,1-sin(progress*PI)*2.7),"progress":progress,"solar":solar}
	return {"day":0.12,"gold":0.0,"progress":0.98} if time_mode=="night" else {"day":0.42,"gold":0.8,"progress":0.045} if time_mode=="dawn" else {"day":0.5,"gold":0.95,"progress":0.955} if time_mode=="dusk" else {"day":1.0,"gold":0.0,"progress":0.5}

func update_frame(dt: float,gate: String,inside: bool) -> void:
	elapsed+=minf(dt,0.1)
	_effect_tick(dt)
	# Only a running main loop can recover from severe stalls; a hard GPU
	# or driver crash cannot be caught here. Never auto-reenable an effect.
	if effect_mode!="off" and not adaptive_paused and not OS.get_cmdline_args().has("--script"):
		effect_overload=AAA13.overload_score(effect_overload,dt)
		if effect_overload>=AAA13.OVERLOAD_LIMIT:
			var disabled_effect: String=effect_mode
			_request_effect("off")
			effect_status="Disabled after sustained frame stalls: "+str(AAA13.LABELS[disabled_effect])
			print("AAA13_EFFECT_ROLLBACK: ",disabled_effect)
	elif adaptive_paused:
		effect_overload=0.0
	# Short, bounded diagnostic trail in Godot's standard log, without player
	# names, location, account data or external telemetry.
	if DisplayServer.get_name()!="headless":
		diagnostic_clock+=maxf(0.0,dt)
		if diagnostic_clock>=5.0:
			diagnostic_clock=0.0
			print("AAA_RENDER: preset=",profile," effect=",effect_mode," inside=",inside," scale=",render_scale," fps=",Engine.get_frames_per_second()," video_mb=",int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576)," texture_mb=",int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576))
	if weather=="porto":
		weather_poll+=dt
		if weather_poll>=weather_interval: _poll_weather()
	var actual: String=effective_weather()
	if inside!=last_inside:
		last_inside=inside
		env.sdfgi_enabled=effect_enabled("gi") and not inside
		env.background_mode=Environment.BG_COLOR if inside else Environment.BG_SKY
		env.background_color=Color("#10141b")
	var wind_speed: float=9.0
	var bearing: float=235.0
	if weather=="porto" and not live_weather.is_empty():
		wind_speed=clampf(float(live_weather.get("wind_speed_10m",9.0)),0.0,75.0)
		bearing=float(live_weather.get("wind_direction_10m",235.0))
	var angle: float=deg_to_rad(bearing+180.0)
	wind_vector=wind_vector.lerp(Vector2(sin(angle),cos(angle))*clampf(wind_speed/25.0,0.05,2.0),1.0-exp(-minf(dt,0.2)))
	var canopy_wind: Vector2=Vector2.ZERO if reduced_motion else wind_vector.snapped(Vector2(0.005,0.005))
	if canopy_wind!=previous_canopy_wind:
		RenderingServer.global_shader_parameter_set("tree_canopy_wind",canopy_wind)
		previous_canopy_wind=canopy_wind
	var p: Dictionary=profiles.get(gate,profiles.get("alderwick",{}))
	var t: float=1-exp(-minf(dt,0.2)*2.1)
	current_fog=current_fog.lerp(Color(p.get("fog","#b9c9ad")),t)
	current_sun=current_sun.lerp(Color(p.get("sun","#e9cda6")),t)
	current_ground=current_ground.lerp(Color(p.get("ground","#9d9875")),t)
	var c: Dictionary=clock()
	daylight=lerpf(daylight,float(c["day"]),t)
	snow_cover=lerpf(snow_cover,1.0 if actual=="snow" else 0.0,1.0-exp(-minf(dt,0.2)*(0.28 if actual=="snow" else 0.09)))
	precipitation_amount=lerpf(precipitation_amount,1.0 if actual in ["rain","snow"] and not inside else 0.0,t)
	wetness=lerpf(wetness,1.0 if actual=="rain" else 0.0,t if actual=="rain" else 1.0-exp(-minf(dt,0.2)*0.035))
	var cloud: float=0.10 if actual=="clear" else 0.78 if actual=="cloudy" else 0.96 if actual in ["rain","snow"] else 0.82
	if weather=="porto" and not live_weather.is_empty(): cloud=clampf(float(live_weather.get("cloud_cover",35))/100.0,0.0,1.0)
	current_cloud=lerpf(current_cloud,cloud,t)
	cloud=current_cloud
	var gold: float=float(c["gold"])
	var night: Color=Color("#14263e")
	var sky_top: Color=night.lerp(Color("#397cb9"),daylight).lerp(Color("#697a8c"),cloud*0.27)
	var hor: Color=Color("#344862").lerp(Color("#b8d7e9").lerp(current_fog,0.22+cloud*0.42),daylight).lerp(Color("#e1a47d"),gold*0.52)
	var tint: Color=Color("#526581").lerp(Color("#f7f4e9"),daylight).lerp(Color("#8c9ca6"),cloud*0.52)
	sky_zenith=sky_top
	sky_horizon=hor
	var angles: Vector2=c.get("solar",sun_angles(float(c["progress"]),float(c["day"])))
	var sun_basis:=Basis.from_euler(Vector3(deg_to_rad(-angles.x),deg_to_rad(angles.y),0.0))
	solar_dir=sun_basis.z.normalized()
	var moon_basis:=Basis.from_euler(Vector3(deg_to_rad(-43.0),deg_to_rad(135.0),0.0))
	moon_dir=moon_basis.z.normalized()
	var lunar: bool=float(c["day"])<0.24
	var light_rotation:=Vector3(-angles.x,angles.y,0)
	if not sun.rotation_degrees.is_equal_approx(light_rotation): sun.rotation_degrees=light_rotation
	# Avoid invalidating the incremental radiance cubemap every frame. Motion is
	# integrated independently and committed in small, bounded weather updates.
	if not reduced_motion: sky_motion+=minf(dt,0.1)
	sky_update_clock+=minf(dt,0.2)
	sky_frames+=1
	var signature: String="%s|%s|%s|%s|%d|%d|%d|%d|%d" % [profile,time_mode,actual,gate,roundi(daylight*40.0),roundi(cloud*30.0),roundi(angles.x*2.0),roundi(angles.y*2.0),int(reduced_motion)]
	var update_interval: float=3.0 if forward_plus else 2.5
	if last_sky_signature.is_empty() or (sky_update_clock>=update_interval and sky_frames>=12 and (not reduced_motion or signature!=last_sky_signature)):
		sky_update_clock=0.0
		sky_frames=0
		last_sky_signature=signature
		sky_updates+=1
		sky_mat.set_shader_parameter("zenith",sky_top)
		sky_mat.set_shader_parameter("horizon",hor)
		sky_mat.set_shader_parameter("cloud_tint",tint)
		sky_mat.set_shader_parameter("daylight",daylight)
		sky_mat.set_shader_parameter("coverage",cloud)
		sky_mat.set_shader_parameter("motion",sky_motion)
		sky_mat.set_shader_parameter("wind",wind_vector)
		sky_mat.set_shader_parameter("gold",gold)
		sky_mat.set_shader_parameter("sun_dir",solar_dir)
		sky_mat.set_shader_parameter("moon_dir",moon_dir)
		sky_mat.set_shader_parameter("cloud_detail",float(lighting_tier.get("clouds",0.7)) if effect_enabled("clouds") else minf(0.45,float(lighting_tier.get("clouds",0.7))))
	env.ambient_light_color=Color("#9a8b7b") if inside else Color("#a1badc").lerp(Color("#d5e0ec").lerp(current_ground,0.10),daylight)
	env.ambient_light_sky_contribution=0.0 if inside else float(illumination_tier.get("sky",0.49)) if forward_plus else 0.35
	env.ambient_light_energy=AAA9.ambient_energy(profile,daylight,cloud,inside,forward_plus)
	# Preserve night readability without making the night a second midday.
	var exposure_target: float=clampf(float(p.get("exposure",1.0))*photo_exposure*(1.0+cloud*0.045+(1.0-daylight)*0.08),0.55,1.65)
	env.tonemap_exposure=lerpf(env.tonemap_exposure,exposure_target,t)
	var fog_volume: float=fog_budget(actual,gold,profile,inside) if effect_enabled("fog") else 0.0
	var mist_target: float=AAA8.mist_density(actual,gold,daylight,profile,inside)
	mist_strength=0.0 if inside or not effect_enabled("fog") or AAA8.smoke_budget(profile)==0 else lerpf(mist_strength,mist_target,t)
	if is_instance_valid(mist) and (inside or mist_strength<0.0001): mist.hide()
	# Enable the froxel grid for local smoke even in clear weather, without
	# adding global haze. The ordinary distance fog stays disabled in clear.
	var volume: bool=effect_enabled("fog") and not inside and (fog_volume>0.0 or AAA8.smoke_budget(profile)>0)
	if env.volumetric_fog_enabled!=volume: env.volumetric_fog_enabled=volume
	if volume:
		env.volumetric_fog_density=fog_volume
		env.volumetric_fog_albedo=hor.lerp(Color("#d5e2dc"),0.54)
		env.volumetric_fog_emission=Color("#13222c").lerp(Color("#26362f"),daylight)
		env.volumetric_fog_emission_energy=0.012
	env.fog_light_color=hor
	var target: float=0.0 if actual=="clear" else 0.0005 if actual=="cloudy" else 0.0015 if actual in ["rain","snow"] else 0.005
	if fog_volume>0.0: target*=0.45
	density=lerpf(density,target,t)
	if actual=="clear" or inside: density=0.0
	env.fog_enabled=not inside and density>0.0001
	env.fog_density=density
	env.fog_sky_affect=0.08
	env.fog_sun_scatter=gold*0.14
	env.fog_height=1.2
	env.fog_height_density=0.012 if env.fog_enabled and actual=="fog" else 0.0
	var grade: Vector3=AAA12.grade(colour_look if photo_look.is_empty() else photo_look,daylight,cloud,inside,float(p.get("saturation",1.04)))
	env.adjustment_brightness=lerpf(env.adjustment_brightness,grade.x,t)
	env.adjustment_contrast=lerpf(env.adjustment_contrast,grade.y,t)
	env.adjustment_saturation=lerpf(env.adjustment_saturation,grade.z,t)
	sun.light_color=Color("#fff4e5").lerp(current_sun,0.30).lerp(Color("#ffb078"),gold*0.55)
	sun.light_angular_distance=AAA9.sun_radius(cloud)
	sun.light_energy=0.0 if inside else AAA9.sun_energy(daylight,cloud,angles.x)
	moon_light.light_energy=0.0 if inside else (1.0-smoothstep(0.12,0.48,daylight))*(0.18+0.12*(1.0-cloud))
	# Only one directional light owns shadow cascades; their energies crossfade.
	var shadows: bool=bool(BUDGET[profile][0])
	var solar_shadows: bool=shadows and (inside or not lunar)
	var moon_shadows: bool=shadows and not inside and lunar
	if sun.shadow_enabled!=solar_shadows: sun.shadow_enabled=solar_shadows
	if moon_light.shadow_enabled!=moon_shadows: moon_light.shadow_enabled=moon_shadows
	sun.light_volumetric_fog_energy=0.0 if inside else lerpf(0.85,1.25,gold)*(1.0-cloud*0.26)
	moon_light.light_volumetric_fog_energy=0.0 if inside else 0.55
	fill.light_energy=0.075 if inside else (1.0-daylight)*0.26
	label=(time_mode.capitalize() if time_mode!="live" else ("Night" if float(c["day"])<0.15 else "Twilight" if float(c["gold"])>0.15 else "Day"))+" · "+actual.capitalize()
	if weather=="porto":
		label+=" · Porto"
		if live_weather.is_empty(): label+=" (offline preview)" if weather_error else " (loading)"
		elif weather_error or Time.get_unix_time_from_system()-float(live_weather.get("received",0))>1800: label+=" (stale · clear preview)"
		if not live_weather.is_empty() and live_weather.has("temperature_2m"): label+=" · %d°C" % roundi(float(live_weather["temperature_2m"]))
	if adaptive_paused:
		scale_clock=0.0
		slow_windows=0
		fast_windows=0
		frame_avg=1.0/float(target_fps)
	if dt>0 and dt<0.25 and not adaptive_paused and adaptive and forward_plus and profile!="cinematic" and requested_effect=="off":
		frame_avg=lerpf(frame_avg,dt,1.0-exp(-dt*1.4))
		scale_clock+=dt
		if adaptive and forward_plus and profile!="cinematic" and scale_clock>=10.0:
			scale_clock=0.0
			var goal: float=1.0/float(target_fps)
			slow_windows=slow_windows+1 if frame_avg>goal*1.12 else 0
			fast_windows=fast_windows+1 if frame_avg<=goal*1.03 else 0
			var ceiling: float=AAA13.scale(float(BUDGET[profile][2]))
			var next_scale: float=FRAME_BUDGET.resolution_step(render_scale,ceiling,frame_avg,target_fps,slow_windows,fast_windows)
			if absf(next_scale-render_scale)>0.001:
				render_scale=next_scale
				viewport.scaling_3d_scale=render_scale
				slow_windows=0
				fast_windows=0

extends Node3D
# Original v67 art palettes; local preview modes never change character state.
const SETTINGS="user://graphics.cfg"
var profiles: Dictionary={}
var profile: String="high"
var forward_plus: bool=false
var wind_vector:=Vector2(0.35,0.12)
var precipitation_amount: float=0.0
var photo_exposure: float=1.0
var last_inside: bool=false
var time_mode: String="day"
var weather: String="porto"
var live_weather: Dictionary={}
var weather_request: HTTPRequest
var weather_poll: float=0.0
var weather_error: bool=false
const PORTO_URL="https://api.open-meteo.com/v1/forecast?latitude=41.1579&longitude=-8.6291&current=temperature_2m,weather_code,cloud_cover,precipitation,wind_speed_10m,wind_direction_10m&daily=sunrise,sunset&timezone=Europe%2FLisbon&forecast_days=1"
const WEATHER_MODES=["porto","clear","cloudy","rain","fog","snow"]
var reduced_motion: bool=false
var adaptive: bool=true
var exposure: float=1.0
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var fill: DirectionalLight3D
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
const BUDGET={"classic":[false,false,0.75,0.0],"balanced":[true,false,0.85,0.0],"high":[true,true,1.0,0.18],"ultra":[true,true,1.0,0.24],"cinematic":[true,true,1.0,0.28]}
func _ready() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/art_profiles.json"))
	if parsed is Dictionary: profiles=parsed
	var cfg:=ConfigFile.new()
	if cfg.load(SETTINGS)==OK:
		profile=str(cfg.get_value("graphics","profile","high"))
		time_mode=str(cfg.get_value("graphics","time","day"))
		weather=str(cfg.get_value("graphics","weather","porto"))
		if int(cfg.get_value("graphics","visual_version",0))<1 and weather=="clear": weather="porto"
		reduced_motion=bool(cfg.get_value("graphics","reduce",false))
		adaptive=bool(cfg.get_value("graphics","adaptive",true))
		if not BUDGET.has(profile): profile="high"
		if time_mode not in ["day","dawn","dusk","night","live"]: time_mode="day"
		if weather not in WEATHER_MODES: weather="porto"
	viewport=get_viewport()
	forward_plus=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	var world:=WorldEnvironment.new()
	env=Environment.new()
	var sky:=Sky.new()
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://native_sky.gdshader")
	sky.sky_material=sky_mat
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.background_mode=Environment.BG_SKY
	env.sky=sky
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
	fill=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-58,120,0)
	fill.shadow_enabled=false
	fill.light_color=Color("#b4c9f1")
	add_child(fill)
	apply_quality()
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
			if not BUDGET.has(value): return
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
		"adaptive":
			adaptive=bool(value)
			apply_quality()
		_: return
	var cfg:=ConfigFile.new()
	cfg.set_value("graphics","visual_version",1)
	cfg.set_value("graphics","profile",profile)
	cfg.set_value("graphics","time",time_mode)
	cfg.set_value("graphics","weather",weather)
	cfg.set_value("graphics","reduce",reduced_motion)
	cfg.set_value("graphics","adaptive",adaptive)
	cfg.save(SETTINGS)

func apply_quality() -> void:
	var b: Array=BUDGET[profile]
	sun.shadow_enabled=b[0]
	env.ssao_enabled=forward_plus and b[1]
	var premium: bool=profile in ["ultra","cinematic"]
	env.ssil_enabled=forward_plus and b[1]
	env.ssil_radius=1.6
	env.ssil_intensity=0.85
	env.ssr_enabled=forward_plus and b[1]
	env.ssr_max_steps=96 if premium else 48
	env.sdfgi_enabled=forward_plus and premium and not last_inside
	env.sdfgi_use_occlusion=true
	env.sdfgi_min_cell_size=0.35
	env.glow_enabled=forward_plus and float(b[3])>0
	env.glow_intensity=float(b[3])*0.35
	viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if forward_plus and profile in ["balanced","high","ultra"] else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.msaa_3d=Viewport.MSAA_4X if forward_plus and profile=="cinematic" else Viewport.MSAA_2X if not forward_plus and profile in ["high","ultra","cinematic"] else Viewport.MSAA_DISABLED
	sun.directional_shadow_max_distance=58.0 if premium else 42.0
	render_scale=float(b[2])
	viewport.scaling_3d_scale=render_scale
	scale_clock=0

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
	live_weather=sample.duplicate(true)
	live_weather["received"]=Time.get_unix_time_from_system()
	weather_error=false

func effective_weather() -> String:
	if weather!="porto": return weather
	if live_weather.is_empty(): return "clear"
	return classify_weather(int(live_weather["weather_code"]),float(live_weather.get("cloud_cover",35.0)))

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
		return {"day":light,"gold":light*maxf(0,1-sin(progress*PI)*2.7),"progress":progress}
	return {"day":0.12,"gold":0.0,"progress":0.98} if time_mode=="night" else {"day":0.42,"gold":0.8,"progress":0.18} if time_mode=="dawn" else {"day":0.5,"gold":0.95,"progress":0.88} if time_mode=="dusk" else {"day":1.0,"gold":0.0,"progress":0.5}

func update_frame(dt: float,gate: String,inside: bool) -> void:
	elapsed+=minf(dt,0.1)
	if weather=="porto":
		weather_poll+=dt
		if weather_poll>=900.0: _poll_weather()
	var actual: String=effective_weather()
	if inside!=last_inside:
		last_inside=inside
		env.sdfgi_enabled=forward_plus and profile in ["ultra","cinematic"] and not inside
	var wind_speed: float=9.0
	var bearing: float=235.0
	if weather=="porto" and not live_weather.is_empty():
		wind_speed=clampf(float(live_weather.get("wind_speed_10m",9.0)),0.0,75.0)
		bearing=float(live_weather.get("wind_direction_10m",235.0))
	var angle: float=deg_to_rad(bearing+180.0)
	wind_vector=wind_vector.lerp(Vector2(sin(angle),cos(angle))*clampf(wind_speed/25.0,0.05,2.0),1.0-exp(-minf(dt,0.2)))
	var p: Dictionary=profiles.get(gate,profiles.get("alderwick",{}))
	var t: float=1-exp(-minf(dt,0.2)*2.1)
	current_fog=current_fog.lerp(Color(p.get("fog","#b9c9ad")),t)
	current_sun=current_sun.lerp(Color(p.get("sun","#e9cda6")),t)
	current_ground=current_ground.lerp(Color(p.get("ground","#9d9875")),t)
	var c: Dictionary=clock()
	daylight=lerpf(daylight,float(c["day"]),t)
	precipitation_amount=lerpf(precipitation_amount,1.0 if actual in ["rain","snow"] and not inside else 0.0,t)
	wetness=lerpf(wetness,1.0 if actual=="rain" else 0.0,t if actual=="rain" else 1.0-exp(-minf(dt,0.2)*0.035))
	var cloud: float=0.10 if actual=="clear" else 0.78 if actual=="cloudy" else 0.96 if actual in ["rain","snow"] else 0.82
	if weather=="porto" and not live_weather.is_empty(): cloud=clampf(float(live_weather.get("cloud_cover",35))/100.0,0.0,1.0)
	var night: Color=Color("#273950")
	var sky_top: Color=night.lerp(Color("#417fb9"),daylight).lerp(Color("#697a8c"),cloud*0.32)
	var hor: Color=Color("#455569").lerp(Color("#b8d7e9").lerp(current_fog,0.22+cloud*0.48),daylight).lerp(Color("#d4a47f"),float(c["gold"])*0.45)
	var tint: Color=Color("#677c99").lerp(Color("#f2eee0"),daylight).lerp(Color("#8c9ca6"),cloud*0.55)
	var altitude: float=lerpf(9.0,56.0,sin(float(c["progress"])*PI))
	sun.rotation_degrees=Vector3(-altitude,lerpf(-95.0,70.0,float(c["progress"])),0)
	sky_mat.set_shader_parameter("zenith",sky_top)
	sky_mat.set_shader_parameter("horizon",hor)
	sky_mat.set_shader_parameter("cloud_tint",tint)
	sky_mat.set_shader_parameter("daylight",daylight)
	sky_mat.set_shader_parameter("coverage",cloud)
	sky_mat.set_shader_parameter("motion",0.0 if reduced_motion else elapsed)
	sky_mat.set_shader_parameter("wind",wind_vector)
	sky_mat.set_shader_parameter("gold",float(c["gold"]))
	sky_mat.set_shader_parameter("sun_dir",sun.global_transform.basis.z)
	env.ambient_light_color=Color("#a1badc").lerp(Color("#d5e0ec").lerp(current_ground,0.10),daylight)
	env.ambient_light_energy=0.46 if inside else 0.30+daylight*(0.13+cloud*0.16)
	env.tonemap_exposure=clampf(float(p.get("exposure",1.0))*photo_exposure,0.55,1.65)
	var volume: bool=forward_plus and profile in ["ultra","cinematic"] and not inside and actual=="fog"
	if env.volumetric_fog_enabled!=volume: env.volumetric_fog_enabled=volume
	if volume:
		env.volumetric_fog_density=0.012
		env.volumetric_fog_albedo=Color("#b7c8c0")
	env.fog_light_color=hor
	var target: float=0.0 if actual=="clear" else 0.0025 if actual=="cloudy" else 0.007 if actual in ["rain","snow"] else 0.028
	density=lerpf(density,target,t)
	if actual=="clear" or inside: density=0.0
	env.fog_enabled=not inside and density>0.0001
	env.fog_density=density
	env.adjustment_saturation=clampf(float(p.get("saturation",1.04)),0.92,1.14)
	sun.light_color=Color("#b4c9f1").lerp(Color("#fff4e5").lerp(current_sun,0.30),daylight).lerp(Color("#ffb078"),float(c["gold"])*0.45)
	sun.light_energy=0.25 if inside else 0.12+daylight*(1.65-cloud*0.85)
	fill.light_energy=0.24 if inside else (1.0-daylight)*0.48
	label=(time_mode.capitalize() if time_mode!="live" else "Porto solar clock")+" · "+actual.capitalize()
	if weather=="porto":
		label+=" · Porto"
		if live_weather.is_empty(): label+=" (offline preview)" if weather_error else " (loading)"
		elif weather_error or Time.get_unix_time_from_system()-float(live_weather.get("received",0))>3600: label+=" (cached)"
		if not live_weather.is_empty() and live_weather.has("temperature_2m"): label+=" · %d°C" % roundi(float(live_weather["temperature_2m"]))
	if dt>0 and dt<0.25:
		frame_avg=lerpf(frame_avg,dt,0.035)
		scale_clock+=dt
		if adaptive and profile!="cinematic" and scale_clock>4.0:
			scale_clock=0
			var ceiling: float=BUDGET[profile][2]
			render_scale=clampf(render_scale+(-0.04 if frame_avg>0.0215 else 0.025 if frame_avg<0.0145 else 0.0),0.70,ceiling)
			viewport.scaling_3d_scale=render_scale

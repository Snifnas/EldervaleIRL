extends Node3D
# Original v67 art palettes; local preview modes never change character state.
const SETTINGS="user://graphics.cfg"
var profiles: Dictionary={}
var profile: String="high"
var time_mode: String="day"
var weather: String="clear"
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
var density: float=0.008
var daylight: float=1.0
var wetness: float=0.0
var elapsed: float=0.0
var frame_avg: float=0.0167
var scale_clock: float=0.0
var render_scale: float=1.0
var viewport: Viewport
var label: String="Day · Clear"
const BUDGET={"classic":[false,false,0.65,0.0],"balanced":[true,false,0.8,0.0],"high":[true,true,1.0,0.18],"ultra":[true,true,1.0,0.24]}
func _ready() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/art_profiles.json"))
	if parsed is Dictionary: profiles=parsed
	var cfg:=ConfigFile.new()
	if cfg.load(SETTINGS)==OK:
		profile=str(cfg.get_value("graphics","profile","high"))
		time_mode=str(cfg.get_value("graphics","time","day"))
		weather=str(cfg.get_value("graphics","weather","clear"))
		reduced_motion=bool(cfg.get_value("graphics","reduce",false))
		adaptive=bool(cfg.get_value("graphics","adaptive",true))
		if not BUDGET.has(profile): profile="high"
		if time_mode not in ["day","dawn","dusk","night","live"]: time_mode="day"
		if weather not in ["clear","cloudy","rain","fog"]: weather="clear"
	viewport=get_viewport()
	var world:=WorldEnvironment.new()
	env=Environment.new()
	var sky:=Sky.new()
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://native_sky.gdshader")
	sky.sky_material=sky_mat
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution=0.12
	env.reflected_light_source=Environment.REFLECTED_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.ssao_radius=1.2
	env.ssao_intensity=1.25
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.directional_shadow_max_distance=60.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias=0.055
	sun.shadow_normal_bias=1.1
	add_child(sun)
	fill=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-58,120,0)
	fill.shadow_enabled=false
	fill.light_color=Color("#b4c9f1")
	add_child(fill)
	apply_quality()
	update_frame(1.0,"alderwick",false)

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
			if value not in ["clear","cloudy","rain","fog"]: return
			weather=value
		"reduce": reduced_motion=bool(value)
		"adaptive":
			adaptive=bool(value)
			apply_quality()
		_: return
	var cfg:=ConfigFile.new()
	cfg.set_value("graphics","profile",profile)
	cfg.set_value("graphics","time",time_mode)
	cfg.set_value("graphics","weather",weather)
	cfg.set_value("graphics","reduce",reduced_motion)
	cfg.set_value("graphics","adaptive",adaptive)
	cfg.save(SETTINGS)

func apply_quality() -> void:
	var b: Array=BUDGET[profile]
	sun.shadow_enabled=b[0]
	env.ssao_enabled=b[1]
	env.glow_enabled=float(b[3])>0
	env.glow_intensity=b[3]
	render_scale=float(b[2])
	viewport.scaling_3d_scale=render_scale
	scale_clock=0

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
	var p: Dictionary=profiles.get(gate,profiles.get("alderwick",{}))
	var t: float=1-exp(-minf(dt,0.2)*2.1)
	current_fog=current_fog.lerp(Color(p.get("fog","#b9c9ad")),t)
	current_sun=current_sun.lerp(Color(p.get("sun","#e9cda6")),t)
	current_ground=current_ground.lerp(Color(p.get("ground","#9d9875")),t)
	var c: Dictionary=clock()
	daylight=lerpf(daylight,float(c["day"]),t)
	wetness=lerpf(wetness,1.0 if weather=="rain" and not inside else 0.0,t)
	var cloud: float=0.32 if weather=="clear" else 0.78 if weather=="cloudy" else 0.96 if weather=="rain" else 0.82
	var night: Color=Color("#273950")
	var sky_top: Color=night.lerp(Color("#527fa8"),daylight).lerp(Color("#697a8c"),cloud*0.32)
	var hor: Color=Color("#455569").lerp(current_fog,daylight).lerp(Color("#d4a47f"),float(c["gold"])*0.45)
	var tint: Color=Color("#677c99").lerp(Color("#f2eee0"),daylight).lerp(Color("#8c9ca6"),cloud*0.55)
	var altitude: float=lerpf(9.0,56.0,sin(float(c["progress"])*PI))
	sun.rotation_degrees=Vector3(-altitude,lerpf(-95.0,70.0,float(c["progress"])),0)
	sky_mat.set_shader_parameter("zenith",sky_top)
	sky_mat.set_shader_parameter("horizon",hor)
	sky_mat.set_shader_parameter("cloud_tint",tint)
	sky_mat.set_shader_parameter("daylight",daylight)
	sky_mat.set_shader_parameter("coverage",cloud)
	sky_mat.set_shader_parameter("motion",0.0 if reduced_motion else elapsed)
	sky_mat.set_shader_parameter("sun_dir",sun.global_transform.basis.z)
	env.ambient_light_color=Color("#a1badc").lerp(current_ground.lerp(Color("#deebd8"),0.55),daylight)
	env.ambient_light_energy=0.62 if inside else 0.54+daylight*0.15
	env.fog_light_color=hor
	var target: float=0.0035+1.0/maxf(30.0,float(p.get("far",88)))*0.35
	if weather=="fog": target=0.038
	elif weather=="rain": target*=1.6
	density=lerpf(density,target,t)
	env.fog_density=0.001 if inside else density
	sun.light_color=Color("#b4c9f1").lerp(current_sun,daylight).lerp(Color("#ffb078"),float(c["gold"])*0.45)
	sun.light_energy=0.28 if inside else 0.27+daylight*(1.45-cloud*0.58)
	fill.light_energy=0.24 if inside else (1.0-daylight)*0.38
	label=(time_mode.capitalize() if time_mode!="live" else "Porto solar clock")+" · "+weather.capitalize()
	if dt>0 and dt<0.25:
		frame_avg=lerpf(frame_avg,dt,0.035)
		scale_clock+=dt
		if adaptive and scale_clock>4.0:
			scale_clock=0
			var ceiling: float=BUDGET[profile][2]
			render_scale=clampf(render_scale+(-0.06 if frame_avg>0.029 else 0.035 if frame_avg<0.0168 else 0.0),0.60,ceiling)
			viewport.scaling_3d_scale=render_scale

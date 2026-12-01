shader_type spatial;
// Depth-writing optical composite: solid exported shells hide separately loaded rooms.
// A perspective-correct virtual room supplies transmitted light without extra cameras.
render_mode unshaded, cull_back;
uniform sampler2D street_atlas : source_color, filter_linear, repeat_disable;
uniform vec3 sky_horizon : source_color=vec3(0.72,0.84,0.91);
uniform vec3 sky_zenith : source_color=vec3(0.22,0.49,0.73);
uniform float daylight=1.0;
uniform float wetness=0.0;
uniform float rain=0.0;
uniform float cloud=0.1;
uniform float snow=0.0;
uniform float fog_density=0.0;
uniform float glass_clock=0.0;
uniform vec2 glass_wind=vec2(0.0);
uniform vec3 sun_dir=vec3(0.0,1.0,0.0);
uniform vec3 moon_dir=vec3(0.0,0.7,0.7);
uniform vec3 sun_color : source_color=vec3(1.0,0.94,0.85);
uniform vec3 moon_color : source_color=vec3(0.62,0.72,0.94);
uniform float planar_climate_weight=1.0;
uniform float env_climate_0=1.0;
uniform float env_climate_1=1.0;
uniform float env_climate_2=1.0;
uniform float env_climate_3=1.0;
uniform int reflection_debug=0;
uniform sampler2D interior_image : filter_linear, repeat_disable;
uniform bool interior_active=false;
uniform vec3 interior_point;
uniform vec3 interior_normal;
uniform vec3 interior_right;
uniform vec3 interior_eye;
uniform vec2 interior_uv;
uniform vec2 interior_uv_right;
uniform vec2 interior_uv_up;
// R1.3: linear HDR secondary view, restricted to the captured plane.
uniform sampler2D planar_image : filter_linear, repeat_disable;
uniform bool planar_active=false;
uniform vec3 planar_point;
uniform vec3 planar_normal;
uniform vec3 planar_right;
uniform vec3 planar_up;
uniform vec3 planar_eye;
uniform vec2 planar_uv_origin;
uniform vec2 planar_uv_right;
uniform vec2 planar_uv_up;
uniform sampler2D env_image_0 : filter_linear, repeat_disable;
uniform bool env_active_0=false;
uniform vec3 env_point_0;
uniform vec3 env_normal_0;
uniform vec3 env_origin_0;
uniform sampler2D env_image_1 : filter_linear, repeat_disable;
uniform bool env_active_1=false;
uniform vec3 env_point_1;
uniform vec3 env_normal_1;
uniform vec3 env_origin_1;
uniform sampler2D env_image_2 : filter_linear, repeat_disable;
uniform bool env_active_2=false;
uniform vec3 env_point_2;
uniform vec3 env_normal_2;
uniform vec3 env_origin_2;
uniform sampler2D env_image_3 : filter_linear, repeat_disable;
uniform bool env_active_3=false;
uniform vec3 env_point_3;
uniform vec3 env_normal_3;
uniform vec3 env_origin_3;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec3 linear_colour(vec3 c,bool srgb) {
	// Compatibility operates on sRGB input/output; Forward+ is linear.
	return srgb ? pow(max(c,vec3(0.0)),vec3(2.2)) : c;
}

vec3 output_colour(vec3 c,bool srgb) {
	return srgb ? pow(max(c,vec3(0.0)),vec3(1.0/2.2)) : c;
}

vec2 panorama_uv(vec3 d) {
	return vec2(atan(d.z,d.x)/TAU+0.5,0.5-asin(clamp(d.y,-1.0,1.0))/PI);
}

// Keep bilinear samples within the current atlas tile; interpolate across
// the azimuth seam explicitly, never into another building's panorama.
vec4 sample_street(vec3 d,vec2 origin) {
	if (origin.x<0.0 || origin.y<0.0) { return vec4(0.0); }
	vec2 sphere=panorama_uv(d);
	vec2 dims=vec2(textureSize(street_atlas,0));
	float px=sphere.x*192.0-0.5;
	float first=mod(floor(px),192.0);
	float second=mod(first+1.0,192.0);
	float py=clamp(sphere.y*96.0,0.5,95.5);
	vec4 a=texture(street_atlas,(origin+vec2(first+0.5,py))/dims);
	vec4 b=texture(street_atlas,(origin+vec2(second+0.5,py))/dims);
	return mix(a,b,fract(px));
}

// Box-project the reflected ray to a local proxy volume. This moves nearby
// scenery relative to the pane rather than treating the scene as infinitely far.
vec3 environment_projection(vec3 p,vec3 n,vec3 ray,vec3 centre,vec3 normal,vec3 origin) {
	vec3 local=p-centre;
	if (dot(n,normal)<0.997 || abs(dot(local,normal))>0.035 || length(local)>3.0) {
		return vec3(0.0);
	}
	vec3 sign_ray=mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),ray));
	vec3 safe_ray=sign_ray*max(abs(ray),vec3(0.0001));
	vec3 bounds=(sign_ray*10.0-local)/safe_ray;
	float travel=max(0.0,min(bounds.x,min(bounds.y,bounds.z)));
	vec3 d=normalize(p+ray*travel-origin);
	vec3 right=normalize(cross(normal,vec3(0.0,1.0,0.0)));
	vec3 up=normalize(cross(right,normal));
	float depth=dot(d,normal);
	if (depth<=0.001) { return vec3(0.0); }
	// Square 116-degree vertical FOV, top-left viewport coordinates.
	vec2 coords=vec2(dot(d,right),-dot(d,up))/(2.0*depth*1.6003345)+0.5;
	float edge=min(min(coords.x,coords.y),min(1.0-coords.x,1.0-coords.y));
	float weight=smoothstep(0.0,0.09,edge)*(1.0-smoothstep(1.8,3.0,length(local)));
	return vec3(coords,weight);
}

float glass_hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

// World-anchored, anti-aliased streaks and droplets. All animation is
// controlled by glass_clock, which freezes under reduced motion.
vec3 water_detail(vec2 p,float t,float rain_amount,float wind) {
	vec2 lane=vec2(p.x*19.0+wind*p.y*0.65,p.y*5.0);
	float lane_id=floor(lane.x);
	float seed=glass_hash(vec2(lane_id,17.0));
	float stream_x=fract(lane.x)-0.5;
	float drift=t*(0.6+seed*1.1);
	float segment=fract(lane.y+drift+seed*13.0);
	float aa=max(fwidth(lane.x),0.015);
	float streak=(1.0-smoothstep(0.045,0.045+aa,abs(stream_x)))
		*smoothstep(0.06,0.22,segment)*(1.0-smoothstep(0.65,0.96,segment))
		*step(0.43,seed)*rain_amount;
	vec2 q=p*13.0+vec2(wind*0.2*t,t*0.15);
	vec2 cell=floor(q);
	vec2 f=fract(q)-0.5;
	float r=glass_hash(cell);
	float radius=0.10+0.12*r;
	float dist=length(f*vec2(1.0,0.74));
	float drop=(1.0-smoothstep(radius,radius+max(fwidth(dist),0.02),dist))*step(0.61,r);
	float edge=smoothstep(radius*0.5,radius,dist)*drop;
	// Suppress subpixel detail at normal distant gameplay zoom.
	float footprint=max(length(dFdx(p)),length(dFdy(p)));
	float detail=1.0-smoothstep(0.025,0.09,footprint);
	return vec3(streak,drop,edge)*detail;
}

// Ray-project a shallow virtual timber room onto floor, ceiling and rear wall.
// UV2.x supplies the pane centre height; the two triangles agree.
vec3 transmitted_room(vec3 p,vec3 ray,vec3 n,vec3 tangent,float centre,float seed) {
	float y=p.y-centre;
	float depth=max(0.10,-dot(ray,n));
	float back=2.65/depth;
	float floor_t=ray.y< -0.001 ? max(0.0,(-1.05-y)/ray.y) : 1000.0;
	float ceiling_t=ray.y>0.001 ? max(0.0,(1.05-y)/ray.y) : 1000.0;
	float t=min(back,min(floor_t,ceiling_t));
	vec3 hit=p+ray*t;
	float x=dot(hit,tangent);
	float h=hit.y-centre;
	float z=t*depth;
	vec3 wood=vec3(0.34,0.22,0.13);
	if (t<back) {
		float plank=abs(fract(x*2.7+seed)-0.5);
		float seam=smoothstep(0.44,0.49,plank);
		float grain=0.85+0.15*sin(x*43.0+sin(z*8.0));
		return wood*grain*(1.0-seam*0.55)*(floor_t<ceiling_t ? 0.75 : 0.48);
	}
	float beam=smoothstep(0.43,0.48,abs(fract(x*0.63+seed)-0.5));
	float dado=1.0-smoothstep(-0.49,-0.43,h);
	float rail=1.0-smoothstep(0.025,0.055,abs(h+0.45));
	vec3 plaster=vec3(0.50,0.43,0.33)*(0.91+0.09*sin(x*5.0+h*4.0));
	vec3 wall=mix(plaster,wood,max(beam,max(dado,rail)));
	float cabinet=1.0-smoothstep(0.31,0.36,abs(fract(x*0.41+seed*0.67)-0.5));
	float shelves=max(1.0-smoothstep(0.025,0.055,abs(h+0.14)),1.0-smoothstep(0.025,0.055,abs(h-0.32)));
	wall=mix(wall,wood*0.48,cabinet*(1.0-smoothstep(0.68,0.75,abs(h)))*0.82);
	return mix(wall,wood*1.1,cabinet*shelves);
}

void fragment() {
	vec3 n=normalize(world_n);
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-world_p);
	float facing=clamp(dot(n,to_eye),0.0,1.0);
	vec3 tangent=normalize(cross(vec3(0.0,1.0,0.0),n));
	float u=dot(world_p,tangent);
	float v=world_p.y;
	vec2 surface=vec2(u,v);
	float ripples=sin(u*17.0+sin(v*9.0)*0.7)*sin(v*13.0+u*3.0);
	float warp=sin(u*8.1+v*5.4)*0.004+sin(v*13.2-u*4.3)*0.002;
	vec3 water=water_detail(surface,glass_clock,clamp(rain,0.0,1.0),dot(vec3(glass_wind.x,0.0,glass_wind.y),tangent));
	float droplets=water.y*wetness;
	float streaks=water.x*wetness;
	float optical_shift=warp+streaks*0.007+droplets*0.004;
	vec3 optical_n=normalize(n+tangent*optical_shift+vec3(0.0,1.0,0.0)*ripples*0.004);
	vec3 direction=reflect(-to_eye,optical_n);
	vec4 street=sample_street(direction,UV);
	float coverage=street.a;
	float night=1.0-clamp(daylight,0.0,1.0);
	vec3 horizon=linear_colour(sky_horizon,OUTPUT_IS_SRGB);
	vec3 zenith=linear_colour(sky_zenith,OUTPUT_IS_SRGB);
	vec3 sky=mix(horizon,zenith,sqrt(max(direction.y,0.0)));
	sky=mix(sky,vec3(0.07,0.085,0.08)*mix(0.25,1.0,daylight),smoothstep(0.0,0.75,-direction.y));
	float sun_lobe=pow(max(0.0,dot(direction,normalize(sun_dir))),mix(160.0,55.0,wetness))
		*daylight*(1.0-cloud)*(1.0-cloud)*step(0.0,sun_dir.y);
	float moon_lobe=pow(max(0.0,dot(direction,normalize(moon_dir))),100.0)
		*night*(1.0-cloud)*0.13;
	vec3 celestial=linear_colour(sun_color,OUTPUT_IS_SRGB)*sun_lobe*1.8
		+linear_colour(moon_color,OUTPUT_IS_SRGB)*moon_lobe;
	vec3 baked=linear_colour(street.rgb,OUTPUT_IS_SRGB);
	vec3 raw_scenery=mix(sky,baked,coverage);
	// The old bake contains flat triangle pigments, not incident radiance.
	// Neutralise a little of that pigment and retain a restrained sky sheen.
	// This is an interim optical treatment until the R1.5 textured captures.
	float luma=dot(baked,vec3(0.2126,0.7152,0.0722));
	vec3 reflected=mix(baked,vec3(luma),0.28);
	reflected=mix(reflected,sky,0.20);
	reflected=mix(sky,reflected,coverage);
	// Schlick dielectric reflectance (IOR approximately 1.5); a modest
	// artistic floor makes tiny stylised windows readable at gameplay zoom.
	float dielectric=0.04+0.96*pow(1.0-facing,5.0);
	float reflectance=mix(0.008+0.018*wetness,0.76,dielectric);
	float light_level=mix(0.075,1.0,clamp(daylight,0.0,1.0));
	// Stable world-space glass variations: tiny, low-contrast ripples and
	// mottling, not moving noise or a painted checkerboard.
	float haze=0.5+0.5*sin(u*5.2+sin(v*7.1))*cos(v*5.4);
	float grain=1.0-smoothstep(0.018,0.055,max(length(dFdx(surface)),length(dFdy(surface))));
	float antique=mix(0.825,0.65+0.35*glass_hash(floor(surface*26.0)),grain);
	// Interior illumination and exterior reflection compete in linear light.
	float room_seed=fract(sin(dot(floor(world_p.xz/4.0),vec2(12.9898,78.233)))*43758.5453);
	// Warm virtual room illumination varies softly across the pane, not
	// with camera angle. A subset of rooms is deliberately unlit.
	float lit=smoothstep(0.14,0.40,room_seed);
	float amber=0.80+0.20*sin(u*3.0+v*1.3+room_seed*6.28);
	vec3 room_surface=transmitted_room(world_p,-to_eye,n,tangent,UV2.x,room_seed);
	float room_light=0.025+0.025*daylight+0.75*night*night*lit;
	vec3 room=room_surface*room_light*mix(vec3(0.82,0.94,1.0),vec3(1.0,0.67,0.34),night*lit)*(0.86+0.14*haze);
	vec3 glow=vec3(0.12,0.052,0.014)*night*night*lit*amber;
	float sheen=(0.010+0.014*wetness)*(0.5+0.5*ripples)*light_level;
	float frost=snow*smoothstep(0.55,0.93,glass_hash(floor(surface*14.0)))*0.12;
	vec3 incident=reflected*light_level+celestial*(1.0-coverage);
	float environment_weight=0.0;
	int selected_env=-1;
	vec2 environment_uv=vec2(0.0);
	if (UV2.y>=0.5) {
		if (env_active_0) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_0,env_normal_0,env_origin_0);
			hit.z*=env_climate_0;
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=0;
			}
		}
		if (env_active_1) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_1,env_normal_1,env_origin_1);
			hit.z*=env_climate_1;
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=1;
			}
		}
		if (env_active_2) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_2,env_normal_2,env_origin_2);
			hit.z*=env_climate_2;
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=2;
			}
		}
		if (env_active_3) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_3,env_normal_3,env_origin_3);
			hit.z*=env_climate_3;
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=3;
			}
		}
	}
	if (environment_weight>0.0) {
		vec3 local_scene=incident;
		if (selected_env==0) { local_scene=texture(env_image_0,environment_uv).rgb; }
		else if (selected_env==1) { local_scene=texture(env_image_1,environment_uv).rgb; }
		else if (selected_env==2) { local_scene=texture(env_image_2,environment_uv).rgb; }
		else if (selected_env==3) { local_scene=texture(env_image_3,environment_uv).rgb; }
		incident=mix(incident,linear_colour(local_scene,OUTPUT_IS_SRGB),environment_weight);
	}
	float live_weight=0.0;
	if (planar_active && UV2.y>=0.5 && dot(n,planar_normal)>0.997) {
		vec3 relative=world_p-planar_point;
		if (abs(dot(relative,planar_normal))<0.018) {
			vec2 coords=planar_uv_origin+dot(relative,planar_right)*planar_uv_right
				+dot(relative,planar_up)*planar_uv_up;
			coords+=vec2(optical_shift,ripples*0.0015);
			float edge=min(min(coords.x,coords.y),min(1.0-coords.x,1.0-coords.y));
			// A stale capture fades as the real eye moves; never stretch
			// the frozen image indefinitely while the player is running.
			float freshness=1.0-smoothstep(0.12,0.75,distance(CAMERA_POSITION_WORLD,planar_eye));
			live_weight=smoothstep(0.0,0.07,edge)*freshness*planar_climate_weight;
			if (live_weight>0.0) {
				vec3 live=texture(planar_image,coords).rgb;
				// Captured scene already includes current lighting.
				incident=mix(incident,live,live_weight);
			}
		}
	}
	// Wet film subtly changes reflection strength and scatters highlights.
	// Keep actual captured lighting intact; fog is only synthesised for
	// the legacy fallback, never reapplied to already fogged captures.
	float legacy_weight=(1.0-environment_weight)*(1.0-live_weight);
	incident=mix(incident,horizon*light_level,clamp(fog_density*14.0,0.0,0.20)*legacy_weight);
	float transmission_weight=0.0;
	// An uncaptured pane stays subdued; never use a bright beige fake room.
	vec3 transmission=room*0.30+glow*0.36;
	if (interior_active && UV2.y>=0.5 && dot(n,interior_normal)>0.97) {
		vec3 relative=world_p-interior_point;
		if (abs(dot(relative,interior_normal))<0.045 && length(relative)<4.0) {
			vec2 coords=interior_uv+dot(relative,interior_right)*interior_uv_right+relative.y*interior_uv_up;
			float edge=min(min(coords.x,coords.y),min(1.0-coords.x,1.0-coords.y));
			float freshness=1.0-smoothstep(0.18,1.25,distance(CAMERA_POSITION_WORLD,interior_eye));
			transmission_weight=smoothstep(0.0,0.045,edge)*freshness;
			vec3 actual=linear_colour(texture(interior_image,coords).rgb,OUTPUT_IS_SRGB);
			transmission=mix(transmission,actual,transmission_weight);
		}
	}
	vec3 composed=transmission*(1.0-reflectance)*vec3(0.96,0.98,1.0)
		+incident*reflectance*mix(0.95,1.05,antique)+vec3(0.65,0.82,1.0)*sheen;
	composed+=vec3(0.45,0.60,0.75)*(water.z*wetness*0.035+streaks*0.012)*light_level;
	composed=mix(composed,vec3(0.31,0.39,0.45)*light_level,frost);
	// Thin glass-box edges should not look like additional miniature mirrors.
	if (UV2.y<0.5) { composed=mix(composed,vec3(0.018,0.035,0.036)*light_level+glow*0.2,0.78); }
	ALBEDO=output_colour(composed,OUTPUT_IS_SRGB);
	// Keep R1.1 diagnostics independent of the production artistic treatment.
	if (reflection_debug==1) {
		ALBEDO=n*0.5+0.5;
	} else if (reflection_debug==2) {
		ALBEDO=UV.x<0.0 ? vec3(1.0,0.0,1.0) : vec3(coverage);
	} else if (reflection_debug==3) {
		ALBEDO=UV.x<0.0 ? vec3(1.0,0.0,1.0) : street.rgb;
	} else if (reflection_debug==4) {
		ALBEDO=direction*0.5+0.5;
	} else if (reflection_debug==5) {
		ALBEDO=output_colour(raw_scenery,OUTPUT_IS_SRGB);
	} else if (reflection_debug==6) {
		ALBEDO=UV2.y>=0.5 ? vec3(0.1,0.9,0.3) : vec3(0.95,0.3,0.05);
	} else if (reflection_debug==7) {
		ALBEDO=vec3(live_weight);
	} else if (reflection_debug==8) {
		ALBEDO=vec3(environment_weight);
	} else if (reflection_debug==9) {
		ALBEDO=vec3(streaks,droplets,water.z*wetness);
	} else if (reflection_debug==10) {
		ALBEDO=output_colour(glow,OUTPUT_IS_SRGB);
	} else if (reflection_debug==11) {
		ALBEDO=vec3(transmission_weight);
	}
}

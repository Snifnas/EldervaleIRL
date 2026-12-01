shader_type spatial;
// An opaque, depth-writing optical proxy: exported houses have solid walls,
// not a continuous interior behind their windows. One composed light term
// works on both renderers without RADIANCE/EMISSION double counting.
render_mode unshaded, cull_back;
uniform sampler2D street_atlas : source_color, filter_linear, repeat_disable;
uniform vec3 sky_horizon : source_color=vec3(0.72,0.84,0.91);
uniform vec3 sky_zenith : source_color=vec3(0.22,0.49,0.73);
uniform float daylight=1.0;
uniform float wetness=0.0;
uniform int reflection_debug=0;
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

void fragment() {
	vec3 n=normalize(world_n);
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-world_p);
	float facing=clamp(dot(n,to_eye),0.0,1.0);
	vec3 direction=reflect(-to_eye,n);
	vec4 street=sample_street(direction,UV);
	float coverage=street.a;
	float night=1.0-clamp(daylight,0.0,1.0);
	vec3 horizon=linear_colour(sky_horizon,OUTPUT_IS_SRGB);
	vec3 zenith=linear_colour(sky_zenith,OUTPUT_IS_SRGB);
	vec3 sky=mix(horizon,zenith,sqrt(max(direction.y,0.0)));
	sky=mix(sky,vec3(0.07,0.085,0.08),smoothstep(0.0,0.75,-direction.y));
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
	float reflectance=mix(0.16,0.86,dielectric);
	float light_level=mix(0.075,1.0,clamp(daylight,0.0,1.0));
	// Stable world-space glass variations: tiny, low-contrast ripples and
	// mottling, not moving noise or a painted checkerboard.
	vec3 tangent=normalize(cross(vec3(0.0,1.0,0.0),n));
	float u=dot(world_p,tangent);
	float v=world_p.y;
	float ripples=sin(u*17.0+sin(v*9.0)*0.7)*sin(v*13.0+u*3.0);
	float haze=0.5+0.5*sin(u*5.2+sin(v*7.1))*cos(v*5.4);
	vec3 room=vec3(0.012,0.022,0.026)*(0.7+0.3*haze);
	// No true interior transmission: an inexpensive dark backing with
	// quiet variation, and a warm glow only as daylight falls.
	float room_seed=fract(sin(dot(floor(world_p.xz/4.0),vec2(12.9898,78.233)))*43758.5453);
	vec3 glow=vec3(0.23,0.105,0.035)*night*night*(0.35+0.65*room_seed);
	float sheen=(0.012+0.018*wetness)*(0.5+0.5*ripples)*light_level;
	vec3 incident=reflected*light_level;
	float environment_weight=0.0;
	int selected_env=-1;
	vec2 environment_uv=vec2(0.0);
	if (UV2.y>=0.5) {
		if (env_active_0) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_0,env_normal_0,env_origin_0);
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=0;
			}
		}
		if (env_active_1) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_1,env_normal_1,env_origin_1);
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=1;
			}
		}
		if (env_active_2) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_2,env_normal_2,env_origin_2);
			if (hit.z>environment_weight) {
				environment_weight=hit.z;
				environment_uv=hit.xy;
				selected_env=2;
			}
		}
		if (env_active_3) {
			vec3 hit=environment_projection(world_p,n,direction,env_point_3,env_normal_3,env_origin_3);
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
			float edge=min(min(coords.x,coords.y),min(1.0-coords.x,1.0-coords.y));
			// A stale capture fades as the real eye moves; never stretch
			// the frozen image indefinitely while the player is running.
			float freshness=1.0-smoothstep(0.12,0.75,distance(CAMERA_POSITION_WORLD,planar_eye));
			live_weight=smoothstep(0.0,0.07,edge)*freshness;
			if (live_weight>0.0) {
				vec3 live=texture(planar_image,coords).rgb;
				// Captured scene already includes current lighting.
				incident=mix(incident,live,live_weight);
			}
		}
	}
	vec3 composed=(room+glow)*(1.0-reflectance)
		+incident*reflectance+vec3(0.65,0.82,1.0)*sheen;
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
	}
}

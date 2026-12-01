shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D street_atlas : source_color, filter_linear, repeat_disable;
uniform vec3 sky_horizon : source_color=vec3(0.72,0.84,0.91);
uniform vec3 sky_zenith : source_color=vec3(0.22,0.49,0.73);
uniform float daylight=1.0;
uniform float wetness=0.0;
// R1.1: opt-in diagnostics only; zero preserves the shipped material.
uniform int reflection_debug=0;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 n=normalize(world_n);
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-world_p);
	vec3 direction=reflect(-to_eye,n);
	vec2 sphere=vec2(atan(direction.z,direction.x)/TAU+0.5,
		0.5-asin(clamp(direction.y,-1.0,1.0))/PI);
	// Sample inside a single panorama, including at the azimuth seam.
	vec2 pixel=UV+0.5+sphere*vec2(191.0,95.0);
	vec4 street=texture(street_atlas,pixel/vec2(textureSize(street_atlas,0)));
	float coverage=UV.x<0.0 ? 0.0 : street.a;
	float night=1.0-daylight;
	float facing=abs(dot(n,to_eye));
	float fresnel=0.27+0.43*pow(1.0-facing,4.0);
	vec3 room=vec3(0.026,0.038,0.040);
	ALBEDO=room*(1.0-fresnel);
	ROUGHNESS=mix(0.15,0.10,wetness);
	METALLIC=0.06;
	SPECULAR=0.65;
	// Uncovered directions retain Godot's live sky. Forward+ also resolves
	// visible moving geometry through its normal screen-space reflection pass.
	RADIANCE=vec4(street.rgb*mix(0.09,1.0,daylight),coverage);
	vec3 sky=mix(sky_horizon,sky_zenith,sqrt(max(direction.y,0.0)));
	vec3 scenery=mix(sky,street.rgb,coverage);
	float weight=fresnel*mix(0.065,0.9,daylight);
	// Compatibility blends display-space colours. Convert the contribution
	// weight so that a head-on pane retains the same apparent reflectance.
	if (OUTPUT_IS_SRGB) {
		weight=pow(weight,1.0/2.2);
	}
	EMISSION=scenery*weight+vec3(0.19,0.076,0.022)*night*night*(1.0-fresnel);
	// Isolate each stage from direct and environment lighting. The normal
	// production path remains unchanged; debug outputs are still tonemapped.
	if (reflection_debug != 0) {
		vec3 diagnostic=vec3(1.0,0.0,1.0);
		if (reflection_debug==1) {
			diagnostic=n*0.5+0.5;
		} else if (reflection_debug==2) {
			diagnostic=UV.x<0.0 ? vec3(1.0,0.0,1.0) : vec3(coverage);
		} else if (reflection_debug==3) {
			diagnostic=UV.x<0.0 ? vec3(1.0,0.0,1.0) : street.rgb;
		} else if (reflection_debug==4) {
			diagnostic=direction*0.5+0.5;
		} else if (reflection_debug==5) {
			diagnostic=scenery;
		}
		ALBEDO=vec3(0.0);
		METALLIC=0.0;
		SPECULAR=0.0;
		ROUGHNESS=1.0;
		RADIANCE=vec4(0.0,0.0,0.0,1.0);
		IRRADIANCE=vec4(0.0,0.0,0.0,1.0);
		EMISSION=diagnostic;
	}
}

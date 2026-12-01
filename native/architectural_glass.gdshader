shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D street_atlas : source_color, filter_linear, repeat_disable;
uniform float daylight=1.0;
uniform float wetness=0.0;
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
	vec2 pixel=UV+0.5+sphere*vec2(95.0,47.0);
	vec4 street=texture(street_atlas,pixel/vec2(textureSize(street_atlas,0)));
	float coverage=UV.x<0.0 ? 0.0 : street.a;
	float night=1.0-daylight;
	float facing=abs(dot(n,to_eye));
	float fresnel=0.17+0.53*pow(1.0-facing,4.0);
	vec3 room=vec3(0.026,0.038,0.040);
	ALBEDO=room*(1.0-fresnel);
	ROUGHNESS=mix(0.15,0.10,wetness);
	METALLIC=0.06;
	SPECULAR=0.65;
	// Uncovered directions retain Godot's live sky. Forward+ also resolves
	// visible moving geometry through its normal screen-space reflection pass.
	RADIANCE=vec4(street.rgb*mix(0.09,1.0,daylight),coverage);
	EMISSION=street.rgb*coverage*fresnel*mix(0.06,0.75,daylight)
		+vec3(0.19,0.076,0.022)*night*night*(1.0-fresnel);
}

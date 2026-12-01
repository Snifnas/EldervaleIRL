shader_type spatial;
render_mode cull_disabled;
varying float blade_height;
void vertex() {
	blade_height = VERTEX.y;
	float phase = TIME*1.9+MODEL_MATRIX[3].x*0.44+MODEL_MATRIX[3].z*0.35;
	VERTEX.x += sin(phase)*VERTEX.y*VERTEX.y*0.64;
	VERTEX.z += cos(phase*0.83)*VERTEX.y*VERTEX.y*0.3;
}
void fragment() {
	ALBEDO = mix(vec3(0.13,0.24,0.08),vec3(0.42,0.51,0.19),clamp(blade_height*2.1,0.0,1.0));
	ROUGHNESS = 0.96;
}
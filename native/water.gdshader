shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
void fragment() {
	vec2 p = UV;
	float r = sin(p.y*18.0-TIME*2.1+sin(p.x*7.0+TIME*0.4))*0.5+0.5;
	float q = sin(p.x*23.0+p.y*7.0-TIME*1.2)*0.5+0.5;
	ALBEDO = mix(vec3(0.055,0.22,0.23),vec3(0.23,0.43,0.39),r*0.45+q*0.22);
	ROUGHNESS = 0.22;
	METALLIC = 0.12;
	NORMAL_MAP = vec3(0.5+(q-0.5)*0.17,0.5+(r-0.5)*0.17,1.0);
}
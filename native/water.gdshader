shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
void fragment() {
	vec2 p=UV;
	float a=sin(p.y*18.0-TIME*2.4+sin(p.x*7.0+TIME*0.4));
	float b=sin(p.x*26.0+p.y*7.0-TIME*1.25);
	float c=sin(p.y*31.0-TIME*4.0+p.x*9.0);
	float foam=smoothstep(0.79,1.0,abs(p.x)/0.6475)*(0.35+0.65*smoothstep(-0.25,0.9,c));
	ALBEDO=mix(mix(vec3(0.025,0.13,0.16),vec3(0.11,0.31,0.28),0.5+a*0.22+b*0.16),vec3(0.54,0.69,0.65),foam*0.6);
	ROUGHNESS=0.19+foam*0.4;
	METALLIC=0.14;
	SPECULAR=0.63;
	NORMAL_MAP=vec3(0.5+b*0.11,0.5+a*0.10,1.0);
	NORMAL_MAP_DEPTH=0.65;
}
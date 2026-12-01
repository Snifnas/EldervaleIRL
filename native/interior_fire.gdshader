shader_type spatial;
render_mode cull_disabled, unshaded;
uniform bool animate=true;
varying vec3 world_pos;
void vertex(){
	float t=animate?TIME:0.0;
	float y=clamp(UV.y,0.0,1.0);
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float phase=wp.x*8.0+wp.z*5.0;
	VERTEX.x+=sin(t*8.0+phase+y*5.0)*0.025*y;
	VERTEX.z+=cos(t*6.0+phase+y*4.0)*0.021*y;
	world_pos=wp;
}
void fragment(){
	float t=animate?TIME:0.0;
	float f=clamp(UV.y+0.13*sin(world_pos.x*34.0+t*9.0),0.0,1.0);
	vec3 heat=mix(vec3(1.0,0.25,0.025),vec3(1.0,0.81,0.30),smoothstep(0.05,0.8,f));
	float pulse=0.85+0.15*sin(t*7.0+world_pos.x*9.0);
	ALBEDO=heat*pulse;
	EMISSION=heat*0.65*pulse;
}

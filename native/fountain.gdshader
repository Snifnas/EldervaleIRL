shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float r=length(UV-vec2(0.5));
	float rip=sin(r*65.0-TIME*4.0);
	float rings=pow(max(0.0,sin(r*39.0-TIME*3.1)),12.0);
	ALBEDO=vec3(0.12,0.32,0.32)+vec3(0.78,0.94,1.0)*(0.018*rip+0.062*rings);
	ROUGHNESS=0.22;
	METALLIC=0.12;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0,0.7,0.25,1.0);
uniform float strength = 0.0;
uniform float phase = 0.0;
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float center = exp(-x*x*15.0);
	float veil = exp(-x*x*3.0);
	float taper = smoothstep(0.0,0.12,y)*(1.0-smoothstep(0.58,1.0,y));
	float strands = pow(max(0.0,cos(x*18.0+y*9.0-phase*2.7)),6.0);
	float shimmer = 0.65 + 0.35*sin(y*25.0-phase*3.2);
	ALBEDO = tint.rgb*1.4;
	EMISSION = tint.rgb*1.2;
	ALPHA = clamp((center*0.17+veil*0.07+strands*veil*0.11*shimmer)*taper*strength,0.0,0.55);
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 warning_color : source_color = vec4(1.0,0.29,0.12,1.0);
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform bool reduced_motion = false;
uniform int motif = 0;
uniform int phase = 1;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float edge = smoothstep(0.91,0.945,r)*(1.0-smoothstep(0.975,1.0,r));
	float interior = (1.0-smoothstep(0.91,0.96,r))*0.10;
	float angle = (atan(p.y,p.x)+3.14159265)/6.2831853;
	float charge = 1.0-smoothstep(progress,progress+0.015,angle);
	float tick = smoothstep(0.91,0.98,cos(angle*75.39822));
	float inner = smoothstep(0.83,0.86,r)*(1.0-smoothstep(0.89,0.92,r));
	float warning = reduced_motion ? 0.0 : inner*charge*0.72;
	ALBEDO = mix(warning_color.rgb,vec3(1.0,0.84,0.55),charge*edge*0.65);
	// The outer ring always indicates the true circular damage radius.
	float safe_mask = 1.0-smoothstep(0.89,0.94,r);
	float glyph = 0.0;
	if (motif == 1) {
		glyph = (1.0-smoothstep(0.018,0.032,min(abs(p.x),abs(p.y))))*smoothstep(0.18,0.34,r);
		glyph += (1.0-smoothstep(0.015,0.035,abs(r-0.44)));
	} else if (motif == 2) {
		glyph = smoothstep(0.92,0.99,cos(angle*25.13274))*smoothstep(0.32,0.68,r);
	} else if (motif == 3) {
		glyph = smoothstep(0.70,0.92,sin(p.x*24.0+sin(p.y*8.0))*sin(p.y*24.0))*0.65;
	} else if (motif == 4) {
		glyph = (1.0-smoothstep(0.025,0.060,abs(r-0.34)))+(1.0-smoothstep(0.025,0.060,abs(r-0.62)));
	} else if (motif == 5) {
		glyph = smoothstep(0.93,0.99,cos(angle*37.69911))*smoothstep(0.25,0.50,r);
	}
	float urgency = mix(0.23,0.42,progress)* (phase > 1 ? 1.12 : 1.0);
	ALPHA = clamp(interior+edge*0.80+inner*tick*0.18+warning+glyph*safe_mask*urgency,0.0,0.95);
}

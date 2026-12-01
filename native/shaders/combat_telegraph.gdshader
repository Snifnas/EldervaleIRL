shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 warning_color : source_color = vec4(1.0,0.29,0.12,1.0);
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform bool reduced_motion = false;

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
	ALPHA = clamp(interior+edge*0.80+inner*tick*0.18+warning,0.0,0.95);
}

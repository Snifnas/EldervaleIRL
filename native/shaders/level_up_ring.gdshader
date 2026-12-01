shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.65, 0.19, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.0;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float marks_count = 24.0;
uniform float ornament = 0.0;

float bell(float x) { return exp(-x * x); }

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float rim = bell((r - 0.76) / 0.024);
	float halo = bell((r - 0.76) / 0.12);
	float inner = bell((r - 0.59) / 0.015);
	float marks = pow(max(0.0, cos(angle * marks_count)), 9.0);
	float engraving = marks * bell((r - 0.67) / 0.045);
	float wave = bell((r - mix(0.18, 0.91, phase)) / 0.085);
	float crest = bell((r - 0.46) / 0.021) * pow(max(0.0, cos(angle * marks_count * 0.5)), 5.0);
	float a = (rim * 0.70 + halo * 0.19 + inner * 0.30 + engraving * 0.40 + wave * 0.15 + crest * ornament * 0.14);
	a *= (1.0 - smoothstep(0.92, 1.0, r)) * strength;
	ALBEDO = tint.rgb * 1.5;
	EMISSION = tint.rgb * 1.1;
	ALPHA = clamp(a, 0.0, 0.9);
}

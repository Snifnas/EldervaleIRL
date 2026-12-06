shader_type canvas_item;
render_mode unshaded;
// One transient paper sweep. Hidden outside the finite page-turn tween.
uniform float turn : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float edge = 1.16 - 1.32 * turn + 0.09 * sin(UV.y * 3.14159265);
	float dist = UV.x - edge;
	float strip = (1.0 - smoothstep(0.08, 0.17, abs(dist)));
	float fold = exp(-abs(dist) * 24.0);
	float envelope = smoothstep(0.0, 0.08, turn) * (1.0 - smoothstep(0.90, 1.0, turn));
	vec3 paper = mix(vec3(0.58, 0.43, 0.26), vec3(0.99, 0.94, 0.78), smoothstep(-0.15, 0.09, dist));
	COLOR = vec4(paper, clamp((strip * 0.88 + fold * 0.12) * envelope, 0.0, 1.0));
}

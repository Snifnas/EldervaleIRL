shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/tree_leaf_colour.gdshaderinc"

global uniform vec2 tree_canopy_wind;
uniform sampler2D leaf_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 leaf_tint : source_color = vec4(1.0);
uniform float alpha_cutoff = 0.0;
uniform float height = 1.0;
uniform float base_y = 0.0;
varying float patch_tone;
varying vec3 seasonal_rest;
varying float tree_seed;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float scale_y = length(MODEL_MATRIX[1].xyz);
	float crown_height = max(0.01, height * scale_y);
	float weight = smoothstep(0.06, 0.92, (VERTEX.y-origin.y-base_y*scale_y)/crown_height);
	vec3 offset = (VERTEX-origin) / crown_height;
	seasonal_rest=offset;
	tree_seed=0.5;
	if(tree_season_state.x>0.001||tree_season_state.y<0.9999)tree_seed=seasonal_tree_seed(origin.xz);
	float phase = dot(origin.xz, vec2(0.31, 0.17));
	float gust = sin(TIME * 1.65 + phase + offset.y * 1.3);
	float twig = sin(TIME * 3.8 + phase + dot(offset, vec3(5.1, 3.4, 6.7)));
	patch_tone = clamp(0.5 + dot(offset, vec3(0.7, 0.35, -0.5)), 0.0, 1.0);
	float amplitude = min(crown_height, 7.0) * weight;
	VERTEX.xz += tree_canopy_wind * amplitude * (0.023 * gust + 0.008 * twig);
	VERTEX.y += length(tree_canopy_wind) * amplitude * 0.005 * twig;
}

void fragment() {
	if(tree_season_state.y<0.9999 && seasonal_rank(seasonal_rest,tree_seed)>seasonal_keep(tree_seed,tree_season_state.y))discard;
	vec4 texel = texture(leaf_texture, UV);
	if (texel.a < alpha_cutoff) { discard; }
	ALBEDO = tree_leaf_colour(texel.rgb * leaf_tint.rgb, patch_tone);
	if(tree_season_state.x>0.001)ALBEDO=seasonal_pigment(ALBEDO,tree_seed,patch_tone,OUTPUT_IS_SRGB);
	ROUGHNESS = 0.86;
	SPECULAR = 0.24;
	BACKLIGHT = ALBEDO * 0.18;
}

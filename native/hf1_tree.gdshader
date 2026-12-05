shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/tree_leaf_colour.gdshaderinc"
uniform sampler2D diffuse_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool leaves=false;
uniform bool plant=false;
uniform float base_y=0.0;
varying vec3 world_normal;
uniform vec2 wind_vector=vec2(0.35,0.12);
uniform float motion_scale=1.0;
uniform float wetness=0.0;
uniform float snow_cover=0.0;
uniform float tree_height=4.0;
varying float height_fraction;
varying float variation;
varying vec3 rest_p;
uniform bool deciduous=false;
varying float tree_seed;
void vertex(){
 rest_p=VERTEX;
 height_fraction=clamp((VERTEX.y-base_y)/max(tree_height,0.1),0.0,1.0);
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 vec3 origin=MODEL_MATRIX[3].xyz;
 variation=fract(sin(dot(origin.xz,vec2(12.9898,78.233)))*43758.5453);
 tree_seed=variation;
 float t=TIME*motion_scale;
 float sway=sin(t*0.9+origin.x*0.23+origin.z*0.13)*0.68+sin(t*1.7+variation*6.28)*0.32;
 vec3 breeze=inverse(mat3(MODEL_MATRIX))*vec3(wind_vector.x,0.0,wind_vector.y);
 VERTEX+=breeze*sway*height_fraction*height_fraction*(plant?0.022:0.045)*motion_scale;
 if(leaves)VERTEX+=breeze*sin(t*2.7+rest_p.x*4.0+rest_p.z*3.1)*height_fraction*0.012*motion_scale;
}
void fragment(){
 if(leaves&&deciduous&&tree_season_state.y<0.9999&&seasonal_rank(rest_p/max(tree_height,0.1),tree_seed)>seasonal_keep(tree_seed,tree_season_state.y))discard;
 vec4 texel=texture(diffuse_tex,UV);
 if(leaves&&texel.a<0.45)discard;
 vec3 base=(leaves && !plant)?tree_leaf_colour(texel.rgb,variation):texel.rgb;
 if(leaves&&deciduous&&tree_season_state.x>0.001)base=seasonal_pigment(base,tree_seed,variation,OUTPUT_IS_SRGB);
 ALBEDO=base*mix(0.87,1.09,variation)*(1.0-wetness*0.17);
 float snow=smoothstep(0.24,0.82,max(normalize(world_normal).y,0.0))*snow_cover*(leaves?0.48:0.20);
 ALBEDO=mix(ALBEDO,vec3(0.76,0.83,0.88),snow);
 ROUGHNESS=mix(leaves?0.79:0.88,0.53,wetness*0.6);
 SPECULAR=leaves?0.31:0.24;
 AO=mix(0.78,1.0,height_fraction);
 if(leaves)BACKLIGHT=ALBEDO*0.28;
}

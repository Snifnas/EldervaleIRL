shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float seasonal_dryness=0.0;
uniform float snow_cover=0.0;
uniform float wetness=0.0;
varying float upness;
void vertex(){upness=abs(NORMAL.y);}
void fragment(){
 vec3 turf=COLOR.rgb;
 turf=mix(turf,turf*vec3(1.13,0.93,0.76),seasonal_dryness*0.32);
 turf*=1.0-wetness*0.22;
 ALBEDO=mix(turf,vec3(0.75,0.82,0.85),snow_cover*0.74*smoothstep(0.3,0.9,upness));
 ROUGHNESS=0.92;
 SPECULAR=0.08;
}

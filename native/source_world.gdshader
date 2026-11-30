shader_type spatial;
render_mode cull_disabled;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){float noise=hash(floor(world_p.xz*22.0+world_p.y*17.0));ALBEDO=COLOR.rgb*(0.89+noise*0.17);ROUGHNESS=0.91;}
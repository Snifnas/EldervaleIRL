shader_type spatial;
render_mode cull_disabled;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);vec2 u=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);}
void fragment(){vec2 p=world_p.xz;float detail=n(p*9.0)*0.45+n(p*24.0)*0.25+n(p*1.7)*0.30;ALBEDO=COLOR.rgb*(0.78+detail*0.38);ROUGHNESS=0.94;}
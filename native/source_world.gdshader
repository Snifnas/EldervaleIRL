shader_type spatial;
render_mode cull_disabled;
uniform float wetness=0.0;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec3 weights=pow(abs(world_n),vec3(4.0));weights/=max(dot(weights,vec3(1.0)),0.001);
 float coarse=dot(weights,vec3(n(world_p.yz*2.7),n(world_p.xz*2.7),n(world_p.xy*2.7)));
 float fine=dot(weights,vec3(n(world_p.yz*28.0),n(world_p.xz*28.0),n(world_p.xy*28.0)));
 float speck=n(world_p.xz*65.0+world_p.y*31.0);
 float detail=0.86+coarse*0.18+fine*0.13+speck*0.055;
 ALBEDO=COLOR.rgb*detail*(1.0-wetness*0.17);
 ROUGHNESS=mix(0.91,0.50,wetness);
 SPECULAR=0.30+wetness*0.25;
}
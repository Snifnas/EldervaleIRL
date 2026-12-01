shader_type spatial;
uniform bool animate=true;
varying vec3 local_p;
void vertex(){local_p=VERTEX;}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
void fragment(){
 vec3 p=local_p*15.0;
 vec3 i=floor(p),q=fract(p);
 float crack=1.0-smoothstep(0.04,0.13,min(min(min(q.x,1.0-q.x),min(q.y,1.0-q.y)),min(q.z,1.0-q.z)));
 float hot=crack*smoothstep(0.22,0.8,hash(i));
 float t=animate?TIME:0.0;
 float pulse=0.72+0.20*sin(t*1.8+hash(i)*6.28);
 ALBEDO=mix(vec3(0.045,0.027,0.02),vec3(0.31,0.075,0.018),hot);
 EMISSION=vec3(1.0,0.14,0.015)*hot*pulse;
 ROUGHNESS=0.95;
}

shader_type spatial;
uniform bool animate=true;
varying vec3 local_p;
void vertex(){local_p=VERTEX;}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
void fragment(){
 vec3 p=local_p*19.0;
 vec3 i=floor(p),q=fract(p);
 float first=10.0,second=10.0;
 for(int x=-1;x<=1;x++){for(int z=-1;z<=1;z++){
  vec3 cell=i+vec3(float(x),0.0,float(z));
  vec2 seed=vec2(hash(cell),hash(cell+17.0));
  float d=length(vec2(float(x),float(z))+0.18+seed*0.64-q.xz);
  if(d<first){second=first;first=d;}else if(d<second){second=d;}
 }}
 float crack=1.0-smoothstep(0.015,0.115,second-first);
 float hot=crack*smoothstep(0.20,0.78,hash(i));
 float t=animate?TIME:0.0;
 float pulse=0.72+0.20*sin(t*1.8+hash(i)*6.28);
 ALBEDO=mix(vec3(0.045,0.027,0.02),vec3(0.31,0.075,0.018),hot);
 EMISSION=vec3(1.0,0.19,0.025)*hot*pulse*0.85;
 ROUGHNESS=0.95;
}

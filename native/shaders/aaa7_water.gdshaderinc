// Forward+ reverse-Z optical helpers; only the premium shaders use depth.
float water_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float water_noise(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(water_hash(i),water_hash(i+vec2(1,0)),f.x),mix(water_hash(i+vec2(0,1)),water_hash(i+vec2(1,1)),f.x),f.y);
}
float water_depth(vec2 uv,float depth,mat4 inverse_projection){
 vec4 p=inverse_projection*vec4(uv*2.0-1.0,depth,1.0);
 return -p.z/max(p.w,0.000001);
}
float water_fresnel(vec3 normal,vec3 view){
 return 0.0204+0.9796*pow(1.0-clamp(dot(normal,view),0.0,1.0),5.0);
}
vec2 water_wave(vec2 p,vec2 direction,float k,float speed,float amplitude,float t){
 return direction*cos(dot(p,direction)*k-speed*t)*k*amplitude;
}
vec2 water_rain(vec2 p,float t,float rain){
 vec2 grid=p*2.8;
 vec2 id=floor(grid);
 vec2 center=vec2(0.25+0.5*water_hash(id),0.25+0.5*water_hash(id+17.0));
 vec2 q=fract(grid)-center;
 float age=fract(t*0.92+water_hash(id+4.0));
 float distance=length(q);
 float r=distance-age*0.48;
 float packet=exp(-r*r*175.0)*sin(r*70.0)*(1.0-age)*(1.0-age);
 return q/max(distance,0.02)*packet*rain*0.13;
}
vec3 water_transmission(vec3 bottom,float length_m,vec3 absorption,vec3 body){
 vec3 tr=exp(-max(length_m,0.0)*absorption);
 return bottom*tr+body*(1.0-tr);
}
// Bounded, approximate screen-space reflection against opaque geometry.
// Use sky fallback for off-screen, occluded or below-water hits.
vec4 water_reflection(sampler2D scene,sampler2D depth_map,vec3 origin,vec3 ray,mat4 projection,mat4 inv_projection,mat4 inv_view,float surface_y,float detail){
 float confidence=0.0;
 vec3 result=vec3(0.0);
 float previous_gap=-0.08;
 for(int i=0;i<12;i++){
  if(i>=int(mix(5.0,12.0,detail)))break;
  float t=0.13+float(i)*0.20+float(i*i)*0.035;
  vec3 point=origin+ray*t;
  if(point.z>=-0.05)break;
  vec4 clip=projection*vec4(point,1.0);
  vec2 uv=clip.xy/clip.w*0.5+0.5;
  if(any(lessThan(uv,vec2(0.015)))||any(greaterThan(uv,vec2(0.985))))break;
  float raw=textureLod(depth_map,uv,0.0).r;
  if(raw<0.00001){previous_gap=-1.0;continue;}
  float depth=water_depth(uv,raw,inv_projection);
  float gap=-point.z-depth;
  if(gap>=0.0&&previous_gap<0.0&&gap<0.30+0.09*t){
   vec4 hit=inv_projection*vec4(uv*2.0-1.0,raw,1.0);
   vec3 world=(inv_view*vec4(hit.xyz/max(hit.w,0.000001),1.0)).xyz;
   if(world.y>surface_y+0.035){
    float edge=min(min(uv.x,uv.y),min(1.0-uv.x,1.0-uv.y));
    confidence=smoothstep(0.02,0.12,edge)*(1.0-smoothstep(2.0,6.4,t))*0.78;
    result=textureLod(scene,uv,0.0).rgb;
   }
   break;
  }
  previous_gap=gap;
 }
 return vec4(result,confidence);
}

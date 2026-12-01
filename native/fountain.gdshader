shader_type spatial;
render_mode cull_back;
uniform float clock=0.0;
uniform float motion=1.0;
uniform float daylight=1.0;
instance uniform float basin_radius=1.0;
varying vec3 pool_p;
void vertex(){pool_p=VERTEX;}
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec2 wave(vec2 p,vec2 d,float k,float speed,float t){return d*cos(dot(p,d)*k-t*speed)*k;}
void fragment(){
 vec2 p=pool_p.xz;
 float t=clock*motion;
 float r=length(p);
 float radius=max(basin_radius,0.1);
 float shallow=smoothstep(radius*0.65,radius,r);
 vec2 grad=wave(p,vec2(0.88,0.48),19.0,2.1,t)*0.0016;
 grad+=wave(p,vec2(-0.41,0.91),32.0,3.8,t)*0.0007;
 grad+=wave(p,vec2(0.25,-0.97),51.0,5.1,t)*0.00035;
 for(int i=0;i<6;i++){
  float a=float(i)*TAU/6.0;
  vec2 q=p-vec2(cos(a),sin(a))*min(radius*0.78,0.43);
  float d=length(q);
  grad+=q/max(d,0.02)*cos(d*42.0-t*6.4+float(i)*1.3)*0.048*exp(-d*3.1);
 }
 vec3 water_normal=normalize(vec3(-grad.x,1.0,-grad.y));
 NORMAL=normalize((MODELVIEW_MATRIX*vec4(water_normal,0.0)).xyz);
 float fresnel=0.02+0.98*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),5.0);
 float stone=0.5+0.5*sin(p.x*17.0+sin(p.y*23.0))*cos(p.y*16.0);
 vec3 depth=mix(vec3(0.038,0.079,0.067),vec3(0.18,0.20,0.15),shallow);
 ALBEDO=depth*(0.91+stone*0.18);
 ROUGHNESS=0.11+0.12*shallow;
 METALLIC=0.0;
 SPECULAR=0.5;
 EMISSION=vec3(0.035,0.055,0.066)*fresnel*daylight;
}

shader_type sky;
uniform vec3 zenith : source_color=vec3(0.20,0.42,0.64);
uniform vec3 horizon : source_color=vec3(0.69,0.78,0.77);
uniform vec3 cloud_tint : source_color=vec3(0.93,0.94,0.91);
uniform float daylight=1.0;
uniform float coverage=0.38;
uniform float motion=0.0;
uniform vec2 wind=vec2(0.35,0.12);
uniform float gold=0.0;
uniform float cloud_detail=0.72;
uniform vec3 sun_dir=vec3(0.4,0.6,-0.5);
uniform vec3 moon_dir=vec3(0.35,0.65,-0.5);
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){
 float v=0.0,a=0.55;
 for(int i=0;i<4;i++){v+=a*n(p);p=mat2(vec2(1.7,1.1),vec2(-1.1,1.7))*p;a*=0.48;}
 return v;
}
float cloud_density(vec2 p,float edge){
 float warp=fbm(p*0.48);
 float body=fbm(p+vec2(warp,-warp)*0.52);
 return smoothstep(edge-0.045,edge+0.14,body);
}
void sky(){
 vec3 ray=normalize(EYEDIR);
 float alt=max(ray.y,0.0);
 float night=1.0-smoothstep(0.17,0.52,daylight);
 vec3 c=mix(horizon,zenith,pow(alt,0.54));
 float sun_dot=max(dot(normalize(sun_dir),ray),0.0);
 float sun_visibility=smoothstep(-0.08,0.08,sun_dir.y)*daylight;
 float aureole=pow(sun_dot,12.0)*0.10+pow(sun_dot,45.0)*0.25;
 c+=vec3(1.0,0.62,0.31)*aureole*sun_visibility*(0.55+gold*0.8);
 if(!AT_CUBEMAP_PASS){
  float disk=smoothstep(0.99965,0.99993,sun_dot);
  c+=vec3(1.0,0.89,0.65)*disk*5.0*sun_visibility;
 }
 float moon_dot=max(dot(normalize(moon_dir),ray),0.0);
 c+=vec3(0.16,0.24,0.40)*pow(moon_dot,34.0)*night*0.28;
 if(!AT_CUBEMAP_PASS){
  float disk=smoothstep(0.99947,0.99984,moon_dot);
  vec2 lunar=ray.xz-moon_dir.xz;
  float craters=0.68+0.32*fbm(lunar*110.0+vec2(9.0,4.0));
  c+=vec3(0.78,0.86,1.0)*disk*craters*night*1.9;
  if(ray.y>0.01){
   vec2 stars=ray.xz/(1.0+alt)*530.0;
   float star=step(0.9977,h(floor(stars)))*(1.0-smoothstep(0.055,0.22,length(fract(stars)-0.5)));
   c+=mix(vec3(0.60,0.76,1.0),vec3(1.0,0.88,0.72),h(floor(stars)+31.0))*star*night*0.74*smoothstep(0.01,0.18,alt);
  }
 }
 if(ray.y>0.012){
  // Sample a vertically thick cloud deck along the view ray, not flat cards.
  float steps=AT_CUBEMAP_PASS ? 4.0 : (cloud_detail>0.7 ? 10.0 : 6.0);
  float travel=1.0/max(alt,0.12);
  float transmission=1.0;
  vec3 scatter=vec3(0.0);
  vec2 light_dir=normalize(sun_dir.xz+vec2(0.001));
  for(int i=0;i<10;i++){
   if(float(i)>=steps) break;
   float layer=(float(i)+0.5)/steps;
   vec2 p=ray.xz*travel*(1.5+layer*0.68)+wind*motion*0.016;
   p+=vec2(layer*0.64,-layer*0.45);
   float shape=fbm(p*1.35+vec2(fbm(p*0.52),fbm(p*0.52+9.0))*0.65);
   float detail=fbm(p*3.1+vec2(layer*1.6,layer*2.5));
   float density=smoothstep(0.70-coverage*0.39,0.83-coverage*0.36,shape+(detail-0.5)*0.22);
   density*=smoothstep(0.0,0.23,layer)*(1.0-smoothstep(0.68,1.0,layer));
   float shade=fbm((p+light_dir*0.22)*1.35);
   float relief=clamp(0.72+(shape-shade)*2.4,0.28,1.0);
   vec3 tint=cloud_tint*mix(0.38,1.12,relief)*mix(vec3(1.0),vec3(1.22,0.78,0.58),gold*0.54);
   float opacity=1.0-exp(-density*travel*0.65);
   scatter+=transmission*opacity*tint;
   transmission*=1.0-opacity;
  }
  float horizon_fade=smoothstep(0.015,0.22,alt);
  c=mix(c,c*transmission+scatter,horizon_fade);
 }
 COLOR=max(c,vec3(0.0));
}

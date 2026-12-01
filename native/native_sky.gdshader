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
uniform bool has_cloud_volume=false;
uniform sampler3D cloud_volume : filter_linear, repeat_enable;
uniform sampler2D cloud_plate : filter_linear_mipmap, repeat_enable;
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
float shell_distance(float altitude,float y){
 // Curved shell approximation, keeping a finite path at the horizon.
 float r=100.0;
 return sqrt(max(0.0,r*r*y*y+2.0*r*altitude+altitude*altitude))-r*y;
}
float volume_density(vec3 point,float layer){
 vec3 p=point*0.14+vec3(wind.x,0.0,wind.y)*motion*0.0019;
 vec3 v=textureLod(cloud_volume,p,0.0).rgb;
 vec3 detail=textureLod(cloud_volume,p*2.19+vec3(v.b*0.12,0.04,-v.b*0.12),0.0).rgb;
 float body=v.r+(detail.g-0.5)*0.19;
 float threshold=mix(0.74,0.31,coverage);
 float profile=smoothstep(0.0,0.22,layer)*(1.0-smoothstep(0.60,1.0,layer));
 return smoothstep(threshold,threshold+0.20,body)*profile;
}
vec4 clouds(vec3 ray){
 float near_t=shell_distance(1.65,ray.y);
 float far_t=shell_distance(3.55,ray.y);
 int count=AT_CUBEMAP_PASS?4:(cloud_detail>0.9?12:cloud_detail>0.5?8:4);
 float step_length=(far_t-near_t)/float(count);
 float trans=1.0;
 vec3 scatter=vec3(0.0);
 vec3 light=normalize(sun_dir);
 float phase=pow(max(dot(ray,light),0.0),7.0);
 for(int i=0;i<12;i++){
  if(i>=count||trans<0.015)break;
  float t=near_t+(float(i)+0.5)*step_length;
  vec3 p=ray*t;
  float layer=(float(i)+0.5)/float(count);
  float den=volume_density(p,layer);
  if(den>0.005){
   float next=volume_density(p+light*0.42,clamp(layer+light.y*0.21,0.0,1.0));
   float shadow=exp(-next*2.1-den*0.85);
   float rim=phase*(1.0-den)*0.24;
   vec3 tint=cloud_tint*(0.39+shadow*0.72+rim)*mix(vec3(1.0),vec3(1.20,0.79,0.55),gold*0.54*shadow);
   float alpha=1.0-exp(-den*step_length*1.35);
   scatter+=trans*alpha*tint;
   trans*=1.0-alpha;
  }
 }
 return vec4(scatter,1.0-trans);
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
 if(ray.y>0.001){
  // Fixed azimuth: weather does not revolve around the sun.
  float azimuth=atan(ray.z,ray.x);
  vec2 uv=vec2(azimuth/TAU+0.595+wind.x*motion*0.00006,clamp(1.0-asin(clamp(alt,0.0,1.0))*2.0/PI,0.002,0.998));
  vec2 plate=texture(cloud_plate,uv).rg;
  float photo_mask=smoothstep(0.27+(1.0-coverage)*0.35,0.90,plate.r)*smoothstep(0.0,0.075,alt)*mix(0.25,0.72,coverage);
  vec3 photo_shadow=cloud_tint*mix(0.39,0.58,daylight);
  vec3 photo_light=cloud_tint*mix(0.84,1.18,daylight)*mix(vec3(1.0),vec3(1.24,0.84,0.64),gold*0.62);
  vec3 photo_cloud=mix(photo_shadow,photo_light,smoothstep(0.08,0.88,plate.g));
  if(has_cloud_volume&&cloud_detail>0.5){
   vec4 volume=clouds(ray);
   float haze=smoothstep(0.005,0.19,alt);
   vec3 clouded=c*(1.0-volume.a)+volume.rgb;
   c=mix(c,clouded,haze);
   // Distant photo only fills thin horizon haze, not a second cloud deck.
   c=mix(c,photo_cloud,photo_mask*(1.0-haze)*0.42);
  }else{
   c=mix(c,photo_cloud,photo_mask);
  }
 }
 // Approximate Rayleigh/Mie horizon scattering, bounded at twilight.
 float air_mass=1.0/max(0.10,alt+0.10);
 float haze=1.0-exp(-air_mass*0.065);
 vec3 air_tint=mix(horizon,vec3(0.74,0.39,0.19),gold*sun_dot*0.32);
 c=mix(c,air_tint,haze*0.36*daylight);
 COLOR=max(c,vec3(0.0));
}

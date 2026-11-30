shader_type sky;
uniform vec3 zenith : source_color = vec3(0.20,0.42,0.64);
uniform vec3 horizon : source_color = vec3(0.69,0.78,0.77);
uniform vec3 cloud_tint : source_color = vec3(0.93,0.94,0.91);
uniform float daylight = 1.0;
uniform float coverage = 0.38;
uniform float motion = 0.0;
uniform vec2 wind=vec2(0.35,0.12);
uniform float gold=0.0;
uniform vec3 sun_dir = vec3(0.4,0.6,-0.5);
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float v=0.0,a=0.54;for(int i=0;i<5;i++){v+=a*n(p);p=mat2(vec2(1.7,1.1),vec2(-1.1,1.7))*p;a*=0.48;}return v;}
void sky(){
 float alt=max(EYEDIR.y,0.0);
 vec3 c=mix(horizon,zenith,pow(alt,0.55));
 float disk=max(dot(normalize(sun_dir),EYEDIR),0.0);
 c+=vec3(1.0,0.67,0.33)*pow(disk,36.0)*0.27*daylight;
 c+=vec3(1.0,0.88,0.63)*pow(disk,1300.0)*1.8*daylight;
 if(EYEDIR.y>0.015){
  vec2 p=EYEDIR.xz/(EYEDIR.y+0.29)*2.1+wind*motion*0.016;
  float q=fbm(p+vec2(fbm(p*0.5),fbm(p*0.5+17.0))*0.45),edge=0.74-coverage*0.43;
  float cloud=smoothstep(edge,edge+0.14,q)*smoothstep(0.015,0.17,alt);
  float shade=fbm(p+vec2(-0.15,0.12));
  float rim=clamp((q-fbm(p+normalize(sun_dir.xz+vec2(0.001))*0.19))*3.5+0.5,0.0,1.0);
  vec3 lit=cloud_tint*mix(0.48,1.19,smoothstep(0.2,0.72,shade))*mix(vec3(1.0),vec3(1.18,0.78,0.55),gold*0.55);
  c=mix(c,lit+rim*daylight*0.13,cloud*0.94);
  vec2 stars=EYEDIR.xz/(1.0+alt)*480.0;
  float star=step(0.998,h(floor(stars)))*(1.0-smoothstep(0.04,0.22,length(fract(stars)-0.5)));
  c+=vec3(0.63,0.76,1.0)*star*(1.0-daylight)*(1.0-cloud)*0.7;
 }
 COLOR=c;
}

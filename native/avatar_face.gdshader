shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int kind=1;
uniform vec3 skin_tint : source_color=vec3(0.784,0.612,0.471);
uniform vec3 hair_tint : source_color=vec3(0.286,0.208,0.173);
uniform vec3 warm : source_color=vec3(0.667,0.451,0.365);
uniform vec3 shade : source_color=vec3(0.537,0.388,0.306);
uniform vec3 sclera : source_color=vec3(0.914,0.867,0.816);
uniform vec3 iris : source_color=vec3(0.4,0.314,0.22);
uniform vec3 pupil : source_color=vec3(0.129,0.11,0.098);
uniform vec4 face_shape=vec4(1.0);
uniform float hair_volume=1.0;
uniform float age=0.32;
uniform float seed=0.0;
uniform float freckles=0.1;
uniform float stubble=0.0;
uniform float blink=0.0;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
varying vec3 local_p;
void vertex(){
 local_p=VERTEX;
 if(VERTEX.y>=1.53){
  float jaw=max(0.0,1.0-abs(VERTEX.y-1.59)/0.12);
  float nose=exp(-(pow(abs(VERTEX.x/0.043),2.0)+pow(abs((VERTEX.y-1.68)/0.045),2.0)))*clamp((VERTEX.z-0.05)*20.0,0.0,1.0);
  VERTEX.x*=face_shape.x*(1.0+(face_shape.z-1.0)*jaw);
  VERTEX.z=VERTEX.z*face_shape.y+(face_shape.w-1.0)*0.07*nose;
  if(kind==3 && VERTEX.y>1.72) VERTEX.y=1.72+(VERTEX.y-1.72)*hair_volume;
 }
}
void fragment(){
 vec3 p=local_p;
 METALLIC=0.0;
 SPECULAR=0.32;
 if(kind==2){
  float radius=length(vec2(abs(p.x)-0.028,(p.y-1.699)*1.12));
  float iris_mask=(1.0-smoothstep(0.009,0.012,radius))*smoothstep(0.066,0.071,p.z);
  float pupil_mask=(1.0-smoothstep(0.0045,0.0065,radius))*smoothstep(0.069,0.073,p.z);
  float limbal=(1.0-smoothstep(0.0105,0.0125,radius))*smoothstep(0.008,0.0105,radius);
  float iris_detail=noise21(vec2(atan(p.y-1.699,abs(p.x)-0.028)*18.0,radius*1200.0));
  vec3 eye=mix(sclera*0.94,mix(iris*(0.78+iris_detail*0.38),pupil,limbal*0.55),iris_mask);
  eye=mix(eye,pupil,pupil_mask);
  // Eyelid tint masks the eye briefly without shrinking or exposing the socket.
  ALBEDO=mix(eye,skin_tint,blink);
  ROUGHNESS=mix(0.23,0.67,blink);
  SPECULAR=mix(0.55,0.27,blink);
 }else if(kind==3){
  float strand=noise21(vec2(p.x*380.0+p.z*170.0,p.y*38.0));
  float broad=noise21(p.xz*48.0+seed*17.0);
  ALBEDO=hair_tint*(0.70+strand*0.37+broad*0.18);
  ROUGHNESS=0.62+strand*0.18;
  SPECULAR=0.34;
  ANISOTROPY=0.35;
 }else{
  vec3 d=vec3(p.y-1.666,abs(p.x)-0.051,p.z-0.071);
  float blush=exp(-dot(d*d,vec3(1724.14,1818.18,555.56)));
  float under=clamp((1.59-p.y)*12.0,0.0,1.0);
  float front=smoothstep(0.035,0.075,p.z);
  float mottling=noise21(p.xy*185.0+seed*83.0);
  float footprint=max(length(dFdx(p)),length(dFdy(p)));
  float micro_fade=1.0-smoothstep(0.0004,0.0014,footprint);
  float pores=mix(0.5,noise21(p.xy*1600.0+seed*53.0),micro_fade);
  float cheek=front*exp(-pow(abs((p.y-1.67)/0.045),2.0));
  float spots=smoothstep(0.86,0.96,hash21(floor(p.xy*750.0)+seed*91.0))*cheek*freckles*micro_fade;
  float jawmask=front*(1.0-smoothstep(1.59,1.65,p.y));
  float whisker=smoothstep(0.58,0.87,hash21(floor(p.xy*1300.0)+seed*43.0))*jawmask*stubble*micro_fade;
  float lip=front*exp(-pow(abs((p.y-1.625)/0.008),2.0))*exp(-pow(abs(p.x/0.031),2.0));
  vec3 skin=mix(mix(skin_tint,warm,blush*0.30),shade,under*0.12);
  skin*=0.94+0.12*mottling+0.045*(pores-0.5);
  skin=mix(skin,warm,lip*0.32);
  skin=mix(skin,shade,spots*0.42+whisker*0.38);
  ALBEDO=skin;
  ROUGHNESS=clamp(0.58+age*0.09+pores*0.10-blush*0.06,0.48,0.83);
  SSS_STRENGTH=0.12;
 }
}

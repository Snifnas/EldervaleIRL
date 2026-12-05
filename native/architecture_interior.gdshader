shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer=0.0;
uniform float repeat_m=2.0;
uniform vec4 original_tint : source_color=vec4(1.0);
uniform float original_rough=0.8;
uniform int surface_kind=0;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y); }
#include "res://shaders/aaa6_finish.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 p=wp/max(repeat_m,0.1);
 vec3 w=pow(abs(normalize(wn)),vec3(5.0));
 w/=max(dot(w,vec3(1.0)),0.001);
 vec3 a=texture(photo_albedo,vec3(p.zy,layer)).rgb*w.x+texture(photo_albedo,vec3(p.xz,layer)).rgb*w.y+texture(photo_albedo,vec3(p.xy,layer)).rgb*w.z;
 vec4 s=texture(photo_surface,vec3(p.zy,layer))*w.x+texture(photo_surface,vec3(p.xz,layer))*w.y+texture(photo_surface,vec3(p.xy,layer))*w.z;
 vec3 tint=original_tint.rgb;
 vec3 hue=clamp(tint/max(dot(tint,vec3(0.2126,0.7152,0.0722)),0.06),vec3(0.55),vec3(1.45));
 ALBEDO=mix(tint,a*mix(vec3(1.0),hue,0.40),0.66);
 AO=mix(1.0,s.r,0.78);
 AO_LIGHT_AFFECT=0.25;
 ROUGHNESS=mix(original_rough,clamp(s.g,0.08,1.0),0.70);
 METALLIC=surface_kind>0?0.0:s.a*0.85;
 float wear=noise21(wp.xz*1.5+vec2(wp.y*0.7));
 float relief=0.0;
 if(surface_kind==1){
  // Random staggered joints, subtle bevel, worn grain and board-specific dye.
  float row=floor(wp.x/0.165);
  float offset=hash21(vec2(row,7.0))*1.55;
  vec2 board=vec2(wp.x/0.165,(wp.z+offset)/1.55);
  vec2 f=fract(board);
  float edge=min(min(f.x,1.0-f.x)*0.165,min(f.y,1.0-f.y)*1.55);
  float joint=1.0-smoothstep(0.001,0.0035,edge);
  float bevel=smoothstep(0.001,0.007,edge);
  float grain=noise21(wp.xz*vec2(85.0,3.8));
  float tint_board=hash21(floor(board));
  float fine=aaa_aa(wp.xz,85.0);
  ALBEDO*=0.85+0.18*tint_board+0.12*wear+0.045*grain*fine;
  ALBEDO*=1.0-joint*0.42;
  ROUGHNESS=clamp(ROUGHNESS+0.12*(wear-0.5)+joint*0.10,0.38,0.95);
  relief=bevel*0.0013+grain*0.00015*fine;
 }else if(surface_kind==2){
  float grain=noise21(wp.zy*vec2(33.0,4.0)+wp.x*41.0);
  ALBEDO*=0.86+0.21*wear+0.055*grain;
  relief=(grain-0.5)*0.00028;
  ROUGHNESS=clamp(ROUGHNESS+0.08*(wear-0.5),0.38,0.98);
 }else if(surface_kind==3||surface_kind==4){
  float foot_age=1.0-smoothstep(0.08,0.65,wp.y);
  ALBEDO*=1.0-0.10*foot_age*(0.5+wear);
  ROUGHNESS=max(ROUGHNESS,0.72);
  float age_noise=noise21(wp.xy*28.0+wp.z*17.0);
  relief=(age_noise-0.5)*(surface_kind==3?0.0012:0.0005);
 }else if(surface_kind==5){
  float fine=aaa_aa(wp.xz,310.0);
  vec3 weave=sin(wp*vec3(310.0,390.0,355.0));
  float yarn=(weave.x*weave.z*w.y+weave.z*weave.y*w.x+weave.x*weave.y*w.z)*fine;
  ALBEDO*=0.95+0.12*wear+0.055*yarn;
  relief=yarn*0.00010;
  BACKLIGHT=ALBEDO*0.055;
  ROUGHNESS=max(ROUGHNESS,0.75);
 }else if(surface_kind==6){
  float grain=noise21(wp.xy*450.0+wp.z*140.0)*aaa_aa(wp.xy,450.0);
  relief=grain*0.00012;
  ALBEDO*=0.91+wear*0.12+grain*0.04;
 }
 vec3 nx=texture(photo_normal,vec3(p.zy,layer)).rgb*2.0-1.0;
 vec3 ny=texture(photo_normal,vec3(p.xz,layer)).rgb*2.0-1.0;
 vec3 nz=texture(photo_normal,vec3(p.xy,layer)).rgb*2.0-1.0;
 vec3 n=normalize(wn);
 vec3 bend=vec3(0.0,-nx.y,nx.x)*w.x+vec3(ny.x,0.0,-ny.y)*w.y+vec3(nz.x,-nz.y,0.0)*w.z;
 bend-=n*dot(n,bend);
 vec3 bumped=normalize(mat3(VIEW_MATRIX)*normalize(n+bend*0.70));
 if(dot(bumped,NORMAL)<0.0)bumped=-bumped;
 NORMAL=normalize(mix(NORMAL,bumped,0.78));
 NORMAL=aaa_gradient(NORMAL,dFdx(VERTEX),dFdy(VERTEX),dFdx(relief),dFdy(relief));
}

shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/aaa6_finish.gdshaderinc"
uniform bool metal=false;
uniform bool has_photos=false;
uniform bool has_rest=false;
uniform int construction=0; // 0 textile, 1 brigandine, 2 plate, 3 leather, 4 robe
uniform vec4 accent : source_color=vec4(0.65,0.47,0.25,1.0);
uniform float photo_layer=0.0;
uniform float metal_grade=0.5;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_p;
varying vec3 local_n;
void vertex(){local_p=CUSTOM0.xyz;local_n=CUSTOM1.xyz;}
void fragment(){
 vec3 p=local_p;
 vec3 weights=aaa_weights(normalize(local_n+vec3(0.00001)));
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 float fine=has_rest?1.0-smoothstep(0.0007,0.0025,footprint):0.0;
 float medium=has_rest?1.0-smoothstep(0.002,0.012,footprint):0.0;
 float wear=aaa_noise(p.xy*48.0+vec2(p.z*31.0,0.0));
 float brush=(aaa_noise(p.yz*vec2(95.0,12.0))-0.5)*fine;
 float scuff=smoothstep(0.77,0.96,aaa_noise(p.xy*vec2(32.0,9.0)+p.z*17.0))*medium*0.4;
 float weave=sin(p.x*420.0)*sin(p.y*490.0)*fine;
 float grain=aaa_noise(p.xy*510.0+p.z*83.0)*fine;
 float seam=0.0,rivet=0.0,lip=0.0,stitch=0.0;
 float front=smoothstep(0.01,0.075,p.z)*float(has_rest);
 if(construction==1){
  vec2 grid=vec2(p.x*15.0,p.y*19.0);
  grid.x+=0.5*mod(floor(grid.y),2.0);
  vec2 cell=fract(grid)-0.5;
  float border=max(abs(cell.x),abs(cell.y));
  seam=smoothstep(0.43,0.49,border)*medium;
  lip=(1.0-smoothstep(0.37,0.46,border))*medium;
  rivet=(1.0-smoothstep(0.042,0.095,length(cell-vec2(0.0,-0.27))))*medium;
 }else if(construction==2){
  float band=fract((p.y+0.02)*13.0);
  float lower=1.0-smoothstep(1.14,1.31,p.y);
  float leg=1.0-smoothstep(0.83,0.97,p.y);
  seam=aaa_line(band-0.09,0.095)*max(lower,leg)*medium*0.48;
  lip=aaa_line(band-0.18,0.11)*max(lower,leg)*medium*0.48;
  float centre=aaa_line(p.x,0.014)*front*smoothstep(0.96,1.18,p.y);
  lip=max(lip,centre*0.55);
  vec2 cell=vec2(fract(abs(p.x)*12.0+0.15)-0.5,band-0.21);
  rivet=(1.0-smoothstep(0.035,0.08,length(cell)))*front*max(lower,leg)*medium;
 }else{
  float border=abs(p.x)-(0.075+0.012*sin(p.y*10.0));
  seam=aaa_line(border,0.006)*front*medium;
  stitch=aaa_stitch(vec2(border-0.007,p.y))*front;
  if(construction==4){
   float trim=aaa_line(abs(p.x)-0.022,0.008)*front;
   float braid=0.5+0.5*sin(p.y*340.0+sin(p.x*470.0));
   base=mix(base,accent.rgb*(0.78+0.22*braid),trim*0.50);
  }
 }
 float metal_mask=metal?1.0:0.0;
 if(construction==1)metal_mask*=1.0-seam*0.82;
 if(metal){
  ALBEDO=base*(0.83+0.20*wear+0.035*brush+0.10*lip)*(1.0-seam*0.47);
  ALBEDO=mix(ALBEDO,base*1.16,rivet*0.82);
  METALLIC=mix(0.06,0.90,metal_mask);
  ROUGHNESS=clamp(0.34+metal_grade*0.14+wear*0.18+scuff*0.16+seam*0.22-lip*0.07,0.26,0.88);
  SPECULAR=0.45;
 }else{
  ALBEDO=base*(0.95+wear*0.11+weave*0.045+grain*0.07-seam*0.20);
  ALBEDO=mix(ALBEDO,base*1.38,stitch*0.70);
  METALLIC=0.0;
  ROUGHNESS=construction==3?0.65+wear*0.18:0.83+weave*0.04;
  SPECULAR=construction==3?0.38:0.25;
  BACKLIGHT=construction==3?vec3(0.0):ALBEDO*0.075;
 }
 // Preserve actual geometric plate relief; avoid high-frequency procedural
 // normal ridges which shimmer as the animated surface crosses pixels.
 float relief=metal?0.0:(weave*0.00004+grain*0.00005+stitch*0.00015);
 if(has_photos&&has_rest){
  float scale=metal?3.5:construction==3?7.0:10.0;
  vec3 q=p*scale;
  vec3 a=texture(photo_albedo,vec3(q.yz,photo_layer)).rgb*weights.x+texture(photo_albedo,vec3(q.xz,photo_layer)).rgb*weights.y+texture(photo_albedo,vec3(q.xy,photo_layer)).rgb*weights.z;
  vec4 s=texture(photo_surface,vec3(q.yz,photo_layer))*weights.x+texture(photo_surface,vec3(q.xz,photo_layer))*weights.y+texture(photo_surface,vec3(q.xy,photo_layer))*weights.z;
  float tone=clamp(dot(a,vec3(0.2126,0.7152,0.0722))*1.6+0.34,0.52,1.24);
  ALBEDO*=mix(1.0,tone,metal?0.32:0.48);
  ROUGHNESS=mix(ROUGHNESS,clamp(s.g,0.22,0.95),0.28);
  AO=mix(1.0,s.r,0.30);
  relief+=(s.b-0.5)*(metal?0.00004:0.00018)*medium;
 }
 vec3 bumped=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(relief),dFdy(relief));
 NORMAL=normalize(mix(NORMAL,bumped,metal?0.12:0.40));
}

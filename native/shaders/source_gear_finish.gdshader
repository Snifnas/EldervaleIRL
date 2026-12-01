shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/aaa6_finish.gdshaderinc"
uniform vec4 dye_tint : source_color=vec4(1.0);
uniform bool has_photos=false;
uniform bool metal=false;
uniform bool fabric=false;
uniform bool crystal=false;
uniform bool warm_metal=false;
uniform float metal_grade=0.45;
uniform float layer=0.0;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 item_p;
varying vec3 item_n;
void vertex(){item_p=VERTEX;item_n=NORMAL;}
void fragment(){
 vec3 n=length(item_n)>0.001?normalize(item_n):vec3(0.0,1.0,0.0);
 vec3 weights=aaa_weights(n);
 vec3 original=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)original=mix(original/12.92,pow((original+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),original));
 vec3 base=original*dye_tint.rgb;
 float warm=smoothstep(0.035,0.14,original.r-original.b)*smoothstep(0.015,0.08,original.r-original.g);
 float metallic_mask=metal?1.0-warm*(warm_metal?0.12:0.92):0.0;
 float freq=fabric?430.0:760.0;
 float fine=aaa_aa(item_p.xy,freq);
 float wear=aaa_noise(item_p.xy*46.0+item_p.z*13.0);
 float brush=sin(item_p.y*freq+aaa_noise(item_p.xz*110.0)*2.8)*fine;
 float scratches=pow(max(0.0,sin(item_p.x*210.0+item_p.y*41.0+item_p.z*153.0+wear*2.7)),26.0)*aaa_aa(item_p.xy,210.0);
 float grain=aaa_noise(item_p.xz*260.0+item_p.y*95.0)*fine;
 ALBEDO=base*(0.93+wear*0.14+brush*0.035+scratches*metallic_mask*0.08);
 METALLIC=metallic_mask*0.92;
 ROUGHNESS=mix(fabric?0.84:0.73,clamp(0.29+metal_grade*0.20+wear*0.14+scratches*0.14,0.26,0.82),metallic_mask);
 SPECULAR=mix(0.30,0.48,metallic_mask);
 float relief=mix(grain*0.00012,brush*0.000035+scratches*0.000055,metallic_mask);
 if(has_photos){
  float scale=fabric?9.0:metal?4.0:6.0;
  vec3 p=item_p*scale;
  vec3 a=texture(photo_albedo,vec3(p.yz,layer)).rgb*weights.x+texture(photo_albedo,vec3(p.xz,layer)).rgb*weights.y+texture(photo_albedo,vec3(p.xy,layer)).rgb*weights.z;
  vec4 s=texture(photo_surface,vec3(p.yz,layer))*weights.x+texture(photo_surface,vec3(p.xz,layer))*weights.y+texture(photo_surface,vec3(p.xy,layer))*weights.z;
  float tone=clamp(dot(a,vec3(0.2126,0.7152,0.0722))*1.6+0.34,0.60,1.20);
  ALBEDO*=mix(1.0,tone,metal?0.29:0.43);
  ROUGHNESS=mix(ROUGHNESS,clamp(s.g,0.25,0.95),0.24);
  AO=mix(1.0,s.r,0.22);
  relief+=(s.b-0.5)*mix(0.0007,0.00026,metallic_mask)*aaa_aa(item_p.xy,100.0);
 }
 NORMAL=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(relief),dFdy(relief));
 if(crystal){
  float cool=smoothstep(0.04,0.19,original.b-original.r);
  ROUGHNESS=mix(ROUGHNESS,0.24,cool*0.75);
  EMISSION=base*cool*0.10;
 }
}

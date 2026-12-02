shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint = vec4(1.0);
uniform bool foliage=false;
uniform vec2 wind_vector=vec2(0.35,0.12);
uniform float wetness=0.0;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool textured=false;
uniform float alpha_cut=0.0;
uniform float wind=0.0;
uniform vec3 player_position=vec3(999.0);
uniform float motion_scale=1.0;
uniform float detail_strength=1.0;
uniform float snow_cover=0.0;
uniform sampler2D regional_field : filter_linear, repeat_disable;
uniform bool has_regional_field=false;
uniform float regional_edge=98.0;
uniform int material_kind=0;
uniform bool has_photos=false;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float photo_layer=0.0;
uniform bool hero_tree=false;
uniform bool hero_leaf=false;
uniform bool has_bark=false;
uniform sampler2D bark_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_surface : filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://shaders/aaa6_finish.gdshaderinc"
varying vec4 instance_tint;
varying float height_tint;
varying vec3 local_p;
varying vec3 local_n;
varying float variation;
varying vec3 regional_tint;
void vertex(){
 instance_tint=COLOR;
 local_p=VERTEX;
 local_n=NORMAL;
 vec3 origin=MODEL_MATRIX[3].xyz;
 regional_tint=vec3(1.0);
 if(has_regional_field)regional_tint=textureLod(regional_field,origin.xz/(2.0*regional_edge)+0.5,0.0).rgb*2.0;
 float t=TIME*motion_scale;
 variation=fract(sin(dot(origin.xz,vec2(12.9898,78.233)))*43758.5453);
 float gust=sin(t*0.57+origin.x*0.18+origin.z*0.13);
 float wave=sin(t*2.0+origin.x*0.7+origin.z*0.5)*0.65+gust*0.35;
 float stem=max(VERTEX.y,0.0);
 mat3 inverse_basis=inverse(mat3(MODEL_MATRIX));
 vec3 breeze=inverse_basis*vec3(wind_vector.x,0.0,wind_vector.y);
 VERTEX+=breeze*wave*stem*stem*wind*motion_scale;
 VERTEX.z+=cos(t*1.6+origin.z)*stem*wind*0.22*motion_scale;
 if(wind>0.1){
  vec2 away=origin.xz-player_position.xz;
  float dist=length(away);
  vec3 bend=vec3(away.x,0.0,away.y)/max(dist,0.15);
  vec3 local_bend=inverse_basis*bend;
  VERTEX+=local_bend*stem*0.24*(1.0-smoothstep(0.1,1.5,dist))*motion_scale;
 }
 height_tint=clamp(stem,0.0,1.0);
}
void fragment(){
 vec4 sample_color=vec4(1.0);
 if(textured){sample_color=texture(tex,UV);}
 if(sample_color.a<alpha_cut){discard;}
 vec3 base=tint.rgb*instance_tint.rgb;
 if(OUTPUT_IS_SRGB)base=mix(base*12.92,1.055*pow(max(base,vec3(0.0)),vec3(1.0/2.4))-0.055,step(vec3(0.0031308),base));
 ALBEDO=base*sample_color.rgb*mix(0.70,1.10,height_tint)*(1.0-wetness*0.12);
 ROUGHNESS=mix(0.88,0.46,wetness*0.7);
 SPECULAR=0.25+wetness*0.18;
 if(snow_cover>0.001){
  float settle=smoothstep(0.10,0.84,local_n.y)*snow_cover*(foliage?0.60:0.35);
  ALBEDO=mix(ALBEDO,vec3(0.77,0.84,0.89),settle);
 }
 if(foliage){
  if(hero_leaf){
   // Individual curved blades, rib and fine secondary venation.
   float rib=1.0-smoothstep(0.015,0.075,abs(UV.x-0.5));
   float vein=1.0-smoothstep(0.02,0.12,abs(sin((UV.y+abs(UV.x-0.5)*0.45)*38.0)));
   float near_detail=1.0-smoothstep(0.035,0.16,length(fwidth(local_p)));
   ALBEDO*=0.90+near_detail*(rib*0.16+vein*0.06);
   ROUGHNESS=mix(0.74,0.42,wetness*0.55);
   SPECULAR=0.32;
  }
  float variation_tint=mix(0.84,1.15,variation);
  ALBEDO*=mix(1.0,variation_tint,detail_strength);
  ALBEDO*=mix(vec3(1.0),regional_tint,detail_strength*0.75);
  AO=mix(0.76,1.0,smoothstep(0.0,0.38,height_tint));
  AO_LIGHT_AFFECT=0.25;
  // Keep leaf transmission soft and eliminate the neon self-lit look.
  BACKLIGHT=ALBEDO*mix(0.16,hero_leaf?0.48:0.34,height_tint);
  EMISSION=ALBEDO*0.004;
 }
 if(hero_tree&&!hero_leaf&&has_bark){
  vec3 bark=texture(bark_color,UV).rgb;
  vec4 surface=texture(bark_surface,UV);
  ALBEDO=bark*mix(vec3(0.65),instance_tint.rgb,0.36)*(1.0-wetness*0.17);
  NORMAL_MAP=texture(bark_normal,UV).rgb;
  NORMAL_MAP_DEPTH=0.85*detail_strength;
  ROUGHNESS=mix(surface.g,0.48,wetness*0.40);
  AO=surface.r;
  float moss=smoothstep(0.44,0.70,sin(local_p.x*12.0+local_p.z*8.0+local_p.y*3.0)*0.5+0.5)*(1.0-smoothstep(0.12,0.65,local_p.y))*0.20;
  ALBEDO=mix(ALBEDO,ALBEDO*vec3(0.78,1.02,0.56),moss);
 }else if(has_photos&&detail_strength>0.01&&material_kind!=1){
  vec3 q=local_p*(material_kind==1?1.8:0.9);
  if(material_kind==1)q*=vec3(2.6,0.42,2.6);
  vec3 weights=pow(abs(normalize(local_n)),vec3(4.0));weights/=max(dot(weights,vec3(1.0)),0.001);
  vec3 photo=texture(photo_albedo,vec3(q.zy,photo_layer)).rgb*weights.x+texture(photo_albedo,vec3(q.xz,photo_layer)).rgb*weights.y+texture(photo_albedo,vec3(q.xy,photo_layer)).rgb*weights.z;
  vec4 surface_maps=texture(photo_surface,vec3(q.zy,photo_layer))*weights.x+texture(photo_surface,vec3(q.xz,photo_layer))*weights.y+texture(photo_surface,vec3(q.xy,photo_layer))*weights.z;
  float tone=clamp(dot(photo,vec3(0.2126,0.7152,0.0722))*1.8+0.32,0.44,1.32);
  ALBEDO*=mix(1.0,tone,detail_strength*(material_kind==1?0.48:0.72));
  if(material_kind==1){
   float bark=sin(atan(local_p.z,local_p.x)*17.0+sin(local_p.y*6.2)*0.45+local_p.y*0.8);
   float ridges=1.0-smoothstep(0.0,0.35,abs(bark));
   float fade=1.0-smoothstep(0.08,0.5,length(fwidth(local_p)));
   ALBEDO*=1.0-ridges*fade*detail_strength*0.17;
  }
  ROUGHNESS=mix(ROUGHNESS,clamp(surface_maps.g,0.18,1.0),detail_strength*0.65);
  AO=mix(1.0,surface_maps.r,detail_strength*0.55);
 }

 // Even the stable, low-poly trunk gets real bark appearance, without
 // allocating new textures or enabling the expensive hero geometry.
 if(material_kind==1&&!(hero_tree&&!hero_leaf&&has_bark)){
  vec3 p=local_p;
  vec3 w=aaa_weights(normalize(local_n+vec3(0.00001)));
  vec2 qx=p.zy, qz=p.xy;
  float wx=aaa_noise(qx*vec2(5.5,1.3));
  float wz=aaa_noise(qz*vec2(5.5,1.3));
  float gx=aaa_noise(vec2(qx.x*39.0+wx*2.4,qx.y*3.9));
  float gz=aaa_noise(vec2(qz.x*39.0+wz*2.4,qz.y*3.9));
  float gy=aaa_noise(p.xz*24.0);
  float grain=gx*w.x+gy*w.y+gz*w.z;
  float cracks=smoothstep(0.64,0.88,grain);
  float fine=aaa_noise(p.xy*vec2(110.0,18.0))*aaa_aa(p.xy,110.0);
  float mottling=aaa_noise(p.xz*4.0+p.y*2.1);
  float tone=mix(0.85,1.15,variation);
  vec3 bark=mix(vec3(0.095,0.061,0.035),vec3(0.24,0.17,0.105),grain)*tone;
  if(has_photos){
   vec3 q=p*vec3(3.2,0.75,3.2);
   vec3 photo=texture(photo_albedo,vec3(q.zy,photo_layer)).rgb*w.x+texture(photo_albedo,vec3(q.xz,photo_layer)).rgb*w.y+texture(photo_albedo,vec3(q.xy,photo_layer)).rgb*w.z;
   bark*=clamp(dot(photo,vec3(0.2126,0.7152,0.0722))*1.3+0.55,0.70,1.22);
  }
  float moss=(1.0-smoothstep(0.13,0.65,p.y))*smoothstep(0.44,0.78,mottling)*0.45;
  ALBEDO=mix(bark*(0.91+fine*0.16)*(1.0-cracks*0.28),vec3(0.09,0.13,0.045),moss)*(1.0-wetness*0.18);
  ALBEDO=mix(ALBEDO,vec3(0.67,0.73,0.77),smoothstep(0.25,0.85,local_n.y)*snow_cover*0.36);
  ROUGHNESS=mix(0.92,0.55,wetness);
  SPECULAR=0.24; AO=1.0-cracks*0.32;
  float fade=1.0-smoothstep(0.015,0.09,max(length(dFdx(p)),length(dFdy(p))));
  float h=((grain-cracks*0.45)*0.003+fine*0.00025)*fade;
  NORMAL=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(h),dFdy(h));
 }
}

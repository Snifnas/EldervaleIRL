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
// 0=unchanged surface, 1=deciduous, 2=evergreen, 3=mixed shrubs.
uniform int season_kind=0;
uniform vec4 season_state=vec4(0.0,1.0,0.0,0.0);
uniform sampler2D regional_field : filter_linear, repeat_disable;
uniform bool has_regional_field=false;
uniform float regional_edge=98.0;
uniform int material_kind=0;
uniform bool has_photos=false;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float photo_layer=0.0;
varying vec4 instance_tint;
varying float height_tint;
varying vec3 local_p;
varying vec3 local_n;
varying float variation;
varying vec3 regional_tint;
varying float seasonal_seed;
varying float seasonal_patch;
void vertex(){
 instance_tint=COLOR;
 local_p=VERTEX;
 local_n=NORMAL;
 vec3 origin=MODEL_MATRIX[3].xyz;
 regional_tint=vec3(1.0);
 if(has_regional_field)regional_tint=textureLod(regional_field,origin.xz/(2.0*regional_edge)+0.5,0.0).rgb*2.0;
 float t=TIME*motion_scale;
 variation=fract(sin(dot(origin.xz,vec2(12.9898,78.233)))*43758.5453);
 seasonal_seed=variation;
 seasonal_patch=0.5;
 if((season_kind==1||season_kind==3)&&season_state.x>0.001)seasonal_patch=fract(UV2.x*5.73+variation*2.37);
 float keep=1.0;
 bool thin=(season_kind==1||season_kind==3)&&season_state.y<0.9999;
 if(thin){
  float density=season_state.y;
  // Monotonic coverage with coherent tree-to-tree differences.
  float offset=(variation-0.5)*0.34*density*(1.0-density);
  keep=clamp(density+offset+(variation-0.5)*0.055*(1.0-density),0.0,1.0);
  if(season_kind==3)keep=mix(keep,1.0,mix(0.32,0.85,variation));
 }
 // Degenerate the whole card before rasterization (including shadow passes).
 // UV2.x is constant for all six vertices and stable across chunk reloads.
 bool shed=thin&&fract(UV2.x+variation*0.731)>keep;
 if(!shed){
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
 }else{
  VERTEX=vec3(0.0);
  height_tint=0.0;
 }
}
void fragment(){
 vec4 sample_color=vec4(1.0);
 if(textured){sample_color=texture(tex,UV);}
 if(sample_color.a<alpha_cut){discard;}
 vec3 base=tint.rgb*instance_tint.rgb;
 if(OUTPUT_IS_SRGB)base=mix(base*12.92,1.055*pow(max(base,vec3(0.0)),vec3(1.0/2.4))-0.055,step(vec3(0.0031308),base));
 ALBEDO=base*sample_color.rgb*mix(0.70,1.10,height_tint)*(1.0-wetness*0.12);
 // Reconstruct pigment from original luminance: preserve veins, alpha,
 // shading, original texture and geometry. Skip the entire branch in summer.
 if(season_kind>0&&season_state.x>0.001){
  if(season_kind==2){
   vec3 cool=ALBEDO*vec3(0.90,0.98,1.03);
   ALBEDO=mix(ALBEDO,cool,season_state.x*0.30);
  }else{
   vec3 gold=vec3(0.48,0.285,0.050);
   vec3 copper=vec3(0.36,0.124,0.035);
   vec3 russet=vec3(0.27,0.075,0.030);
   vec3 pigment=mix(gold,copper,smoothstep(0.18,0.72,seasonal_seed));
   pigment=mix(pigment,russet,smoothstep(0.67,1.0,seasonal_seed)*0.72);
   pigment=mix(pigment,vec3(0.21,0.115,0.048),season_state.z*0.74);
   pigment*=mix(0.77,1.22,seasonal_patch);
   if(OUTPUT_IS_SRGB)pigment=mix(pigment*12.92,1.055*pow(max(pigment,vec3(0.0)),vec3(1.0/2.4))-0.055,step(vec3(0.0031308),pigment));
   float texture_value=dot(sample_color.rgb,vec3(0.2126,0.7152,0.0722));
   float texture_detail=clamp(texture_value*(OUTPUT_IS_SRGB?1.45:2.6),0.23,1.35);
   float autumn=clamp(season_state.x+(seasonal_seed-0.5)*0.48*season_state.x*(1.0-season_state.x),0.0,1.0);
   if(season_kind==3)autumn*=mix(0.42,0.90,seasonal_seed);
   ALBEDO=mix(ALBEDO,pigment*texture_detail*mix(0.70,1.10,height_tint)*(1.0-wetness*0.12),autumn);
  }
 }
 ROUGHNESS=mix(0.88,0.46,wetness*0.7);
 SPECULAR=0.25+wetness*0.18;
 if(snow_cover>0.001){
  float settle=smoothstep(0.10,0.84,local_n.y)*snow_cover*(foliage?0.60:0.35);
  ALBEDO=mix(ALBEDO,vec3(0.77,0.84,0.89),settle);
 }
 if(foliage){
  float variation_tint=mix(0.86,1.13,variation);
  ALBEDO*=mix(1.0,variation_tint,detail_strength);
  float regional_strength=detail_strength*0.58;
  if(season_kind==1||season_kind==3)regional_strength*=1.0-season_state.x*0.82;
  ALBEDO*=mix(vec3(1.0),regional_tint,regional_strength);
  BACKLIGHT=ALBEDO*mix(0.24,0.48,height_tint);
  EMISSION=ALBEDO*0.022;
 }
 if(has_photos&&detail_strength>0.01){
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
}

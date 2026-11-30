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
varying vec4 instance_tint;
varying float height_tint;
void vertex(){
 instance_tint=COLOR;
 vec3 origin=MODEL_MATRIX[3].xyz;
 float t=TIME*motion_scale;
 float gust=sin(t*0.57+origin.x*0.18+origin.z*0.13);
 float wave=sin(t*2.0+origin.x*0.7+origin.z*0.5)*0.65+gust*0.35;
 float stem=max(VERTEX.y,0.0);
 vec3 breeze=transpose(mat3(MODEL_MATRIX))*vec3(wind_vector.x,0.0,wind_vector.y);
 VERTEX+=breeze*wave*stem*stem*wind*motion_scale;
 VERTEX.z+=cos(t*1.6+origin.z)*stem*wind*0.22*motion_scale;
 if(wind>0.1){
  vec2 away=origin.xz-player_position.xz;
  float dist=length(away);
  vec3 bend=vec3(away.x,0.0,away.y)/max(dist,0.15);
  vec3 local_bend=transpose(mat3(MODEL_MATRIX))*bend;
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
 if(foliage){BACKLIGHT=ALBEDO*0.36;EMISSION=ALBEDO*0.035;}
}

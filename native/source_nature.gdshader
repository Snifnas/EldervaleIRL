shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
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
 VERTEX.x+=wave*stem*stem*wind*motion_scale;
 VERTEX.z+=cos(t*1.6+origin.z)*stem*wind*0.5*motion_scale;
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
 vec3 base=instance_tint.rgb;
 if(!OUTPUT_IS_SRGB) base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 ALBEDO=tint.rgb*base*sample_color.rgb*mix(0.82,1.08,height_tint);
 ROUGHNESS=0.87;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 dye_tint : source_color = vec4(1.0);
uniform bool has_photos=false;
uniform bool metal=false;
uniform bool fabric=false;
uniform bool crystal=false;
uniform bool warm_metal=false;
uniform float layer=0.0;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 item_p;
varying vec3 item_n;
void vertex(){item_p=VERTEX; item_n=NORMAL;}
void fragment(){
 vec3 n=length(item_n)>0.001?normalize(item_n):vec3(0.0,1.0,0.0);
 vec3 weights=pow(abs(n),vec3(4.0));
 weights/=max(dot(weights,vec3(1.0)),0.0001);
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB) base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 vec3 original=base;
 base*=dye_tint.rgb;
 float freq=fabric?360.0:540.0;
 float fade=1.0-smoothstep(0.2,1.5,max(fwidth(item_p.x),fwidth(item_p.y))*freq);
 float grain=sin(item_p.y*freq+sin(item_p.x*81.0)*1.3)*fade;
 // Brown handles and straps stay non-metallic even in a metal equipment mesh.
 float warm=smoothstep(0.035,0.14,original.r-original.b)*smoothstep(0.015,0.08,original.r-original.g);
 float metallic_mask=metal?1.0-warm*(warm_metal?0.12:0.85):0.0;
 ALBEDO=base*(1.0+grain*(fabric?0.035:0.025));
 METALLIC=metallic_mask*0.48;
 ROUGHNESS=mix(fabric?0.87:0.72,0.41+0.05*grain,metallic_mask);
 SPECULAR=mix(0.28,0.52,metallic_mask);
 if(has_photos){
  float scale=fabric?9.0:metal?4.0:5.0;
  vec3 p=item_p*scale;
  vec3 a=texture(photo_albedo,vec3(p.yz,layer)).rgb*weights.x+texture(photo_albedo,vec3(p.xz,layer)).rgb*weights.y+texture(photo_albedo,vec3(p.xy,layer)).rgb*weights.z;
  vec4 s=texture(photo_surface,vec3(p.yz,layer))*weights.x+texture(photo_surface,vec3(p.xz,layer))*weights.y+texture(photo_surface,vec3(p.xy,layer))*weights.z;
  float tone=clamp(dot(a,vec3(0.2126,0.7152,0.0722))*1.6+0.34,0.60,1.20);
  ALBEDO*=mix(1.0,tone,metal?0.27:0.40);
  ROUGHNESS=mix(ROUGHNESS,clamp(s.g,0.25,0.95),0.25);
  AO=mix(1.0,s.r,0.18);
 }
 if(crystal){
  float cool=smoothstep(0.04,0.19,original.b-original.r);
  ROUGHNESS=mix(ROUGHNESS,0.28,cool*0.75);
  EMISSION=base*cool*0.14;
 }
}

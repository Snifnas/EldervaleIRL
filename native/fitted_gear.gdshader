shader_type spatial;
render_mode diffuse_burley;
uniform bool metal=false;
uniform bool has_photos=false;
uniform float photo_layer=0.0;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_p;
void vertex(){local_p=VERTEX;}
void fragment(){
 vec3 p=local_p;
 float brush=0.5+0.5*sin(p.y*630.0+sin(p.x*83.0)*2.0);
 float fade=1.0-smoothstep(0.26,1.6,fwidth(p.y)*630.0);
 float scuff=pow(max(0.0,sin(p.x*137.0+p.z*109.0+p.y*27.0)),18.0)*fade;
 float weave=sin(p.x*390.0)*sin(p.y*460.0);
 float fabric_fade=1.0-smoothstep(0.15,1.3,fwidth(p.y)*460.0);
 brush=mix(0.5,brush,fade);
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB) base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 ALBEDO=base*(metal?0.91+brush*0.07+scuff*0.07:1.0+weave*0.065*fabric_fade);
 METALLIC=metal?0.47:0.035;
 ROUGHNESS=metal?clamp(0.44+brush*0.08+scuff*0.12,0.34,0.72):0.86+weave*0.035*fabric_fade;
 SPECULAR=metal?0.5:0.3;
 if(has_photos){
  vec3 q=vec3(p.xy*(metal?3.5:9.0),photo_layer);
  vec3 detail=texture(photo_albedo,q).rgb;
  vec4 surface_maps=texture(photo_surface,q);
  float tone=clamp(dot(detail,vec3(0.2126,0.7152,0.0722))*1.6+0.34,0.52,1.24);
  ALBEDO*=mix(1.0,tone,metal?0.42:0.58);
  ROUGHNESS=mix(ROUGHNESS,clamp(surface_maps.g,0.2,0.95),0.46);
  AO=mix(1.0,surface_maps.r,0.32);
 }
}

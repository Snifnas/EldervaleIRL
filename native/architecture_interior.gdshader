shader_type spatial;
render_mode diffuse_burley;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer=0.0;
uniform float repeat_m=2.0;
uniform vec4 original_tint : source_color=vec4(1.0);
uniform float original_rough=0.8;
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
 METALLIC=s.a*0.85;
 vec3 nx=texture(photo_normal,vec3(p.zy,layer)).rgb*2.0-1.0;
 vec3 ny=texture(photo_normal,vec3(p.xz,layer)).rgb*2.0-1.0;
 vec3 nz=texture(photo_normal,vec3(p.xy,layer)).rgb*2.0-1.0;
 vec3 n=normalize(wn);
 vec3 bend=vec3(0.0,-nx.y,nx.x)*w.x+vec3(ny.x,0.0,-ny.y)*w.y+vec3(nz.x,-nz.y,0.0)*w.z;
 bend-=n*dot(n,bend);
 vec3 bumped=normalize(mat3(VIEW_MATRIX)*normalize(n+bend*0.70));
 if(dot(bumped,NORMAL)<0.0)bumped=-bumped;
 NORMAL=normalize(mix(NORMAL,bumped,0.78));
}

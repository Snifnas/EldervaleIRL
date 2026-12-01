shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/aaa6_finish.gdshaderinc"
void fragment(){
 vec2 p=vec2(UV.x*24.0,UV.y*3.0);
 float row=floor(p.y);
 p.x+=mod(row,2.0)*0.5;
 vec2 f=fract(p);
 float rough=aaa_noise(UV*vec2(180.0,35.0));
 float edges=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
 float mortar=1.0-smoothstep(0.018,0.065,edges+(rough-0.5)*0.035);
 float damp=1.0-smoothstep(0.08,0.72,UV.y);
 vec3 stone=mix(vec3(0.105,0.115,0.098),vec3(0.25,0.24,0.20),aaa_hash(floor(p)));
 stone*=0.80+rough*0.35;
 ALBEDO=mix(stone,vec3(0.055,0.055,0.044),mortar)*(1.0-damp*0.36);
 ROUGHNESS=mix(0.85,0.48,damp);
 SPECULAR=0.28;
 AO=mix(0.78,1.0,UV.y)*(1.0-mortar*0.22);
 float relief=(1.0-mortar)*0.0014+rough*0.0007;
 NORMAL=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(relief),dFdy(relief));
}

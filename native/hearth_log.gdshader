shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/aaa6_finish.gdshaderinc"
varying vec3 p;
varying vec3 local_n;
void vertex(){p=VERTEX;local_n=NORMAL;}
void fragment(){
 float a=atan(p.x,p.z);
 vec2 q=vec2(a*7.0,p.y*38.0);
 float bark=aaa_noise(q+vec2(aaa_noise(q*0.23)*3.0,0));
 float split=pow(1.0-abs(sin(a*6.0+bark*1.5)),14.0);
 float ring=aaa_noise(vec2(length(p.xz)*620.0,1.0));
 float end_mask=smoothstep(0.83,0.98,abs(normalize(local_n).y));
 ALBEDO=mix(vec3(0.035,0.025,0.019)*(0.65+bark*0.85),vec3(0.14,0.078,0.039)*(0.8+ring*0.20),end_mask*0.65);
 ALBEDO*=1.0-split*0.35;
 float heat=split*smoothstep(0.62,0.86,bark)*(1.0-end_mask);
 EMISSION=vec3(0.43,0.038,0.003)*heat;
 ROUGHNESS=0.92;
 float h=bark*0.0011-split*0.0005;
 NORMAL=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(h),dFdy(h));
}

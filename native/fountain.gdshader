shader_type spatial;
render_mode cull_disabled;
uniform float clock=0.0;
uniform float motion=1.0;
uniform float daylight=1.0;
varying vec3 pool_p;
void vertex(){pool_p=VERTEX;}
void fragment(){
 float r=length(pool_p.xz);
 float t=clock*motion;
 float rip=sin(r*65.0-t*4.0);
 float rings=pow(max(0.0,sin(r*39.0-t*3.1)),12.0);
 float fine=sin(pool_p.x*31.0+pool_p.z*17.0+t*1.5)*sin(pool_p.z*37.0-t*1.9);
 ALBEDO=vec3(0.12,0.32,0.32)+vec3(0.78,0.94,1.0)*(0.018*rip+0.062*rings+0.015*fine);
 ROUGHNESS=0.18+0.07*abs(fine);
 METALLIC=0.08;
 SPECULAR=0.65;
 EMISSION=ALBEDO*0.025*(1.0-daylight);
}

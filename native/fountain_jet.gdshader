shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley;
uniform float clock=0.0;
uniform float motion=1.0;
uniform float daylight=1.0;
void fragment(){
 float t=clock*motion;
 float flow=0.5+0.5*sin(UV.x*96.0-t*17.0+UV.y*47.0);
 float breakup=0.5+0.5*sin(UV.x*171.0-t*23.0+sin(UV.y*67.0)*1.5);
 float fresnel=0.0204+0.9796*pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),5.0);
 ALBEDO=vec3(0.43,0.60,0.63)*(0.48+daylight*0.52);
 METALLIC=0.0;
 ROUGHNESS=0.10+breakup*0.06;
 SPECULAR=0.5;
 ALPHA=clamp(0.14+fresnel*0.50+flow*0.15+breakup*0.08,0.0,0.80);
}

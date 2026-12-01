shader_type spatial;
render_mode cull_back, depth_draw_never, unshaded;
#include "res://shaders/aaa7_water.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float clock=0.0;
uniform float motion=1.0;
uniform float daylight=1.0;
uniform float basin_radius=1.0;
uniform bool upper=false;
uniform vec3 sky_zenith : source_color=vec3(0.20,0.42,0.64);
uniform vec3 sky_horizon : source_color=vec3(0.69,0.78,0.77);
uniform vec3 sun_dir=vec3(0.0,1.0,0.0);
uniform float cloud_cover=0.1;
varying vec3 pool_p;
void vertex(){pool_p=VERTEX;}
void fragment(){
 vec2 p=pool_p.xz;
 float t=clock*motion;
 vec2 slope=water_wave(p,vec2(0.88,0.48),19.0,2.1,0.0011,t);
 slope+=water_wave(p,vec2(-0.41,0.91),32.0,3.8,0.00055,t);
 slope+=water_wave(p,vec2(0.25,-0.97),51.0,5.1,0.00023,t);
 float foam=0.0;
 for(int i=0;i<6;i++){
  float a=float(i)*TAU/6.0;
  vec2 q=p-vec2(cos(a),sin(a))*(upper?0.405:basin_radius*0.50);
  float d=length(q);
  float envelope=exp(-d*(upper?7.0:5.0));
  slope+=q/max(d,0.012)*cos(d*48.0-t*7.0+float(i)*1.3)*0.065*envelope;
  if(upper)foam+=exp(-d*d*1350.0)*water_noise(p*84.0+vec2(t*1.1))*0.22;
 }
 vec3 n=normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(-slope.x,1.0,-slope.y));
 vec3 eye=normalize(VIEW);
 float sd=-VERTEX.z;
 float opaque=water_depth(SCREEN_UV,texture(depth_tex,SCREEN_UV).r,INV_PROJECTION_MATRIX);
 float thickness=clamp((opaque-sd)/max(abs(eye.z),0.22),0.0,0.65);
 vec2 uv=clamp(SCREEN_UV+n.xy*0.012*clamp(thickness*7.0,0.0,1.0),vec2(0.002),vec2(0.998));
 float rd=water_depth(uv,texture(depth_tex,uv).r,INV_PROJECTION_MATRIX);
 if(rd<sd+0.006||abs(rd-opaque)>0.12)uv=SCREEN_UV;
 vec3 bottom=texture(screen_tex,uv).rgb;
 // Broken caustic web on the shallow submerged stone.
 vec2 q=p+vec2(sin(p.y*18.0+t),cos(p.x*17.0-t))*0.016;
 float web=pow(1.0-min(abs(sin(q.x*51.0+q.y*25.0-t*2.0)),abs(sin(q.y*63.0-q.x*29.0+t*1.4))),10.0);
 bottom*=1.0+web*daylight*0.18*exp(-thickness*2.0);
 vec3 transmitted=water_transmission(bottom,thickness,vec3(0.67,0.28,0.17),vec3(0.035,0.09,0.071)*(0.4+daylight*0.6));
 vec3 reflected=normalize(mat3(INV_VIEW_MATRIX)*reflect(-eye,n));
 vec3 sky=mix(sky_horizon,sky_zenith,pow(max(reflected.y,0.0),0.6));
 sky+=vec3(1.0,0.78,0.45)*pow(max(dot(reflected,normalize(sun_dir)),0.0),180.0)*daylight*(1.0-cloud_cover*0.8)*0.64;
 vec3 color=mix(transmitted,sky,water_fresnel(n,eye));
 ALBEDO=mix(color,vec3(0.65,0.73,0.68)*(0.4+daylight*0.6),clamp(foam,0.0,0.35));
 ALPHA=1.0;
}

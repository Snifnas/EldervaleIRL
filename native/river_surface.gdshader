shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded;
#include "res://shaders/aaa7_water.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float water_width=5.25;
uniform float water_detail=1.0;
uniform float motion_scale=1.0;
uniform float rain=0.0;
uniform vec2 wind=vec2(0.35,0.12);
uniform float daylight=1.0;
uniform vec3 sky_zenith : source_color=vec3(0.20,0.42,0.64);
uniform vec3 sky_horizon : source_color=vec3(0.69,0.78,0.77);
uniform vec3 sun_dir=vec3(0.0,1.0,0.0);
uniform float cloud_cover=0.1;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_p.xz;
 float t=TIME*motion_scale;
 float bank=clamp(abs(UV.x/0.35)/max(water_width,0.1),0.0,1.0);
 // Main current follows the source river's longitudinal coordinate.
 // Counter-moving eddies become stronger beside the banks.
 vec2 flow=vec2(UV.x/0.35,p.y-t*(0.62-0.39*bank));
 vec2 a=normalize(vec2(wind.x*0.24,1.0+wind.y*0.16));
 vec2 b=vec2(a.y,-a.x);
 vec2 slope=water_wave(flow,a,7.0,1.3,0.020,t);
 slope+=water_wave(flow,normalize(a+b*0.82),17.0,2.4,0.007,t);
 slope+=water_wave(flow,normalize(a-b*0.69),32.0,4.2,0.0025,t);
 slope+=water_wave(flow,normalize(vec2(0.86,-0.51)),48.0,5.5,0.0012,t)*water_detail;
 slope+=water_rain(p,t,rain);
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 slope*=1.0-smoothstep(0.15,0.65,footprint);
 vec3 normal_world=normalize(vec3(-slope.x,1.0,-slope.y));
 vec3 normal=normalize(mat3(VIEW_MATRIX)*normal_world);
 vec3 eye=normalize(VIEW);
 float surface_depth=-VERTEX.z;
 float raw=texture(depth_tex,SCREEN_UV).r;
 float opaque=water_depth(SCREEN_UV,raw,INV_PROJECTION_MATRIX);
 float thickness=clamp((opaque-surface_depth)/max(abs(eye.z),0.22),0.0,5.0);
 // Use thickness and bounded normal deflection; reject foreground samples.
 vec2 offset=normal.xy*0.017*water_detail*clamp(thickness*1.6,0.0,1.0);
 vec2 uv=clamp(SCREEN_UV+offset,vec2(0.002),vec2(0.998));
 float rd=water_depth(uv,texture(depth_tex,uv).r,INV_PROJECTION_MATRIX);
 if(rd<surface_depth+0.012||abs(rd-opaque)>max(0.35,thickness*0.85))uv=SCREEN_UV;
 vec3 bottom=texture(screen_tex,uv).rgb;
 vec3 body=vec3(0.023,0.105,0.080)*(0.35+daylight*0.65);
 vec3 transmitted=water_transmission(bottom,thickness,vec3(0.88,0.38,0.25),body);
 float fresnel=water_fresnel(normal,eye);
 vec3 ray=reflect(-eye,normal);
 vec3 reflected_dir=normalize(mat3(INV_VIEW_MATRIX)*ray);
 vec3 sky=mix(sky_horizon,sky_zenith,pow(max(reflected_dir.y,0.0),0.55));
 float cloud=water_noise(reflected_dir.xz*4.5+vec2(t*0.007));
 sky=mix(sky,sky_horizon*0.83,smoothstep(0.46,0.81,cloud)*cloud_cover*0.62);
 float sun=pow(max(dot(reflected_dir,normalize(sun_dir)),0.0),mix(220.0,68.0,rain))*daylight*(1.0-cloud_cover*0.82);
 sky+=vec3(1.0,0.77,0.42)*sun*0.75;
 vec3 reflection=sky;
 if(fresnel>0.065&&water_detail>0.5){
  vec4 hit=water_reflection(screen_tex,depth_tex,VERTEX,ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,world_p.y,water_detail);
  reflection=mix(sky,hit.rgb,hit.a);
 }
 // Broken bank foam, fine elongated streaks following the current.
 float edge=smoothstep(0.91,0.995,bank)*(1.0-smoothstep(0.04,0.35,thickness));
 float breakup=water_noise(vec2(flow.x*8.0,flow.y*4.1));
 float foam=edge*smoothstep(0.62,0.83,breakup)*0.62;
 float streak=smoothstep(0.79,0.94,water_noise(vec2(flow.x*13.0,flow.y*1.1)))*0.18*(1.0-bank*0.5);
 float bubbles=smoothstep(0.70,0.88,water_noise(flow*24.0))*foam*0.20;
 vec3 color=mix(transmitted,reflection,fresnel);
 color=mix(color,vec3(0.64,0.73,0.68)*(0.27+daylight*0.73),clamp(foam+streak+bubbles,0.0,0.85));
 ALBEDO=max(color,vec3(0.0));
 ALPHA=1.0;
}

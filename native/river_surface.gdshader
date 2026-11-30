shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley;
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
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float waves(vec2 p,float t){
 vec2 a=normalize(vec2(wind.x*0.35,1.0+wind.y*0.16));
 vec2 b=vec2(a.y,-a.x);
 return sin(dot(p,a)*7.0-t*2.7+sin(dot(p,b)*2.1+t*0.18))*0.032
 +sin(dot(p,normalize(a+b*0.73))*16.0-t*4.3)*0.013
 +sin(dot(p,normalize(a-b*0.82))*29.0-t*6.4)*0.004;
}
float view_depth(vec2 uv,float depth,mat4 inv_proj){
 vec4 v=inv_proj*vec4(uv*2.0-1.0,depth,1.0);
 return -v.z/max(v.w,0.000001);
}
void fragment(){
 vec2 p=world_p.xz;
 float t=TIME*motion_scale;
 float width=max(water_width,0.1);
 float bank=clamp(abs(UV.x/0.35)/width,0.0,1.0);
 float w=waves(p,t);
 vec2 slope=vec2(waves(p+vec2(0.028,0.0),t)-w,waves(p+vec2(0.0,0.028),t)-w)/0.028;
 vec2 grid=p*2.4;
 float age=fract(t*0.82+h(floor(grid)));
 float ring_dist=(length(fract(grid)-0.5)-age*0.62)*35.0;
 float ring=exp(-ring_dist*ring_dist)*(1.0-age)*rain;
 vec3 water_n=normalize(vec3(-slope.x,1.0,-slope.y));
 NORMAL=normalize(mat3(VIEW_MATRIX)*water_n);
 float surface_depth=-VERTEX.z;
 float opaque_depth=view_depth(SCREEN_UV,texture(depth_tex,SCREEN_UV).r,INV_PROJECTION_MATRIX);
 float thickness=clamp(opaque_depth-surface_depth,0.0,5.0);
 vec2 offset=(NORMAL.xy+vec2(w*0.10,ring*0.03))*0.024*water_detail*clamp(thickness*1.6,0.0,1.0);
 vec2 refract_uv=clamp(SCREEN_UV+offset,vec2(0.002),vec2(0.998));
 float refracted_depth=view_depth(refract_uv,texture(depth_tex,refract_uv).r,INV_PROJECTION_MATRIX);
 // Do not bend the opaque bridge, characters or other foreground silhouettes.
 if(refracted_depth<surface_depth+0.015)refract_uv=SCREEN_UV;
 vec3 bottom=texture(screen_tex,refract_uv).rgb;
 float fresnel=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),4.0);
 vec3 transmittance=exp(-vec3(0.77,0.31,0.25)*thickness);
 vec3 body=vec3(0.025,0.13,0.105)*(0.38+daylight*0.62);
 vec3 transmitted=bottom*transmittance+body*(1.0-transmittance);
 
 float edge=smoothstep(0.89,0.995,bank);
 float broken=smoothstep(0.56,0.82,n(vec2(p.x*7.5,p.y*3.4-t*0.78)));
 float foam=edge*broken*0.68;
 float streak=smoothstep(0.68,0.9,n(vec2(p.x*9.0,p.y*0.8-t*0.65)))*0.085;
 ALBEDO=mix(body*0.35,vec3(0.47,0.62,0.55),clamp(foam+streak,0.0,1.0));
 vec3 reflected_dir=normalize(mat3(INV_VIEW_MATRIX)*reflect(-normalize(VIEW),normalize(NORMAL)));
 vec3 sky_reflection=mix(sky_horizon,sky_zenith,pow(max(reflected_dir.y,0.0),0.55));
 float sheen=pow(max(dot(reflected_dir,normalize(sun_dir)),0.0),64.0)*daylight*(1.0-cloud_cover*0.85);
 sky_reflection+=vec3(0.45,0.29,0.13)*sheen;
 EMISSION=mix(transmitted,sky_reflection,fresnel*0.64)*(1.0-foam*0.75)+ring*0.022;
 ROUGHNESS=clamp(0.075+length(wind)*0.055+rain*0.17+foam*0.4,0.07,0.72);
 METALLIC=0.0;
 SPECULAR=0.68;
 // Screen colour already includes transmission; blend once, not twice.
 ALPHA=1.0;
}

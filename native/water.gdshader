shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform float motion_scale=1.0;
uniform float rain=0.0;
uniform float water_width=5.25;
uniform float daylight=1.0;
uniform vec2 wind=vec2(0.35,0.12);
uniform vec3 sky_zenith : source_color=vec3(0.20,0.42,0.64);
uniform vec3 sky_horizon : source_color=vec3(0.69,0.78,0.77);
uniform vec3 sun_dir=vec3(0.0,1.0,0.0);
uniform float cloud_cover=0.1;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float waves(vec2 p,float t){
 return sin(p.y*8.0-t*2.0+sin(p.x*3.4+t*0.22))*0.034
 +sin(dot(p,vec2(12.0,7.0))-t*1.7)*0.012
 +sin(dot(p,vec2(-20.0,13.0))-t*2.7)*0.006;
}
void fragment(){
 vec2 p=world_p.xz;float t=TIME*motion_scale;
 float w=waves(p,t),wx=waves(p+vec2(0.026,0.0),t)-w,wz=waves(p+vec2(0.0,0.026),t)-w;
 vec2 grid=p*2.1;vec2 cell=floor(grid);
 float age=fract(t*0.84+h(cell));
 float d=(length(fract(grid)-0.5)-age*0.68)*35.0;
 float ring=exp(-d*d)*(1.0-age)*rain;
 float flow=n(vec2(p.x*0.45,p.y*0.60-t*0.33));
 float edge=smoothstep(0.90,0.995,abs(UV.x)/max(water_width*0.35,0.01));
 float foam=edge*smoothstep(0.48,0.82,n(vec2(p.x*5.0,p.y*3.0-t*0.7)))*0.75;
 float fade=1.0-smoothstep(0.055,0.35,length(fwidth(p)));
 vec3 water_n=normalize(vec3(-wx*(8.0+length(wind)*2.0)*fade,1.0,-wz*(8.0+length(wind)*2.0)*fade));
 NORMAL=normalize((VIEW_MATRIX*vec4(water_n,0.0)).xyz);
 vec3 deep=vec3(0.027,0.075,0.072),shallow=vec3(0.085,0.16,0.12);
 vec3 base=mix(deep,shallow,clamp(edge*0.72+flow*0.22,0.0,1.0));
 vec3 eye=normalize(VIEW);
 float fresnel=0.0204+0.9796*pow(1.0-clamp(dot(NORMAL,eye),0.0,1.0),5.0);
 vec3 reflected=normalize(mat3(INV_VIEW_MATRIX)*reflect(-eye,NORMAL));
 vec3 sky=mix(sky_horizon,sky_zenith,pow(max(reflected.y,0.0),0.55));
 float sun=pow(max(dot(reflected,normalize(sun_dir)),0.0),120.0)*daylight*(1.0-cloud_cover*0.8)*fade;
 // A restrained sky-colour approximation, not a second render target.
 ALBEDO=mix(base,sky*0.34,fresnel*0.68);
 ALBEDO=mix(ALBEDO,vec3(0.48,0.59,0.53),foam)+ring*0.025;
 ALBEDO*=0.45+daylight*0.55;
 EMISSION=sky*fresnel*0.025+vec3(0.34,0.23,0.10)*sun*0.32;
 ROUGHNESS=clamp(0.09+length(wind)*0.08+foam*0.38+rain*0.13,0.07,0.68);
 METALLIC=0.0;
 SPECULAR=0.50;
}

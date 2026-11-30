shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform float motion_scale=1.0;
uniform float rain=0.0;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 p=UV;float t=TIME*motion_scale;
 float flow=n(vec2(p.x*7.0,p.y*5.0-t*0.65));
 float a=sin(p.y*18.0-t*2.4+sin(p.x*7.0+t*0.4)+flow*2.2);
 float b=sin(p.x*26.0+p.y*7.0-t*1.25);
 float c=sin(p.y*31.0-t*4.0+p.x*9.0);
 float foam=smoothstep(0.77,1.0,abs(p.x)/0.6475)*(0.35+0.65*smoothstep(-0.25,0.9,c));
 float glitter=pow(max(0.0,sin(p.x*40.0+p.y*28.0-t*2.4)*sin(p.y*33.0-t*1.5)),8.0);
 ALBEDO=mix(mix(vec3(0.025,0.13,0.16),vec3(0.11,0.31,0.28),0.5+a*0.22+b*0.16+flow*0.1),vec3(0.54,0.69,0.65),foam*0.6)+glitter*0.05;
 ROUGHNESS=0.12+foam*0.4+rain*0.2;
 METALLIC=0.12;
 SPECULAR=0.70;
 NORMAL_MAP=vec3(0.5+b*0.14,0.5+a*0.13,1.0);
 NORMAL_MAP_DEPTH=0.8;
}
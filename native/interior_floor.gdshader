shader_type spatial;
uniform bool stone_floor=false;
varying vec3 local_p;
void vertex(){local_p=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 vec2 p=local_p.xz;
 vec2 q=stone_floor?p*vec2(1.8,2.2):p*vec2(1.0,4.0);
 q.x+=mod(floor(q.y),2.0)*0.5;
 vec2 f=fract(q);
 float seam=smoothstep(0.01,0.055,min(min(f.x,1.0-f.x),min(f.y,1.0-f.y)));
 float v=hash(floor(q));
 float grain=sin(p.x*7.0+sin(p.y*55.0)*0.7)*0.035+sin(p.y*190.0)*0.022;
 vec3 base=stone_floor?mix(vec3(0.23,0.22,0.20),vec3(0.40,0.37,0.31),v):mix(vec3(0.23,0.12,0.065),vec3(0.39,0.24,0.13),v);
 ALBEDO=mix(base*0.45,base+grain,seam);ROUGHNESS=0.90;
}
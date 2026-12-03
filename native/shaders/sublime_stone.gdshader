shader_type spatial;
render_mode diffuse_burley;
void fragment(){
 float angle=1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
 float streak=0.5+0.5*sin(UV.x*31.0+UV.y*19.0);
 vec3 blue=vec3(0.10,0.19,0.35);
 vec3 violet=vec3(0.32,0.20,0.49);
 vec3 teal=vec3(0.19,0.42,0.43);
 ALBEDO=mix(mix(blue,violet,smoothstep(0.12,0.78,angle)),teal,streak*angle*0.35);
 METALLIC=0.26;
 ROUGHNESS=0.24;
 SPECULAR=0.58;
}

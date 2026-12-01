shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec2 wind=vec2(0.35,0.12);
uniform float motion=1.0;
uniform float wet=0.0;
uniform float snow=0.0;
uniform bool plant=false;
varying vec3 world_n;
varying float height;
void vertex(){
 height=max(VERTEX.y,0.0);
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 local_wind=inverse(mat3(MODEL_MATRIX))*vec3(wind.x,0.0,wind.y);
 // Bend the taller plants gently; ground debris and stones barely move.
 if(plant)VERTEX+=local_wind*height*height*0.12*sin(TIME*1.8+origin.x*0.41+origin.z*0.72)*motion;
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 ALBEDO=base*(1.0-wet*0.17);
 float settle=smoothstep(0.25,0.9,abs(world_n.y))*snow*0.58;
 ALBEDO=mix(ALBEDO,vec3(0.70,0.79,0.83),settle);
 ROUGHNESS=mix(0.88,0.57,wet);
 SPECULAR=0.25;
 BACKLIGHT=plant?ALBEDO*0.18*smoothstep(0.03,0.24,height):vec3(0.0);
}

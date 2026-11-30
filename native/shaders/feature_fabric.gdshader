shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint : source_color = vec4(0.7,0.6,0.4,1.0);
uniform vec2 wind = vec2(0.35,0.12);
uniform float clock = 0.0;
uniform float motion = 1.0;
varying vec3 cloth_p;
void vertex(){
 float t=UV.y;
 vec3 local_wind=inverse(mat3(MODEL_MATRIX))*vec3(wind.x,0.0,wind.y);
 vec3 origin=MODEL_MATRIX[3].xyz;
 float phase=clock*3.0+origin.x*0.52+origin.z*0.71;
 float wave=sin(phase-UV.x*3.5-t*2.8);
 float amp=clamp(length(wind),0.0,2.0);
 VERTEX.z+=t*t*(0.014+amp*0.045)*wave*motion;
 VERTEX+=local_wind*t*t*0.027*motion;
 VERTEX.y+=t*t*0.012*sin(phase-t*3.0)*motion*amp;
 cloth_p=VERTEX;
}
void fragment(){
 float fade=1.0-smoothstep(0.15,1.3,max(fwidth(cloth_p.x),fwidth(cloth_p.y))*340.0);
 float weave=sin(cloth_p.x*340.0)*sin(cloth_p.y*310.0)*fade;
 float hem=1.0-smoothstep(0.015,0.05,min(min(UV.x,1.0-UV.x),1.0-UV.y));
 ALBEDO=tint.rgb*(0.95+0.06*weave-0.09*hem);
 ROUGHNESS=0.87;
 SPECULAR=0.28;
 BACKLIGHT=ALBEDO*0.18;
}

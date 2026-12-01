shader_type fog;
uniform sampler3D density_tex : filter_linear, repeat_enable;
uniform float strength=0.0;
uniform float clock=0.0;
uniform vec2 wind=vec2(0.0);
uniform vec3 tint : source_color=vec3(0.77,0.83,0.81);
void fog(){
 vec3 q=UVW;
 vec3 p=WORLD_POSITION*0.075+vec3(-wind.x,0.0,-wind.y)*clock*0.018;
 vec3 noise=textureLod(density_tex,p,0.0).rgb;
 float patches=smoothstep(0.28,0.70,noise.r+noise.g*0.12);
 float horizontal=1.0-smoothstep(0.30,0.49,max(abs(q.x-0.5),abs(q.z-0.5)));
 float height=exp(-max(q.y-0.22,0.0)*5.5)*smoothstep(0.0,0.18,q.y)*(1.0-smoothstep(0.64,1.0,q.y));
 DENSITY=strength*patches*horizontal*height;
 ALBEDO=tint;
}

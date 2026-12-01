shader_type fog;
uniform sampler3D density_tex : filter_linear, repeat_enable;
uniform float clock=0.0;
uniform vec2 wind=vec2(0.0);
uniform float strength=0.24;
uniform vec3 tint : source_color=vec3(0.67,0.65,0.61);
void fog(){
 // Origin of the box is 1.4 metres above the source chimney.
 vec3 p=WORLD_POSITION-OBJECT_POSITION+vec3(0.0,1.4,0.0);
 float t=clamp(p.y/2.75,0.0,1.0);
 vec2 center=wind*t*t*0.91+vec2(sin(t*6.0-clock*0.71),cos(t*7.0-clock*0.53))*t*0.12;
 float width=0.10+t*0.57;
 vec2 radial=p.xz-center;
 vec3 advect=vec3(radial.x*1.6,p.y*0.65-clock*0.28,radial.y*1.6)+vec3(0.37,0.0,0.61);
 vec3 noise=textureLod(density_tex,advect,0.0).rgb;
 float wobble=0.82+noise.b*0.33;
 float radius=length(radial)/(width*wobble);
 float core=exp(-radius*radius*2.35);
 float turbulence=smoothstep(0.23,0.72,noise.r+noise.g*0.18);
 float envelope=smoothstep(-0.02,0.13,p.y)*(1.0-smoothstep(0.48,1.0,t));
 DENSITY=strength*core*turbulence*envelope*(1.0-t*0.65);
 ALBEDO=tint;
}

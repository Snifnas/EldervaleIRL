shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform bool animate=true;
instance uniform float phase=0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 float t=animate?TIME:0.0;
 float y=1.0-UV.y;
 float x=(UV.x-0.5)*2.0;
 float sway=(noise(vec2(y*3.8-t*1.2,phase+2.0))-0.5)*0.42*y;
 float turbulence=(noise(vec2(x*4.0+phase,y*5.2-t*2.0))-0.5)*0.26;
 float tongues=0.52+0.40*noise(vec2(x*4.1+phase,t*1.4+1.0));
 float width=0.77*pow(max(0.0,1.0-y),0.67);
 float shape=1.0-smoothstep(width*0.72,width+0.10,abs(x+sway+turbulence));
 float tip=1.0-smoothstep(tongues-0.20,tongues+0.02,y);
 float alpha=shape*tip*smoothstep(0.0,0.09,y);
 float core=(1.0-smoothstep(0.08,0.48,abs(x+sway)))*(1.0-smoothstep(0.12,0.65,y));
 vec3 red=vec3(1.0,0.13,0.018);
 vec3 gold=vec3(1.0,0.48,0.075);
 vec3 pale=vec3(1.0,0.90,0.51);
 ALBEDO=mix(mix(red,gold,shape),pale,core)*1.15;
 EMISSION=ALBEDO*(0.42+0.65*core);
 ALPHA=alpha*0.70;
}

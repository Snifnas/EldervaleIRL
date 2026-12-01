shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth : source_color=vec4(0.32,0.42,0.27,1.0);
uniform float pace=0.0;
uniform bool physical_cloth=false;
uniform float motion_scale=1.0;
uniform bool archive_mantle=false;
void vertex(){if(motion_scale>0.0){float y=UV.y;float speed=clamp(pace/5.6,0.0,1.0);float w=physical_cloth?0.65:1.0;float wave=sin(UV.x*13.0+TIME*(3.0+speed*4.0)-y*5.5);VERTEX.z-=w*y*y*(0.12*speed+wave*(0.027+speed*0.065));VERTEX.x+=w*sin(TIME*3.4+y*4.0)*y*y*(0.025+speed*0.045);VERTEX.y+=w*y*y*speed*0.09;}}
void fragment(){float edge=smoothstep(0.035,0.065,min(min(UV.x,1.0-UV.x),1.0-UV.y));vec3 base=mix(cloth.rgb*0.65,cloth.rgb,edge)*(0.94+0.06*sin(UV.x*110.0)); if(archive_mantle){float d=min(min(UV.x,1.0-UV.x),1.0-UV.y);float piping=smoothstep(0.026,0.036,d)*(1.0-smoothstep(0.048,0.057,d));vec2 p=(UV-vec2(0.5,0.29))*vec2(1.0,1.55);float r=length(p);float ring=1.0-smoothstep(0.006,0.012,abs(r-0.085));float spokes=(1.0-smoothstep(0.008,0.018,abs(sin(atan(p.y,p.x)*3.0))))*smoothstep(0.016,0.025,r)*(1.0-smoothstep(0.070,0.080,r));float hub=1.0-smoothstep(0.017,0.024,r);float brocade=max(piping,max(ring,max(spokes,hub)));base=mix(base,vec3(0.62,0.42,0.19)*(0.89+0.11*sin(UV.y*420.0)),brocade*0.92);} ALBEDO=base;ROUGHNESS=0.98;}
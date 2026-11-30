shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth : source_color=vec4(0.32,0.42,0.27,1.0);
uniform float pace=0.0;
uniform bool physical_cloth=false;
uniform float motion_scale=1.0;
void vertex(){if(!physical_cloth && motion_scale>0.0){float y=UV.y;float wave=sin(UV.x*15.0+TIME*4.0-y*4.0);VERTEX.z-=y*y*(0.035*pace+wave*(0.045+pace*0.009));VERTEX.x+=sin(TIME*2.8+y*3.0)*y*y*0.035;VERTEX.y+=y*y*min(pace*0.019,0.12);}}
void fragment(){float edge=smoothstep(0.035,0.065,min(min(UV.x,1.0-UV.x),1.0-UV.y));ALBEDO=mix(cloth.rgb*0.65,cloth.rgb,edge)*(0.94+0.06*sin(UV.x*110.0));ROUGHNESS=0.98;}
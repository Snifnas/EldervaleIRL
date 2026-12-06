shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/aaa6_finish.gdshaderinc"
uniform vec4 cloth : source_color=vec4(0.32,0.42,0.27,1.0);
uniform vec4 thread : source_color=vec4(0.65,0.48,0.22,1.0);
uniform float pace=0.0;
uniform bool physical_cloth=false;
uniform float motion_scale=1.0;
uniform bool archive_mantle=false;
uniform bool frontier_mantle=false;
uniform bool sublime_mantle=false;
uniform bool veiled_mantle=false;
uniform bool trimmed=false;
uniform bool has_photos=false;
uniform float photo_layer=0.0;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
void vertex(){
 // CPU simulation owns the physical cape; only the unsimulated NPC cape
 // uses this wind animation, avoiding double deformation and bad normals.
 if(motion_scale>0.0&&!physical_cloth){
  float y=UV.y,speed=clamp(pace/5.6,0.0,1.0);
  float wave=sin(UV.x*13.0+TIME*(3.0+speed*4.0)-y*5.5);
  VERTEX.z-=y*y*(0.12*speed+wave*(0.027+speed*0.065));
  VERTEX.x+=sin(TIME*3.4+y*4.0)*y*y*(0.025+speed*0.045);
  VERTEX.y+=y*y*speed*0.09;
 }
}
void fragment(){
 vec2 uv=UV;
 float d=min(min(uv.x,1.0-uv.x),1.0-uv.y);
 float hem=1.0-smoothstep(0.026,0.050,d);
 float fine=aaa_aa(uv,350.0);
 float weave=sin(uv.x*480.0)*sin(uv.y*620.0)*fine;
 float fleck=aaa_noise(uv*vec2(320.0,480.0))*fine;
 float seam=aaa_line(d-0.027,0.005);
 float stitch=aaa_line(d-0.036,0.0028)*smoothstep(0.15,0.35,fract((uv.y+uv.x)*110.0))*(1.0-smoothstep(0.70,0.9,fract((uv.y+uv.x)*110.0)))*aaa_aa(uv,110.0);
 vec3 base=cloth.rgb*(0.94+aaa_noise(uv*13.0)*0.10+weave*0.045+fleck*0.06);
 base*=1.0-hem*0.21-seam*0.12;
 base=mix(base,cloth.rgb*1.35,stitch*0.65);
 float piping=smoothstep(0.026,0.036,d)*(1.0-smoothstep(0.048,0.057,d));
 float brocade=0.0;
 if(trimmed)brocade=piping;
 if(archive_mantle){
  vec2 p=(uv-vec2(0.5,0.29))*vec2(1.0,1.55);
  float r=length(p);
  float ring=1.0-smoothstep(0.006,0.012,abs(r-0.085));
  float spokes=(1.0-smoothstep(0.008,0.018,abs(sin(atan(p.y,p.x)*3.0))))*smoothstep(0.016,0.025,r)*(1.0-smoothstep(0.070,0.080,r));
  float hub=1.0-smoothstep(0.017,0.024,r);
  brocade=max(piping,max(ring,max(spokes,hub)));
 }
 if(frontier_mantle){
  vec2 p=(uv-vec2(0.5,0.34))*vec2(1.0,1.48);
  float r=length(p);
  float ring=aaa_line(r-0.12,0.004);
  float inner=aaa_line(r-0.103,0.002);
  float compass=(1.0-smoothstep(0.005,0.012,min(abs(p.x),abs(p.y))))*(1.0-smoothstep(0.095,0.108,r));
  float diamond=aaa_line(abs(p.x)+abs(p.y)-0.065,0.004);
  brocade=max(piping,max(ring,max(inner,max(compass,diamond))));
 }
 if(sublime_mantle){
  vec2 p=(uv-vec2(0.5,0.40))*vec2(1.0,1.45);
  float r=length(p);
  float orbit=1.0-smoothstep(0.003,0.008,abs(r-0.18));
  float stars=0.0;
  // Fixed celestial pattern; no particles or animation-specific shader loop.
  stars=max(stars,1.0-smoothstep(0.004,0.010,length(p-vec2(-0.09,-0.10))));
  stars=max(stars,1.0-smoothstep(0.004,0.010,length(p-vec2(0.07,-0.13))));
  stars=max(stars,1.0-smoothstep(0.004,0.010,length(p-vec2(0.14,0.02))));
  stars=max(stars,1.0-smoothstep(0.004,0.010,length(p-vec2(0.04,0.13))));
  stars=max(stars,1.0-smoothstep(0.004,0.010,length(p-vec2(-0.13,0.08))));
  float center=1.0-smoothstep(0.010,0.021,r);
  float diagonal=(1.0-smoothstep(0.002,0.006,abs(p.x*0.65+p.y)))*(1.0-smoothstep(0.13,0.17,r));
  brocade=max(piping,max(orbit,max(stars,max(center,diagonal*0.62))));
 }
 if(veiled_mantle){
  vec2 p=(uv-vec2(0.5,0.40))*vec2(1.0,1.45);
  float r=length(p);
  float diamond=aaa_line(abs(p.x)+abs(p.y)-0.125,0.004);
  float ring=aaa_line(r-0.058,0.004);
  float cross=(1.0-smoothstep(0.003,0.007,min(abs(p.x),abs(p.y))))*(1.0-smoothstep(0.10,0.12,r));
  brocade=max(piping,max(diamond,max(ring,cross)));
 }
 base=mix(base,thread.rgb*(0.88+0.12*sin(uv.y*420.0)*fine),brocade*0.92);
 ALBEDO=base;
 METALLIC=brocade*0.16;
 ROUGHNESS=mix(0.86,0.53,brocade);
 SPECULAR=0.28+brocade*0.12;
 BACKLIGHT=base*0.10;
 float relief=weave*0.00008+hem*0.00075+stitch*0.00025+brocade*0.00045;
 if(has_photos){
  vec4 s=texture(photo_surface,vec3(uv*vec2(5.0,8.0),photo_layer));
  ROUGHNESS=mix(ROUGHNESS,clamp(s.g,0.4,0.95),0.22);
  AO=mix(1.0,s.r,0.25);
  relief+=(s.b-0.5)*0.00035*fine;
 }
 NORMAL=aaa_gradient(normalize(NORMAL),dFdx(VERTEX),dFdy(VERTEX),dFdx(relief),dFdy(relief));
}

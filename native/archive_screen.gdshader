shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform bool running=true;
uniform float film_clock=0.0;
float line_segment(vec2 p,vec2 a,vec2 b){vec2 d=b-a;return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.0,1.0));}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 vec2 uv=UV;
 vec2 p=(uv-0.5)*vec2(2.13,1.0);
 float t=film_clock;
 float phase=mod(t,16.0);
 float vignette=1.0-0.45*smoothstep(0.35,1.0,length(p));
 float grain=(hash(floor(uv*vec2(640.0,300.0))+floor(t*12.0))-0.5)*0.035;
 float rings=0.0;
 float r=length(p);
 rings=max(1.0-smoothstep(0.006,0.013,abs(r-0.32)),1.0-smoothstep(0.004,0.010,abs(r-0.40)));
 float a=atan(p.y,p.x);
 float sweep=step(0.0,sin(a-6.28318*fract(t)))*0.13;
 float crosshair=max(1.0-smoothstep(0.002,0.006,abs(p.x)),1.0-smoothstep(0.002,0.006,abs(p.y)));
 // Original film-leader artwork, then a moving lantern-and-mountain silhouette.
 float hills=0.17+0.09*sin(p.x*7.0+t*0.06)+0.06*cos(p.x*11.0);
 float silhouette=smoothstep(hills-0.012,hills+0.012,p.y);
 vec2 lantern=p-vec2(sin(t*0.32)*0.55,-0.13);
 float halo=exp(-dot(lantern,lantern)*45.0);
 float frame=1.0-smoothstep(0.0,0.014,min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y)));
 float scratch=(1.0-smoothstep(0.001,0.003,abs(uv.x-(0.22+0.6*hash(vec2(floor(t*0.7),2.0))))))*0.07;
 float countdown=3.0-floor(phase);
 float digit=0.0;
 if(countdown>=0.0){
  // Four, three, two, one: seven-segment graphic formed from line distances.
  float n=countdown+1.0;
  float seg=0.014;
  vec2 q=p;
  float A=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(-0.09,-0.18),vec2(0.09,-0.18)));
  float B=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(0.10,-0.16),vec2(0.10,-0.02)));
  float C=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(0.10,0.02),vec2(0.10,0.16)));
  float D=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(-0.09,0.18),vec2(0.09,0.18)));
  float lower_left=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(-0.10,0.02),vec2(-0.10,0.16)));
  float F=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(-0.10,-0.16),vec2(-0.10,-0.02)));
  float G=1.0-smoothstep(seg,seg+0.004,line_segment(q,vec2(-0.09,0.0),vec2(0.09,0.0)));
  digit=B+C;
  if(n==2.0)digit=A+B+G+lower_left+D;
  if(n==3.0)digit=A+B+C+D+G;
  if(n==4.0)digit=F+G+B+C;
 }
 float image=phase<4.0?0.68-rings*0.23-crosshair*0.18-sweep-digit*0.48:0.19+halo*0.45+(1.0-silhouette)*0.21;
 image=clamp(image*vignette+grain+scratch-frame*0.20,0.0,1.0);
 ALBEDO=running?vec3(1.0,0.91,0.76)*image:vec3(0.23,0.21,0.18);
 EMISSION=ALBEDO*(running?0.35:0.0);
}

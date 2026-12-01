shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int kind=1;
uniform vec3 skin_tint : source_color=vec3(0.784,0.612,0.471);
uniform vec3 hair_tint : source_color=vec3(0.286,0.208,0.173);
uniform vec3 warm : source_color=vec3(0.667,0.451,0.365);
uniform vec3 shade : source_color=vec3(0.537,0.388,0.306);
uniform vec3 sclera : source_color=vec3(0.914,0.867,0.816);
uniform vec3 iris : source_color=vec3(0.4,0.314,0.22);
uniform vec3 pupil : source_color=vec3(0.129,0.11,0.098);
uniform vec4 face_shape=vec4(1.0);
uniform vec4 anatomy=vec4(0.5);
uniform float hair_volume=1.0;
uniform float age=0.32;
uniform float seed=0.0;
uniform float freckles=0.1;
uniform float stubble=0.0;
uniform float blink=0.0;
uniform vec2 gaze=vec2(0.0);
uniform float detail=1.0;
uniform bool eyebrows=false;
varying vec3 local_p;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float gaussian(float v,float width){return exp(-pow(v/width,2.0));}
void vertex(){
 local_p=VERTEX;
 if(VERTEX.y>=1.53){
  float jaw=max(0.0,1.0-abs(VERTEX.y-1.59)/0.12);
  float nose=exp(-(pow(abs(VERTEX.x/0.043),2.0)+pow(abs((VERTEX.y-1.68)/0.045),2.0)))*clamp((VERTEX.z-0.05)*20.0,0.0,1.0);
  VERTEX.x*=face_shape.x*(1.0+(face_shape.z-1.0)*jaw);
  VERTEX.z=VERTEX.z*face_shape.y+(face_shape.w-1.0)*0.07*nose;
  // Face-only, smoothly bounded sub-centimetre shape adjustment. Keep
  // eye/eyebrow and nose bridge landmarks used by eyewear unmodified.
  if(kind==1){
   float lower=1.0-smoothstep(1.655,1.680,local_p.y);
   float neck=smoothstep(1.535,1.575,local_p.y);
   float front=smoothstep(0.025,0.085,local_p.z);
   float cheek=gaussian(abs(local_p.x)-0.055,0.028)*gaussian(local_p.y-1.655,0.030)*lower;
   float chin=gaussian(local_p.x,0.040)*gaussian(local_p.y-1.585,0.024)*front;
   float angle=gaussian(abs(local_p.x)-0.065,0.024)*gaussian(local_p.y-1.605,0.038);
   VERTEX.z+=(anatomy.x-0.5)*0.010*cheek*front+(anatomy.y-0.5)*0.012*chin;
   VERTEX.x+=sign(local_p.x)*(anatomy.z-0.5)*0.008*angle*neck*lower;
  }
  if(kind==3 && !eyebrows && VERTEX.y>1.72) VERTEX.y=1.72+(VERTEX.y-1.72)*hair_volume;
 }
}
void fragment(){
 vec3 p=local_p;
 METALLIC=0.0;
 SPECULAR=0.32;
 float pixel=max(length(dFdx(p)),length(dFdy(p)));
 float fine=(1.0-smoothstep(0.00035,0.0016,pixel))*detail;
 float medium=(1.0-smoothstep(0.0015,0.007,pixel))*detail;
 float bump_height=0.0;
 if(kind==2){
  // Separate original eye mesh: radial iris fibres, dark limbus, subtle
  // conjunctival colour at the corners, smooth corneal highlight.
  vec2 q=vec2(abs(p.x)-0.029-gaze.x*sign(p.x),(p.y-1.699-gaze.y)*1.12);
  float radius=length(q);
  float angle=atan(q.y,q.x);
  float front=smoothstep(0.061,0.071,p.z);
  float iris_mask=(1.0-smoothstep(0.0095,0.0118,radius))*front;
  float pupil_mask=(1.0-smoothstep(0.0040,0.0058,radius))*front;
  float limbal=(1.0-smoothstep(0.0108,0.0120,radius))*smoothstep(0.0088,0.0105,radius);
  float fibres=noise21(vec2(angle*23.0+radius*180.0,radius*420.0));
  float inner=smoothstep(0.0045,0.0065,radius)*(1.0-smoothstep(0.0075,0.0100,radius));
  vec3 iris_color=iris*(0.62+fibres*0.55+inner*0.18);
  iris_color=mix(iris_color,pupil,limbal*0.57);
  float corner=smoothstep(0.012,0.026,abs(q.x));
  vec3 eye=mix(sclera*0.94,mix(sclera,skin_tint,0.23),corner*0.55);
  eye=mix(eye,iris_color,iris_mask);
  eye=mix(eye,pupil,pupil_mask);
  // A travelling upper-lid colour mask instead of the whole eyeball
  // changing colour simultaneously. The source rig has no eyelid bones.
  float lid_y=1.716-blink*0.036;
  float upper_lid=smoothstep(lid_y-0.002,lid_y+0.001,p.y)*smoothstep(0.02,0.20,blink);
  float lower_lid=(1.0-smoothstep(1.684+blink*0.006,1.686+blink*0.006,p.y))*blink;
  float lid=max(upper_lid,lower_lid);
  ALBEDO=mix(eye,skin_tint*vec3(0.94,0.89,0.87),lid);
  ROUGHNESS=mix(0.12,0.65,lid);
  SPECULAR=mix(0.50,0.28,lid);
 }else if(kind==3){
  // Use rest-space curved flow with varying clump and fibre frequency;
  // never rely on world-space coordinates that swim as the actor moves.
  float sweep=atan(p.x,p.z+0.018);
  float elevation=p.y-1.72;
  float flow=sweep+elevation*(eyebrows?1.8:5.2)+0.13*sin(elevation*37.0+sweep*2.0);
  float broad=noise21(vec2(flow*12.0,elevation*27.0)+seed*13.0);
  float clump=noise21(vec2(flow*56.0,elevation*16.0)+seed*19.0);
  float strand=noise21(vec2(flow*205.0,elevation*53.0)+seed*31.0);
  ALBEDO=hair_tint*(0.76+broad*0.26+medium*(clump-0.5)*0.21+fine*(strand-0.5)*0.25);
  ROUGHNESS=clamp(0.55+clump*0.17,0.49,0.75);
  SPECULAR=0.34;
  ANISOTROPY=eyebrows?0.12:0.53;
  ANISOTROPY_FLOW=vec2(cos(flow),sin(flow))*0.5+0.5;
  bump_height=(strand-0.5)*0.00009*fine;
 }else{
  float front=smoothstep(0.035,0.075,p.z);
  float cheek=gaussian(abs(p.x)-0.051,0.032)*gaussian(p.y-1.666,0.035)*front;
  float nose=gaussian(p.x,0.023)*gaussian(p.y-1.669,0.035)*front;
  float ear=smoothstep(0.066,0.091,abs(p.x))*gaussian(p.y-1.665,0.065);
  float under=clamp((1.59-p.y)*12.0,0.0,1.0);
  float orbit=gaussian(abs(p.x)-0.029,0.029)*gaussian(p.y-1.686,0.016)*front;
  vec2 coord=vec2(atan(p.x,p.z+0.018)*0.09,p.y);
  float mottling=noise21(coord*175.0+seed*83.0);
  float pores=noise21(coord*1800.0+seed*53.0);
  float clusters=noise21(coord*570.0+seed*67.0);
  float spots=smoothstep(0.88,0.98,hash21(floor(coord*710.0)+seed*91.0))*front*gaussian(p.y-1.67,0.044)*freckles*fine;
  float beard_area=front*(1.0-smoothstep(1.59,1.655,p.y))*(1.0-gaussian(p.x,0.025)*gaussian(p.y-1.625,0.009));
  float whisker=smoothstep(0.58,0.87,hash21(floor(coord*1270.0)+seed*43.0))*beard_area*stubble*fine;
  float lip=front*gaussian(p.y-1.625,0.008)*gaussian(p.x,0.031);
  float mouth_line=lip*gaussian(p.y-1.625,0.0017)*medium;
  float age_line=gaussian(p.y-1.740+0.003*cos(p.x*45.0),0.0018)*gaussian(p.x,0.047)*front*age*medium;
  // Pigment variations scale relative to the chosen complexion, rather
  // than mixing every NPC toward the same pale preset colours.
  vec3 flush=skin_tint*vec3(1.10,0.76,0.68);
  vec3 dark=skin_tint*vec3(0.67,0.61,0.60);
  vec3 skin=mix(skin_tint,flush,clamp(cheek*0.27+nose*0.18+ear*0.26,0.0,0.48));
  skin=mix(skin,dark,under*0.11+orbit*0.13);
  skin*=0.94+0.12*mottling+fine*(pores-0.5)*0.045;
  skin=mix(skin,flush,lip*0.42);
  skin=mix(skin,dark,clamp(spots*0.50+whisker*0.58+mouth_line*0.26+age_line*0.15,0.0,0.55));
  ALBEDO=skin;
  ROUGHNESS=clamp(0.59+age*0.08+(pores-0.5)*0.10*fine-nose*0.10-lip*0.09,0.43,0.79);
  SPECULAR=0.29+nose*0.10+lip*0.06;
  SSS_STRENGTH=0.10+ear*0.10+cheek*0.06;
  bump_height=((clusters-0.5)*0.00008+(pores-0.5)*0.000045)*fine-age_line*0.00007;
 }
 // Derivative-based surface gradient: no tangent assumption on the
 // original skin mesh. Micro relief fades before it aliases.
 // Evaluate derivatives before the per-pixel conditional to avoid undefined
 // gradients at the boundaries of small facial details.
 float dhx=dFdx(bump_height),dhy=dFdy(bump_height);
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 if(kind!=2 && fine+medium>0.001){
  vec3 n=normalize(NORMAL);
  vec3 r1=cross(dy,n),r2=cross(n,dx);
  float determinant=dot(dx,r1);
  if(abs(determinant)>0.0000000001){
   vec3 gradient=sign(determinant)*(r1*dhx+r2*dhy);
   NORMAL=normalize(n*abs(determinant)-gradient);
  }
 }
}

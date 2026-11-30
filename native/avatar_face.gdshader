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
uniform float hair_volume=1.0;
varying vec3 local_p;
void vertex(){
 local_p=VERTEX;
 if(VERTEX.y>=1.53){
  float jaw=max(0.0,1.0-abs(VERTEX.y-1.59)/0.12);
  float nose=exp(-(pow(abs(VERTEX.x/0.043),2.0)+pow(abs((VERTEX.y-1.68)/0.045),2.0)))*clamp((VERTEX.z-0.05)*20.0,0.0,1.0);
  VERTEX.x*=face_shape.x*(1.0+(face_shape.z-1.0)*jaw);
  VERTEX.z=VERTEX.z*face_shape.y+(face_shape.w-1.0)*0.07*nose;
  if(kind==3 && VERTEX.y>1.72) VERTEX.y=1.72+(VERTEX.y-1.72)*hair_volume;
 }
}
void fragment(){
 vec3 p=local_p;
 METALLIC=0.0;
 SPECULAR=0.32;
 if(kind==2){
  float radius=length(vec2(abs(p.x)-0.028,(p.y-1.699)*1.12));
  float iris_mask=(1.0-smoothstep(0.009,0.012,radius))*smoothstep(0.066,0.071,p.z);
  float pupil_mask=(1.0-smoothstep(0.0045,0.0065,radius))*smoothstep(0.069,0.073,p.z);
  ALBEDO=mix(mix(sclera,iris,iris_mask),pupil,pupil_mask);
  ROUGHNESS=0.39;
 }else if(kind==3){
  ALBEDO=hair_tint*(0.94+0.06*sin(p.y*165.0+p.x*85.0));
  ROUGHNESS=0.88;
 }else{
  vec3 d=vec3(p.y-1.666,abs(p.x)-0.051,p.z-0.071);
  float blush=exp(-dot(d*d,vec3(1724.14,1818.18,555.56)));
  float under=clamp((1.59-p.y)*12.0,0.0,1.0);
  ALBEDO=mix(mix(skin_tint,warm,blush*0.38),shade,under*0.15);
  ROUGHNESS=0.72;
 }
}

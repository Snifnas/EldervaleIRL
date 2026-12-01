shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool snow=false;
uniform vec2 wind=vec2(0.0);
uniform float strength=1.0;
uniform float daylight=1.0;
varying float distance_m;
varying float variation;
void vertex(){
 vec3 center=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz;
 float sx=length(MODEL_MATRIX[0].xyz);
 float sy=length(MODEL_MATRIX[1].xyz);
 vec2 p=VERTEX.xy*vec2(sx,sy);
 variation=fract(sin(float(INSTANCE_ID)*127.1)*43758.5453);
 distance_m=length(center);
 if(!snow){
  vec3 view_wind=mat3(VIEW_MATRIX)*vec3(wind.x,0.0,wind.y);
  p.x+=p.y*clamp(view_wind.x*0.13,-0.38,0.38);
 }else{
  float a=variation*6.2831853;
  p=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
 }
 POSITION=PROJECTION_MATRIX*vec4(center+vec3(p,0.0),1.0);
}
void fragment(){
 vec2 uv=UV*2.0-1.0;
 float shape;
 if(snow){
  float angle=atan(uv.y,uv.x);
  float r=length(uv);
  float arms=pow(abs(cos(angle*3.0)),5.0);
  float crystal=(1.0-smoothstep(0.24,0.76,r))*mix(0.45,1.0,arms);
  shape=mix(crystal,1.0-smoothstep(0.18,0.90,r),smoothstep(3.0,11.0,distance_m));
 }else{
  float taper=mix(0.28,0.92,smoothstep(-1.0,0.0,uv.y));
  shape=(1.0-smoothstep(0.04,taper,abs(uv.x)))*(1.0-smoothstep(0.14,1.0,abs(uv.y)));
 }
 float near_fade=smoothstep(0.45,1.40,distance_m);
 float far_fade=1.0-smoothstep(17.0,30.0,distance_m);
 vec3 cool=snow?vec3(0.85,0.90,0.96):vec3(0.65,0.76,0.83);
 ALBEDO=cool*mix(0.31,1.0,daylight);
 ALPHA=shape*strength*near_fade*far_fade*(snow?0.76:0.19)*(0.72+variation*0.28);
}

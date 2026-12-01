shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool snow=false;
uniform vec2 wind=vec2(0.0);
uniform float strength=1.0;
void vertex(){
 // Billboard in view space, using the particle's existing scale.
 vec3 center=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0)).xyz;
 float sx=length(MODEL_MATRIX[0].xyz);
 float sy=length(MODEL_MATRIX[1].xyz);
 vec2 p=VERTEX.xy*vec2(sx,sy);
 if(!snow){
  vec3 view_wind=mat3(VIEW_MATRIX)*vec3(wind.x,0.0,wind.y);
  p.x+=p.y*clamp(view_wind.x*0.16,-0.38,0.38);
 }
 POSITION=PROJECTION_MATRIX*vec4(center+vec3(p,0.0),1.0);
}
void fragment(){
 vec2 uv=UV*2.0-1.0;
 float shape=1.0-smoothstep(0.30,1.0,length(uv));
 if(!snow)shape=(1.0-smoothstep(0.10,1.0,abs(uv.x)))*(1.0-smoothstep(0.38,1.0,abs(uv.y)));
 ALBEDO=snow?vec3(0.86,0.91,0.98):vec3(0.63,0.77,0.90);
 ALPHA=shape*strength*(snow?0.67:0.23);
}

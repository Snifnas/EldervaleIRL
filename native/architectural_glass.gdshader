shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D window_image : filter_linear, repeat_disable;
uniform bool window_live=false;
uniform vec3 window_origin=vec3(0.0);
uniform vec3 window_normal=vec3(0.0,0.0,1.0);
uniform vec3 window_right=vec3(1.0,0.0,0.0);
uniform float daylight=1.0;
uniform float wetness=0.0;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 float night=1.0-daylight;
 float occupancy=0.35+0.65*fract(sin(dot(floor(world_p.xz*0.45),vec2(127.1,311.7)))*43758.5453);
 ALBEDO=mix(COLOR.rgb*0.36,vec3(0.14,0.19,0.21),0.35);
 METALLIC=0.42;
 ROUGHNESS=0.12+wetness*0.025;
 SPECULAR=0.85;
 EMISSION=vec3(0.78,0.33,0.10)*night*night*occupancy*0.40;
 vec3 local=world_p-window_origin;
 vec2 mirror_uv=vec2(dot(local,window_right)/4.0+0.5,0.5-local.y/3.0);
 if(window_live&&abs(dot(normalize(world_n),window_normal))>0.98&&abs(dot(local,window_normal))<0.035&&all(greaterThan(mirror_uv,vec2(0.0)))&&all(lessThan(mirror_uv,vec2(1.0)))){
  vec3 reflected=texture(window_image,mirror_uv).rgb;
  float facing=abs(dot(normalize(world_n),normalize(CAMERA_POSITION_WORLD-world_p)));
  float strength=mix(0.87,0.73,facing);
  float edge=smoothstep(0.0,0.025,min(min(mirror_uv.x,mirror_uv.y),min(1.0-mirror_uv.x,1.0-mirror_uv.y)));
  float blend=strength*edge;
  ALBEDO*=1.0-blend;
  METALLIC=mix(METALLIC,0.0,edge);
  SPECULAR=mix(SPECULAR,0.12,edge);
  EMISSION=EMISSION*(1.0-blend)+reflected*vec3(0.91,0.96,1.0)*blend;
 }
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float wetness=0.0;
uniform float daylight=1.0;
uniform float relief_strength=0.7;
uniform bool has_atlases=false;
uniform bool has_photos=false;
uniform float photo_strength=1.0;
uniform float architecture_detail=1.0;
uniform float terrain_detail=1.0;
uniform float river_motion=1.0;
uniform float snow_cover=0.0;
uniform sampler2D biome_field : filter_linear, repeat_disable;
uniform bool has_biome_field=false;
uniform float biome_edge=98.0;
uniform float photo_layers[26];
uniform float photo_scales[26];
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D architecture_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://shaders/aaa6_finish.gdshaderinc"
varying vec3 world_p;
varying vec3 world_n;
varying flat float surface_id;
varying flat float terrain_surface;
void vertex(){
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 surface_id=UV2.x;
 terrain_surface=UV2.y;
}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
vec2 fallback_surface(vec2 p,float id){
 float coarse=n(p*8.0),fine=n(p*55.0);
 float value=0.52+(coarse-0.5)*0.28+(fine-0.5)*0.16;
 float relief=0.5+(coarse-0.5)*0.25+(fine-0.5)*0.25;
 if(id==9.0||id==12.0||id==13.0||id==16.0||id==2.0){
  vec2 q=p*vec2(4.0,6.0);q.x+=mod(floor(q.y),2.0)*0.5;
  vec2 f=fract(q);float edge=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y));
  float joint=smoothstep(0.018,0.075,edge+(coarse-0.5)*0.035);
  value=mix(0.30,value+0.10*h(floor(q)),joint);relief=mix(0.18,0.72,joint);
 }else if(id==3.0||id==11.0||id>=23.0){
  float grain=n(p*vec2(64.0,3.0));value+=0.19*(grain-0.5);relief+=0.20*(grain-0.5);
 }else if(id==14.0){value=0.68;relief=0.5;}
 return vec2(value,relief);
}
vec2 tile_sample(vec2 p,float tile,bool architecture,float id){
 if(!has_atlases)return fallback_surface(p,id);
 vec2 tile_xy=vec2(mod(tile,4.0),floor(tile/4.0));
 vec2 uv=(tile_xy+(fract(p)*240.0+8.0)/256.0)/vec2(4.0,2.0);
 vec2 dx=dFdx(p)*vec2(0.234375,0.46875),dy=dFdy(p)*vec2(0.234375,0.46875);
 if(architecture)return textureGrad(architecture_atlas,uv,dx,dy).rg;
 return textureGrad(surface_atlas,uv,dx,dy).rg;
}
void fragment(){
 float id=floor(surface_id+0.5);
 bool arch=id>=9.0&&id<=16.0;
 float tile=arch?id-9.0:clamp(id,0.0,7.0);
 if(id==17.0)tile=1.0;
 if(id==18.0)tile=5.0;
 if(id==19.0)tile=2.0;
 if(id==20.0)tile=4.0;
 if(id>=23.0){arch=true;tile=2.0;}
 float scale=arch?(tile==0.0?0.92:tile==2.0?1.12:tile==3.0?1.0:0.80):(tile==0.0?0.75:tile==1.0?0.65:1.0);
 vec3 world_dx=dFdx(world_p),world_dy=dFdy(world_p);
 vec3 weights=pow(abs(normalize(world_n)),vec3(5.0));weights/=max(dot(weights,vec3(1.0)),0.001);
 vec2 x=tile_sample(world_p.zy*scale,tile,arch,id);
 vec2 y=tile_sample(world_p.xz*scale,tile,arch,id);
 vec2 z=tile_sample(world_p.xy*scale,tile,arch,id);
 vec2 detail=x*weights.x+y*weights.y+z*weights.z;
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 float micro=n(world_p.xz*28.0+world_p.y*13.0);
 float broad=n(world_p.xz*0.52);
 float puddle=terrain_surface*step(0.5,id)*step(id,1.5)*smoothstep(0.53,0.74,broad)*wetness;
 float wet=clamp(wetness*(0.6+puddle*0.4),0.0,1.0);
 vec4 bio=vec4(0.0);
 if(has_biome_field&&terrain_surface>0.5&&id<0.5){
  bio=texture(biome_field,world_p.xz/(2.0*biome_edge)+0.5);
  bio*=smoothstep(0.10,0.72,broad)*terrain_detail;
  bio*=step(vec4(0.001),bio);
  bio/=max(dot(bio,vec4(1.0)),1.0);
 }
 ALBEDO=base*clamp(0.42+detail.x*1.13+0.09*(micro-0.5)+0.13*(broad-0.5),0.45,1.35)*(1.0-wet*0.24);
 float metal=id==15.0?0.62:0.0;
 float glass=id==14.0?1.0:0.0;
 METALLIC=metal;
 ROUGHNESS=mix(glass>0.5?0.24:metal>0.0?0.48:0.76+0.18*detail.x,0.29,wet*0.65+puddle*0.25);
 SPECULAR=glass>0.5?0.65:0.31+wet*0.20;
 // Height gradients in view space, independent of UV tangents.
 vec3 dxp=dFdx(VERTEX),dyp=dFdy(VERTEX),nn=normalize(NORMAL);
 vec3 r1=cross(dyp,nn),r2=cross(nn,dxp);
 float det=dot(dxp,r1);
 float footprint=max(length(world_dx),length(world_dy));
 float relief_fade=1.0-smoothstep(0.025,0.18,footprint);
 float amplitude=id==15.0?0.0015:id==11.0||id==3.0?0.0035:id==10.0?0.0040:0.009;
 float height_map=detail.y*amplitude*relief_fade;
 vec3 gradient=dFdx(height_map)*r1+dFdy(height_map)*r2;
 NORMAL=aaa_gradient(nn,dxp,dyp,dFdx(height_map)*relief_strength*(1.0-glass),dFdy(height_map)*relief_strength*(1.0-glass));
 if(has_photos&&photo_strength>0.001&&id<23.0){
  int index=int(clamp(id,0.0,25.0));
  float layer=photo_layers[index];
  if(layer>=0.0){
   float s=photo_scales[index];
   vec3 p=world_p*s;
   vec3 gx=world_dx*s,gy=world_dy*s;
   vec3 ax=textureGrad(photo_albedo,vec3(p.zy,layer),gx.zy,gy.zy).rgb;
   vec3 ay=textureGrad(photo_albedo,vec3(p.xz,layer),gx.xz,gy.xz).rgb;
   vec3 az=textureGrad(photo_albedo,vec3(p.xy,layer),gx.xy,gy.xy).rgb;
   vec4 sx=textureGrad(photo_surface,vec3(p.zy,layer),gx.zy,gy.zy);
   vec4 sy=textureGrad(photo_surface,vec3(p.xz,layer),gx.xz,gy.xz);
   vec4 sz=textureGrad(photo_surface,vec3(p.xy,layer),gx.xy,gy.xy);
   vec4 surface_maps=sx*weights.x+sy*weights.y+sz*weights.z;
   vec3 photo=ax*weights.x+ay*weights.y+az*weights.z;
   float bio_total=dot(bio,vec4(1.0));
   vec3 regional_normal=vec3(0.0);
   if(bio_total>0.001){
    vec3 other=vec3(0.0);
    vec4 other_surface=vec4(0.0);
    // Four explicitly bound catalogue layers: forest, gravel, dirt, snow.
    // Skip unused layers; use explicit gradients even across region edges.
    for(int biome=0;biome<4;biome++){
     float weight=bio[biome];
     if(weight>0.001){
      float layer_id=biome==0?4.0:biome==1?15.0:biome==2?1.0:14.0;
      float repeat_scale=biome==0?1.0/2.4:biome==1?1.0/2.2:biome==2?1.0/2.5:0.5;
      vec3 uvw=vec3(world_p.xz*repeat_scale,layer_id);
      vec2 ddx=world_dx.xz*repeat_scale,ddy=world_dy.xz*repeat_scale;
      other+=textureGrad(photo_albedo,uvw,ddx,ddy).rgb*weight;
      other_surface+=textureGrad(photo_surface,uvw,ddx,ddy)*weight;
      regional_normal+=(textureGrad(photo_normal,uvw,ddx,ddy).rgb*2.0-1.0)*weight;
     }
    }
    photo=photo*(1.0-bio_total)+other;
    surface_maps=surface_maps*(1.0-bio_total)+other_surface;
   }
   // Preserve the original regional tint without multiplying two dark albedos.
   vec3 tint=clamp(base/max(dot(base,vec3(0.2126,0.7152,0.0722)),0.08),vec3(0.55),vec3(1.55));
   float amount=photo_strength*(terrain_surface>0.5?0.68:0.82);
   if(terrain_surface>0.5&&id<1.5){
    // Break photographic tiling using an independent world-space scale.
    vec3 second=textureGrad(photo_albedo,vec3(p.xz*0.39+vec2(0.37,0.73),layer),gx.xz*0.39,gy.xz*0.39).rgb;
    photo=mix(photo,second,0.22*terrain_detail*smoothstep(0.23,0.78,broad)*(1.0-bio_total));
   }
   ALBEDO=mix(ALBEDO,photo*mix(vec3(1.0),tint,0.32)*(1.0-wet*0.24),amount);
   AO=mix(1.0,surface_maps.r,amount);
   AO_LIGHT_AFFECT=0.25;
   ROUGHNESS=mix(ROUGHNESS,mix(clamp(surface_maps.g,0.1,1.0),0.29,wet*0.75),amount);
   METALLIC=mix(METALLIC,surface_maps.a,amount);
   // Normal maps are OpenGL +Y. Convert their slope into the three world projections.
   vec3 nx=textureGrad(photo_normal,vec3(p.zy,layer),gx.zy,gy.zy).xyz*2.0-1.0;
   vec3 ny=textureGrad(photo_normal,vec3(p.xz,layer),gx.xz,gy.xz).xyz*2.0-1.0;
   vec3 nz=textureGrad(photo_normal,vec3(p.xy,layer),gx.xy,gy.xy).xyz*2.0-1.0;
   ny=normalize(ny*(1.0-bio_total)+regional_normal+vec3(0.0,0.0,0.0001));
   vec2 bx=nx.xy/max(nx.z,0.35),by=ny.xy/max(ny.z,0.35),bz=nz.xy/max(nz.z,0.35);
   vec3 wn=normalize(world_n);
   vec3 perturb=vec3(0.0,-bx.y,bx.x)*weights.x+vec3(by.x,0.0,-by.y)*weights.y+vec3(bz.x,-bz.y,0.0)*weights.z;
   perturb-=wn*dot(perturb,wn);
   vec3 bumped=normalize(wn+perturb*relief_strength*relief_fade*(metal>0.0?0.30:0.70));
   vec3 view_bumped=normalize(mat3(VIEW_MATRIX)*bumped);
   if(dot(view_bumped,NORMAL)<0.0)view_bumped=-view_bumped;
   NORMAL=normalize(mix(NORMAL,view_bumped,amount));
  }
 }
 if(terrain_surface>0.5){
  float patch=n(world_p.xz*0.31+vec2(17.2,4.7));
  float tufts=n(world_p.xz*4.5);
  float fine_fade=1.0-smoothstep(0.045,0.20,length(fwidth(world_p.xz)));
  float flecks=(n(world_p.xz*42.0)-0.5)*fine_fade;
  float variation=(patch-0.5)*0.24+(tufts-0.5)*0.10+flecks*0.09;
  ALBEDO*=1.0+variation*terrain_detail;
  if(id<0.5){
   float moss=smoothstep(0.60,0.86,patch)*terrain_detail;
   ALBEDO=mix(ALBEDO,ALBEDO*vec3(0.83,1.06,0.75),moss*0.55);
   ROUGHNESS=mix(ROUGHNESS,0.91,moss*0.18);
  }
  if(id>0.5&&id<1.5){
   float track=smoothstep(0.50,0.76,n(vec2(world_p.x*1.5,world_p.z*0.48)))*terrain_detail;
   ALBEDO*=1.0-track*0.10;
   ROUGHNESS=mix(ROUGHNESS,0.52,track*0.20);
  }
 }
 if(terrain_surface< -0.5){
  vec2 p=world_p.xz;
  float t=TIME*river_motion;
  vec2 q=p+vec2(sin(p.y*2.7+t*0.35),cos(p.x*2.4-t*0.27))*0.16;
  float a=abs(sin(q.x*8.2+q.y*3.7-t*1.6));
  float b=abs(sin(q.y*9.5-q.x*4.1+t*1.1));
  float c=abs(sin(q.x*5.7-q.y*6.9+t*0.8));
  float web=pow(1.0-min(a,min(b,c)),8.0);
  float caustic=web*daylight*terrain_detail*exp(-max(0.0,-0.16-world_p.y)*1.45);
  EMISSION=ALBEDO*caustic*0.17;
  ROUGHNESS=max(ROUGHNESS,0.68);
 }
 if(snow_cover>0.001&&(terrain_surface>0.5||id==12.0||id==13.0||id==19.0)){
  float up=max(normalize(world_n).y,0.0);
  float deposit=smoothstep(0.34,0.86,up)*smoothstep(0.20,0.76,n(world_p.xz*1.7)+snow_cover*0.28)*snow_cover;
  if(id==1.0)deposit*=0.47;
  if(terrain_surface< -0.5)deposit=0.0;
  vec3 frost=vec3(0.76,0.84,0.88);
  if(has_photos&&photo_strength>0.01)frost=texture(photo_albedo,vec3(world_p.xz*0.5,14.0)).rgb;
  ALBEDO=mix(ALBEDO,frost,deposit*0.84);
  ROUGHNESS=mix(ROUGHNESS,0.88,deposit);
 }
 // Shallow surface ageing follows the original architectural tags, not arbitrary
 // world objects. Low-frequency variation breaks up identical scan repetitions.
 if(id>=9.0&&id<=16.0&&glass<0.5){
  float age=n(world_p.xz*0.72+vec2(world_p.y*0.27));
  float streak=n(vec2(world_p.x*5.0+world_p.z*3.0,world_p.y*0.42));
  float weathering=smoothstep(0.46,0.82,age)*smoothstep(0.33,0.70,streak)*architecture_detail;
  float wall_mask=(1.0-abs(normalize(world_n).y));
  ALBEDO*=1.0-0.18*weathering*wall_mask;
  if(id==9.0||id==10.0||id==16.0){
   float moss=smoothstep(0.67,0.87,n(world_p.xz*2.4+world_p.y*0.58))*wall_mask*architecture_detail;
   ALBEDO=mix(ALBEDO,ALBEDO*vec3(0.76,1.10,0.64),moss*0.48);
   ROUGHNESS=mix(ROUGHNESS,0.92,moss*0.35);
  }
  ROUGHNESS=clamp(ROUGHNESS+weathering*0.06,0.08,1.0);
 }
 if(glass>0.5){
  float night=1.0-daylight;
  float occupancy=0.35+0.65*h(floor(world_p.xz*0.45));
  // Opaque PBR glass deliberately stays in the deferred pass for SSR.
  // Local reflection probes supply surrounding geometry when it is off-screen.
  float grime=n(world_p.xz*12.0+vec2(world_p.y*9.0));
  ALBEDO=mix(base*0.36,vec3(0.14,0.19,0.21),0.35);
  METALLIC=0.42;
  ROUGHNESS=0.105+grime*0.05+wetness*0.025;
  SPECULAR=0.85;
  EMISSION=vec3(0.78,0.33,0.10)*night*night*occupancy*0.40;
 }

 // Axis-tagged fence beams must not use the masonry/architectural atlas:
 // the generic atlas creates dark bands transverse to the wood grain.
 if(id>=23.0&&id<=25.0){
  vec3 p=world_p;
  vec3 axis=id==23.0?vec3(1,0,0):id==24.0?vec3(0,1,0):vec3(0,0,1);
  float along=dot(p,axis);
  vec2 cross_coord=id==23.0?p.yz:id==24.0?p.xz:p.xy;
  vec2 q=vec2(cross_coord.x+cross_coord.y*0.71,along);
  float warp=n(q*vec2(12.0,1.7));
  float coarse=n(vec2(q.x*34.0+warp*1.5,q.y*2.7));
  float fine=n(vec2(q.x*135.0+warp*3.4,q.y*7.0))*aaa_aa(q,135.0);
  float fissure=smoothstep(0.73,0.93,coarse);
  float endgrain=smoothstep(0.82,0.98,abs(dot(normalize(world_n),axis)));
  float rings=0.5+0.5*sin(length(cross_coord)*100.0+warp*2.8)*aaa_aa(cross_coord,100.0);
  vec3 timber=vec3(0.23,0.128,0.063)*(0.79+coarse*0.48+fine*0.12);
  if(has_photos){
   float layer=photo_layers[11];
   if(layer>=0.0){
    vec2 uv=vec2(q.x*2.3,q.y*0.45);
    vec3 photo=textureGrad(photo_albedo,vec3(uv,layer),dFdx(uv),dFdy(uv)).rgb;
    float tone=clamp(dot(photo,vec3(0.2126,0.7152,0.0722))*1.4+0.52,0.68,1.25);
    timber*=tone;
   }
  }
  float weathered=n(vec2(q.x*4.0,q.y*0.65));
  timber=mix(timber,timber*vec3(1.13,1.30,1.42),smoothstep(0.50,0.86,weathered)*0.34);
  ALBEDO=timber*(1.0-fissure*0.19)*(1.0-wet*0.22);
  EMISSION=vec3(0.0);
  ALBEDO=mix(ALBEDO,timber*(0.78+rings*0.25),endgrain*0.8);
  ROUGHNESS=mix(0.85,0.50,wet);
  METALLIC=0.0; SPECULAR=0.27; AO=1.0-fissure*0.12;
  float wood_h=(coarse*0.00085+fine*0.00012)*relief_fade;
  NORMAL=aaa_gradient(normalize(nn),dxp,dyp,dFdx(wood_h),dFdy(wood_h));
 }
 if(id==26.0){
  // Dark recessed well water, not window glass. Cheap analytic ripples
  // with no screen/depth reads or new viewports; usable at every preset.
  vec2 p=world_p.xz;
  float t=TIME*river_motion;
  float a=sin(dot(p,vec2(12.0,7.0))-t*1.3);
  float b=sin(dot(p,vec2(-8.0,17.0))+t*1.7);
  float c=n(p*3.2+vec2(t*0.055,-t*0.037));
  vec3 wn=normalize(vec3(a*0.025+b*0.012,1.0,b*0.025-a*0.012));
  NORMAL=normalize(mat3(VIEW_MATRIX)*wn);
  float fresnel=0.0204+0.9796*pow(1.0-clamp(dot(NORMAL,normalize(VIEW)),0.0,1.0),5.0);
  ALBEDO=mix(vec3(0.012,0.032,0.029),vec3(0.10,0.17,0.17),fresnel)*(0.75+c*0.35);
  ALBEDO*=0.62+0.38*daylight;
  METALLIC=0.0; ROUGHNESS=0.21; SPECULAR=0.5; AO=0.66;
  EMISSION=vec3(0.001,0.004,0.004);
 }
}

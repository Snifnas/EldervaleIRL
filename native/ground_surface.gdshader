shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// I4: only land uses this material. Building and water shaders remain independent.
uniform sampler2D land_field : filter_linear, repeat_disable;
uniform sampler2D annex_road_field : filter_linear, repeat_disable;
uniform bool has_annex_roads=false;
uniform sampler2D biome_field : filter_linear, repeat_disable;
uniform bool has_biome_field=false;
uniform float edge=98.0;
uniform bool has_photos=false;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_aaa=false;
uniform sampler2DArray aaa_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray aaa_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray aaa_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float quality=1.0;
uniform float relief=0.8;
uniform float parallax=0.0;
uniform float wetness=0.0;
uniform float snow_cover=0.0;
uniform float annex_dryness=0.0;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y);
}
void layer_sample(float layer,float scale,vec2 coord,vec2 dx,vec2 dy,vec2 eye,float depth,out vec3 albedo,out vec4 packed_maps,out vec3 normal){
 vec2 uv=coord*scale;
 vec2 gx=dx*scale,gy=dy*scale;
 if(depth>0.0001){
  float height0=textureGrad(photo_surface,vec3(uv,layer),gx,gy).b;
  vec2 shift=eye*(height0-0.5)*depth*scale;
  float height1=textureGrad(photo_surface,vec3(uv-shift*0.5,layer),gx,gy).b;
  uv-=eye*(height1-0.5)*depth*scale;
 }
 albedo=textureGrad(photo_albedo,vec3(uv,layer),gx,gy).rgb;
 packed_maps=textureGrad(photo_surface,vec3(uv,layer),gx,gy);
 normal=textureGrad(photo_normal,vec3(uv,layer),gx,gy).rgb*2.0-1.0;
}
// Ray-march only the premium dominant surface. Keep geometry/actor heights
// unchanged: this is centimetre-scale optical relief, not a second terrain.
void aaa_sample(float layer,float scale,vec2 coord,vec2 dx,vec2 dy,vec2 eye,float depth,out vec3 albedo,out vec4 packed_maps,out vec3 normal){
 vec2 uv=coord*scale;
 vec2 gx=dx*scale,gy=dy*scale;
 if(depth>0.0001){
  float steps=quality>0.95?10.0:6.0;
  vec2 step_uv=eye*depth*scale/steps;
  float travel=0.0;
  vec2 current=uv+step_uv*steps*0.5;
  float prev_depth=1.0-textureGrad(aaa_surface,vec3(current,layer),gx,gy).b;
  for(int j=0;j<10;j++){
   if(float(j)>=steps || travel>=prev_depth)break;
   current-=step_uv; travel+=1.0/steps;
   prev_depth=1.0-textureGrad(aaa_surface,vec3(current,layer),gx,gy).b;
  }
  float residual=clamp((travel-prev_depth)*steps,0.0,1.0);
  uv=current+step_uv*residual*0.65;
 }
 albedo=textureGrad(aaa_albedo,vec3(uv,layer),gx,gy).rgb;
 packed_maps=textureGrad(aaa_surface,vec3(uv,layer),gx,gy);
 normal=textureGrad(aaa_normal,vec3(uv,layer),gx,gy).rgb*2.0-1.0;
 // Rotate a second sample to disrupt repeated ground patterns without
 // introducing discontinuous cell rotations or incorrect normal directions.
 vec2 rot=vec2(-coord.y,coord.x)*scale+vec2(0.37,0.61);
 vec2 rx=vec2(-dx.y,dx.x)*scale,ry=vec2(-dy.y,dy.x)*scale;
 float blend=smoothstep(0.25,0.78,noise2(coord*0.39+vec2(3.2,9.7)))*0.32;
 vec3 n2=textureGrad(aaa_normal,vec3(rot,layer),rx,ry).rgb*2.0-1.0;
 normal=normalize(mix(normal,vec3(n2.y,-n2.x,n2.z),blend));
 albedo=mix(albedo,textureGrad(aaa_albedo,vec3(rot,layer),rx,ry).rgb,blend);
 packed_maps=mix(packed_maps,textureGrad(aaa_surface,vec3(rot,layer),rx,ry),blend);
}
float height_blend(float weight,float a,float b){
 return smoothstep(0.0,1.0,clamp(weight+(b-a)*0.55*4.0*weight*(1.0-weight),0.0,1.0));
}
void fragment(){
 vec2 p=world_p.xz;
 vec2 dx=dFdx(p),dy=dFdy(p);
 vec2 field_uv=p/(2.0*edge)+0.5;
 vec4 field=texture(land_field,field_uv);
 // AE3: the old field is only authored within legacy bounds. Fade its
 // west edge into natural turf and a damp streambed; never smear roads.
 float annex=smoothstep(0.0,8.0,-edge-p.x);
 float creek=-157.0+5.0*sin(p.y*0.043)+2.0*sin(p.y*0.091);
 float creek_delta=(p.x-creek)/4.5;
 float creekbed=exp(-creek_delta*creek_delta);
 field=mix(field,vec4(1.0,0.0,creekbed*0.7,creekbed*0.65),annex);
 if(has_annex_roads&&p.x<-edge&&p.x>=-191.625&&abs(p.y)<=98.0){
  vec2 road_uv=(p-vec2(-191.625,-98.0))/vec2(93.625,196.0);
  field.r=min(field.r,texture(annex_road_field,road_uv).r);
 }
 float distance_to_road=(field.r-0.5)*4.0;
 float broad=noise2(p*0.28+vec2(13.7,8.1));
 float patch=noise2(p*1.35);
 float distance_fade=1.0-smoothstep(0.035,0.20,length(fwidth(p)));
 float near_noise=mix(0.5,noise2(p*7.0),distance_fade);
 float ragged=(patch-0.5)*0.46+(near_noise-0.5)*0.19*distance_fade;
 float edge_growth=smoothstep(-0.22,0.38,distance_to_road+ragged)*(1.0-smoothstep(0.6,1.4,distance_to_road))*smoothstep(0.42,0.78,patch);
 float road=1.0-smoothstep(-0.19,0.42,distance_to_road+ragged);
 float cobble=clamp(field.g,0.0,1.0);
 float bank=field.b*(1.0-road);
 float damp=field.a;
 float up=clamp(normalize(world_n).y,0.0,1.0);
 float exposed=smoothstep(0.025,0.16,1.0-up)*smoothstep(0.21,0.69,broad)*(1.0-road)*(1.0-bank);
 vec3 base=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)base=mix(base/12.92,pow((base+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),base));
 vec3 earth=OUTPUT_IS_SRGB?vec3(0.54,0.44,0.31):vec3(0.25,0.16,0.085);
 vec3 stone=OUTPUT_IS_SRGB?vec3(0.49,0.47,0.42):vec3(0.20,0.19,0.15);
 vec3 soil=mix(base,earth,road*0.85);
 soil=mix(soil,stone,road*cobble*0.55);
 soil=mix(soil,earth,bank*0.65);
 float relief_height=0.5+0.20*(patch-0.5)+0.12*(near_noise-0.5);
 float ao=1.0;
 float rough=0.86;
 vec3 map_normal=vec3(0.0,0.0,1.0);
 if(has_photos&&quality>0.01){
  vec3 eye_world=INV_VIEW_MATRIX[3].xyz-world_p;
  float camera_distance=length(eye_world);
  vec2 eye=clamp(eye_world.xz/max(abs(eye_world.y),1.0),vec2(-1.6),vec2(1.6));
  float depth=parallax*(1.0-smoothstep(12.0,26.0,camera_distance))*distance_fade;
  vec3 turf_color,turf_normal;
  vec4 turf_maps;
  layer_sample(0.0,0.5,p,dx,dy,eye,depth*0.55,turf_color,turf_maps,turf_normal);
  vec4 bio=has_biome_field?texture(biome_field,field_uv):vec4(0.0);
  bio*=1.0-annex;
  bio*=mix(0.58,1.0,smoothstep(0.18,0.75,broad));
  bio/=max(1.0,dot(bio,vec4(1.0)));
  vec3 regional_color=vec3(0.0),regional_normal=vec3(0.0);
  vec4 regional_maps=vec4(0.0);
  float region_weight=0.0;
  for(int i=0;i<4;i++){
   float w=bio[i]*(1.0-road)*(1.0-bank);
   w*=smoothstep(0.02,0.09,w);
   if(w>0.001){
    float layer=i==0?4.0:i==1?15.0:i==2?1.0:14.0;
    float scale=i==0?1.0/2.4:i==1?1.0/2.2:i==2?0.4:0.5;
    vec3 col,nor;
    vec4 maps;
    layer_sample(layer,scale,p,dx,dy,eye,0.0,col,maps,nor);
    regional_color+=col*w;regional_maps+=maps*w;regional_normal+=nor*w;region_weight+=w;
   }
  }
  turf_color=turf_color*(1.0-region_weight)+regional_color;
  turf_maps=turf_maps*(1.0-region_weight)+regional_maps;
  turf_normal=turf_normal*(1.0-region_weight)+regional_normal;
  vec3 macro=textureGrad(photo_albedo,vec3(p*0.19+vec2(0.37,0.81),0.0),dx*0.19,dy*0.19).rgb;
  turf_color=mix(turf_color,macro,0.20*(1.0-region_weight)*smoothstep(0.15,0.8,broad));
  if(exposed>0.025){
   vec3 col,nor;vec4 maps;
   layer_sample(10.0,0.4,p,dx,dy,eye,0.0,col,maps,nor);
   float w=height_blend(exposed,turf_maps.b,maps.b);
   turf_color=mix(turf_color,col,w);turf_maps=mix(turf_maps,maps,w);turf_normal=mix(turf_normal,nor,w);
  }
  float path_weight=max(road,bank*0.86);
  if(path_weight>0.01){
   vec3 path_color,path_normal;vec4 path_maps;
   layer_sample(1.0,0.4,p,dx,dy,eye,depth,path_color,path_maps,path_normal);
   if(cobble>0.025&&road>0.025){
    vec3 col,nor;vec4 maps;
    layer_sample(2.0,0.5,p,dx,dy,eye,depth*1.15,col,maps,nor);
    float w=height_blend(cobble,path_maps.b,maps.b);
    path_color=mix(path_color,col,w);path_maps=mix(path_maps,maps,w);path_normal=mix(path_normal,nor,w);
   }
   if(bank>0.025){
    vec3 col,nor;vec4 maps;
    layer_sample(15.0,1.0/2.2,p,dx,dy,eye,depth*0.6,col,maps,nor);
    float w=height_blend(bank*0.66,path_maps.b,maps.b);
    path_color=mix(path_color,col,w);path_maps=mix(path_maps,maps,w);path_normal=mix(path_normal,nor,w);
   }
   float w=height_blend(path_weight,turf_maps.b,path_maps.b);
   turf_color=mix(turf_color,path_color,w);turf_maps=mix(turf_maps,path_maps,w);turf_normal=mix(turf_normal,path_normal,w);
  }
  if(has_aaa&&quality>0.50){
   float rock_weight=exposed;
   float forest_weight=bio.x*(1.0-road)*(1.0-bank)*smoothstep(0.17,0.76,patch);
   float mud_weight=max(bank*0.78,road*(1.0-cobble)*smoothstep(0.23,0.70,broad+damp*0.18));
   float cobble_weight=road*cobble;
   float strongest=max(max(rock_weight,forest_weight),max(mud_weight,cobble_weight));
   if(strongest>0.045){
    float layer=0.0;float scale=0.333;
    float runner_up=max(forest_weight,max(mud_weight,cobble_weight));
    if(forest_weight>=strongest){layer=1.0;scale=0.4;runner_up=max(rock_weight,max(mud_weight,cobble_weight));}
    if(mud_weight>=strongest){layer=2.0;scale=0.4;runner_up=max(rock_weight,max(forest_weight,cobble_weight));}
    if(cobble_weight>=strongest){layer=3.0;scale=0.4;runner_up=max(rock_weight,max(forest_weight,mud_weight));}
    vec3 col,nor;vec4 maps;
    aaa_sample(layer,scale,p,dx,dy,eye,depth,col,maps,nor);
    float w=height_blend(clamp(strongest*1.12,0.0,1.0),turf_maps.b,maps.b);
    // At a material tie return smoothly to the continuous original blend.
    // Both sides converge to the same value instead of snapping layers.
    w*=smoothstep(0.50,0.92,quality)*smoothstep(0.0,0.15,strongest-runner_up);
    turf_color=mix(turf_color,col,w);
    turf_maps=mix(turf_maps,maps,w);
    turf_normal=mix(turf_normal,nor,w);
   }
  }
  vec3 tint=clamp(base/max(dot(base,vec3(0.2126,0.7152,0.0722)),0.08),vec3(0.60),vec3(1.45));
  soil=mix(soil,turf_color*mix(vec3(1.0),tint,0.24*(1.0-road)),quality*0.90);
  ao=mix(1.0,turf_maps.r,quality*0.92);
  rough=mix(rough,clamp(turf_maps.g,0.20,1.0),quality);
  relief_height=turf_maps.b;
  map_normal=normalize(turf_normal+vec3(0.0,0.0,0.001));
 }
 float moss=smoothstep(0.55,0.80,broad+0.13*damp)*smoothstep(0.18,0.75,patch)*(1.0-road)*(1.0-exposed)*(1.0-snow_cover);
 soil*=1.0+(broad-0.5)*0.24*quality+(near_noise-0.5)*0.10*distance_fade*quality;
 soil=mix(soil,soil*vec3(0.83,0.98,0.77),edge_growth*(1.0-bank)*0.23*quality);
 soil=mix(soil,soil*vec3(0.76,1.07,0.64),moss*0.54*quality);
 float puddle=smoothstep(0.66,0.86,wetness)*smoothstep(0.70,0.96,up)*smoothstep(0.50,0.78,patch)*smoothstep(0.30,0.85,road+bank*0.4)*(1.0-smoothstep(0.20,0.64,relief_height));
 float wet=clamp(wetness*(0.47+0.25*damp+0.28*bank),0.0,1.0);
 soil=mix(soil,soil*vec3(1.12,0.92,0.76),annex*annex_dryness*(1.0-road)*(1.0-bank)*0.27);
 ALBEDO=soil*(1.0-0.32*wet-0.09*puddle);
 AO=clamp(ao*(1.0-0.16*moss*quality),0.0,1.0);
 AO_LIGHT_AFFECT=0.38;
 ROUGHNESS=mix(mix(rough,0.48,wet),0.16,puddle*0.75);
 SPECULAR=0.26+wet*0.13+puddle*0.13;
 vec3 wn=normalize(world_n);
 vec2 bump=clamp(map_normal.xy/max(map_normal.z,0.35),vec2(-1.25),vec2(1.25));
 vec3 perturb=vec3(bump.x,0.0,-bump.y);
 perturb-=wn*dot(perturb,wn);
 vec3 view_normal=normalize(mat3(VIEW_MATRIX)*normalize(wn+perturb*relief*quality*(1.0-puddle*0.75)));
 if(dot(view_normal,NORMAL)<0.0)view_normal=-view_normal;
 NORMAL=normalize(mix(NORMAL,view_normal,quality));
 float frost=snow_cover*smoothstep(0.26,0.90,up)*smoothstep(0.20,0.72,patch+snow_cover*0.25)*(1.0-road*0.64);
 if(frost>0.001){
  vec3 snow_color=OUTPUT_IS_SRGB?vec3(0.87,0.91,0.93):vec3(0.73,0.81,0.85);
  if(has_photos&&quality>0.01)snow_color=textureGrad(photo_albedo,vec3(p*0.5,14.0),dx*0.5,dy*0.5).rgb;
  ALBEDO=mix(ALBEDO,snow_color,frost*0.90);ROUGHNESS=mix(ROUGHNESS,0.90,frost);
 }
}

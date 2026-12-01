shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled;
uniform bool animate=true;
uniform float detail=1.0;
varying vec3 local_p;
varying vec3 local_eye;
float hash3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float n3(vec3 p){
 vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 float a=mix(hash3(i),hash3(i+vec3(1,0,0)),f.x);
 float b=mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x);
 float c=mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x);
 float d=mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x);
 return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
void vertex(){
 local_p=VERTEX;
 local_eye=(inverse(MODEL_MATRIX)*vec4(INV_VIEW_MATRIX[3].xyz,1.0)).xyz;
}
vec2 density(vec3 p,float t){
 float y=clamp(p.y+0.5,0.0,1.0);
 float field=n3(p*vec3(8.0,5.0,8.0)-vec3(0,t*2.7,0));
 float small=n3(p*vec3(17.0,11.0,17.0)-vec3(0,t*4.3,0));
 vec2 sway=vec2(n3(vec3(y*3.0,t*0.8,1.7)),n3(vec3(y*3.5,t*0.6,4.0)))-0.5;
 vec2 q=p.xz-sway*y*0.30;
 float shape=0.0;
 for(int k=0;k<3;k++){
  float a=float(k)*2.399963;
  float life=n3(vec3(float(k)*4.7,t*1.35,0.8));
  float tip=0.56+life*0.37;
  float taper=pow(max(0.0,1.0-y/tip),0.64);
  vec2 center=vec2(cos(a),sin(a))*0.22*(1.0-y*0.73);
  float radius=0.19*taper+0.035;
  float radial=length((q-center)*vec2(1.0,0.93));
  float body=1.0-smoothstep(radius*0.55,radius+0.045,radial+(field-0.5)*0.14);
  shape=max(shape,body*(1.0-smoothstep(tip-0.12,tip,y)));
 }
 float lower=smoothstep(0.015,0.11,y);
 float boundary=(1.0-smoothstep(0.40,0.49,max(abs(p.x),abs(p.z))))*(1.0-smoothstep(0.88,1.0,y));
 float den=shape*lower*boundary*mix(0.52,1.2,field)*mix(0.80,1.14,small);
 float heat=clamp((1.0-y)*0.78+field*0.40+shape*0.14,0.0,1.0);
 return vec2(den,heat);
}
void fragment(){
 vec3 ray=normalize(local_p-local_eye);
 // Proxy is unit cube. Guard parallel rays and integrate inside its bounds.
 vec3 safe=vec3(ray.x>=0.0?max(ray.x,0.0001):min(ray.x,-0.0001),ray.y>=0.0?max(ray.y,0.0001):min(ray.y,-0.0001),ray.z>=0.0?max(ray.z,0.0001):min(ray.z,-0.0001));
 vec3 far_axis=(sign(safe)*0.5-local_p)/safe;
 float end=max(0.0,min(far_axis.x,min(far_axis.y,far_axis.z)));
 int count=detail>0.8?22:14;
 float dt=end/float(count);
 float time=animate?TIME:0.0;
 float trans=1.0;
 vec3 light=vec3(0.0);
 for(int i=0;i<22;i++){
  if(i>=count||trans<0.025)break;
  vec3 p=local_p+ray*(float(i)+0.5)*dt;
  vec2 f=density(p,time);
  float alpha=1.0-exp(-f.x*dt*5.2);
  vec3 cool=vec3(0.68,0.075,0.012);
  vec3 orange=vec3(1.0,0.29,0.035);
  vec3 hot=vec3(1.0,0.78,0.36);
  vec3 rgb=mix(mix(cool,orange,smoothstep(0.25,0.66,f.y)),hot,smoothstep(0.64,1.0,f.y));
  light+=trans*alpha*rgb*(1.0+f.y*0.65);
  trans*=1.0-alpha;
 }
 float opacity=1.0-trans;
 ALBEDO=light/max(opacity,0.001);
 ALPHA=opacity;
}

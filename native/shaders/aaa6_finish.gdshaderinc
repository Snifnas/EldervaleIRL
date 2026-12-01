// AAA6: shared rest-space finish functions. Coordinates are in metres.
float aaa_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float aaa_noise(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(aaa_hash(i),aaa_hash(i+vec2(1.0,0.0)),f.x),mix(aaa_hash(i+vec2(0.0,1.0)),aaa_hash(i+vec2(1.0,1.0)),f.x),f.y);
}
float aaa_aa(vec2 p,float frequency){
 return 1.0-smoothstep(0.25,1.1,max(length(dFdx(p)),length(dFdy(p)))*frequency);
}
float aaa_line(float v,float w){return 1.0-smoothstep(w*0.4,w,abs(v));}
float aaa_stitch(vec2 p){
 float line=aaa_line(p.x,0.0016);
 float dash=smoothstep(0.13,0.27,fract(p.y*160.0))*(1.0-smoothstep(0.69,0.86,fract(p.y*160.0)));
 return line*dash*aaa_aa(p,160.0);
}
vec3 aaa_gradient(vec3 n,vec3 dx,vec3 dy,float hx,float hy){
 vec3 r1=cross(dy,n),r2=cross(n,dx);
 float det=dot(dx,r1);
 if(abs(det)<0.000000001) return n;
 vec3 gradient=sign(det)*(r1*hx+r2*hy);
 return normalize(n*abs(det)-gradient);
}
vec3 aaa_weights(vec3 n){
 vec3 w=pow(abs(n),vec3(4.0));
 return w/max(dot(w,vec3(1.0)),0.00001);
}

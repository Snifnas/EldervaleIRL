// Inputs are linear albedo values. Preserve the vein and shadow contrast
// from the leaf photograph while taking the blue-green cast out of the crown.
vec3 tree_leaf_colour(vec3 albedo, float patch) {
	float lightness = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	vec3 muted = mix(vec3(lightness), albedo, 0.51);
	return muted * mix(vec3(1.02, 0.92, 0.91), vec3(1.10, 0.98, 0.95), patch);
}

global uniform vec4 tree_season_state;
float seasonal_hash(vec3 p) {
	p=fract(p*0.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float seasonal_tree_seed(vec2 origin) {
	return seasonal_hash(vec3(origin.x*0.41,origin.y*0.41,0.73));
}
float seasonal_keep(float seed,float density) {
	if(density>=0.9999)return 1.0;
	return clamp(density+(seed-0.5)*(0.34*density+0.055)*(1.0-density),0.0,1.0);
}
// Stable rest-space patches, independent of camera position and wind.
float seasonal_rank(vec3 rest,float seed) {
	return fract(seasonal_hash(floor(rest*22.0+vec3(0.37,0.61,0.19)))+seed*0.731);
}
vec3 seasonal_pigment(vec3 base,float seed,float patch,bool srgb) {
	float autumn=tree_season_state.x;
	if(autumn<=0.001)return base;
	vec3 pigment=mix(vec3(0.49,0.30,0.055),vec3(0.39,0.145,0.040),smoothstep(0.15,0.68,seed));
	pigment=mix(pigment,vec3(0.27,0.085,0.035),smoothstep(0.65,1.0,seed)*0.70);
	pigment=mix(pigment,vec3(0.21,0.12,0.052),tree_season_state.z*0.68);
	pigment*=mix(0.84,1.18,patch);
	if(srgb)pigment=mix(pigment*12.92,1.055*pow(max(pigment,vec3(0.0)),vec3(1.0/2.4))-0.055,step(vec3(0.0031308),pigment));
	float tone=clamp(dot(base,vec3(0.2126,0.7152,0.0722))*(srgb?1.7:3.1),0.25,1.45);
	return mix(base,pigment*tone,autumn);
}

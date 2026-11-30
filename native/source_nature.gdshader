shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 tint = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform bool textured=false;
uniform float alpha_cut=0.0;
uniform float wind=0.0;
varying vec4 instance_tint;
void vertex(){
	instance_tint=COLOR;
	float wave=sin(TIME*2.4+MODEL_MATRIX[3].x*0.7+MODEL_MATRIX[3].z*0.5);
	VERTEX.x+=wave*VERTEX.y*VERTEX.y*wind;
	VERTEX.z+=cos(TIME*1.6+MODEL_MATRIX[3].z)*VERTEX.y*wind*0.5;
}
void fragment(){
	vec4 sample_color=vec4(1.0);
	if(textured){sample_color=texture(tex,UV);}
	if(sample_color.a<alpha_cut){discard;}
	ALBEDO=tint.rgb*instance_tint.rgb*sample_color.rgb;
	ROUGHNESS=0.87;
}

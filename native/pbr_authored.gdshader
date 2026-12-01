shader_type spatial;
render_mode diffuse_burley;
uniform sampler2DArray photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer=0.0;
uniform vec4 tint : source_color=vec4(1.0);
uniform vec2 repeat_uv=vec2(1.0);
uniform float normal_strength : hint_range(0.0,2.0)=1.0;
uniform float wetness : hint_range(0.0,1.0)=0.0;
void fragment(){
 vec3 coordinate=vec3(UV*repeat_uv,layer);
 vec4 channels=texture(photo_surface,coordinate);
 ALBEDO=texture(photo_albedo,coordinate).rgb*tint.rgb*(1.0-wetness*0.22);
 NORMAL_MAP=texture(photo_normal,coordinate).rgb;
 NORMAL_MAP_DEPTH=normal_strength;
 AO=channels.r;
 AO_LIGHT_AFFECT=0.25;
 ROUGHNESS=mix(clamp(channels.g,0.08,1.0),0.28,wetness*0.7);
 METALLIC=channels.a;
 SPECULAR=0.4;
}

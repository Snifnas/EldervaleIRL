shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;
uniform float film_clock=0.0;
void fragment(){
 float edge=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.0);
 float flicker=0.92+0.04*sin(film_clock*11.0);
 float dust=pow(max(0.0,sin(UV.x*173.0+UV.y*221.0-film_clock*0.8)*sin(UV.y*251.0+UV.x*91.0)),18.0);
 ALBEDO=vec3(0.95,0.79,0.49);
 ALPHA=(0.010+0.022*edge+0.017*dust)*flicker;
}

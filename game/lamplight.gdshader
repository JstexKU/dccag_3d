shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform bool halo;
uniform float power;
void vertex(){
 if(halo){
  MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
 }
}
void fragment(){
 vec2 uv=2.*UV-1.;
 float r=length(uv);
 float soft=max(0.,1.-r);
 float intensity=halo ? .53*pow(soft,3.) : .22*soft*soft;
 ALBEDO=tint;
 ALPHA=power*intensity;
}

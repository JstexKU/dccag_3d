shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
uniform float time;
uniform float weight;
uniform float opacity;
float band(float x, float r, float w) {
 return 1.0 - smoothstep(w, w + .017, abs(x-r));
}
void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float r = length(p);
 float a = atan(p.y,p.x);
 float pulse = .5+.5*sin(time*4.);
 float arms = smoothstep(.921,.969,cos(a*4.));
 float ticks = smoothstep(.955,.999,cos(24.*a+time*1.6));
 float ring = band(r,.788,.019)+band(r,.59,.008)*.69;
 float teeth = step(.639,r)*step(r,.77)*ticks;
 float triangles = step(.46,r)*step(r,.95)*step(abs(sin(a*2.)),.41*(.95-r));
 float flow = band(r,.52+.35*fract(time*.67),.012)*.51;
 float seal = clamp(ring+teeth+arms*triangles+flow,0.,1.);
 float pool = smoothstep(.14,.72,r)*(1.-smoothstep(.72,.99,r));
 ALBEDO=tint*(.48+seal*(1.9+.55*pulse));
 ALPHA=clamp(.14*(1.-smoothstep(.6,.81,r))+pool*(.39+.21*pulse)+seal*.9,0.,1.)*opacity;
 EMISSION=tint*(.17+.64*seal)*weight;
}

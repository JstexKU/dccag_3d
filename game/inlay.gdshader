shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
uniform float points;
uniform float phase;
float groove(float x,float w) {
 return 1.-smoothstep(w,w+.012,abs(x));
}
void fragment() {
 vec2 p=(UV-.5)*vec2(12.,9.);
 float r=length(p);
 float a=atan(p.y,p.x)+phase;
 float ray=cos(a*points);
 float ring=groove(r-3.23,.022)+groove(r-3.12,.01)+groove(r-2.85,.012);
 float teeth=step(.93,cos(12.*points*a))*step(2.85,r)*step(r,3.12);
 float petal=groove(r-(2.36+.44*ray),.019)+groove(r-(2.36-.44*ray),.012);
 float star=groove(r-(1.4+.34*ray),.016)+groove(r-.91,.024);
 float seal=clamp(ring+teeth+petal+star,0.,1.);
 float ribs=step(.87,cos(2.*points*a))*groove(r-3.56,.022);
 float plume=pow(.5+.5*ray,6.)*smoothstep(3.21,3.48,r)*(1.-smoothstep(3.4,4.18,r));
 float lit=.56+.44*sin(3.*a+TIME*1.6);
 ALBEDO=mix(vec3(.43,.252,.106),tint,.56)*(.65+.37*lit);
 ALPHA=(.4+.16*lit)*seal+.6*ribs+.23*plume;
}

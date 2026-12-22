shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 ember : source_color;
uniform float height;
uniform float loss;
varying vec3 world_pos;
float grain(vec3 p) {
 p=fract(p*vec3(.1031,.11369,.13787));
 p+=dot(p,p.yzx+19.19);
 return fract((p.x+p.y)*p.z);
}
void vertex() {
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 p=world_pos;
 float heat=grain(floor(p*15.0))*.09+grain(floor(p*5.))*.19;
 float edge=p.y/height+heat+.04-loss*1.72;
 if(edge<0.) discard;
 float crack=(1.-smoothstep(.0,.13,edge));
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.0);
 ALBEDO=mix(vec3(.032,.014,.025),ember,rim*.43+heat*.26);
 EMISSION=ember*(1.9*crack+rim*.16)+vec3(1.,.79,.32)*step(edge,.046);
}

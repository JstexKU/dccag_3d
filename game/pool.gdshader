shader_type spatial;
render_mode unshaded;
uniform float seconds;
uniform float light_level;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 uv=floor(p*76.)/76.;
 float radius=length(uv);
 float a=atan(uv.y,uv.x+0.00001);
 float r=length(uv-1.167*vec2(cos(round(a*1.27324)*.785398),sin(round(a*1.27324)*.785398)));
 float wave=sin(29.*r-8.9*seconds)*exp(-r*3.)+.31*cos(radius*24.-seconds*4.);
 float flash=sin(uv.x*21.+seconds*2.+cos(uv.y*23.+seconds))+.73*sin(uv.y*34.+uv.x*15.-seconds*2.7);
 vec3 water=mix(vec3(.026,.26,.38),vec3(.11,.76,.79),clamp(.65+.25*wave+.15*flash-.47*smoothstep(1.19,1.4,radius),0.,1.));
 water+=vec3(.43,.64,.65)*step(1.49,flash+wave*.54);
 water*=mix(vec3(.36,.57,.84),vec3(1.),light_level);
 ALBEDO=OUTPUT_IS_SRGB?water:pow(water,vec3(2.2));
}
